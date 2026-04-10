<?php

declare(strict_types=1);

namespace App\Console\Commands;

use App\Models\Record;
use Illuminate\Console\Command;

class FetchRecordsCommand extends Command
{
    protected $signature = 'benchmark:fetch';
    protected $description = 'Fetch all records from DB using Eloquent cursor and report performance';

    public function handle(): int
    {
        $this->line('=== Laravel + Eloquent Benchmark ===');
        $this->line('Strategy: Model::cursor() — Eloquent LazyCollection (PDO streaming)');
        $this->line('');

        $startTime   = hrtime(true);
        $startMemory = memory_get_usage(true);

        $count         = 0;
        $processedRows = 0;

        Record::orderBy('id')
            ->cursor()
            ->each(function (Record $record) use (&$count, &$processedRows): void {
                $count++;
                $processedRows += (int) $record->active;
            });

        $endTime    = hrtime(true);
        $endMemory  = memory_get_usage(true);
        $peakMemory = memory_get_peak_usage(true);

        $elapsedMs  = ($endTime - $startTime) / 1_000_000;
        $usedMemory = $endMemory - $startMemory;

        $this->line('=== Results ===');
        $this->line(sprintf('Rows fetched:       %s', number_format($count)));
        $this->line(sprintf('Active rows:        %s', number_format($processedRows)));
        $this->line(sprintf('Time elapsed:       %.3f seconds', $elapsedMs / 1000));
        $this->line(sprintf('Time elapsed (ms):  %.2f ms', $elapsedMs));
        $this->line(sprintf('Memory used:        %s', $this->formatBytes($usedMemory)));
        $this->line(sprintf('Peak memory:        %s', $this->formatBytes($peakMemory)));

        return self::SUCCESS;
    }

    private function formatBytes(int $bytes): string
    {
        if ($bytes < 0) {
            return '-' . $this->formatBytes(-$bytes);
        }
        $units = ['B', 'KB', 'MB', 'GB'];
        $i = 0;
        while ($bytes >= 1024 && $i < count($units) - 1) {
            $bytes /= 1024;
            $i++;
        }
        return round($bytes, 2) . ' ' . $units[$i];
    }
}
