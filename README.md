# hopr-workflows

This repository contains a collection of custom GitHub Actions and Reusable Workflows designed to streamline and automate CI/CD processes, release management, and artifact handling for the HOPR repositories.

## Actions

- [Bump Version](./actions/bump-version/README.md): Bumps project version and commit.
- [Download Artifact Registry](./actions/download-artifact-registry/README.md): Downloads artifacts from Google Artifact Registry.
- [Generate Release Notes](./actions/generate-release-notes/README.md): Generate Release notes
- [IPFS Deployment](./actions/ipfs-deployment/README.md): Deploys a prebuilt static site to IPFS via Pinata and/or Filebase, with gateway health checks and a CID summary.
- [Multi Architecture Manifest](./actions/multi-arch-manifest/README.md): Publishes a multi-arch docker manifest
- [Publish Rust Docs](./actions/publish-rust-docs/README.md): Publishes rust docs in GitHub Pages
- [Release Version](./actions/release-version/README.md): Creates a GitHub release
- [Set Build Version](./actions/set-build-version/README.md): Updates project version before building
- [Setup GCP](./actions/setup-gcp/README.md): Setup GCP tools and permissions
- [Nix Action](./actions/nix-action/README.md): All-in-one CI step: harden runner, checkout, Nix setup, and command execution
- [Setup Nix](./actions/setup-nix/README.md): Setup a Nix environment in the runner
- [Setup Node Js](./actions/setup-node-js/README.md): Setup Node Js and Yarn
- [Sign file](./actions/sign-file/README.md): Creates a GPG signature of the file and SHA256
- [Upload Artifact Registry](./actions/upload-artifact-registry/README.md): Upload files into the Google Artifact registry.

## Reusable Workflows

- [Benchmarks](./.github/workflows/benchmarks.md): Builds, runs, and publishes benchmarks to Bencher.dev with Zulip notifications on regressions.
- [Build Binaries](./.github/workflows/build-binaries.md): Compiles binaries for a specific architecture using Nix, with optional signing and upload to Artifact Registry (skipped on fork PRs).
- [Build Docker](./.github/workflows/build-docker.md): Builds platform-specific Docker images and their multi-architecture manifest, with vulnerability scanning.
- [Build Library](./.github/workflows/build-library.md): Builds a Rust library using Nix and publishes the crate to crates.io (dry-run on non-release builds).
- [Cargo Policy](./.github/workflows/cargo-policy.md): Fails on any Cargo `[patch]` section or git dependency in tracked `Cargo.toml` files.
- [Checks](./.github/workflows/checks.md): Runs configurable code-quality checks (pre-commit, lint, deps, audit) via a matrix strategy.
- [Checks Zizmor](./.github/workflows/checks-zizmor.md): Scans GitHub Actions workflow files for security issues using zizmor and uploads SARIF to the GitHub Security tab (upload skipped on fork PRs).
- [Tests](./.github/workflows/tests.md): Runs configurable test suites (unit, integration, nightly), benchmarks, and coverage reports.

## Tags

Every action and reusable workflow is released independently with two kinds of tags:

- `<component>-v<major>.<minor>.<patch>`: immutable release tag
- `<component>-v<major>`: moving alias pointing to the latest release of that major

`<component>` is the action directory name (e.g. `setup-nix`) or the reusable
workflow tag family (e.g. `build-binaries`, `workflow-tests`).

Tags are created automatically by the [Release Tags](.github/workflows/release-tags.yaml)
workflow whenever a component changes on `main` (see [release-tags.sh](scripts/release-tags.sh)).
The bump level is derived from the conventional commit message that landed the change:

- `feat!:` or a `BREAKING CHANGE` footer → major
- `feat:` → minor
- anything else → patch

A scoped commit type only applies to the component named in the scope; other
components touched by the same commit receive a patch release. PR titles are
linted for the conventional commit format since they become the squash commit
on `main`.

Consumers should pin to a commit SHA with the release tag in a trailing comment
(`uses: hoprnet/hopr-workflows/actions/setup-nix@<sha> # setup-nix-v2.1.0`), or
reference the major alias to follow non-breaking updates automatically. Alias
tags are never attached to GitHub releases so they stay movable.

## Pull requests from forks

Reusable workflows are safe to call for PRs from forks. Those runs use the plain `pull_request` event, so secrets are empty, the `GITHUB_TOKEN` is read-only and there is no OIDC token. Steps that need secrets or GCP (registry publishing, signing, SBOM attestation, Bencher, SARIF upload) are skipped for fork PRs and keep running for internal PRs, the merge queue (`merge_group`), push and release runs. Codecov uploads fall back to tokenless on fork PRs, which works for public repositories only. The `cachix_auth_token` secret is optional in every workflow. Approval of fork runs is controlled by the GitHub setting "Require approval for all external contributors".
