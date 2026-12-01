#!/usr/bin/env bash
# SitePage deploy step of the composite action (action.yml). It runs `kgp-site deploy --json` from
# @kgprodesign/site-cli and writes the release, preview_url, url, site and published outputs.
#
# Inputs arrive only as environment variables (SITEPAGE_TOKEN, INPUT_SITE, INPUT_DIR, INPUT_PUBLISH,
# INPUT_MESSAGE, INPUT_BUILD, CLI_VERSION), never as text pasted into this script, so a branch name or a message
# cannot run as code. Never turn on shell tracing (xtrace): it would print the token.
set -euo pipefail

# Workflow command text: % and line breaks must be encoded.
esc() {
  local s="$1"
  s="${s//\%/%25}"
  s="${s//$'\r'/%0D}"
  s="${s//$'\n'/%0A}"
  printf '%s' "$s"
}

if [ -z "${SITEPAGE_TOKEN:-}" ]; then
  echo "::notice title=SitePage::No SitePage token, so nothing was deployed. Pull requests from forks get no secrets. Otherwise, add the token as a repository secret and pass it as the token input."
  exit 0
fi
echo "::add-mask::$SITEPAGE_TOKEN"
export KGP_SITE_TOKEN="$SITEPAGE_TOKEN"
unset SITEPAGE_TOKEN

CLI_VERSION="${CLI_VERSION:-}"
if ! [[ "$CLI_VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "::error title=SitePage::cli-version must be an exact version such as 1.2.0, not '$(esc "$CLI_VERSION")'."
  exit 2
fi
cli=(npx -y "@kgprodesign/site-cli@$CLI_VERSION")

work="$(mktemp -d "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/sitepage.XXXXXX")"

# One ::error:: line from the CLI's error object ({error, message, hint}).
report_failure() {
  local step="$1" code="$2" file="$3" msg="" hint="" line
  msg="$(jq -r '.message // empty' "$file" 2>/dev/null || true)"
  hint="$(jq -r '.hint // empty' "$file" 2>/dev/null || true)"
  [ -n "$msg" ] || msg="kgp-site $step failed."
  line="$msg"
  [ -z "$hint" ] || line="$line Hint: $hint"
  echo "::error title=SitePage $step failed (exit $code)::$(esc "$line")"
}

if [ -n "${INPUT_SITE:-}" ]; then
  if "${cli[@]}" link --site "$INPUT_SITE" --json >"$work/link.json"; then
    :
  else
    code=$?
    report_failure link "$code" "$work/link.json"
    exit "$code"
  fi
fi

args=(deploy --json)
[ "${INPUT_BUILD:-true}" != "false" ] || args+=(--no-build)
[ -z "${INPUT_DIR:-}" ] || args+=(--dir "$INPUT_DIR")
[ -z "${INPUT_MESSAGE:-}" ] || args+=(--message "$INPUT_MESSAGE")

default_branch=""
if [ -n "${GITHUB_EVENT_PATH:-}" ] && [ -f "$GITHUB_EVENT_PATH" ]; then
  default_branch="$(jq -r '.repository.default_branch // empty' "$GITHUB_EVENT_PATH" 2>/dev/null || true)"
fi
if [ "${INPUT_PUBLISH:-false}" = "true" ] && [ "${GITHUB_EVENT_NAME:-}" = "push" ] &&
  [ -n "$default_branch" ] && [ "${GITHUB_REF:-}" = "refs/heads/$default_branch" ]; then
  args+=(--prod)
fi

if "${cli[@]}" "${args[@]}" >"$work/deploy.json"; then
  :
else
  code=$?
  report_failure deploy "$code" "$work/deploy.json"
  exit "$code"
fi

# A top-level key of the result as text; empty when missing or null.
val() {
  jq -r --arg k "$1" 'if (.[$k] == null) then empty else (.[$k] | tostring) end' "$work/deploy.json" |
    tr -d '\r\n'
}
release="$(val release)"
preview_url="$(val preview_url)"
url="$(val url)"
site="$(val siteId)"
published="$(val published)"
expires="$(val token_expires_at)"

if [ -n "${GITHUB_OUTPUT:-}" ]; then
  {
    echo "release=$release"
    echo "preview_url=$preview_url"
    echo "url=$url"
    echo "site=$site"
    echo "published=$published"
  } >>"$GITHUB_OUTPUT"
fi

if [ -n "$expires" ]; then
  days="$(node -e 'const t = Date.parse(process.argv[1]); if (!Number.isNaN(t)) process.stdout.write(String(Math.floor((t - Date.now()) / 86400000)));' "$expires")"
  if [ -n "$days" ] && [ "$days" -le 14 ]; then
    echo "::warning title=SitePage token expires soon::The SitePage token expires on $(esc "$expires"). Create a new deploy token in the console and update the secret."
  fi
fi

if [ "$published" = "true" ]; then
  echo "SitePage: published release $release at $url"
else
  echo "SitePage: draft release $release${preview_url:+, preview $preview_url}"
fi

if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  {
    echo "### SitePage"
    echo ""
    echo "- Site: \`$site\`"
    echo "- Release: \`$release\`$([ "$published" = "true" ] && echo " (published)" || echo " (draft)")"
    [ -z "$preview_url" ] || echo "- Preview (unlisted, not private): $preview_url"
    echo "- Live site: $url"
  } >>"$GITHUB_STEP_SUMMARY"
fi
