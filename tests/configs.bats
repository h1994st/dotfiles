#!/usr/bin/env bats

load helpers

@test "tmux.conf has no /Volumes path" {
  run grep -c '/Volumes/' "$REPO_ROOT/home/.tmux.conf"
  [ "$output" = "0" ]
}
