#!/usr/bin/env bash
# Tells a Discord channel how a run went, in one message.
#
#   notify.sh message <record> <results>   prints the message
#   notify.sh send <record> <results>      sends it to the webhook in `DISCORD_WEBHOOK`
#
# The results have a line for each tested version: platform, version, and how it was before
# and is now ("new", "Works" or "Broken"), with tabs in between.
set -euo pipefail

REPOSITORY=${GITHUB_REPOSITORY:-WaveyCord/discord-versions}
LISTS=https://raw.githubusercontent.com/$REPOSITORY/main
PAGES=https://github.com/$REPOSITORY

# Every version with its list, the newest first.
tested() {
  local record=$1 results=$2 platform version before now
  while IFS=$'\t' read -r platform version before now; do
    jq -c --arg platform "$platform" --arg before "$before" --arg now "$now" \
      '. + {folder: $platform, before: $before, now: $now}' \
      "$record/${platform%-*}/${platform#*-}/$version/broken-plugins.json"
  done <"$results" | jq -sc 'sort_by(.version | split(".") | map(tonumber)) | reverse'
}

# Those that WaveyCord does not run on, with their newest version.
others() {
  local record=$1 latest platform
  for latest in "$record"/*/latest.json; do
    platform=$(basename "$(dirname "$latest")")
    compgen -G "$record/$platform/[0-9]*.md" >/dev/null && continue
    echo "$platform $(jq -r .version "$latest")"
  done
}

message() {
  local record=$1 results=$2
  jq -n \
    --argjson versions "$(tested "$record" "$results")" \
    --arg others "$(others "$record")" \
    --arg pages "$PAGES" --arg lists "$LISTS" \
    --arg run "${GITHUB_RUN_ID:-}" --arg commit "${WAVEYCORD_COMMIT:-}" '
    # What Discord takes: 4000 characters of text and 40 components in a message.
    def GREEN: 2336090; def YELLOW: 15774258; def RED: 14300988;
    def short($most): gsub("[\r\n`]+"; " ") | if length > $most then .[:$most - 1] + "…" else . end;
    def text($content): {type: 10, content: $content};
    def line: {type: 14, divider: true, spacing: 1};
    def link($label; $url): {type: 2, style: 5, label: $label, url: $url};
    def all_broken: .plugins > 0 and (.broken | length) >= .plugins;

    def title:
      if (.broken | length) == 0 then "✅ Discord \(.version) works"
      elif all_broken then "❌ Discord \(.version) breaks WaveyCord"
      else "⚠️ Discord \(.version) breaks \(.broken | length) of \(.plugins) plugins" end;
    def change:
      if .before == "new" then "New version"
      elif .before == .now then "Tested again, nothing changed"
      elif .now == "Works" then "Works again"
      else "Worked before" end;
    def plugin: "- **\(.plugin)**\(if .reported then " (reported)" else "" end): \(.reason | short(140))";
    def details($most):
      if (.broken | length) == 0 then "All \(.plugins) plugins work."
      elif all_broken and (.broken | map(.reason) | unique | length) == 1
        then "No plugin works: \(.broken[0].reason | short(300))"
      else (.broken[:$most] | map(plugin) | join("\n"))
        + (if (.broken | length) > $most then "\n- and \((.broken | length) - $most) more" else "" end)
      end;
    def one($first; $most):
      [text((if $first then "## " else "### " end) + title
        + "\n-# \(.folder) · \(change)\n" + details($most))];

    ($versions[:4]) as $shown
    | (if any($shown[]; all_broken) then RED
       elif any($shown[]; .broken | length > 0) then YELLOW
       else GREEN end) as $color
    | ($shown[0]) as $newest
    | {
        flags: 32768,
        allowed_mentions: {parse: []},
        components: [{
          type: 17,
          accent_color: $color,
          components: (
            [$shown | to_entries[] | (.key == 0) as $first
              | (if $first then [] else [line] end) + (.value | one($first; if $first then 8 else 3 end))]
            | add
            + (if $others == "" then [] else [line, text("-# Not supported yet: "
                + ($others | split("\n") | map(split(" ")) | group_by(.[1])
                  | map((map(.[0] | split("-")[0] | {osx: "macOS", win: "Windows"}[.] // .) | unique | join(", "))
                    + " (\(.[0][1]))") | join(", ")))] end)
            + [line, {type: 1, components: (
                [link("Report"; "\($pages)/blob/main/\($newest.folder)/\($newest.version).md"),
                 link("broken-plugins.json"; "\($lists)/\($newest.platform)/\($newest.arch)/\($newest.version)/broken-plugins.json")]
                + (if $run == "" then [] else [link("Run"; "\($pages)/actions/runs/\($run)")] end)
                + (if $commit == "" then [] else [link("WaveyCord \($commit[:7])"; "https://github.com/WaveyCord/WaveyCord/commit/\($commit)")] end))}]
          )
        }]
      }'
}

send() {
  local record=$1 results=$2 body answer
  if [[ ! -s $results ]]; then
    echo "No version was tested, so there is nothing to tell."
    return
  fi
  if [[ -z ${DISCORD_WEBHOOK:-} ]]; then
    echo "::notice::There is no DISCORD_WEBHOOK secret, so nobody is told."
    return
  fi
  body=$(message "$record" "$results")
  # The address is a secret, so it does not go where other processes see it.
  answer=$(curl -sS --max-time 30 --retry 3 -o /dev/null -w '%{http_code}' \
    -H 'Content-Type: application/json' --data-binary @- \
    --config <(printf 'url = "%s"\n' "${DISCORD_WEBHOOK%%\?*}?with_components=true&wait=true") \
    <<<"$body") || true
  if [[ $answer != 2* ]]; then
    echo "::warning::Discord did not take the message (${answer:-no answer})"
    return 1
  fi
  echo "Discord was told."
}

case ${1:-} in
  message) message "$2" "$3" ;;
  send) send "$2" "$3" ;;
  *)
    sed -n '2,9p' "$0"
    exit 2
    ;;
esac
