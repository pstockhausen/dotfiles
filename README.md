# dotfiles

Personal dotfiles and env setup

## Install

```bash
git clone <repo-url> ~/dotfiles
cd ~/dotfiles
./bootstrap.sh
```

## Manual Adjustments

### Local Gitconfig

Create a `~/.gitconfig.local` that includes the following properties:

```text
[user]
        email = <email>
        name = <full-name>
        username = <git-username>
        password = <password>
        signingkey = <signing-key>
```

### Local Bash Overrides

Place any machine-specific or sensitive shell config in `~/.bashrc.local`. It will be sourced automatically if present (add `[[ -f "$HOME/.bashrc.local" ]] && source "$HOME/.bashrc.local"` to `.bashrc` if not already there).
