#!/usr/bin/env bash
# dots update [-n] [--all]: bring this machine up to date with the repository.
# Steps: git pull, link, brew, omz update, doctor. --all also runs brew upgrade.
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

dots_parse_flags "$@"
all=0
for arg in ${DOTS_ARGS[@]+"${DOTS_ARGS[@]}"}; do
  case "$arg" in
    --all) all=1 ;;
    *) printf 'dots update: unknown option: %s\n' "$arg" >&2; exit 2 ;;
  esac
done

dry_flag=()
[ "$DOTS_DRY_RUN" = 1 ] && dry_flag=(-n)
scripts="$DOTS_REPO/scripts"

# 1. Git
if [ -n "$(git -C "$DOTS_REPO" status --porcelain)" ]; then
  dots_log update "local changes in $DOTS_REPO; commit or stash them first"
  exit 1
fi
if ! git -C "$DOTS_REPO" rev-parse --abbrev-ref '@{u}' >/dev/null 2>&1; then
  dots_log update "no upstream branch in $DOTS_REPO"
  exit 1
fi

if [ "$DOTS_DRY_RUN" = 1 ]; then
  git -C "$DOTS_REPO" fetch -q
  count=0
  while IFS= read -r commit; do
    dots_log git "$commit"
    count=$((count + 1))
  done < <(git -C "$DOTS_REPO" log --oneline 'HEAD..@{u}')
  [ "$count" -eq 0 ] && dots_log git "no new commits"
  dots_log git "would pull $count new commits"
else
  if ! git -C "$DOTS_REPO" pull -q --ff-only; then
    dots_log update "git pull --ff-only failed; fix the repository, then run again"
    exit 1
  fi
  dots_log git "now at $(git -C "$DOTS_REPO" log --oneline -1)"
fi

# 2. Symlinks
bash "$scripts/link.sh" ${dry_flag[@]+"${dry_flag[@]}"}

# 3. Vim plugins (a failure does not stop the update; the doctor reports it)
bash "$scripts/vim.sh" ${dry_flag[@]+"${dry_flag[@]}"} ||
  dots_log vim "some plugins failed; see above"

# 4. Homebrew packages
brew_args=(${dry_flag[@]+"${dry_flag[@]}"})
[ "$all" = 1 ] && brew_args+=(--upgrade)
bash "$scripts/brew.sh" ${brew_args[@]+"${brew_args[@]}"}
if [ "$DOTS_DRY_RUN" = 1 ] && [ "$all" = 1 ]; then
  while IFS= read -r pkg; do
    dots_log brew "outdated: $pkg"
  done < <(brew outdated 2>/dev/null || true)
fi

# 5. oh-my-zsh (omz is a zsh function, so run it in an interactive zsh)
if command -v omz >/dev/null 2>&1; then
  dots_run omz update --unattended
else
  dots_run zsh -ic 'omz update --unattended'
fi

# 6. Doctor (its exit code is the exit code of update)
bash "$scripts/doctor.sh"
