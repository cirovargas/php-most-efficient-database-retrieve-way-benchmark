<?php

declare(strict_types=1);

class Record
{
    public int $id;
    public string $name;
    public string $email;
    public int $age;
    public float $score;
    public bool $active;
    public string $created_at;


    public function getActive()
    {
        return $this->active;
    }
}

$host = getenv('DB_HOST') ?: 'postgres';
$port = getenv('DB_PORT') ?: '5432';
$name = getenv('DB_NAME') ?: 'benchmark';
$user = getenv('DB_USER') ?: 'benchmark';
$pass = getenv('DB_PASS') ?: 'benchmark';

$dsn = "pgsql:host=$host;port=$port;dbname=$name";

echo "=== PDO Benchmark (FETCH_CLASS) ===" . PHP_EOL;
echo "Connecting to $dsn..." . PHP_EOL;

try {
    $pdo = new PDO($dsn, $user, $pass, [
        PDO::ATTR_ERRMODE          => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_EMULATE_PREPARES => false,
    ]);
} catch (PDOException $e) {
    echo "Connection failed: " . $e->getMessage() . PHP_EOL;
    exit(1);
}

echo "Connected." . PHP_EOL;
echo PHP_EOL;

$startTime   = hrtime(true);
$startMemory = memory_get_usage(true);

$stmt = $pdo->query('SELECT id, name, email, age, score, active, created_at FROM records ORDER BY id');
$stmt->setFetchMode(PDO::FETCH_CLASS, Record::class);

$count         = 0;
$processedRows = 0;

while ($row = $stmt->fetch()) {
    $count++;
    $processedRows += (int) $row->getActive();
}

$stmt->closeCursor();

$endTime    = hrtime(true);
$endMemory  = memory_get_usage(true);
$peakMemory = memory_get_peak_usage(true);

$elapsedMs  = ($endTime - $startTime) / 1_000_000;
$usedMemory = $endMemory - $startMemory;

echo "=== Results ===" . PHP_EOL;
echo "Rows fetched:       " . number_format($count) . PHP_EOL;
echo "Active rows:        " . number_format($processedRows) . PHP_EOL;
echo "Time elapsed:       " . number_format($elapsedMs / 1000, 3) . " seconds" . PHP_EOL;
echo "Time elapsed (ms):  " . number_format($elapsedMs, 2) . " ms" . PHP_EOL;
echo "Memory used:        " . formatBytes($usedMemory) . PHP_EOL;
echo "Peak memory:        " . formatBytes($peakMemory) . PHP_EOL;

function formatBytes(int $bytes): string
{
    if ($bytes < 0) {
        return '-' . formatBytes(-$bytes);
    }
    $units = ['B', 'KB', 'MB', 'GB'];
    $i = 0;
    while ($bytes >= 1024 && $i < count($units) - 1) {
        $bytes /= 1024;
        $i++;
    }
    return round($bytes, 2) . ' ' . $units[$i];
}
