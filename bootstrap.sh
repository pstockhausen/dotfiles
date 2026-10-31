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
link_files "$DOTFILES_DIR/claude"       "$HOME/.claude"

echo ""
echo "==> Installing fonts"
if [ -d "$DOTFILES_DIR/fonts" ]; then
    mkdir -p "$HOME/.fonts"
    while IFS= read -r -d '' font; do
        local_font="$HOME/.fonts/$(basename "$font")"
        if [ -e "$local_font" ]; then
            echo "  OK (already installed): $(basename "$font")"
        else
            cp "$font" "$HOME/.fonts/"
            echo "  Installed: $(basename "$font")"
        fi
    done < <(find "$DOTFILES_DIR/fonts" \( -name "*.ttf" -o -name "*.otf" \) -print0 | sort -z)
    fc-cache -f "$HOME/.fonts" && echo "  Font cache updated"
else
    echo "  No fonts/ directory found, skipping"
fi

echo ""
echo "==> Installing tools"

# NVM
NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
if [ -s "$NVM_DIR/nvm.sh" ]; then
    echo "  OK (already installed): nvm $(. "$NVM_DIR/nvm.sh" && nvm --version)"
else
    echo "  Installing nvm..."
    NVM_INSTALL_URL="https://raw.githubusercontent.com/nvm-sh/nvm/HEAD/install.sh"
    if curl -fsSL --max-time 30 "$NVM_INSTALL_URL" | bash; then
        echo "  Installed: nvm"
    else
        echo "  FAILED: nvm install (check network or https://github.com/nvm-sh/nvm)"
    fi
fi

echo ""
echo "==> Done. Re-run at any time. Existing correct symlinks are skipped."
