# shellcheck shell=bash
# Shared functions for dots and bootstrap.sh. Source this file; do not run it.
# It must work with bash 3.2 (the bash of macOS).

# DOTS_REPO: the absolute path of the repository. An existing value wins.
DOTS_REPO="${DOTS_REPO:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)}"
export DOTS_REPO

DOTS_DRY_RUN="${DOTS_DRY_RUN:-0}"
DOTS_ARGS=()

# dots_os: print "darwin" or "linux". DOTS_OS wins over the detected OS.
dots_os() {
  if [ -n "${DOTS_OS:-}" ]; then
    printf '%s\n' "$DOTS_OS"
    return
  fi
  case "$(uname -s)" in
    Darwin) printf 'darwin\n' ;;
    *) printf 'linux\n' ;;
  esac
}

# dots_parse_flags ARGS...: set DOTS_DRY_RUN=1 for -n or --dry-run, and put
# the other arguments in the DOTS_ARGS array.
dots_parse_flags() {
  DOTS_ARGS=()
  local arg
  for arg in "$@"; do
    case "$arg" in
      -n | --dry-run) DOTS_DRY_RUN=1 ;;
      *) DOTS_ARGS+=("$arg") ;;
    esac
  done
  export DOTS_DRY_RUN
}

# dots_no_args NAME: exit 2 if DOTS_ARGS has an argument, so that a typo
# (for example --dryrun) never runs for real.
dots_no_args() {
  if [ "${#DOTS_ARGS[@]}" -gt 0 ]; then
    printf '%s: unknown option: %s\n' "$1" "${DOTS_ARGS[0]}" >&2
    exit 2
  fi
}

# dots_log TAG TEXT...: print one line: the tag in 7 columns, then the text.
dots_log() {
  local tag="$1"
  shift
  printf '%-7s %s\n' "$tag" "$*"
}

# dots_run CMD...: in a dry run, print the command; else run it.
dots_run() {
  if [ "$DOTS_DRY_RUN" = 1 ]; then
    dots_log would "$*"
  else
    "$@"
  fi
}

# dots_home_files: print the absolute path of each file in home/, one per
# line, sorted. In a Git clone, it lists only files that Git tracks or does not
# ignore, so .DS_Store and Vim swap files are not config files.
dots_home_files() {
  if git -C "$DOTS_REPO" rev-parse --git-dir >/dev/null 2>&1; then
    local rel
    while IFS= read -r rel; do
      if [ -e "$DOTS_REPO/$rel" ] || [ -L "$DOTS_REPO/$rel" ]; then
        printf '%s/%s\n' "$DOTS_REPO" "$rel"
      fi
    done < <(git -C "$DOTS_REPO" ls-files --cached --others --exclude-standard -- home | LC_ALL=C sort -u)
  else
    find "$DOTS_REPO/home" \( -type f -o -type l \) | LC_ALL=C sort
  fi
}

# dots_vim_plugins: print the path of the Vim plugin list. DOTS_VIM_PLUGINS
# changes it (for tests).
dots_vim_plugins() {
  printf '%s\n' "${DOTS_VIM_PLUGINS:-$DOTS_REPO/vim-plugins.txt}"
}

# dots_backup_root: print a new backup folder path, with the time of the call.
dots_backup_root() {
  printf '%s/.dotfiles-backup/%s\n' "$HOME" "$(date +%Y%m%d-%H%M%S)"
}

# dots_is_vim_conf DIR: true if DIR is a Git clone of the old vim-conf
# repository (its origin URL contains "vim-conf").
dots_is_vim_conf() {
  [ -d "$1" ] || return 1
  case "$(git -C "$1" remote get-url origin 2>/dev/null || true)" in
    *vim-conf*) return 0 ;;
    *) return 1 ;;
  esac
}

# dots_brewfiles: print the Brewfiles of the current OS, one per line.
dots_brewfiles() {
  printf '%s\n' "$DOTS_REPO/Brewfile"
  if [ "$(dots_os)" = darwin ]; then
    printf '%s\n' "$DOTS_REPO/Brewfile.macos"
  fi
}
