# Show the recipes.
default:
    @just --list

# Format the files.
fmt:
    prettier --write .

# Check the format, the shell scripts, and the private data.
lint:
    prettier --check .
    shellcheck $(ls bootstrap.sh scripts/*.sh home/.local/bin/dots 2>/dev/null)
    bash scripts/check-private.sh

# Run the tests.
test:
    bats tests

# Make the symlinks in $HOME.
link *args:
    home/.local/bin/dots link {{ args }}

# Diagnose the setup of this machine.
doctor:
    home/.local/bin/dots doctor

# Bring this machine up to date with the repository.
update *args:
    home/.local/bin/dots update {{ args }}
