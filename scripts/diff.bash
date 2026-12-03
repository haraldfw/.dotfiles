#!/usr/bin/env bash
# Shows what a sync would add/remove/change (system and home-manager), without activating anything.
# Usage: diff.bash [system|user]   (default: both)
set -euo pipefail
DOTFILES_DIR=$(cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && cd .. && pwd)
WHAT=${1:-both}

# flakes only see git-tracked files, so warn about new untracked ones
untracked=$(git -C "$DOTFILES_DIR" ls-files --others --exclude-standard)
if [ -n "$untracked" ]; then
	echo "WARNING: untracked files are invisible to the flake (git add them):"
	echo "$untracked" | sed 's/^/  /'
	echo
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

if [ "$WHAT" = both ] || [ "$WHAT" = system ]; then
	echo "=== System ==="
	nix build "$DOTFILES_DIR#nixosConfigurations.$(hostname).config.system.build.toplevel" \
		--no-link --print-out-paths > "$tmp/system"
	nix store diff-closures /run/current-system "$(tail -1 "$tmp/system")"
	echo
fi

if [ "$WHAT" = both ] || [ "$WHAT" = user ]; then
	echo "=== Home ==="
	nix build "$DOTFILES_DIR#homeConfigurations.$(whoami)@$(hostname).activationPackage" \
		--no-link --print-out-paths > "$tmp/home"
	profile=~/.local/state/nix/profiles/home-manager
	[ -e "$profile" ] || profile=/nix/var/nix/profiles/per-user/$(whoami)/home-manager
	nix store diff-closures "$profile" "$(tail -1 "$tmp/home")"
fi
