#!/bin/sh
set -eu
umask 077
cd "$(dirname "$0")/.."

# Refuse to replace credentials for an existing database.
if [ -e .secrets ]; then
    echo "The .secrets directory already exists. No passwords were changed." >&2
    exit 1
fi

command -v openssl >/dev/null
mkdir -m 700 .secrets
for role in admin app migrator; do
    file=".secrets/db_$role"
    openssl rand -hex 32 > "$file"
    # Compose bind-mounts files into services with different UIDs.
    # The private parent directory restricts host access.
    chmod 444 "$file"
done
