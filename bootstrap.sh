#!/bin/bash

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# link_files SOURCE_DIR DEST_DIR
# For each file in SOURCE_DIR, create a symlink in DEST_DIR.
# - If a correct symlink already exists: skip.
# - If a stale symlink exists: replace it.
# - If a real file exists: back it up as <file>.bak, then symlink.
link_files() {
    local src_dir="$1"
    local dest_dir="$2"

    if [ ! -d "$src_dir" ]; then
        echo "Skipping $src_dir (does not exist)"
        return
    fi

    mkdir -p "$dest_dir"

    while IFS= read -r -d '' src_file; do
        local filename
        filename="$(basename "$src_file")"
        local dest_file="$dest_dir/$filename"
        local rel_src
        rel_src="$(realpath --relative-to="$(dirname "$dest_file")" "$src_file")"

        if [ -L "$dest_file" ]; then
            local current_target
            current_target="$(readlink "$dest_file")"
            if [ "$current_target" = "$rel_src" ] || [ "$current_target" = "$src_file" ]; then
                echo "  OK (already linked): $dest_file"
                continue
            else
                echo "  Replacing stale symlink: $dest_file -> $src_file"
                ln -sf "$src_file" "$dest_file"
            fi
        elif [ -e "$dest_file" ]; then
            echo "  Backing up existing file: $dest_file -> ${dest_file}.bak"
            mv "$dest_file" "${dest_file}.bak"
            ln -sf "$src_file" "$dest_file"
            echo "  Linked: $dest_file -> $src_file"
        else
            ln -sf "$src_file" "$dest_file"
            echo "  Linked: $dest_file -> $src_file"
        fi
    done < <(find "$src_dir" -mindepth 1 -maxdepth 1 -print0)
}

echo "==> Linking dotfiles from $DOTFILES_DIR"

link_files "$DOTFILES_DIR/.bash.d"      "$HOME/.bash.d"
link_files "$DOTFILES_DIR/.vscode"      "$HOME/.vscode-server/data/Machine"
link_files "$DOTFILES_DIR/bash"         "$HOME"
link_files "$DOTFILES_DIR/git"          "$HOME"
link_files "$DOTFILES_DIR/gpg"          "$HOME/.gnupg"
link_files "$DOTFILES_DIR/run-commands" "$HOME"

echo ""
echo "==> Done. Re-run at any time (existing correct symlinks are skipped)."
