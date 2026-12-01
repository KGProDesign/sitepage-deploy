<!-- Pointer file names checked 2026-11-30 against https://agents.md, https://code.claude.com/docs/en/memory,
https://geminicli.com/docs/cli/gemini-md/,
https://docs.github.com/en/copilot/how-tos/custom-instructions/adding-repository-custom-instructions-for-github-copilot
and https://docs.grok.com/build/agents-window/rules (where cursor.com/docs/context/rules now redirects). -->
# AGENTS.md: SitePage deploy (GitHub Action)

This repository is the GitHub Action `KGProDesign/sitepage-deploy`: a composite action that deploys a static site
to SitePage with `kgp-site deploy --json`, comments the preview link on pull requests and publishes on the default
branch. SitePage by KG ProDesign.

## Repository facts

- `action.yml` declares the inputs and outputs and runs two bash scripts: `deploy.sh` (the deploy) and
  `comment.sh` (the pull request comment). There is no build step and no `dist/` folder.
- Inputs reach the scripts only through `env:`. Never write `${{ ... }}` inside a `run:` script, never add
  `set -x`, and never print the token. Third-party actions are pinned to a full commit SHA with the tag in a
  comment.
- `examples/sitepage.yml` is the example workflow. `README.md` and the docs page https://docs.sitepage.app/guides/ci/
  carry the same text, so change all three together.
- To test a change, run the example workflow in a private test repository with a deploy token for a test site.
  Check `bash -n deploy.sh comment.sh` before you commit.
- Record every change in `CHANGELOG.md` (Keep a Changelog). The `v1` tag moves only on a release.
- This repository is published from a private monorepo. The maintainer ports accepted pull requests by hand, and
  commits need a DCO sign-off (`git commit -s`).

<!-- Generated from the kgp-site rules (AGENT-USAGE.md in npm @kgprodesign/site-cli) for this repository. -->

## Rules for AI tools (kgp-site)

Rules for AI assistants, coding agents, CI jobs and any other non-human caller of `kgp-site`, the SitePage CLI.
The result keys, error codes and exit codes are a contract: see [CONTRACT.md](https://cdn.jsdelivr.net/npm/@kgprodesign/site-cli/CONTRACT.md).

1. Always pass `--json`. Then stdout holds exactly one JSON object: the result, or
   `{error, message, details, hint}` on failure. Progress and build output go to stderr. Never parse stderr.
   The one exception is `login --json`, which prints two lines: first
   `{"status":"pending","user_code":...,"verification_uri_complete":...}` while it waits, then the result. Show the
   user the code and link from the first line; they confirm it in the console themselves.
2. Decide by the exit code first, then read the JSON (table below). [CONTRACT.md](https://cdn.jsdelivr.net/npm/@kgprodesign/site-cli/CONTRACT.md) lists every
   command's result keys and the stable error codes; do not rely on keys it does not list.
3. Deploy a draft first: `kgp-site deploy --json`. Report the release id and the `preview_url` to the user. Say it
   is unlisted, not private: anyone with the link can open it. Never call a preview private. When `preview_url` is
   `null`, say the draft has no preview address and report the release id. Publish only when the user asks, with
   `kgp-site releases publish RELEASE_ID --json`, or use `kgp-site deploy --prod --json` only when the user asked
   for production directly. The same rule holds for `releases rollback`.
4. Never print, echo, log or commit the token. Never read the keychain or `credentials.json`, and never copy
   `KGP_SITE_TOKEN` into a file, a commit, a chat message or a command line. CLI output shows only `token_id`.
5. Never put env values in command arguments. Use stdin: `kgp-site env set NAME < file`. Never write a value into
   `kgp.toml`, the build or source files. `env list` returns names only; do not try to recover values.
6. Deploys are static only. Do not add PHP or other server script files, a `functions/` folder or `.htaccess`
   files, and do not rename them to get past the check. Exit 2 `static_only` lists the files: report them. If the
   site needs server code, tell the user, and with their consent run
   `kgp-site requests create --type other --site SITE --note "..." --json`.
7. Domain, site and certificate changes go through requests:
   `kgp-site requests create --type domain_add --site SITE --domain example.com --json` (also `domain_remove`,
   `domain_primary`, `other`). Never change DNS yourself. A request is not instant: the owner approves it. Report
   the request id and check it later with `kgp-site requests list --json`.
8. `kgp-site login` needs a person in a browser. Run it only when the user asks, pass `--no-open` in a headless
   terminal, and show the user the URL and code. Never open or confirm the code yourself, and never ask the user to
   confirm a code they did not start.
9. `kgp-site logout` removes the token from this machine only. Do not run it unless asked. Revoking a device is
   done by the user in the console (Account → CLI devices).
10. Exit 3 means sign-in or permission. With `token_invalid`, ask the user to run `kgp-site login`. With a
    permission error (`details.missing` names the permission, such as `publish`), tell the user to ask the site's
    owner for it. Do not retry, and do not try another command to get around it.
11. The CLI already waits and retries when the host is busy (`too_many_in_flight`, `rate_limited`, `locked`). If
    it still fails, report the message. Do not loop the command. Do not probe commands or sites you were refused:
    every refusal (exit 3) counts toward a per-network limit of 20 a minute, and past it the user's console is
    refused too until the minute ends.
12. `kgp-site` talks only to the platform it was logged in to. Never pass `--unsafe-platform` unless the user
    gives you the platform name and asks for it.
13. Every result ends with `next`: an ordered list of `{label, command?, url?}` steps. After a command, offer the
    user those steps in order. Do not invent other commands or URLs, and never fill a placeholder (`SITE`,
    `RELEASE`, `NAME`) with a value the user did not give.
14. Run `kgp-site init` only when the user asks for a new site, and only into a folder the user named that is new
    or empty. Pass `--template` from `kgp-site init --list --json`. Never pass `--site` for a site the user did not
    name. `kgp-site init` does not create a site; if the user has none, see rule 16. Then offer the user the `next`
    steps from the JSON in order.
15. In CI, `KGP_SITE_TOKEN` may hold a deploy token (`kgpd_`). It works for one site and only deploy, publish (when
    granted) and status. Never create, print or rotate it; the user does that in the console. Exit 3
    `deploy_token_scope` means the command needs a personal login: tell the user, and do not try another command
    to get around it. When `deploy` warns that the token expires soon, or `token_expires_at` is near, tell the user
    to create a new one in the console.
16. Sign-up is a browser step for the human (Google). Never try to sign up for the user: send them to
    https://console.sitepage.app/sign-up, where they tick the Terms box and sign in with Google themselves. After
    sign-up and `kgp-site login`, `kgp-site sites create NAME --json` makes their one free site (100 MB, static
    only, no custom domain); use the name the user chose, then report the `url` and offer `next`. Exit 7
    `plan_required` means the free plan has no second site or custom domain; exit 2 `invalid_site_id` or
    `site_exists` means pick another name with the user. If sign-ups are full or paused, offer the docs at
    https://docs.sitepage.app/ and, for churches, https://churchai.sitepage.app/start/, which need no account.
17. A free site's deploy result may carry `checks`. With `checks.state` `held`, the draft is held for a quick
    review by the owner: report the rule ids from `checks.reasons` as they are, without calling the site harmful.
    Do not publish it, do not retry, and do not change files only to get past the checks. Exit 7 `content_held`
    on publish and `site_on_hold` on any deploy mean the same kind of wait: report the message and hint.

## Exit codes

| Code | Meaning | What to do |
|---|---|---|
| 0 | Success | Read the result. |
| 1 | Other failure | Report `message`. |
| 2 | Usage error, or `static_only` | Fix the arguments. For `static_only`, see rule 6. |
| 3 | Sign-in or permission | See rule 10, and rule 15 for `deploy_token_scope`. |
| 4 | Build failed | Fix the build locally. Nothing was uploaded. |
| 5 | Upload failed | Run the same deploy again. It resumes and uploads only what is missing. |
| 6 | Publish failed | Report the message. The previous release is still live. |
| 7 | Configuration, quota or plan | Fix `kgp.toml` as the message says. For `no_site_line`, run `kgp-site link --site SITE`. For `quota_exceeded`, report the numbers in `details`; the site's owner raises the quota or deletes releases. For `plan_required` (free plan: one site, no custom domain), `self_serve_paused`, `site_on_hold` and `content_held`, report the message and hint; do not retry, and do not loop on `content_held`. |

## Safe deploy sequence

```sh
kgp-site whoami --json                    # signed in, which sites and permissions
kgp-site status --json                    # which site, which release is live
kgp-site deploy --json                    # build + upload; a draft, not live
# report the release id and preview_url (unlisted, not private), and ask before publishing
kgp-site releases publish RELEASE_ID --json   # only when asked
```
