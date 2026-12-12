#!/usr/bin/env bats

load helpers

setup() {
  DIR="$BATS_TEST_TMPDIR/home"
  mkdir -p "$DIR"
}

check() {
  bash "$REPO_ROOT/scripts/check-private.sh" "$@"
}

@test "clean dir passes" {
  printf 'export PATH=/home/linuxbrew/.linuxbrew/bin:$PATH\n' >"$DIR/f"
  run check "$DIR"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "users path fails" {
  printf 'cd /Users/someone/x\n' >"$DIR/f"
  run check "$DIR"
  [ "$status" -eq 1 ]
  [[ "$output" == *"/Users/"* ]] || false
}

@test "home path fails" {
  printf 'PATH=/home/someone/bin\n' >"$DIR/f"
  run check "$DIR"
  [ "$status" -eq 1 ]
}

@test "email fails" {
  printf 'email = a.b@example.com\n' >"$DIR/f"
  run check "$DIR"
  [ "$status" -eq 1 ]
}

@test "byCwd fails" {
  printf '"byCwd" : {}\n' >"$DIR/f"
  run check "$DIR"
  [ "$status" -eq 1 ]
}

@test "regex text is not a path" {
  printf '%s\n' '#{s|^/Users/[^/]+|~|:pane_current_path}' >"$DIR/f"
  run check "$DIR"
  [ "$status" -eq 0 ]
}

@test "repo home dir is clean" {
  run check
  [ "$status" -eq 0 ]
}

@test "hostname of this machine fails" {
  printf 'host %s here\n' "$(hostname -s)" >"$DIR/f"
  run check "$DIR"
  [ "$status" -eq 1 ]
  [[ "$output" == *"hostname"* ]] || false
}
