# Shared helpers for the bats tests.

REPO_ROOT="$(cd "$(dirname "${BATS_TEST_FILENAME}")/.." && pwd -P)"
DOTS="$REPO_ROOT/home/.local/bin/dots"
export REPO_ROOT DOTS

# setup_home: make an empty HOME in the test temp folder, so no test can
# touch the real HOME.
setup_home() {
  export HOME="$BATS_TEST_TMPDIR/home"
  mkdir -p "$HOME"
}

# make_fixture_repo: make a small repository in a path with a space, with the
# scripts of this repository and two files in home/. Exports DOTS_REPO.
make_fixture_repo() {
  export DOTS_REPO="$BATS_TEST_TMPDIR/repo dir"
  mkdir -p "$DOTS_REPO/home/.config/x"
  cp -R "$REPO_ROOT/scripts" "$DOTS_REPO/scripts"
  printf 'a\n' >"$DOTS_REPO/home/.a"
  printf 'y\n' >"$DOTS_REPO/home/.config/x/y"
  cp "$REPO_ROOT/.gitignore" "$DOTS_REPO/.gitignore"
  printf '# name url commit\n' >"$DOTS_REPO/vim-plugins.txt"
  git init -q "$DOTS_REPO"
}

# make_plugin_repo NAME: make a local Git repository with two commits, as a
# plugin. Sets PLUGIN_URL, PLUGIN_C1, and PLUGIN_C2.
make_plugin_repo() {
  PLUGIN_URL="$BATS_TEST_TMPDIR/plugins/$1"
  mkdir -p "$PLUGIN_URL/doc"
  git init -q "$PLUGIN_URL"
  printf 'one\n' >"$PLUGIN_URL/file.vim"
  printf '*%s*\n' "$1" >"$PLUGIN_URL/doc/$1.txt"
  git -C "$PLUGIN_URL" add -A
  git -C "$PLUGIN_URL" -c user.name=t -c user.email=t@t commit -q -m one
  PLUGIN_C1=$(git -C "$PLUGIN_URL" rev-parse HEAD)
  printf 'two\n' >"$PLUGIN_URL/file.vim"
  git -C "$PLUGIN_URL" -c user.name=t -c user.email=t@t commit -q -am two
  PLUGIN_C2=$(git -C "$PLUGIN_URL" rev-parse HEAD)
  export PLUGIN_URL PLUGIN_C1 PLUGIN_C2
}

# write_plugin_list LINE...: write the plugin list of the fixture repository.
write_plugin_list() {
  printf '# name url commit\n' >"$DOTS_REPO/vim-plugins.txt"
  printf '%s\n' "$@" >>"$DOTS_REPO/vim-plugins.txt"
}

# make_vim_conf_home: the old setup. ~/.vim is a clone of vim-conf with a
# vimrc that says "old", and ~/.vimrc is the relative symlink .vim/vimrc.
make_vim_conf_home() {
  git init -q "$HOME/.vim"
  git -C "$HOME/.vim" remote add origin https://github.com/x/vim-conf.git
  printf 'old\n' >"$HOME/.vim/vimrc"
  ln -s .vim/vimrc "$HOME/.vimrc"
}

# clean_zsh ARGS...: run zsh with an empty environment and a minimal PATH.
clean_zsh() {
  env -i HOME="$HOME" PATH=/usr/bin:/bin TERM=dumb zsh "$@"
}
