#!/bin/bash
#
# Prepares a release: sets the new version in WhiskrKitVersion.swift, the README
# badge and CHANGELOG.md, and commits that on a release/<version> branch. It works
# from origin/main in a temporary worktree, so your own checkout isn't touched.
#
#   scripts/prepare-release.sh patch            0.3.0 -> 0.3.1
#   scripts/prepare-release.sh minor            0.3.0 -> 0.4.0
#   scripts/prepare-release.sh major            0.3.0 -> 1.0.0
#   scripts/prepare-release.sh 0.5.0            exactly this version
#   scripts/prepare-release.sh patch --pr       also push and open the pull request
#
# Merging the pull request is the release: when CI passes on main, its Release job
# creates the tag and the GitHub release from the changelog.

set -euo pipefail
cd "$(dirname "$0")/.."

VERSION_FILE=Sources/WhiskrKit/API/WhiskrKitVersion.swift
fail() { echo "error: $*" >&2; exit 1; }

bump=${1:-}
[ -n "$bump" ] || fail "usage: scripts/prepare-release.sh patch|minor|major|<version> [--pr]"
open_pr=false
case "${2:-}" in
  "") ;;
  --pr) open_pr=true ;;
  *) fail "unknown option: $2" ;;
esac

git fetch --quiet --tags origin main

current=$(git show "origin/main:$VERSION_FILE" | sed -n 's/.*static let current = "\(.*\)".*/\1/p')
[[ "$current" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "no version found in $VERSION_FILE"
IFS=. read -r major minor patch <<< "$current"

case "$bump" in
  patch) version="$major.$minor.$((patch + 1))" ;;
  minor) version="$major.$((minor + 1)).0" ;;
  major) version="$((major + 1)).0.0" ;;
  *) version=$bump ;;
esac
[[ "$version" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]] || fail "'$version' is not a version like 1.2.3"

IFS=. read -r new_major new_minor new_patch <<< "$version"
if ! (( new_major > major || (new_major == major && (new_minor > minor || (new_minor == minor && new_patch > patch))) )); then
  fail "$version is not newer than $current"
fi

branch="release/$version"
if git rev-parse --quiet --verify "refs/tags/$version" > /dev/null; then fail "tag $version already exists"; fi
if git rev-parse --quiet --verify "refs/heads/$branch" > /dev/null; then fail "branch $branch already exists"; fi

temp=$(mktemp -d)
committed=false
cleanup() {
  cd "$root"
  git worktree remove --force "$temp/release" 2> /dev/null || true
  $committed || git branch --quiet -D "$branch" 2> /dev/null || true
  rm -rf "$temp"
}
root=$PWD
trap cleanup EXIT

git worktree add --quiet --no-track -b "$branch" "$temp/release" origin/main
cd "$temp/release"

scripts/release-notes.sh Unreleased > /dev/null || fail "add the changes under Unreleased in CHANGELOG.md on main first"

export version
heading="## $version - $(date +%Y-%m-%d)"
export heading
perl -pi -e 's/(static let current = ")[^"]*/$1$ENV{version}/' "$VERSION_FILE"
perl -pi -e 's/(badge\/version-)[0-9.]+(-)/$1$ENV{version}$2/' README.md
perl -pi -e 's/^## Unreleased$/## Unreleased\n\n$ENV{heading}/' CHANGELOG.md

# Every file has to have changed, or a pattern above no longer matches.
for file in "$VERSION_FILE" README.md CHANGELOG.md; do
  if git diff --quiet -- "$file"; then fail "the version in $file was not updated"; fi
done

git commit --quiet --all -m "Release $version"
committed=true
echo "Committed the release of $version (was $current) on $branch."

if $open_pr; then
  notes=$(scripts/release-notes.sh "$version")
  git push --quiet -u origin "$branch"
  gh pr create --base main --head "$branch" --title "Release $version" --body "Merging this releases $version: when CI passes on \`main\`, it creates the tag and the GitHub release.

$notes"
else
  echo "Check it with 'git show $branch'. Then push the branch and open a pull request."
fi
