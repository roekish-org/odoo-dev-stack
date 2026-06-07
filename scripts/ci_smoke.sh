#!/usr/bin/env bash
# Install/upgrade smoke test for every custom addon under addons/.
#
# Spins up the Dockerised Postgres from docker-compose.yml, then installs ALL
# custom modules into a throwaway database with tests enabled. Fails the build
# if any module fails to install/upgrade or any test fails. This is what CI
# runs on every push; you can also run it locally with `make ci-smoke`.
#
# Source of truth for pass/fail is Odoo's exit code (it returns non-zero on a
# module load error or a failed test). We additionally scan the log for
# Traceback/CRITICAL as a belt-and-braces guard.
set -euo pipefail

cd "$(dirname "$0")/.."

DB="${SMOKE_DB:-ci_smoke}"
COMPOSE="docker compose"

# CI (and a fresh clone) won't have a .env; compose needs one for substitution.
[ -f .env ] || cp .env.example .env

# Discover modules: any directory directly under addons/ with a manifest.
# Portable across GNU/BSD find (no -printf) and bash 3.2 (no mapfile).
modules=""
test_tags=""
count=0
while IFS= read -r d; do
  [ -n "$d" ] || continue
  m="$(basename "$d")"
  modules+="${modules:+,}$m"
  # `/module` scopes --test-enable to OUR module's tests only, so we don't run
  # (and fail on) Odoo core's full test suite in this minimal CI image.
  test_tags+="${test_tags:+,}/$m"
  count=$((count + 1))
done < <(find addons -mindepth 2 -maxdepth 2 -name '__manifest__.py' -exec dirname {} \; | sort)

if [ "$count" -eq 0 ]; then
  echo ">> No custom modules found under addons/ — nothing to smoke. Passing."
  exit 0
fi
echo ">> Modules to install: ${modules}"

cleanup() {
  echo ">> Cleanup: dropping ${DB} and stopping the stack..."
  $COMPOSE exec -T db dropdb -U "${POSTGRES_USER:-odoo}" --if-exists "$DB" 2>/dev/null || true
  $COMPOSE down -v >/dev/null 2>&1 || true
}
trap cleanup EXIT

echo ">> Starting database..."
$COMPOSE up -d db

# Wait for the DB healthcheck to go green before touching Odoo.
echo ">> Waiting for database to become healthy..."
for _ in $(seq 1 30); do
  status="$($COMPOSE ps db --format '{{.Health}}' 2>/dev/null || echo '')"
  [ "$status" = "healthy" ] && break
  sleep 2
done

log="$(mktemp)"
echo ">> Installing modules into throwaway DB '${DB}' (tests scoped to: ${test_tags})..."
set +e
$COMPOSE run --rm odoo odoo \
  -d "$DB" \
  -i "$modules" \
  --test-enable \
  --test-tags "$test_tags" \
  --without-demo=all \
  --stop-after-init \
  --log-level=test 2>&1 | tee "$log"
odoo_rc="${PIPESTATUS[0]}"
set -e

if [ "$odoo_rc" -ne 0 ]; then
  echo ">> FAIL: Odoo exited with code ${odoo_rc} (module install or test failure)."
  exit 1
fi

# Belt-and-braces beyond the exit code: a traceback, a CRITICAL line, or a
# NON-zero failed/error count in the test summary ("0 failed, 0 error(s)" is OK).
if grep -Eq 'Traceback \(most recent call last\)|CRITICAL| [1-9][0-9]* (failed|error)' "$log"; then
  echo ">> FAIL: error/traceback detected in the Odoo log."
  exit 1
fi

echo ">> OK: all modules (${modules}) installed and tests passed."
