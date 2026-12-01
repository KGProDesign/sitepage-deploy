# Changelog

All notable changes to this action are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the versions follow
[Semantic Versioning](https://semver.org/spec/v2.0.0.html). The `v1` tag moves to the newest 1.x release.

## [Unreleased]

### Changed

- The `cli-version` default is `1.3.0`, the release that adds `kgp-site sites create`. Release this only after
  `@kgprodesign/site-cli` 1.3.0 is on npm.

## [1.0.0] - 2026-11-30

### Added

- First release: a composite action that runs `kgp-site deploy --json` from `@kgprodesign/site-cli` 1.2.0.
- Inputs `token`, `site`, `dir`, `publish`, `message`, `build`, `cli-version`, `comment` and `github-token`.
- Outputs `release`, `preview_url`, `url`, `site` and `published`.
- Drafts on pull requests, and a publish (`--prod`) on a push to the default branch when `publish` is `true`.
- One pull request comment per site with the preview link, updated in place.
- A warning from 14 days before the deploy token expires, and a notice instead of a failure on pull requests from
  forks, which get no secrets.
- An example workflow in `examples/sitepage.yml`.
