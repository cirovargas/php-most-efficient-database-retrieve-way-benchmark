#!/usr/bin/env bash
set -euo pipefail

RESULTS_FILE="${1:-benchmark_results.txt}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
README="$ROOT_DIR/README.md"

extract() {
    local label="$1"
    local field="$2"
    awk "/^%%% ${label} %%%$/{found=1; next} found && /^%%% /{exit} found{print}" "$RESULTS_FILE" \
        | (grep "$field" || true) | head -1 | awk -F':' '{print $2}' | xargs
}

val() { echo "${1:-OOM}"; }

PDO_TIME=$(extract "PDO"           "Time elapsed:")
PDO_PEAK=$(extract "PDO"           "Peak memory:")
PDO_ROWS=$(extract "PDO"           "Rows fetched:")

PCM_TIME=$(extract "PDO_CLASS_MAP"     "Time elapsed:")
PCM_PEAK=$(extract "PDO_CLASS_MAP"     "Peak memory:")
PCM_ROWS=$(extract "PDO_CLASS_MAP"     "Rows fetched:")

SYM_TIME=$(extract "Symfony"       "Time elapsed:")
SYM_PEAK=$(extract "Symfony"       "Peak memory:")
SYM_ROWS=$(extract "Symfony"       "Rows fetched:")

LAR_TIME=$(extract "Laravel"       "Time elapsed:")
LAR_PEAK=$(extract "Laravel"       "Peak memory:")
LAR_ROWS=$(extract "Laravel"       "Rows fetched:")

PFA_TIME=$(extract "PDO_FETCHALL"  "Time elapsed:")
PFA_PEAK=$(extract "PDO_FETCHALL"  "Peak memory:")
PFA_ROWS=$(extract "PDO_FETCHALL"  "Rows fetched:")

PCA_TIME=$(extract "PDO_CLASS_ALL" "Time elapsed:")
PCA_PEAK=$(extract "PDO_CLASS_ALL" "Peak memory:")
PCA_ROWS=$(extract "PDO_CLASS_ALL" "Rows fetched:")

POJ_TIME=$(extract "PDO_OBJ"      "Time elapsed:")
POJ_PEAK=$(extract "PDO_OBJ"      "Peak memory:")
POJ_ROWS=$(extract "PDO_OBJ"      "Rows fetched:")

POA_TIME=$(extract "PDO_OBJ_ALL"  "Time elapsed:")
POA_PEAK=$(extract "PDO_OBJ_ALL"  "Peak memory:")
POA_ROWS=$(extract "PDO_OBJ_ALL"  "Rows fetched:")

SFA_TIME=$(extract "Symfony_ALL"   "Time elapsed:")
SFA_PEAK=$(extract "Symfony_ALL"   "Peak memory:")
SFA_ROWS=$(extract "Symfony_ALL"   "Rows fetched:")

LFA_TIME=$(extract "Laravel_ALL"   "Time elapsed:")
LFA_PEAK=$(extract "Laravel_ALL"   "Peak memory:")
LFA_ROWS=$(extract "Laravel_ALL"   "Rows fetched:")

cat > "$README" <<EOF
# PHP Database Fetch Benchmark — 10 Million Rows

This project measures the time and memory required to fetch 10 million rows from a
PostgreSQL database using three different PHP approaches, in two modes each:
**streaming** (one row at a time) and **fetch-all** (entire result set loaded into memory at once).

## Architecture

| Container | Language / Framework | Streaming strategy | Fetch-all strategy |
|-----------|---------------------|--------------------|--------------------|
| \`pdo_benchmark\` | Pure PHP + PDO | \`fetch()\` — FETCH_ASSOC | \`fetchAll()\` — FETCH_ASSOC |
| \`pdo_benchmark\` | Pure PHP + PDO | \`fetch()\` — FETCH_OBJ   | \`fetchAll()\` — FETCH_OBJ   |
| \`pdo_benchmark\` | Pure PHP + PDO | —                        | \`fetchAll()\` — FETCH_CLASS |
| \`symfony_benchmark\` | Symfony 8 + Doctrine ORM | \`toIterable()\` + \`detach()\` | \`getResult()\` |
| \`laravel_benchmark\` | Laravel 11 + Eloquent | \`cursor()\` — LazyCollection | \`get()\` — Collection |

## Infrastructure

- **Database:** PostgreSQL 18
- **PHP:** 8.5-cli-alpine
- **Table:** \`records\` — 10,000,000 rows, 7 columns (\`id\`, \`name\`, \`email\`, \`age\`, \`score\`, \`active\`, \`created_at\`)

## Results

| Approach | Mode | Rows Fetched | Time | Peak Memory |
|----------|------|-------------|------|-------------|
| **Pure PDO** (FETCH_ASSOC) | fetch-all | $(val "$PFA_ROWS") | $(val "$PFA_TIME") | $(val "$PFA_PEAK") |
| **Pure PDO** (FETCH_CLASS) | fetch-all | $(val "$PCA_ROWS") | $(val "$PCA_TIME") | $(val "$PCA_PEAK") |
| **Pure PDO** (FETCH_OBJ)   | fetch-all | $(val "$POA_ROWS") | $(val "$POA_TIME") | $(val "$POA_PEAK") |
| **Symfony + Doctrine ORM** | fetch-all | $(val "$SFA_ROWS") | $(val "$SFA_TIME") | $(val "$SFA_PEAK") |
| **Laravel + Eloquent** | fetch-all | $(val "$LFA_ROWS") | $(val "$LFA_TIME") | $(val "$LFA_PEAK") |
| **Pure PDO** (FETCH_ASSOC) | streaming | $(val "$PDO_ROWS") | $(val "$PDO_TIME") | $(val "$PDO_PEAK") |
| **Pure PDO** (FETCH_CLASS) | streaming | $(val "$PCM_ROWS") | $(val "$PCM_TIME") | $(val "$PCM_PEAK") |
| **Pure PDO** (FETCH_OBJ)   | streaming | $(val "$POJ_ROWS") | $(val "$POJ_TIME") | $(val "$POJ_PEAK") |
| **Symfony + Doctrine ORM** | streaming | $(val "$SYM_ROWS") | $(val "$SYM_TIME") | $(val "$SYM_PEAK") |
| **Laravel + Eloquent** | streaming | $(val "$LAR_ROWS") | $(val "$LAR_TIME") | $(val "$LAR_PEAK") |

> Results measured inside Docker containers. Hardware and Docker resource limits affect numbers.
> Fetch-all benchmarks run with \`memory_limit=-1\`; OOM means the OS killed the process before completion.

## Key Takeaways

### Streaming vs Fetch-all

Streaming approaches keep memory flat regardless of result set size:
- PDO cursor: ~2 MB constant
- Doctrine ORM with \`detach()\`: ~28 MB (framework bootstrap only)
- Eloquent with \`cursor()\`: ~28 MB (framework bootstrap only)

Fetch-all loads the entire result set into memory before iterating:
- PDO \`fetchAll()\` FETCH_ASSOC requires ~5.5 GB for 10 M rows
- PDO \`fetchAll()\` FETCH_CLASS requires ~3.3 GB (typed objects are more compact than hash maps)
- Doctrine ORM \`getResult()\` is killed by the OS OOM killer before completing
- Eloquent \`get()\` requires ~14.5 GB (full model hydration overhead)

### Streaming approach comparison

- **Pure PDO** — fastest and lowest memory. No ORM overhead, direct RDBMS cursor.
- **Symfony + Doctrine ORM** — \`toIterable()\` streams one hydrated entity at a time; the Doctrine
  UnitOfWork pipeline adds per-row cost. \`detach()\` after each row keeps the identity map flat.
- **Laravel + Eloquent** — \`cursor()\` streams one model at a time but fires attribute casts,
  accessor resolution, and model events on every single row.

## How to Run

### Prerequisites

- Docker + Docker Compose v2

### 1. Clone / enter the project

\`\`\`bash
cd php-database-fetch
\`\`\`

### 2. Run everything in one command

\`\`\`bash
chmod +x run_benchmarks.sh generate_readme.sh
./run_benchmarks.sh
\`\`\`

This will:
1. Start PostgreSQL
2. Populate the \`records\` table with 10 million rows
3. Build the three PHP benchmark containers
4. Run all streaming and fetch-all benchmarks in each container
5. Regenerate this README with the result table

### 3. Run individual benchmarks

\`\`\`bash
# PDO — streaming
docker exec pdo_benchmark php /app/fetch.php

# PDO — fetch-all (memory_limit=-1 required for 10 M rows)
docker exec pdo_benchmark php -d memory_limit=-1 /app/fetch_all.php
docker exec pdo_benchmark php -d memory_limit=-1 /app/fetch_class_all.php

# Symfony + Doctrine ORM
docker exec symfony_benchmark php bin/console benchmark:fetch
docker exec symfony_benchmark php -d memory_limit=-1 bin/console benchmark:fetch-all

# Laravel + Eloquent
docker exec laravel_benchmark php artisan benchmark:fetch
docker exec laravel_benchmark php -d memory_limit=-1 artisan benchmark:fetch-all
\`\`\`

### 4. Tear down

\`\`\`bash
docker compose down -v
\`\`\`

## Project Structure

\`\`\`
php-database-fetch/
├── docker-compose.yml
├── run_benchmarks.sh        # One-shot: seed + build + run all benchmarks + README
├── generate_readme.sh       # Parses results and writes README.md
├── setup/
│   ├── Dockerfile
│   ├── populate.sql         # Creates & seeds records table (10M rows)
│   └── entrypoint.sh
├── pdo/
│   ├── Dockerfile           # php:8.5-cli-alpine + pdo_pgsql
│   ├── fetch.php            # Streaming  — FETCH_ASSOC, one array per row
│   ├── fetch_obj.php        # Streaming  — FETCH_OBJ, one stdClass per row
│   ├── fetch_class.php      # Streaming  — FETCH_CLASS, one typed object per row
│   ├── fetch_all.php        # Fetch-all  — FETCH_ASSOC, full result set in memory
│   ├── fetch_obj_all.php    # Fetch-all  — FETCH_OBJ, full stdClass array in memory
│   └── fetch_class_all.php  # Fetch-all  — FETCH_CLASS, full object array in memory
├── symfony/
│   ├── Dockerfile
│   └── src/
│       ├── Entity/
│       │   └── Record.php                  # Doctrine ORM entity
│       └── Command/
│           ├── FetchRecordsCommand.php     # benchmark:fetch     — streaming toIterable()
│           └── FetchAllRecordsCommand.php  # benchmark:fetch-all — getResult() all in memory
└── laravel/
    ├── Dockerfile
    ├── app/Models/
    │   └── Record.php
    └── app/Console/Commands/
        ├── FetchRecordsCommand.php     # benchmark:fetch     — streaming cursor()
        └── FetchAllRecordsCommand.php  # benchmark:fetch-all — get() all in memory
\`\`\`
EOF

echo "README.md written to $README"
