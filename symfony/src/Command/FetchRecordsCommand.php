<?php

declare(strict_types=1);

namespace App\Command;

use App\Entity\Record;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Component\Console\Attribute\AsCommand;
use Symfony\Component\Console\Command\Command;
use Symfony\Component\Console\Input\InputInterface;
use Symfony\Component\Console\Output\OutputInterface;

#[AsCommand(name: 'benchmark:fetch', description: 'Fetch all records from DB and report performance')]
class FetchRecordsCommand extends Command
{
    public function __construct(private readonly EntityManagerInterface $entityManager)
    {
        parent::__construct();
    }

    protected function execute(InputInterface $input, OutputInterface $output): int
    {
        $output->writeln('=== Symfony + Doctrine ORM Benchmark ===');
        $output->writeln('Strategy: toIterable() — hydrated entity objects streamed via DQL');
        $output->writeln('');

        $startTime   = hrtime(true);
        $startMemory = memory_get_usage(true);

        $query = $this->entityManager
            ->getRepository(Record::class)
            ->createQueryBuilder('r')
            ->getQuery();

        $count         = 0;
        $processedRows = 0;

        foreach ($query->toIterable() as $record) {
            $count++;
            $processedRows += (int) $record->isActive();

            $this->entityManager->detach($record);
        }

        $endTime    = hrtime(true);
        $endMemory  = memory_get_usage(true);
        $peakMemory = memory_get_peak_usage(true);

        $elapsedMs  = ($endTime - $startTime) / 1_000_000;
        $usedMemory = $endMemory - $startMemory;

        $output->writeln('=== Results ===');
        $output->writeln(sprintf('Rows fetched:       %s', number_format($count)));
        $output->writeln(sprintf('Active rows:        %s', number_format($processedRows)));
        $output->writeln(sprintf('Time elapsed:       %.3f seconds', $elapsedMs / 1000));
        $output->writeln(sprintf('Time elapsed (ms):  %.2f ms', $elapsedMs));
        $output->writeln(sprintf('Memory used:        %s', $this->formatBytes($usedMemory)));
        $output->writeln(sprintf('Peak memory:        %s', $this->formatBytes($peakMemory)));

        return Command::SUCCESS;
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
