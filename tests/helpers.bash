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
