#!/usr/bin/env bash
# Runs new-repo against a fake gh and a local bare repo. Nothing touches GitHub.
set -euo pipefail
root="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

mkdir "$tmp/bin" "$tmp/work"
cat > "$tmp/bin/gh" <<'GH'
#!/usr/bin/env bash
echo "$*" >> "$GH_LOG"
case "$*" in
  "api user --jq .login") echo tester ;;
  "config get git_protocol -h github.com") echo https ;;
  "api repos/tester/demo") exit 1 ;;
  *"--jq .private") echo "${FAKE_PRIVATE:-true}" ;;
  *"--jq .archived") echo "${FAKE_ARCHIVED:-false}" ;;
  *"rulesets?includes_parents=false"*) echo "${FAKE_RULESET:-}" ;;
esac
GH
chmod +x "$tmp/bin/gh"
git init -q --bare "$tmp/remote.git"

export PATH="$tmp/bin:$PATH" GH_LOG="$tmp/log"
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com
export GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com
export GIT_CONFIG_COUNT=3
export GIT_CONFIG_KEY_0="url.$tmp/remote.git.insteadOf" GIT_CONFIG_VALUE_0=https://github.com/tester/demo.git
export GIT_CONFIG_KEY_1=user.name GIT_CONFIG_VALUE_1=t
export GIT_CONFIG_KEY_2=user.email GIT_CONFIG_VALUE_2=t@example.com

fail() { echo "FAIL: $*" >&2; exit 1; }
logged() { grep -qF -- "$1" "$GH_LOG"; }
reset() { : > "$GH_LOG"; }

cd "$tmp/work"

reset
"$root/new-repo" --dry-run demo >/dev/null
[ ! -e demo ] || fail "dry run created files"
! logged "repo create" || fail "dry run created a repo"
! logged "-X " || fail "dry run changed settings"

reset
"$root/new-repo" demo >/dev/null
logged "repo create tester/demo --private" || fail "repo not created private"
files="$(git -C "$tmp/remote.git" ls-tree -r --name-only main | tr '\n' ' ')"
[ "$files" = ".github/dependabot.yml .gitignore README.md " ] || fail "pushed files: $files"
logged "-X POST repos/tester/demo/rulesets" || fail "ruleset not created"
! logged "public-security" || fail "secret scanning set on a private repo"

reset
FAKE_PRIVATE=false FAKE_RULESET=42 "$root/new-repo" --apply demo >/dev/null
logged "-X PUT repos/tester/demo/rulesets/42" || fail "existing ruleset not updated"
logged "public-security" || fail "secret scanning not set on a public repo"
[ "$(grep -n public-security "$GH_LOG" | cut -d: -f1)" -lt "$(grep -n repo.json "$GH_LOG" | cut -d: -f1)" ] ||
  fail "security settings must be sent before repo.json"
! logged "repo create" || fail "apply created a repo"

reset
FAKE_ARCHIVED=true "$root/new-repo" --apply demo >/dev/null
! logged "-X " || fail "archived repo was changed"

reset
! "$root/new-repo" other/demo >/dev/null 2>&1 || fail "accepted an owner prefix"

for f in "$root"/settings/*.json; do jq empty "$f" || fail "bad JSON: $f"; done

BIN_DIR="$tmp/linked" "$root/install.sh" >/dev/null
reset
"$tmp/linked/new-repo" --apply --dry-run demo | grep -F "$root/settings/repo.json" >/dev/null ||
  fail "linked command cannot find its settings"

echo "All tests passed"
