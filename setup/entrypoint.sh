#!/bin/bash
set -e

echo "=== Running database setup ==="
echo "Connecting to PostgreSQL at $PGHOST:$PGPORT..."

psql -v ON_ERROR_STOP=1 \
     --host="$PGHOST" \
     --port="$PGPORT" \
     --username="$PGUSER" \
     --dbname="$PGDATABASE" \
     --file="/populate.sql"

echo "=== Setup complete ==="
