# dotfiles

This repository keeps the shell, terminal, editor, and Git configuration of
the owner. It also has the scripts that prepare a new macOS or Linux machine.
Read `README.md` for the commands.

## Layout

- `home/`: the files have the same paths as in `$HOME`. `dots link` makes a
  symlink in `$HOME` for each file that Git tracks or does not ignore.
- `home/.local/bin/dots`: the `dots` command. It runs `scripts/<subcommand>.sh`.
- `scripts/lib.sh`: shared functions (`DOTS_REPO`, `dots_os`, `dots_run`,
  `dots_parse_flags`, `dots_no_args`). Each script sources it.
- `bootstrap.sh`: prepares a new machine.
- `Brewfile`: Homebrew packages for all machines. `Brewfile.macos`: packages
  for macOS only.
- `vim-plugins.txt`: the Vim plugins and their pinned commits.
  `scripts/vim.sh` (`dots vim`) installs them in `~/.vim/pack/dots/start/`.
- `tests/`: bats tests. `just test` runs them.

## Rules for this repository

- Do not run `dots link`, `dots brew`, `dots rustup`, `dots pwndbg`,
  `dots vim`, `dots update`, or `bootstrap.sh` against the real `$HOME`
  without `-n`, unless the owner agrees first. `dots doctor` is read-only.
- Only `dots vim --migrate` can change an old `vim-conf` setup in `~/.vim`.
  The other commands must leave it as it is.
- Do not put a hostname, a `/Users/<name>` or `/home/<name>` path, an email
  address, or a project path in a file in `home/`. Machine settings go in
  `~/.zshrc.local` and `~/.gitconfig.local`, which Git does not track.
- Write all bash for bash 3.2, because macOS has bash 3.2. Do not use
  associative arrays, `mapfile`, `${x,,}`, or negative array indexes.
- Each script that changes the machine uses `dots_run`, so that `-n` shows
  the change and makes none. Each script rejects an unknown option.
- Each test sets `HOME` to a temporary folder. Use `DOTS_OS` (`darwin` or
  `linux`) to test Linux behavior on macOS. Use `DOTS_REPO` for a test
  repository. Tests must not use the network: use local Git repositories for
  Vim plugins, and `DOTS_VIM_PLUGINS` for a test plugin list.
- In a bats test, end each `[[ ... ]]` check with `|| false`. With bash 3.2,
  bats ignores a failing `[[ ... ]]` that is not the last line of the test.
- On macOS, do not put Homebrew `llvm` on `PATH`. On Linux, put it on `PATH`.
- Put environment variables and `PATH` in `home/.zshenv`, and keep it silent.
  Put interactive settings (oh-my-zsh, aliases, completion, fnm) in
  `home/.zshrc`.
- Do not commit `docs/superpowers/` or `.superpowers/`. They are local work
  files.

<!-- dotptr:conventions -->

## Conventions

Follow these rules. A rule that names a skill has more detail in that skill.

- Commits use Conventional Commits. Keep the body empty, or write one or two
  short sentences when necessary. Git hooks (pre-commit) check each commit
  message and each pushed branch name. Do not skip them with `--no-verify`.
- Branch names use Conventional Branch, for example `feat/add-parser`.
- A PR title uses Conventional Commits. The PR body follows the PR template:
  Problem, Changes, and Test, each short. Do not repeat the technical detail of
  the diff. CI checks the title and the body.
- Merge only with squash merge. The squash commit uses the PR title, so the
  title must be a valid Conventional Commit.
- Releases use release-please. Rust projects also use cargo-dist. Do not
  change versions by hand.
- Write documentation, commit messages, and PR text in ASD-STE100. Use the
  `technical-writing` skill.
- Change dependencies only with tools: `brew bundle add` or `brew bundle remove`
  for the `Brewfile`, `uv add` or `uv remove`, `cargo add` or `cargo remove`. Do
  not edit these manifests or lockfiles by hand. Use the `project-tooling`
  skill.
- Use a `justfile` to run commands. Install `just` with Homebrew.
- Hooks format each file that you edit: `cargo fmt`, `ruff`, and `prettier`
  for JSON, YAML, and Markdown. `just lint` runs the linters, for example
  `cargo clippy` and `ty`.
- For GitHub merge settings and branch rules, use the `github-repo-setup`
  skill.

<!-- /dotptr:conventions -->
