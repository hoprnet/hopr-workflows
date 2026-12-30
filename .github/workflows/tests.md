# Tests

Runs configurable test suites (unit, integration, nightly), benchmarks, and coverage reports as individual conditional jobs. Each coverage job depends on its corresponding test — it runs when the test passes or when the test is disabled (skipped). Coverage is gated to non-draft PRs, push, and merge_group events.

## Usage

```yaml
jobs:
  tests:
    name: Test
    uses: hoprnet/hopr-workflows/.github/workflows/tests.yaml@workflow-tests-v4
    with:
      repo_sha: ${{ github.event.pull_request.head.sha || github.sha }}
      enable_unit_tests: true
      enable_integration_tests: true
      enable_unit_coverage: true
      enable_integration_coverage: true
      runner_unit: depot-ubuntu-24.04-16
      runner_integration: depot-ubuntu-24.04-8
    secrets:
      cachix_auth_token: ${{ secrets.CACHIX_AUTH_TOKEN }}
      codecov_token: ${{ secrets.CODECOV_TOKEN }}
```

### Coverage-only usage (e.g. post-merge pipeline)

```yaml
jobs:
  coverage:
    name: Coverage
    uses: hoprnet/hopr-workflows/.github/workflows/tests.yaml@workflow-tests-v4
    with:
      repo_sha: ${{ github.sha }}
      enable_unit_tests: false
      enable_integration_tests: false
      enable_unit_coverage: true
      enable_integration_coverage: true
      runner_unit: depot-ubuntu-24.04-16
      runner_integration: depot-ubuntu-24.04-8
    secrets:
      cachix_auth_token: ${{ secrets.CACHIX_AUTH_TOKEN }}
      codecov_token: ${{ secrets.CODECOV_TOKEN }}
```

## Inputs

| Name                           | Required | Default                           | Description                                                                           |
| ------------------------------ | -------- | --------------------------------- | ------------------------------------------------------------------------------------- |
| `repo_sha`                     | Yes      | —                                 | Commit SHA to check out (use `github.event.pull_request.head.sha \|\| github.sha`)    |
| `cachix_cache_name`            | No       | `<repository name>`               | Cachix cache name                                                                     |
| `cachix_extra_pull_names`      | No       | —                                 | Comma-separated list of additional Cachix caches to pull (substitute) from, read-only |
| `enable_unit_tests`            | No       | `true`                            | Enable unit tests                                                                     |
| `enable_integration_tests`     | No       | `false`                           | Enable integration tests                                                              |
| `enable_nightly_tests`         | No       | `false`                           | Enable nightly tests                                                                  |
| `enable_benchmarks`            | No       | `false`                           | Enable benchmarks                                                                     |
| `enable_unit_coverage`         | No       | `false`                           | Enable unit coverage report                                                           |
| `enable_integration_coverage`  | No       | `false`                           | Enable integration coverage report                                                    |
| `unit_test_command`            | No       | `nix build -L .#test-unit`        | Command for unit tests                                                                |
| `integration_test_command`     | No       | `nix build -L .#test-integration` | Command for integration tests                                                         |
| `nightly_test_command`         | No       | `nix build -L .#test-nightly`     | Command for nightly tests                                                             |
| `benchmark_command`            | No       | `nix build .#bench-build`         | Command for benchmarks                                                                |
| `unit_coverage_command`        | No       | `nix run .#coverage-unit`         | Command for unit coverage                                                             |
| `integration_coverage_command` | No       | `nix run .#coverage-integration`  | Command for integration coverage                                                      |
| `runner_unit`                  | No       | `depot-ubuntu-22.04`              | Runner for unit tests, nightly tests, benchmarks, and unit coverage                   |
| `runner_integration`           | No       | `""`                              | Runner for integration tests and coverage. Falls back to `runner_unit` if empty       |
| `test_timeout`                 | No       | `60`                              | Timeout in minutes for test jobs                                                      |
| `benchmark_timeout`            | No       | `20`                              | Timeout in minutes for benchmark job                                                  |
| `coverage_timeout`             | No       | `60`                              | Timeout in minutes for coverage jobs                                                  |
| `nix_path`                     | No       | `nixpkgs=channel:nixos-26.05`     | Nix path to use                                                                       |

## Secrets

| Name                | Required | Description                                                                                     |
| ------------------- | -------- | ----------------------------------------------------------------------------------------------- |
| `cachix_auth_token` | No       | Auth token for Cachix cache                                                                     |
| `codecov_token`     | No       | Codecov token. Required when `enable_unit_coverage` or `enable_integration_coverage` is enabled |

## Pull requests from forks

Unit, integration and nightly tests run normally. The coverage jobs run too: there is no OIDC token on fork PRs, so `codecov-action` falls back to a tokenless upload. Codecov only accepts those for public repositories; in a private repository the coverage jobs fail on fork PRs, so disable `enable_unit_coverage` and `enable_integration_coverage` for them.
