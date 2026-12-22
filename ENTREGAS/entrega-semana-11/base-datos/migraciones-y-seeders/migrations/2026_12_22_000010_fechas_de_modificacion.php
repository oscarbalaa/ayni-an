<?php

use App\Database\Migracion;
use Illuminate\Support\Facades\DB;

// PostgreSQL no tiene ON UPDATE CURRENT_TIMESTAMP: un disparador marca updated_at si nadie lo puso a mano
return new class extends Migracion
{
    public function up(): void
    {
        DB::statement(<<<'SQL'
            CREATE OR REPLACE FUNCTION fn_marcar_updated_at() RETURNS trigger AS $$
            BEGIN
                IF NEW.updated_at IS NOT DISTINCT FROM OLD.updated_at THEN
                    NEW.updated_at := CURRENT_TIMESTAMP;
                END IF;
                RETURN NEW;
            END;
            $$ LANGUAGE plpgsql
            SQL);
        foreach ($this->tablas() as $tabla) {
            $this->marcarModificacion($tabla);
        }
    }

    public function down(): void
    {
        DB::statement('DROP FUNCTION IF EXISTS fn_marcar_updated_at() CASCADE');
    }

    private function tablas(): array
    {
        return array_column(DB::select("SELECT table_name FROM information_schema.columns WHERE table_schema = current_schema() AND column_name = 'updated_at' AND table_name <> 'personal_access_tokens'"), 'table_name');
    }
};
