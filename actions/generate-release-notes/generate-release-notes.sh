#!/usr/bin/env bash
#
# Generate Release Notes
#

set -euo pipefail

# Initialize changelog entries array
declare -a changelog_entries=()

# Decode the entry of a changelog
jq_decode() {
  echo "${1}" | base64 --decode
}

# Fetch the PRs merged by the commits in <last_tag>..<target>
# Usage: fetch_merged_prs <repo_name> <target_sha> [last_tag]
fetch_merged_prs() {
  local repo_name="$1"
  local target_sha="$2"
  local last_tag="${3:-}"

  local range="${target_sha}"
  if [[ -n $last_tag ]]; then
    range="${last_tag}..${target_sha}"
  fi
  local range_shas
  range_shas=$(git rev-list "${range}")
  echo "[INFO] Fetching PRs for ${repo_name} in ${range} ($(git rev-list --count "${range}") commits)..." >&2

  local prs_json=""
  local sha
  for sha in ${range_shas}; do
    prs_json+=$(gh api "repos/${repo_name}/commits/${sha}/pulls" --jq '.[] | select(.merged_at != null) | {number, title, author: {login: .user.login}, mergedAt: .merged_at, merge_commit_sha}')
    prs_json+=$'\n'
  done

  # A commit also maps to PRs that merely contain it, so keep only PRs merged by a commit in the range
  local prs
  prs=$(jq -s -r -c --arg range_shas "${range_shas}" '
    ($range_shas | split("\n")) as $in_range
    | map(select(.merge_commit_sha as $merge | $in_range | index($merge)))
    | unique_by(.number) | sort_by(.mergedAt) | reverse
    | .[] | @base64' <<<"${prs_json}")

  if [[ -z $prs ]]; then
    echo "[INFO] No PRs found for ${repo_name}" >&2
    return 0
  fi

  # Process each PR
  for pr_encoded in ${prs}; do
    local pr_decoded=$(jq_decode "${pr_encoded}")

    local id=$(echo "${pr_decoded}" | jq -r '.number')
    local title=$(echo "${pr_decoded}" | jq -r '.title')
    local author=$(echo "${pr_decoded}" | jq -r '.author.login')
    local component="general"
    local type="other"

    # Extract type and component from the title
    # Expected format: "type(component): description" or "type: description"
    if [[ $title == *":"* ]]; then
      type=$(echo "${title}" | awk -F ':' '{print $1}' | awk -F '(' '{print $1}' | tr '[:upper:]' '[:lower:]' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')
      if [[ $title == *"("*"):"* ]]; then
        # Remove type(component): from title
        component=$(echo "${title}" | awk -F '(' '{print $2}' | awk -F ')' '{print $1}' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')
      fi
      title=$(echo "${title}" | awk -F ':' '{print $2}' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')
    fi

    # Assign repository as component prefix to distinguish between repos
    echo "[DEBUG] Processing PR: id=${id}, title=${title}, author=${author}, type=${type}, component=${component}" >&2

    # Add to changelog entries array
    changelog_entries+=("$(jq -nc --arg id "$id" \
      --arg title "$title" \
      --arg author "$author" \
      --arg type "$type" \
      --arg component "$component" \
      '{id:$id,title:$title,author:$author,type:$type,component:$component}')")
  done
}

# Build the changelog in GitHub format
github_format_changelog() {
  local section_feature="\n### New Features\n\n"
  local section_fix="\n### Fixes\n\n"
  local section_refactor="\n### Refactor\n\n"
  local section_ci="\n### Automation\n\n"
  local section_documentation="\n### Documentation\n\n"
  local section_other="\n### Other\n\n"

  local change_log_content="## What's Changed\n"

  # Add summary header
  change_log_content+="\nThis release contains the following changes:\n\n"

  # Process each changelog entry
  for entry in "${changelog_entries[@]:-}"; do
    if [[ -z $entry ]]; then
      continue
    fi

    local id=$(echo "$entry" | jq -r '.id')
    local title=$(echo "$entry" | jq -r '.title')
    local author=$(echo "$entry" | jq -r '.author')
    local component=$(echo "$entry" | jq -r '.component')
    local type=$(echo "$entry" | jq -r '.type')

    # Determine which section this entry belongs to
    case "$type" in
    feat | feature)
      section_feature+="- [${component}] ${title} by @${author} in #${id}\n"
      ;;
    fix | bugfix)
      section_fix+="- [${component}] ${title} by @${author} in #${id}\n"
      ;;
    refactor)
      section_refactor+="- [${component}] ${title} by @${author} in #${id}\n"
      ;;
    ci | cd | chore)
      section_ci+="- [${component}] ${title} by @${author} in #${id}\n"
      ;;
    docs | documentation)
      section_documentation+="- [${component}] ${title} by @${author} in #${id}\n"
      ;;
    *)
      section_other+="- [${component}] ${title} by @${author} in #${id}\n"
      ;;
    esac
  done

  # Add sections that have content
  for section in section_feature section_fix section_refactor section_ci section_documentation section_other; do
    if [[ ${!section} == *" by "* ]]; then
      change_log_content+="${!section}\n"
    fi
  done

  echo -e "${change_log_content}"
}

# Build the changelog in JSON format
json_format_changelog() {
  local change_log_content
  change_log_content="$(printf '%s\n' "${changelog_entries[@]:-}" | jq -s -c '.')"
  echo -e "${change_log_content}"
}

# Validate input parameters
check_parameters() {
  local branch="${1:-main}"
  local format="${2:-github}"
  if ! git ls-remote --heads origin "$branch" | grep -q "$branch"; then
    echo "Error: Branch '$branch' does not exist."
    exit 1
  else
    echo "Using branch: $branch"
  fi
  case "$format" in
  github | json)
    echo "Using format: $format"
    ;;
  *)
    echo "Error: Unsupported format: ${format}"
    echo "Supported formats: github, json"
    exit 1
    ;;
  esac
}

# Check environment variables
check_env_vars() {
  if [[ -z ${GH_TOKEN:-} ]]; then
    echo "Error: GH_TOKEN environment variable is not set."
    exit 1
  fi
}

# Resolve the release target (branch, tag or SHA) to a commit SHA
resolve_target() {
  local ref="$1"
  if git rev-parse --verify --quiet "refs/remotes/origin/${ref}" >/dev/null; then
    git rev-parse --verify "origin/${ref}^{commit}"
    return 0
  fi
  git rev-parse --verify "${ref}^{commit}"
}

# Newest tag reachable from the target, empty when there is none
last_release_tag() {
  local target_sha="$1"
  local tag
  for tag in $(git tag --merged "${target_sha}" --sort=-creatordate); do
    # On an override re-run the release's own tag already sits on the target
    if [[ $(git rev-parse "${tag}^{commit}") == "${target_sha}" ]]; then
      continue
    fi
    echo "${tag}"
    return 0
  done
}

# Main function
main() {
  local branch="${1:-main}"
  local format="${2:-github}"
  local release_notes_file="${3:-release-notes.txt}"
  local target_ref="${4:-}"
  if [[ -z $target_ref ]]; then
    target_ref="${branch}"
  fi

  local github_repo=$(gh repo view --json nameWithOwner --jq .nameWithOwner)
  check_parameters "$@"
  check_env_vars

  git fetch --tags --force
  local target_sha
  target_sha=$(resolve_target "${target_ref}")
  local last_tag
  last_tag=$(last_release_tag "${target_sha}")
  if [[ -z $last_tag ]]; then
    echo "No tags found before ${target_ref}. Using the full history." >&2
  else
    echo "Last tag before ${target_ref} (${target_sha}) is ${last_tag}" >&2
  fi

  fetch_merged_prs "${github_repo}" "${target_sha}" "${last_tag}"
  echo "Fetched ${#changelog_entries[@]} PRs total" >&2

  case $format in
  github)
    github_format_changelog >"${release_notes_file}"
    ;;
  json)
    json_format_changelog >"${release_notes_file}"
    ;;
  *)
    echo "Error: Unsupported format: ${format}" >&2
    exit 1
    ;;
  esac

  # Display the generated notes
  echo "=========================================="
  cat "${release_notes_file}"
  echo "=========================================="
  echo "Changelog saved to ${release_notes_file}"
}

# Run main function with all arguments
main "$@"
