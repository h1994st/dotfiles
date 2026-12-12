# dotfiles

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
7. It runs `dots doctor`.

Each step does nothing if its work is already done. You can run the script
again.

## Use the `dots` command

`dots` works from all folders.

| Command             | Action                                                                            |
| ------------------- | --------------------------------------------------------------------------------- |
| `dots update`       | Pull the repository, then link, install packages, update oh-my-zsh, and diagnose. |
| `dots update --all` | Do the same steps, and also upgrade all Homebrew packages.                        |
| `dots link`         | Make the symlinks in `$HOME`.                                                     |
| `dots doctor`       | Show what is correct and what is wrong on this machine.                           |
| `dots brew`         | Install the Homebrew packages of this operating system.                           |
| `dots rustup`       | Install rustup.                                                                   |
| `dots pwndbg`       | Install pwndbg. This step is optional.                                            |
| `dots cd`           | Show the repository path. Use it like this: `cd "$(dots cd)"`.                    |
| `dots help`         | Show the commands.                                                                |

Add `-n` or `--dry-run` to a command to show the changes. The command then
makes no changes. For example, run `dots update -n` before `dots update`.

`dots link` does not delete files. If a file is already at a target path,
`dots link` moves that file to `~/.dotfiles-backup/<time>/`. Then it makes
the symlink.

`dots update` stops if the repository has local changes. Commit or stash the
changes, then run the command again.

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
