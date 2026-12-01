# SitePage deploy (GitHub Action)

Deploy a static site to [SitePage](https://sitepage.app) from GitHub Actions. On every pull request the action
deploys a draft and keeps one comment on the pull request with the draft's preview link. On a push to the default
branch with `publish: true` it deploys and publishes. It runs the same `kgp-site` CLI
([`@kgprodesign/site-cli`](https://www.npmjs.com/package/@kgprodesign/site-cli)) that the
[docs](https://docs.sitepage.app/guides/ci/) teach.

SitePage by KG ProDesign.

## Quick start

1. In the SitePage console, open your site, then **Deploy tokens**, and create a token with the `deploy`
   permission (add `publish` if pushes to the default branch should go live). Copy it: it is shown once.
2. In your repository, add it as the secret `SITEPAGE_TOKEN` (Settings, Secrets and variables, Actions).
3. Save this file as `.github/workflows/sitepage.yml`:

```yaml
# Deploy to SitePage: a draft with a preview link on every pull request, published on each push to main.
# Save as .github/workflows/sitepage.yml and add the repository secret SITEPAGE_TOKEN (a deploy token for the site,
# created in the SitePage console). Guide: https://docs.sitepage.app/guides/ci/
name: SitePage

on:
  pull_request:
  push:
    branches: [main]

permissions:
  contents: read
  pull-requests: write

concurrency:
  group: sitepage-${{ github.ref }}

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
        with:
          persist-credentials: false
      - uses: actions/setup-node@949feb2413d6458794dcd2491c4babbbce0c15c1 # v7.1.0
        with:
          node-version: "22"
          package-manager-cache: false
      - name: Install dependencies
        if: hashFiles('package-lock.json') != ''
        run: npm ci
      - uses: KGProDesign/sitepage-deploy@v1
        with:
          token: ${{ secrets.SITEPAGE_TOKEN }}
          publish: true
```

The repository needs a `kgp.toml` with a `site` line (`kgp-site link --site SITE` writes it), or pass the `site`
input. The same file is in [`examples/sitepage.yml`](examples/sitepage.yml).

## Inputs

| Input | Default | What it does |
|---|---|---|
| `token` | (required) | A SitePage deploy token for the site. Always pass it from a secret. |
| `site` | empty | Site name. The action runs `kgp-site link --site SITE` first. Empty: the `site` line in `kgp.toml` decides. |
| `dir` | empty | Folder to deploy instead of the publish folder in `kgp.toml` (`--dir`). |
| `publish` | `false` | `true` publishes (`--prod`) on a push to the default branch. Every other event deploys a draft. |
| `message` | empty | Note stored with the release (`--message`). |
| `build` | `true` | `false` skips the build command in `kgp.toml` (`--no-build`). |
| `cli-version` | `1.3.0` | Exact version of `@kgprodesign/site-cli` to run. |
| `comment` | `true` | `true` keeps one pull request comment per site with the preview link up to date. |
| `github-token` | `github.token` | Token for the comment. It needs the `pull-requests: write` permission. |

## Outputs

| Output | What it holds |
|---|---|
| `release` | The release id. |
| `preview_url` | The draft's preview address, `https://SITE--RELEASE.sitepage.app/`. Empty when the release was published or the site has no previews. |
| `url` | The live site address. It does not change with a draft. |
| `site` | The site name. |
| `published` | `true` when this run published the release. |

## Previews are unlisted, not private

A preview address carries a long random part and every preview response tells search engines not to index it,
but anyone who has the link can open it. Do not put anything in a draft that the public must not see. Older drafts
are removed as new ones arrive (the newest 5 releases are kept, plus the live, previous and pinned ones), so an
old preview link stops working. See [Previews](https://docs.sitepage.app/guides/previews/).

## Permissions and safety

- The workflow needs `contents: read` and, for the comment, `pull-requests: write`. Without the second, the deploy
  still runs and the action prints a warning instead of the comment.
- Pull requests from forks get no secrets. The action then prints a notice and exits without deploying, so a
  contributor's pull request does not fail.
- Never switch to `pull_request_target` with a checkout of the pull request's code. That runs untrusted code with
  your secrets.
- The action masks the token, passes every input to its scripts through environment variables, and never prints
  the token. The deploy token can only deploy (and publish, if you granted it) to its one site.
- The token lives up to one year. From 14 days before it expires, each run prints a warning: create a new deploy
  token in the console and update the secret. Revoking the token in the console stops the workflow at once.

## Exit codes

A failed run ends with the CLI's exit code and one error line with its message and hint.

| Code | Meaning | What to do |
|---|---|---|
| 0 | Success | Read the outputs. |
| 1 | Other failure | Read the message. |
| 2 | Usage error, or files that are not static (`static_only`) | Fix the inputs, or remove the listed server files. |
| 3 | Token or permission | The token is revoked or expired, or lacks a permission. Create a new deploy token. Do not retry in a loop. |
| 4 | Build failed | Fix the build. Nothing was uploaded. |
| 5 | Upload failed | Run the workflow again. It resumes. |
| 6 | Publish failed | The previous release is still live. Read the message. |
| 7 | Configuration or quota | Fix `kgp.toml` as the message says (for example, add the `site` line). |

## Versions

Pin `@v1` to get compatible updates, or an exact tag such as `@v1.0.0` to stay on one version. Each release's
notes are in [CHANGELOG.md](CHANGELOG.md) and on its GitHub Release. An input that is going away prints a
`::warning::` naming its replacement and the version that removes it, for at least one minor release and at least
90 days before a major release (`v2`) removes it. `v1` keeps working.

## Other CI systems

Any CI can deploy with the CLI itself: set `KGP_SITE_TOKEN` from the CI's secret store and run
`npx -y @kgprodesign/site-cli@1.3.0 deploy --json`. See [CI deploys](https://docs.sitepage.app/guides/ci/).

## Contributing

This repository is published from a private monorepo, so the maintainer ports accepted pull requests by hand.
Contributions need a DCO sign-off (`git commit -s`).

## License

MIT. Copyright KG ProDesign LLC.
