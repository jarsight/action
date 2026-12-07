#!/usr/bin/env bash
# Downloads OSV.dev's vulnerability data into the offline database. If the
# download fails but the cache restored an older copy, the scan goes on
# with it: Jarsight warns in the report when the database is old.
set -euo pipefail

if "$JARSIGHT" db update --db-dir "$DB_DIR" --ecosystem "$ECOSYSTEMS"; then
  exit 0
fi
if "$JARSIGHT" db status --db-dir "$DB_DIR" > /dev/null 2>&1; then
  echo "::warning title=Jarsight::Could not update the vulnerability database; using the cached copy."
  exit 0
fi
echo "::error title=Jarsight::Could not download the vulnerability database."
exit 1
