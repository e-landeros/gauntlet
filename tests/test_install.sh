#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INSTALLER="$REPO_DIR/install.sh"

PASS=0
FAIL=0

setup_sandbox() {
  SANDBOX="$(mktemp -d)"
  export AGENTS_HOME="$SANDBOX/agents"
  export GEMINI_HOME="$SANDBOX/gemini"
  export PI_HOME="$SANDBOX/pi"
  export OPENCODE_HOME="$SANDBOX/opencode"
  export CODEX_HOME="$SANDBOX/codex"
  export CLAUDE_HOME="$SANDBOX/claude"
}

cleanup_sandbox() {
  if [ -n "${SANDBOX:-}" ] && [ -d "$SANDBOX" ]; then
    rm -rf "$SANDBOX"
  fi
}

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  return 1
}

assert_symlink_to() {
  local link_path="$1" expected_target="$2"
  [ -L "$link_path" ] || fail "expected symlink at $link_path"
  local actual_target
  actual_target="$(readlink "$link_path")"
  [ "$actual_target" = "$expected_target" ] || fail "expected $link_path -> $expected_target, got $actual_target"
}

run_test() {
  local name="$1"
  setup_sandbox
  if ( "$name" ); then
    printf 'PASS: %s\n' "$name"
    PASS=$((PASS + 1))
  else
    printf 'FAIL: %s\n' "$name"
    FAIL=$((FAIL + 1))
  fi
  cleanup_sandbox
}

test_fresh_install_creates_canonical_and_symlinks() {
  "$INSTALLER" >/dev/null

  [ -f "$AGENTS_HOME/AGENTS.md" ] || fail "missing canonical $AGENTS_HOME/AGENTS.md"
  [ ! -L "$AGENTS_HOME/AGENTS.md" ] || fail "canonical $AGENTS_HOME/AGENTS.md should be a regular file, not a symlink"
  cmp -s "$REPO_DIR/AGENTS.md" "$AGENTS_HOME/AGENTS.md" || fail "canonical AGENTS.md does not match repo AGENTS.md"

  assert_symlink_to "$GEMINI_HOME/AGENTS.md" "$AGENTS_HOME/AGENTS.md"
  assert_symlink_to "$PI_HOME/AGENTS.md" "$AGENTS_HOME/AGENTS.md"
  assert_symlink_to "$OPENCODE_HOME/AGENTS.md" "$AGENTS_HOME/AGENTS.md"
  assert_symlink_to "$CODEX_HOME/AGENTS.md" "$AGENTS_HOME/AGENTS.md"
  assert_symlink_to "$CLAUDE_HOME/CLAUDE.md" "$AGENTS_HOME/AGENTS.md"
}

test_idempotent_rerun_creates_no_backups() {
  "$INSTALLER" >/dev/null
  "$INSTALLER" >/dev/null

  local backups
  backups="$(find "$SANDBOX" -name '*.bak.*')"
  [ -z "$backups" ] || fail "expected no backups on rerun, found: $backups"

  assert_symlink_to "$GEMINI_HOME/AGENTS.md" "$AGENTS_HOME/AGENTS.md"
  assert_symlink_to "$PI_HOME/AGENTS.md" "$AGENTS_HOME/AGENTS.md"
  assert_symlink_to "$OPENCODE_HOME/AGENTS.md" "$AGENTS_HOME/AGENTS.md"
  assert_symlink_to "$CODEX_HOME/AGENTS.md" "$AGENTS_HOME/AGENTS.md"
  assert_symlink_to "$CLAUDE_HOME/CLAUDE.md" "$AGENTS_HOME/AGENTS.md"
}

test_backs_up_differing_existing_file_and_replaces_with_symlink() {
  mkdir -p "$AGENTS_HOME" "$PI_HOME" "$OPENCODE_HOME"
  printf 'custom canonical\n' > "$AGENTS_HOME/AGENTS.md"
  printf 'custom pi\n' > "$PI_HOME/AGENTS.md"
  printf 'custom opencode\n' > "$OPENCODE_HOME/AGENTS.md"

  "$INSTALLER" >/dev/null

  local bak_canon bak_pi bak_opencode
  bak_canon="$(ls -1 "$AGENTS_HOME"/AGENTS.md.bak.* 2>/dev/null | head -1 || true)"
  bak_pi="$(ls -1 "$PI_HOME"/AGENTS.md.bak.* 2>/dev/null | head -1 || true)"
  bak_opencode="$(ls -1 "$OPENCODE_HOME"/AGENTS.md.bak.* 2>/dev/null | head -1 || true)"

  [ -n "$bak_canon" ] && grep -q 'custom canonical' "$bak_canon" || fail "canonical backup missing or wrong content"
  [ -n "$bak_pi" ] && grep -q 'custom pi' "$bak_pi" || fail "pi backup missing or wrong content"
  [ -n "$bak_opencode" ] && grep -q 'custom opencode' "$bak_opencode" || fail "opencode backup missing or wrong content"

  cmp -s "$REPO_DIR/AGENTS.md" "$AGENTS_HOME/AGENTS.md" || fail "canonical AGENTS.md not updated"
  assert_symlink_to "$PI_HOME/AGENTS.md" "$AGENTS_HOME/AGENTS.md"
  assert_symlink_to "$OPENCODE_HOME/AGENTS.md" "$AGENTS_HOME/AGENTS.md"
}

test_force_skips_backup() {
  mkdir -p "$AGENTS_HOME" "$GEMINI_HOME"
  printf 'custom canonical\n' > "$AGENTS_HOME/AGENTS.md"
  printf 'custom gemini\n' > "$GEMINI_HOME/AGENTS.md"

  "$INSTALLER" --force >/dev/null

  local backups
  backups="$(find "$SANDBOX" -name '*.bak.*')"
  [ -z "$backups" ] || fail "expected no backups with --force, found: $backups"
  assert_symlink_to "$GEMINI_HOME/AGENTS.md" "$AGENTS_HOME/AGENTS.md"
}

test_dry_run_makes_no_changes() {
  "$INSTALLER" --dry-run >/dev/null

  [ ! -e "$AGENTS_HOME/AGENTS.md" ] || fail "dry-run created $AGENTS_HOME/AGENTS.md"
  [ ! -e "$GEMINI_HOME/AGENTS.md" ] || fail "dry-run created $GEMINI_HOME/AGENTS.md"
  [ ! -e "$PI_HOME/AGENTS.md" ] || fail "dry-run created $PI_HOME/AGENTS.md"
  [ ! -e "$OPENCODE_HOME/AGENTS.md" ] || fail "dry-run created $OPENCODE_HOME/AGENTS.md"
  [ ! -e "$CODEX_HOME/AGENTS.md" ] || fail "dry-run created $CODEX_HOME/AGENTS.md"
  [ ! -e "$CLAUDE_HOME/CLAUDE.md" ] || fail "dry-run created $CLAUDE_HOME/CLAUDE.md"
}

test_uninstall_removes_symlinks_canonical_and_restores_backups() {
  mkdir -p "$AGENTS_HOME" "$OPENCODE_HOME"
  printf 'custom canonical\n' > "$AGENTS_HOME/AGENTS.md"
  printf 'custom opencode\n' > "$OPENCODE_HOME/AGENTS.md"

  "$INSTALLER" >/dev/null
  "$INSTALLER" --uninstall >/dev/null

  [ -f "$AGENTS_HOME/AGENTS.md" ] && [ ! -L "$AGENTS_HOME/AGENTS.md" ] || fail "canonical backup not restored"
  grep -q 'custom canonical' "$AGENTS_HOME/AGENTS.md" || fail "restored canonical content mismatch"

  [ -f "$OPENCODE_HOME/AGENTS.md" ] && [ ! -L "$OPENCODE_HOME/AGENTS.md" ] || fail "opencode backup not restored"
  grep -q 'custom opencode' "$OPENCODE_HOME/AGENTS.md" || fail "restored opencode content mismatch"

  [ ! -e "$GEMINI_HOME/AGENTS.md" ] && [ ! -L "$GEMINI_HOME/AGENTS.md" ] || fail "gemini symlink not removed"
  [ ! -e "$PI_HOME/AGENTS.md" ] && [ ! -L "$PI_HOME/AGENTS.md" ] || fail "pi symlink not removed"
  [ ! -e "$CODEX_HOME/AGENTS.md" ] && [ ! -L "$CODEX_HOME/AGENTS.md" ] || fail "codex symlink not removed"
  [ ! -e "$CLAUDE_HOME/CLAUDE.md" ] && [ ! -L "$CLAUDE_HOME/CLAUDE.md" ] || fail "claude symlink not removed"
}

run_test test_fresh_install_creates_canonical_and_symlinks
run_test test_idempotent_rerun_creates_no_backups
run_test test_backs_up_differing_existing_file_and_replaces_with_symlink
run_test test_force_skips_backup
run_test test_dry_run_makes_no_changes
run_test test_uninstall_removes_symlinks_canonical_and_restores_backups

printf '\nResults: %d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
