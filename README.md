<p align="center">
  <img src="assets/dotfiles.svg" alt="dotfiles icon" width="128" height="128">
</p>

<h1 align="center">dotfiles</h1>

<p align="center">
  <strong>My shell, terminal and editor setup for macOS and Linux, linked by one command.</strong>
</p>

<p align="center">
  <a href="https://github.com/h1994st/dotfiles/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/h1994st/dotfiles/ci.yml?branch=main&label=CI" alt="CI status"></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/h1994st/dotfiles" alt="MIT license"></a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS%20%7C%20Linux-supported-4b5563" alt="macOS and Linux">
  <img src="https://img.shields.io/badge/zsh-oh--my--zsh-89b4fa" alt="zsh with oh-my-zsh">
  <img src="https://img.shields.io/badge/Vim-pinned%20plugins-a6e3a1" alt="Vim with pinned plugins">
  <img src="https://img.shields.io/badge/theme-Catppuccin%20Mocha-cba6f7" alt="Catppuccin Mocha theme">
</p>

This repository keeps my shell, terminal, editor, and Git configuration. It
also has the scripts that prepare a new macOS or Linux machine.

The files in `home/` have the same paths as the files in `$HOME`. The `dots`
command makes a symlink in `$HOME` for each file. When you change a linked
file, you change the file in the repository.

## Prepare a new machine

1. On Linux, install Git: `sudo apt-get install git`.
2. Clone the repository to a folder of your choice.
3. Go to the repository folder.
4. Show the plan, and make no changes: `./bootstrap.sh -n`.
5. Run the setup: `./bootstrap.sh`.
6. Open a new terminal.
7. If the script shows a `chsh` command, run that command to make zsh your
   login shell.

`bootstrap.sh` does these steps:

1. On Linux, it installs the packages that Homebrew needs, and zsh.
2. It installs Homebrew.
3. It installs the packages in `Brewfile`. On macOS, it also installs the
   packages in `Brewfile.macos`.
4. It installs oh-my-zsh. oh-my-zsh does not change `~/.zshrc`.
5. It installs rustup.
6. It makes the symlinks.
7. It installs the Vim plugins.
8. It runs `dots doctor`.

Each step does nothing if its work is already done. You can run the script
again.

## Use the `dots` command

`dots` works from all folders.

| Command              | Action                                                                                        |
| -------------------- | --------------------------------------------------------------------------------------------- |
| `dots update`        | Pull the repository, then link, install plugins and packages, update oh-my-zsh, and diagnose. |
| `dots update --all`  | Do the same steps, and also upgrade all Homebrew packages.                                    |
| `dots link`          | Make the symlinks in `$HOME`.                                                                 |
| `dots doctor`        | Show what is correct and what is wrong on this machine.                                       |
| `dots brew`          | Install the Homebrew packages of this operating system.                                       |
| `dots rustup`        | Install rustup.                                                                               |
| `dots pwndbg`        | Install pwndbg. This step is optional.                                                        |
| `dots vim`           | Install the Vim plugins at their pinned commits.                                              |
| `dots vim --migrate` | Move an old Vim setup to the backup folder, then link and install the plugins.                |
| `dots cd`            | Show the repository path. Use it like this: `cd "$(dots cd)"`.                                |
| `dots help`          | Show the commands.                                                                            |

Add `-n` or `--dry-run` to a command to show the changes. The command then
makes no changes. For example, run `dots update -n` before `dots update`.

`dots link` does not delete files. If a file is already at a target path,
`dots link` moves that file to `~/.dotfiles-backup/<time>/`. Then it makes
the symlink.

`dots update` stops if the repository has local changes. Commit or stash the
changes, then run the command again.

## Vim

Vim reads `~/.vim/vimrc`. `dots link` makes this symlink. The theme is
Catppuccin Mocha, the same as Ghostty, cmux, and tmux.

`vim-plugins.txt` lists the plugins: catppuccin, NERDTree, and gitgutter. Each
line has a folder name, a Git URL, and a commit. `dots vim` installs each
plugin at its commit in `~/.vim/pack/dots/start/`. Vim does not use the
network when it starts.

To update a plugin, do these steps:

1. Change the commit of the plugin in `vim-plugins.txt`.
2. Run `dots vim`.

Vim keeps swap, backup, and undo files in `~/.vim/swap`, `~/.vim/backup`, and
`~/.vim/undo`. It does not write them next to the file that you edit.

To edit a file that root owns, use `sudoedit <file>`. `sudoedit` opens Vim
with your vimrc and makes no files that root owns in your home folder. If you
use `sudo vim`, Vim makes no state files in your `~/.vim`, and on Linux it
does not read your vimrc.

The old setup has a clone of `vim-conf` in `~/.vim`. `dots link`, `dots vim`,
and `dots update` do not change it. To replace it, do these steps:

1. Show the changes, and make no changes: `dots vim --migrate -n`.
2. Run `dots vim --migrate`. The old `~/.vimrc` and `~/.vim` go to
   `~/.dotfiles-backup/<time>/`.

## zsh files

- `.zshenv`: every zsh reads this file, also scripts and `ssh host cmd`. It
  sets the environment: `PATH`, Homebrew, locale, and `EDITOR`. It must not
  print text.
- `.zshrc`: only interactive shells read this file. It loads oh-my-zsh, the
  aliases, completion, and fnm.
- `.zprofile`: the repository does not keep this file. Other installers, for
  example Docker Desktop, write to it.

On macOS, `/etc/zprofile` changes the `PATH` order in login shells after
`.zshenv`. Thus `.zshrc` puts the tool folders in front of `PATH` again.

## Settings for one machine

Some settings are different on each machine. Put these settings in local
files. Git does not track these files.

- `~/.zshenv.local`: `.zshenv` loads this file last. Put machine environment
  variables and machine `PATH` changes here.
- `~/.zshrc.local`: `.zshrc` loads this file last. Put machine aliases and
  other settings for interactive shells here.
- `~/.gitconfig.local`: `.gitconfig` includes this file. Put `user.name`,
  `user.email`, and machine credential helpers here.

Do not put a hostname, a home folder path, or an email address in a file in
`home/`. `just lint` stops a commit that has a home folder path, an email
address, or the hostname of the machine that runs the check. It cannot know
the hostnames of your other machines.

## Work on this repository

| Command     | Action                                                     |
| ----------- | ---------------------------------------------------------- |
| `just test` | Run the tests with bats. The tests use a temporary `HOME`. |
| `just lint` | Check the format, the shell scripts, and the private data. |
| `just fmt`  | Format the files with prettier.                            |

The scripts must work with bash 3.2, because macOS has bash 3.2.
