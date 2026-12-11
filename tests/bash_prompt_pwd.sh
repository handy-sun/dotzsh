#!/usr/bin/env bash
## Verify the short-path abbreviation, and that PS1 renders odd directory
## names literally instead of decoding them as prompt escapes.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT

generated="$tmpdir/common.sh"
bash "$repo_root/common.sh.in" stdout > "$generated"

cat > "$tmpdir/check.sh" <<'CHECK'
set -euo pipefail
source "$GENERATED"

pwd() { printf '%s\n' "$TEST_PWD"; }

TEST_PWD=/var/log/journal
[[ $(_get_short_pwd) == "/v/l/journal" ]]

TEST_PWD="$HOME/Projects/expnix"
[[ $(_get_short_pwd) == "~/P/expnix" ]]

TEST_PWD="$HOME/.config/codex"
[[ $(_get_short_pwd) == "~/.c/codex" ]]

TEST_PWD=/
[[ $(_get_short_pwd) == "/" ]]

## Names that are meaningful to bash's prompt decoder: a backslash escape, a
## parameter expansion and command substitutions. The prompt must show them
## verbatim, and nothing may be executed.
TEST_PWD='/var/x\wz'
_bash_prompt_cmd
[[ ${PS1@P} == *'/v/x\wz'* ]]

TEST_PWD='/var/${HOME}'
_bash_prompt_cmd
[[ ${PS1@P} == *'/v/${HOME}'* ]]

TEST_PWD='/var/$(echo PWNED)'
_bash_prompt_cmd
[[ ${PS1@P} == *'/v/$(echo PWNED)'* ]]

TEST_PWD='/var/`echo TICKED`'
_bash_prompt_cmd
[[ ${PS1@P} == *'/v/`echo TICKED`'* ]]
CHECK

HOME="$tmpdir/home" \
GENERATED="$generated" \
TEST_PWD=/ \
DISABLE_AUTO_TITLE=true \
FLYLINE_VERSION= \
    bash --noprofile --norc "$tmpdir/check.sh"
