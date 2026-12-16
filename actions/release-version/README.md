# Release Github version

This action performs the following steps:

- Generating the release notes (unless `release_notes_file` input is provided)
- Download the release binaries from Google Artifact registry
- Creates a github release
- Bumps the base branch to the next `release_type`.
- Sends a notification in Zulip

## Release Process

The release process follows a two-branch model: `main` for active development and `release/<MAJOR>.<MINOR>` for testing and maintenance.

```
(branch: main )
  │
  o  Cargo.toml = 1.0.0-rc.1
  ✔  PR merged [latest, latest-main]
  ✔  PR merged [latest, latest-main]
  ✔  Close Release (Version type after release: 'rc') [release-main, 1.0.0-rc.1]
  |  Bump commit 1.0.0-rc.2 [latest, latest-main]
  ✔  PR merged [latest, latest-main]
  ✔  PR merged [latest, latest-main]
  ✔  Close Release (Version type after release: 'rc') [release-main, 1.0.0-rc.2]
  |  Bump commit 1.0.0-rc.3 [latest, latest-main]
  ✔  PR merged [latest, latest-main]
  ✔  PR merged [latest, latest-main]
  ✔  Close Release (Version type after release: 'patch') [release-main, 1.0.0-rc.3]
  |  Bump commit 1.0.0 [latest, latest-main]
  ✔  PR merged [latest, latest-main]
  ✔  PR merged [latest, latest-main]
  ✔  Close Release (Version type after release: 'rc') [release-main, 1.0.0]
  |  Bump commit 1.1.0-rc.1 [latest, latest-main]
  ⑂  Promote Release from tag_name '1.0.0' ─────────────────────────────────────────── (branch: release/1.0) [latest-testing, release-testing]
  |                                                                                  │  Bump commit 1.0.1 [latest-testing]
  ✔  PR merged [latest, latest-main]                                                 |
  │                                                                                  ✔  PR merged [latest-testing]
  │                                                                                  ✔  PR merged [latest-testing]
  ✔  PR merged [latest, latest-main]                                                 |
  │                                                                                  ✔  Close Release (Version type after release: 'patch') [latest-testing, release-testing, tag: 1.0.1]
  |                                                                                  │  Bump commit 1.0.2 [latest-testing]
  │                                                                                  ✔  PR merged [latest-testing]
  │                                                                                  ✔  PR merged [latest-testing]
  ✔  PR merged [latest, latest-main]                                                 |
  ✔  Close Release (Version type after release: 'rc') [release-main, 1.1.0-rc.1]     |
  |  Bump commit 1.1.0-rc.2 [latest, latest-main]                                    |
  │                                                                                  ✔  PR merged [latest-testing]
  │                                                                                  ✔  Close Release (Version type after release: 'patch') [latest-testing, release-testing, tag: 1.0.2]
  |                                                                                  │  Bump commit 1.0.3 [latest-testing]
  ✔  PR merged [latest, latest-main]                                                 |
  ✔  PR merged [latest, latest-main]                                                 |
  ✔  Close Release (Version type after release: 'patch') [release-main, 1.1.0-rc.2]  |
  |  Bump commit 1.1.0 [latest, latest-main]                                         |
  ✔  PR merged [latest, latest-main]                                                 |
  ✔  PR merged [latest, latest-main]                                                 |
  ✔  Close Release (Version type after release: 'rc') [release-main, 1.1.0]          |
  |  Bump commit 1.2.0-rc.1 [latest, latest-main]                                    |
  ⑂  Promote Release from tag_name '1.1.0' ─────────────────────────────────────────── (branch: release/1.1) [latest-testing, release-testing]
  |                                                                                  │  Bump commit 1.1.1 [latest-testing]
  ✔  PR merged [latest, latest-main]                                                 |
  │                                                                                  ✔  PR merged [latest-testing]
  │                                                                                  ✔  PR merged [latest-testing]
  ✔  PR merged [latest, latest-main]                                                 |
  │                                                                                  ✔  Close Release (Version type after release: 'patch') [latest-testing, release-testing, tag: 1.1.1]
  |                                                                                  │  Bump commit 1.1.2 [latest-testing]
  │                                                                                  ✔  PR merged [latest-testing]
  │                                                                                  ✔  PR merged [latest-testing]
  ✔  PR merged [latest, latest-main]                                                 |
  ✔  Close Release (Version type after release: 'rc') [release-main, 1.2.0-rc.1]     |
  |  Bump commit 1.2.0-rc.2 [latest, latest-main]                                    |
```

### Release Types

| `release_type` | Example: before → after | When to use                                       |
| -------------- | ----------------------- | ------------------------------------------------- |
| `rc`           | `1.0.0` → `1.1.0-rc.1`  | Start a release candidate cycle on `main`         |
| `patch`        | `1.0.0` → `1.0.1`       | Bug fix on a `release/<MAJOR>.<MINOR>` branch     |
| `minor`        | `1.0.1` → `1.1.0`       | Finalize a minor release from a release candidate |
| `major`        | `1.1.0` → `2.0.0`       | Finalize a major release from a release candidate |

## Usage

```bash
      - name: Release version
        uses: hoprnet/hopr-workflows/actions/release-version@release-version-v5
        with:
          source_branch: main
          file: Cargo.toml
          release_type: patch
          cachix_cache_name: my-repo
          cachix_auth_token: ${{ secrets.CACHIX_AUTH_TOKEN }}
          zulip_email: ${{ secrets.ZULIP_EMAIL }}
          zulip_api_key: ${{ secrets.ZULIP_API_KEY }}
          zulip_channel: "MyChannel"
          zulip_topic: "Releases"
          gcp_artifact_package: my-package
          github_app_private_key: "${{ secrets.GH_APP_HOPRNET_BOT_PRIVATE_KEY }}"
          draft: 'true'
          override: 'false'
```

## Requirements

- Requirements defined at [Download Artifact Registry](../download-artifact-registry/README.md) action.
- Requirements defined at [Release Notes](../generate-release-notes/README.md) action.
- Requirements defined at [Bump version](../bump-version/README.md) action.

## Inputs

- `source_branch`: Source branch for release notes
- `file`: The filepath to the version file (e.g. `Cargo.toml` or `package.json`).
- `release_type`: The type of release that the project is about to bump to. Possible values are : `rc`, `patch`, `minor` and `major`.
- `release_tag_prefix`: Prefix for the release tag and release name (Default: `v`).
- `target_commitish`: Optional branch or SHA the release tag is created from. When empty (default), the action uses `source_branch`, preventing GitHub from defaulting the tag to the repository's default branch. Auto-generated release notes list the PRs merged between the last tag and this commit.
- `cachix_cache_name` (Required): The name of the Cachix cache to use.
- `cachix_auth_token` (Required): Auth token for Cachix cache.
- `cachix_extra_pull_names` (Optional): Comma-separated list of additional Cachix caches to pull (substitute) from, read-only
- `nix_path`: Nix path to use. Default value: `nixpkgs=channel:nixos-26.05`.
- `zulip_email`: Email of the user used to send Zulip notifications.
- `zulip_api_key`: Api key of the zulip user.
- `zulip_channel`: Zulip channel for notifications.
- `zulip_topic`: Zulip topic for notifications.
- `gcp_workload_identity_provider`: GCP Workload Identity Provider
- `gcp_service_account`: The service account email linked to the workload identity provider on GCP
- `gcp_artifact_region`: GCP region for Artifact Registry.
- `gcp_artifact_repository`: GCP Artifact Registry repository name.
- `gcp_artifact_package`: Package name from Google Artifact Registry to download binaries from and publish in the release.
- `release_notes_file`: Path to a file containing release notes. If empty (default), release notes are auto-generated from the git history using the `generate-release-notes` action.
- `github_app_private_key`: GitHub App Private Key from the Bot with permission to make direct commits and releases
- `draft`: Whether to create a draft release
- `override`: Whether to allow updating an existing release for the target tag. When `false` (default), the action fails if the release already exists.
- `bump_version`: Whether to bump the version file and push the bump commit after creating the release. When `true` (default), the version file is bumped right after the release is published. Set to `false` when the caller wants to defer the bump (e.g. run it in a separate job only after downstream publishing succeeded), so that a failed pipeline can be rolled back by just deleting the release and tag.
- `continue_on_bump_version`: Whether to continue when the version bump step fails, instead of failing the whole action. When `true` (default), a failed bump is tolerated: the release stays published and the remaining steps (e.g. Zulip notification) still run, but the `bump_version` output is empty. Set to `false` to fail the action when the bump fails.

## Outputs

- `current_version`: Current version released
- `bump_version`: Version bumped. Empty when the `bump_version` input is `false` or the bump step failed.
