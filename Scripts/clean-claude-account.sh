#!/usr/bin/env bash
# clean-claude-account.sh — reclaim cache space from the /Users/claude sandbox account.
#
#   sudo ~/Scripts/clean-claude-account.sh            # dry run
#   sudo ~/Scripts/clean-claude-account.sh --apply    # clear caches (~15G)
#   sudo ~/Scripts/clean-claude-account.sh --apply --toolchains   # also ~4.5G of runtimes
#
# /Users/claude is the sandbox account Claude Code runs tools in. It holds no
# source of its own — no clones, no documents — just downloaded dependencies.
# Everything in the default tier re-downloads on next use.
#
# --toolchains additionally removes installed language runtimes (asdf, rustup).
# Those also reinstall, but not automatically and not quickly (a Ruby build is
# several minutes), so they're opt-in.
set -uo pipefail

APPLY=0; TOOLCHAINS=0
for a in "$@"; do
  case "$a" in
    --apply)      APPLY=1 ;;
    --toolchains) TOOLCHAINS=1 ;;
    *) echo "unknown arg: $a" >&2; exit 1 ;;
  esac
done

U=/Users/claude
[ -d "$U" ] || { echo "no $U — nothing to do"; exit 0; }
# root, or the claude user itself (sudo -n -H -u claude works without a password)
if [ "$APPLY" = 1 ] && [ "$(id -u)" -ne 0 ] && [ "$(id -un)" != claude ]; then
  echo "needs sudo to write into $U — re-run: sudo -H -u claude $0 $*" >&2; exit 1
fi

TOTAL=0
drop() { # drop <label> <path...>
  local label="$1"; shift
  local present=() k sum=0
  for p in "$@"; do
    [ -e "$p" ] || continue
    k=$(du -sxk "$p" 2>/dev/null | cut -f1); [ -z "$k" ] && k=0
    sum=$((sum + k/1024)); present+=("$p")
  done
  [ "${#present[@]}" -eq 0 ] && return 0
  [ "$sum" -lt 1 ] && return 0
  TOTAL=$((TOTAL + sum))
  if [ "$APPLY" = 1 ]; then
    chmod -R u+w "${present[@]}" 2>/dev/null  # go module cache is read-only
    rm -rf "${present[@]}" 2>/dev/null; printf "  ✓ %6sM  %s\n" "$sum" "$label"
  else printf "    %6sM  %s\n" "$sum" "$label"; fi
}

echo
[ "$APPLY" = 1 ] && echo "clean-claude-account: APPLYING" || echo "clean-claude-account: DRY RUN (--apply to execute)"
echo "before: $(df -h /System/Volumes/Data | awk 'NR==2{print $4}') free"
echo
echo "caches (re-download automatically)"
drop "uv python cache"      "$U/.cache/uv"
drop "go module cache"      "$U/go/pkg/mod"
drop "npm cache"            "$U/.npm/_cacache" "$U/.npm/_npx"
drop "cargo registry + git" "$U/.cargo/registry" "$U/.cargo/git"
drop "puppeteer/selenium"   "$U/.cache/puppeteer" "$U/.cache/selenium"
drop "misc caches"          "$U/.cache/rubocop_cache" "$U/.cache/pre-commit" "$U/.cache/gh"

if [ "$TOOLCHAINS" = 1 ]; then
  echo
  echo "toolchains (reinstall is manual and slow — Ruby especially)"
  drop "asdf installs" "$U/.asdf/installs"
  drop "rustup"        "$U/.rustup"
else
  echo
  echo "toolchains kept (pass --toolchains to include):"
  printf "    %6sM  asdf installs (ruby 3.5G, node, terraform, tflint)\n" \
    "$(( $(du -sxk "$U/.asdf/installs" 2>/dev/null | cut -f1 || echo 0) / 1024 ))"
  printf "    %6sM  rustup\n" "$(( $(du -sxk "$U/.rustup" 2>/dev/null | cut -f1 || echo 0) / 1024 ))"
fi

echo
echo "─────────────────────────────────────────"
if [ "$APPLY" = 1 ]; then
  echo "freed: ~${TOTAL}M"
  echo "after: $(df -h /System/Volumes/Data | awk 'NR==2{print $4}') free"
else
  echo "would free: ~${TOTAL}M   (re-run with sudo and --apply)"
fi
