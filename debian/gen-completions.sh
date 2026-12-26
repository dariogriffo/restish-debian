#!/bin/sh
# Generate restish's shell completions into a package root.
#
# Usage: gen-completions.sh <restish-binary> <package-root>
#
# Used by build_debian.sh (Docker path) and debian/rules (source path), so the
# two packages ship identical completions. Upstream generates them with cobra;
# the scripts are dynamic (they call "restish __complete" at tab time), so
# APIs a user registers later complete without regenerating anything.
set -eu

RESTISH=$1
ROOT=$2

# Keep restish's config and cache (~/.config/restish, ~/.cache/restish) out
# of the builder's home, and ignore any RSH_* overrides in the environment.
FAKE_HOME=$(mktemp -d)
trap 'rm -rf "$FAKE_HOME"' EXIT
run() {
    env -u RSH_CONFIG -u RSH_CONFIG_DIR -u RSH_CACHE_DIR \
        HOME="$FAKE_HOME" XDG_CONFIG_HOME="$FAKE_HOME/.config" \
        XDG_CACHE_HOME="$FAKE_HOME/.cache" NO_COLOR=1 \
        "$RESTISH" "$@" 2>/dev/null
}

# completions/restish wins over bash-completion's own fallback loader.
BASH_DIR="$ROOT/usr/share/bash-completion/completions"
ZSH_DIR="$ROOT/usr/share/zsh/vendor-completions"
FISH_DIR="$ROOT/usr/share/fish/vendor_completions.d"
mkdir -p "$BASH_DIR" "$ZSH_DIR" "$FISH_DIR"

run completion bash > "$BASH_DIR/restish"
run completion zsh > "$ZSH_DIR/_restish"
run completion fish > "$FISH_DIR/restish.fish"

# Fail loudly if cobra's output format changes.
grep -q '__start_restish restish' "$BASH_DIR/restish"
grep -q '^#compdef restish' "$ZSH_DIR/_restish"
grep -q '^complete -c restish ' "$FISH_DIR/restish.fish"

chmod 644 "$BASH_DIR/restish" "$ZSH_DIR/_restish" "$FISH_DIR/restish.fish"
