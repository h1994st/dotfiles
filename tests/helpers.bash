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
  git init -q "$DOTS_REPO"
}
