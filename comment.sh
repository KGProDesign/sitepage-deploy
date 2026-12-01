#!/usr/bin/env bash
# Pull request comment step of the composite action (action.yml): keeps ONE comment per site with the preview
# link, found by a hidden marker and updated in place. Inputs arrive as environment variables only (GH_TOKEN,
# PREVIEW_URL, RELEASE, SITE, PR_NUMBER, plus GitHub's GITHUB_REPOSITORY). The deploy already succeeded, so a
# failure here is a warning and exit 0. Never turn on shell tracing (xtrace).
set -euo pipefail

warn_permission() {
  echo "::warning title=SitePage::The preview is ready at $PREVIEW_URL, but the pull request comment could not be written. Give the workflow the pull-requests: write permission, or set the comment input to false."
  exit 0
}

if ! [[ "${SITE:-}" =~ ^[a-z0-9-]+$ ]] || ! [[ "${PR_NUMBER:-}" =~ ^[0-9]+$ ]] || [ -z "${GITHUB_REPOSITORY:-}" ]; then
  echo "::warning title=SitePage::No pull request comment: the site name, pull request number or repository is missing."
  exit 0
fi

marker="<!-- sitepage-deploy:$SITE -->"
body="$marker
**SitePage preview** for \`$SITE\`: $PREVIEW_URL

Release \`$RELEASE\`. The preview is unlisted, not private: anyone with the link can open it. Older drafts are removed as new ones arrive."
repo="$GITHUB_REPOSITORY"

if ! comments="$(gh api "repos/$repo/issues/$PR_NUMBER/comments" --paginate 2>/dev/null)"; then
  warn_permission
fi
id="$(printf '%s' "$comments" | jq -r --arg m "$marker" '.[] | select((.body // "") | contains($m)) | .id' | head -n 1)"

if [ -n "$id" ]; then
  gh api -X PATCH "repos/$repo/issues/comments/$id" -f body="$body" >/dev/null 2>&1 || warn_permission
  echo "SitePage: updated the preview comment on pull request #$PR_NUMBER."
else
  gh api -X POST "repos/$repo/issues/$PR_NUMBER/comments" -f body="$body" >/dev/null 2>&1 || warn_permission
  echo "SitePage: posted the preview comment on pull request #$PR_NUMBER."
fi
