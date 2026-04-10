#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RESULTS_FILE="$ROOT_DIR/benchmark_results.txt"

echo "=================================================="
echo "  PHP Database Fetch Benchmark — 10M rows"
echo "=================================================="
echo ""

echo "[1/4] Building containers..."
docker compose -f "$ROOT_DIR/docker-compose.yml" build
echo ""

echo "[2/4] Starting stack (PostgreSQL 18 + seeder + benchmark containers)..."
docker compose -f "$ROOT_DIR/docker-compose.yml" up -d postgres
echo "Waiting for PostgreSQL to be healthy..."
until docker inspect db_benchmark --format='{{.State.Health.Status}}' 2>/dev/null | grep -q healthy; do
    sleep 2
done
echo "PostgreSQL 18 is ready."

echo "Seeding 10M rows (skips if already populated)..."
docker compose -f "$ROOT_DIR/docker-compose.yml" run --rm setup

docker compose -f "$ROOT_DIR/docker-compose.yml" up -d symfony laravel pdo
echo "All containers running."
echo ""

echo "[3/4] Running benchmarks..."
echo ""

: > "$RESULTS_FILE"

run_benchmark() {
    local label="$1"
    local container="$2"
    local command="$3"

    echo "──────────────────────────────────────────────────"
    echo "  $label"
    echo "──────────────────────────────────────────────────"
    echo "%%% $label %%%" >> "$RESULTS_FILE"
    docker exec "$container" sh -c "$command" 2>&1 | tee -a "$RESULTS_FILE" || true
    echo "" | tee -a "$RESULTS_FILE"
}

run_benchmark "PDO"             "pdo_benchmark"      "php /app/fetch.php"
run_benchmark "PDO_CLASS_MAP"   "pdo_benchmark"      "php /app/fetch_class.php"
run_benchmark "PDO_OBJ"         "pdo_benchmark"      "php /app/fetch_obj.php"
run_benchmark "Symfony"         "symfony_benchmark"  "php bin/console benchmark:fetch"
run_benchmark "Laravel"         "laravel_benchmark"  "php artisan benchmark:fetch"
run_benchmark "PDO_FETCHALL"    "pdo_benchmark"      "php -d memory_limit=-1 /app/fetch_all.php"
run_benchmark "PDO_CLASS_ALL"   "pdo_benchmark"      "php -d memory_limit=-1 /app/fetch_class_all.php"
run_benchmark "PDO_OBJ_ALL"     "pdo_benchmark"      "php -d memory_limit=-1 /app/fetch_obj_all.php"
run_benchmark "Symfony_ALL"     "symfony_benchmark"  "php -d memory_limit=-1 bin/console benchmark:fetch-all"
run_benchmark "Laravel_ALL"     "laravel_benchmark"  "php -d memory_limit=-1 artisan benchmark:fetch-all"

echo "──────────────────────────────────────────────────"
echo "Raw results saved to: $RESULTS_FILE"
echo ""

echo "[4/4] Generating README.md..."
"$ROOT_DIR/generate_readme.sh" "$RESULTS_FILE"

echo ""
echo "Done! See README.md for the comparison table."
