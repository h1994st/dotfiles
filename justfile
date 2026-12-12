# Show the recipes.
default:
    @just --list

# Format the files.
fmt:
    prettier --write .

# Check the format of the files.
lint:
    prettier --check .
