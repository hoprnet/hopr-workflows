# Release notes

This action generates the release notes of a given repository from the pull requests that a release ships.
It finds the newest tag reachable from the release target (`target_commitish`, default `source_branch`), skipping a tag on the target itself, and lists every merged pull request whose merge commit is in `<last tag>..<target>`.
Releases cut from a `release-*` branch therefore list the pull requests merged into `main` before the cut.

## Usage

```bash
      - name: Generate Release Notes
        uses: hoprnet/hopr-workflows/actions/generate-release-notes@generate-release-notes-v1
        with:
          source_branch: ${{ github.ref }}
          format: github
          release_notes_file: ./release-notes.txt
```

## Requirements

- Non nix environment. Ubuntu/Debian runner.

## Inputs

- `source_branch`: The branch the release is made from.
- `format`: The format of the release notes. Accepted values are: `github` and `json`.
- `release_notes_file`: Filepath of the generated release notes.
- `target_commitish`: Branch, tag or SHA the release is cut at. Defaults to `source_branch`.

## Outputs

None
