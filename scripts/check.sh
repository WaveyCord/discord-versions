#!/usr/bin/env bash
# Keeps a record of Discord's desktop versions, and of which plugins each would break.
#
#   scripts/check.sh look <record>             notes new versions, and names those to test
#   scripts/check.sh test <record> <platform> <version> <mod>
#   scripts/check.sh publish <record>          puts what people reported in the lists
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

# Every tested version has a folder, like `linux-x64/2.0.102247`, with
#   README.md             what the test found
#   broken-plugins.json   what WaveyCord reads
#   download.json         where Discord has it
versions() {
  local folder
  for folder in "$1"/[0-9]*/; do
    [[ -d $folder ]] && basename "$folder"
  done | sort -V
}

# Prints the versions that are to keep working: the first one, and the last few.
kept() {
  { versions "$1" | head -n 1; versions "$1" | tail -n 3; } | sort -Vu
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

# How a version did, in a cell of a table.
result() {
  local record=$1 platform=$2 version=$3 list broken plugins
  list=$record/$platform/$version/broken-plugins.json
  if [[ ! -f $list ]]; then
    # Tested before there were lists.
    case $(sed -n '3p' "$record/$platform/$version/README.md" 2>/dev/null) in
      Works) echo "✅ Works" ;;
      Broken) echo "❌ Broken" ;;
      *) echo "Not tested yet" ;;
    esac
    return
  fi
  broken=$(jq '.broken | length' "$list") plugins=$(jq .plugins "$list")
  if ((broken == 0)); then
    echo "✅ Works"
  elif ((broken >= plugins)); then
    echo "❌ Broken"
  else
    echo "⚠️ $broken of $plugins plugins broken"
  fi
}

named() {
  case $1 in
    linux-x64) echo "Linux" ;;
    osx-x64) echo "macOS (Intel)" ;;
    osx-arm64) echo "macOS (Apple silicon)" ;;
    win-x64) echo "Windows" ;;
    win-arm64) echo "Windows (ARM)" ;;
    *) echo "$1" ;;
  esac
}

# Prints the front page.
summary() {
  local record=$1 platform version
  cat <<'TEXT'
# Discord versions

Does [WaveyCord](https://github.com/WaveyCord/WaveyCord) work on the newest Discord Canary?

| Platform | Newest version | WaveyCord |
| --- | --- | --- |
TEXT
  for platform in "${PLATFORMS[@]}"; do
    [[ -f $record/$platform/latest.json ]] || continue
    version=$(jq -r .version "$record/$platform/latest.json")
    if supported "$platform"; then
      echo "| $(named "$platform") | [$version]($platform/$version) | $(result "$record" "$platform" "$version") |"
    else
      echo "| $(named "$platform") | $version | Not supported yet |"
    fi
  done
  for platform in "${SUPPORTED[@]}"; do
    echo
    echo "## Older versions on $(named "$platform")"
    echo
    echo "| Version | WaveyCord |"
    echo "| --- | --- |"
    while read -r version; do
      [[ $version == "$(jq -r .version "$record/$platform/latest.json")" ]] && continue
      echo "| [$version]($platform/$version) | $(result "$record" "$platform" "$version") |"
    done < <(versions "$record/$platform" | sort -rV)
  done
  cat <<'TEXT'

## Report a broken plugin

The test only sees whether plugins fit a version, not whether they do their job. If one
does not, add it to [reported.json](reported.json):

```json
{
  "2.0.102247": { "Translate": "Translations never arrive" }
}
```

Use `"*"` in place of the version for all of them. WaveyCord then keeps the plugin off, and
tells people why.

## How it works

- Every three hours, a workflow looks for new versions and tests them, without starting
  Discord. Discord itself is not kept here.
- Click a version to see its test. `broken-plugins.json` next to it is what WaveyCord reads.
- When something breaks, an issue is opened, and a Discord channel is told.
TEXT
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
    mkdir -p "$record/$platform/$version"
    cp "$record/$platform/latest.json" "$record/$platform/$version/download.json"
    while read -r version; do
      report=$record/$platform/$version/README.md
      # Once WaveyCord changed, a broken version is tested again, and with `RETEST` the
      # others are too.
      if [[ ! -f $report || ! -f $record/$platform/$version/broken-plugins.json ]] ||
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

# Puts what is reported not to work in every list, and takes out what no longer is. What
# is under a version in `reported.json` is for that one, and under `*` for all.
publish() {
  local record=$1 list
  jq -e 'type == "object" and all(.[]; type == "object" and all(.[]; type == "string"))' \
    "$record/reported.json" >/dev/null || {
    echo "::error::reported.json is not of the form {version: {plugin: reason}}"
    return 1
  }
  for list in "$record"/*/*/broken-plugins.json; do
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
  local record=$1 platform=$2 version=$3 mod=$4 folder latest work status=0 state
  folder=$record/$platform/$version
  latest=$folder/download.json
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
  jq --arg platform "${platform%-*}" --arg arch "${platform#*-}" --arg version "$version" \
    --arg commit "${WAVEYCORD_COMMIT:-}" \
    '{platform: $platform, arch: $arch, version: $version, waveycord: $commit, plugins, broken}' \
    "$work/found.json" >"$folder/broken-plugins.json"
  publish "$record"
  {
    echo "# Discord $version on $platform"
    echo
    echo "$state"
    echo
    echo "Tested with WaveyCord/WaveyCord@${WAVEYCORD_COMMIT:-unknown}, without running Discord."
    echo
    cat "$work/table"
  } >"$folder/README.md"
  summary "$record" >"$record/README.md"
  echo "Discord $version on $platform: $state"
}

case ${1:-} in
  look) look "$2" ;;
  test) test_version "$2" "$3" "$4" "$5" ;;
  publish)
    publish "$2"
    summary "$2" >"$2/README.md"
    ;;
  *)
    sed -n '2,8p' "$0"
    exit 2
    ;;
esac
