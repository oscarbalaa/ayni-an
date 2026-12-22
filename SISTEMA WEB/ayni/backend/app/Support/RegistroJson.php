<?php

namespace App\Support;

use Monolog\Formatter\JsonFormatter;
use Monolog\LogRecord;

/** Registro en JSON con los mismos campos que los otros servicios */
class RegistroJson extends JsonFormatter
{
    public function format(LogRecord $record): string
    {
        $n = $this->normalizeRecord($record);

        return $this->toJson(['severity' => $record->level->getName(), 'message' => $record->message, 'time' => $record->datetime->format('c')] + ($n['context'] ?? []), true)."\n";
    }
}
