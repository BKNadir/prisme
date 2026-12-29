#!/usr/bin/env bash
# prisme: full installation in one command, on a freshly installed Arch Linux or Arch-based distribution.
#
#   curl -fsSL https://raw.githubusercontent.com/BKNadir/prisme/main/bootstrap.sh | bash
#
# Optional variables: PRISME_DIR (folder of the repository, ~/dotfiles by default),
# PRISME_REPO (its URL), PRISME_BRANCH (branch, main by default).
# The whole script is in main(), called on the last line: an interrupted download
# runs nothing.

main() {
    set -euo pipefail
    local repo="${PRISME_REPO:-https://github.com/BKNadir/prisme.git}"
    local branch="${PRISME_BRANCH:-main}"
    local dir="${PRISME_DIR:-$HOME/dotfiles}"

    info() { printf '\033[1;34m::\033[0m %s\n' "$*"; }
    die()  { printf '\033[1;31m!!\033[0m %s\n' "$*" >&2; exit 1; }

    command -v pacman >/dev/null || die "This script is made for Arch Linux and distributions based on it (pacman)."
    [ "$(id -u)" -ne 0 ] || die "Run it with your user account, not as root (sudo will ask for the password)."
    command -v sudo >/dev/null || die "sudo is needed: pacman -S sudo, then add your account to the wheel group."
    [ -r /dev/tty ] || die "A terminal is needed (sudo password, confirmations)."

    info "Base packages: git, base-devel"
    sudo pacman -Sy --needed --noconfirm git base-devel </dev/tty

    if [ -d "$dir/.git" ]; then
        info "Repository already there: updating $dir"
        git -C "$dir" pull --ff-only
    else
        [ ! -e "$dir" ] || die "$dir already exists and is not the repository: move it or choose PRISME_DIR."
        info "Downloading the repository to $dir"
        git clone --branch "$branch" "$repo" "$dir"
    fi

    # The script comes through a pipe: give the keyboard back to the installation
    info "Starting the installation"
    exec "$dir/install.sh" "$@" </dev/tty
}

main "$@"
