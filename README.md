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
