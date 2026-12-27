#!/usr/bin/env bash
# Keeps a record of Discord's desktop versions, and of which plugins each would break.
#
#   check.sh look <record>             notes new versions, and names those to test
#   check.sh test <record> <platform> <version> <mod>
#   check.sh publish <record>          puts what people reported in the lists
#
# The record is this repository. Discord itself is never kept. `WAVEYCORD_COMMIT` is the
# commit of WaveyCord that is tested.
set -euo pipefail

CHANNEL=canary
PLATFORMS=(linux-x64 osx-x64 osx-arm64 win-x64 win-arm64)
# Those that WaveyCord has an engine for.
SUPPORTED=(linux-x64)
MANIFESTS=https://updates.discord.com/distributions/phoenix/manifests/latest

supported() {
  [[ " ${SUPPORTED[*]} " == *" $1 "* ]]
}

# Prints the versions that are to keep working: the first one, and the last few.
kept() {
  local versions
  versions=$(basename -s .json -a "$1"/[0-9]*.json | sort -V)
  { head -n 1 <<<"$versions"; tail -n 3 <<<"$versions"; } | sort -Vu
}

# Writes the newest version of a platform to its `latest.json`.
fetch() {
  local record=$1 platform=$2
  curl -fsS --retry 3 --max-time 60 \
    "$MANIFESTS?channel=$CHANNEL&platform=${platform%-*}&arch=${platform#*-}" |
    jq -e '.full | {
      version: (.host_version | map(tostring) | join(".")),
      url, sha256: .package_sha256, size: .package_size
    }' >"$record/$platform/latest.json.new"
  # These end up in commands and addresses.
  jq -e '(.version | test("^[0-9]+(\\.[0-9]+)+$"))
    and (.sha256 | test("^[0-9a-f]{64}$"))
    and (.url | test("^https://[a-z]+\\.dl2\\.discordapp\\.net/distro/[A-Za-z0-9./_-]+$"))' \
    "$record/$platform/latest.json.new" >/dev/null
  mv "$record/$platform/latest.json.new" "$record/$platform/latest.json"
}

# Prints a table of every platform's newest version for the front page.
summary() {
  local record=$1 platform version report works
  echo "# Discord's versions"
  echo
  echo "Discord's newest desktop versions ($CHANNEL), and whether"
  echo "[WaveyCord](https://github.com/WaveyCord/WaveyCord) works on them. A workflow looks for"
  echo "new ones every three hours, tests them without running Discord, and opens an issue"
  echo "when something breaks. Nothing of Discord itself is kept here."
  echo
  echo "WaveyCord reads which plugins are broken on a version from"
  echo "\`<platform>/<arch>/<version>/broken-plugins.json\`, like"
  echo "\`linux/x64/2.0.102246/broken-plugins.json\`. A plugin that passes the test but does not"
  echo "work goes in \`reported.json\`, as \`{\"2.0.102246\": {\"Translate\": \"why\"}}\`, or under"
  echo "\`*\` for all versions. WaveyCord then keeps it off, and says so."
  echo
  echo "| Platform | Newest version | WaveyCord |"
  echo "| --- | --- | --- |"
  for platform in "${PLATFORMS[@]}"; do
    [[ -f $record/$platform/latest.json ]] || continue
    version=$(jq -r .version "$record/$platform/latest.json")
    report=$platform/$version.md
    works="not supported on this platform yet"
    if supported "$platform"; then
      works="not tested yet"
      if [[ -f $record/$report ]]; then
        works="[$(sed -n '3p' "$record/$report")]($report)"
      fi
    fi
    echo "| $platform | $version | $works |"
  done
  echo
  echo "Older versions, tested again every day that WaveyCord changed:"
  echo
  for platform in "${SUPPORTED[@]}"; do
    while read -r version; do
      report=$platform/$version.md
      [[ -f $record/$report ]] || continue
      echo "- $platform $version: [$(sed -n '3p' "$record/$report")]($report)"
    done < <(kept "$record/$platform")
  done
}

look() {
  local record=$1 platform version report tests=()
  for platform in "${PLATFORMS[@]}"; do
    mkdir -p "$record/$platform"
    if ! fetch "$record" "$platform"; then
      echo "::warning::Discord's newest version for $platform could not be read"
      rm -f "$record/$platform/latest.json.new"
      continue
    fi
    version=$(jq -r .version "$record/$platform/latest.json")
    echo "$platform: $version"
    supported "$platform" || continue
    cp "$record/$platform/latest.json" "$record/$platform/$version.json"
    while read -r version; do
      report=$record/$platform/$version.md
      # Once WaveyCord changed, a broken version is tested again, and with `RETEST` the
      # others are too.
      if [[ ! -f $report || ! -f $(list_of "$record" "$platform" "$version") ]] ||
        { { [[ ${RETEST:-} == true ]] || grep -q '^Broken' "$report"; } &&
          ! grep -qF "${WAVEYCORD_COMMIT:-none}" "$report"; }; then
        tests+=("$(jq -nc --arg platform "$platform" --arg version "$version" \
          '{platform: $platform, version: $version}')")
      fi
    done < <(kept "$record/$platform")
  done
  summary "$record" >"$record/README.md"
  if [[ -n ${GITHUB_OUTPUT:-} ]]; then
    echo "tests=$(printf '%s\n' "${tests[@]}" | jq -sc .)" >>"$GITHUB_OUTPUT"
  fi
  printf 'To test: %s\n' "${tests[*]:-nothing}"
}

# Where the list of a version is that WaveyCord reads: `linux/x64/2.0.1/broken-plugins.json`.
list_of() {
  echo "$1/${2%-*}/${2#*-}/$3/broken-plugins.json"
}

# Puts what is reported not to work in every list, and takes out what no longer is. What
# is under a version in `reported.json` is for that one, and under `*` for all.
publish() {
  local record=$1 list
  jq -e 'type == "object" and all(.[]; type == "object" and all(.[]; type == "string"))' \
    "$record/reported.json" >/dev/null || {
    echo "::error::reported.json is not of the form {version: {plugin: reason}}"
    return 1
  }
  for list in "$record"/*/*/*/broken-plugins.json; do
    [[ -f $list ]] || continue
    jq --slurpfile reported "$record/reported.json" '
      ($reported[0]["*"] // {}) + ($reported[0][.version] // {}) as $reported
      | (.broken | map(select(.reported | not) | select(.plugin | in($reported) | not))) as $tested
      | .broken = (($reported | to_entries | map({plugin: .key, reason: .value, reported: true}))
          + $tested | sort_by(.plugin))' "$list" >"$list.new"
    mv "$list.new" "$list"
  done
}

test_version() {
  local record=$1 platform=$2 version=$3 mod=$4 latest work status=0 state
  latest=$record/$platform/$version.json
  work=$(mktemp -d)
  # shellcheck disable=SC2064
  trap "rm -rf -- '${work:?}'" EXIT
  curl -fsS --retry 3 --max-time 600 "$(jq -r .url "$latest")" -o "$work/distro"
  echo "$(jq -r .sha256 "$latest")  $work/distro" | sha256sum --check --quiet
  brotli -dc "$work/distro" | tar -x -C "$work" files/bin/discord-phoenix

  "$mod" check "$work/files/bin/discord-phoenix" "$version" --json \
    >"$work/found.json" 2>"$work/errors" || status=$?
  state="Works"
  ((status)) && state="Broken"
  if [[ -s $work/found.json ]]; then
    jq -r '"| Part of Discord | Works | Plugins that need it |", "| --- | --- | --- |",
      (.parts[] | "| \(.name) | \(if .problem then "**no**, " + (.problem | gsub("[|]"; "/")) else "yes" end)"
        + " | \(.plugins | join(", ")) |")' "$work/found.json" >"$work/table"
  else
    # Without anything found, nothing could be tried at all, so nothing works.
    sed 's/^/    /' "$work/errors" >"$work/table"
    "$mod" plugins | sed -n 's/^\([A-Za-z]*\) (works).*/\1/p' | jq -R . |
      jq -s '{plugins: length, broken: map({plugin: ., reason: "WaveyCord does not start"})}' \
        >"$work/found.json"
  fi
  mkdir -p "$(dirname "$(list_of "$record" "$platform" "$version")")"
  jq --arg platform "${platform%-*}" --arg arch "${platform#*-}" --arg version "$version" \
    --arg commit "${WAVEYCORD_COMMIT:-}" \
    '{platform: $platform, arch: $arch, version: $version, waveycord: $commit, plugins, broken}' \
    "$work/found.json" >"$(list_of "$record" "$platform" "$version")"
  publish "$record"
  {
    echo "# Discord $version on $platform"
    echo
    echo "$state"
    echo
    echo "Tested with WaveyCord/WaveyCord@${WAVEYCORD_COMMIT:-unknown}, without running Discord."
    echo
    cat "$work/table"
  } >"$record/$platform/$version.md"
  summary "$record" >"$record/README.md"
  echo "Discord $version on $platform: $state"
}

case ${1:-} in
  look) look "$2" ;;
  test) test_version "$2" "$3" "$4" "$5" ;;
  publish) publish "$2" ;;
  *)
    sed -n '2,8p' "$0"
    exit 2
    ;;
esac
