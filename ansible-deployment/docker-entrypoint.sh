#!/bin/bash
set -e

# Read Docker secrets and export as environment variables
if [ -f /run/secrets/db_password ]; then
    export DB_PASSWORD=$(cat /run/secrets/db_password)
fi

if [ -f /run/secrets/secret_key ]; then
    export SECRET_KEY=$(cat /run/secrets/secret_key)
fi

# Execute the main command
exec "$@"
