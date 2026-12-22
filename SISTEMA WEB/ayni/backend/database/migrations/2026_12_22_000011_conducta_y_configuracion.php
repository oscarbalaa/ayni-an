<?php

use App\Database\Migracion;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// Unidades II y III: llamadas a Dirección, consumo de predicciones y datos del colegio que se ven en el portal
return new class extends Migracion
{
    public function up(): void
    {
        Schema::table('institucion', function (Blueprint $t) {
            $t->foreignId('logo_id')->nullable()->constrained('archivo')->nullOnDelete();
            $t->string('mision', 600)->nullable();
            $t->string('idioma', 2)->default('es')->comment('es, en o qu');
        });
        $this->check('institucion', 'ck_institucion_idioma', "idioma IN ({$this->valores(['es', 'en', 'qu'])})");

        Schema::create('llamada_direccion', function (Blueprint $t) {
            $t->comment('Veces que un estudiante fue llamado a Dirección');
            $t->id();
            $t->foreignId('matricula_id')->constrained('matricula');
            $t->foreignId('incidencia_id')->nullable()->constrained('incidencia')->nullOnDelete();
            $t->foreignId('registrado_por')->constrained('usuario');
            $t->date('fecha');
            $t->string('motivo', 300);
            $t->boolean('cita_apoderado')->default(false)->comment('Se citó al apoderado');
            $t->string('acuerdo', 400)->nullable();
            $this->fechas($t);
            $t->index(['matricula_id', 'fecha'], 'ix_llamada_matricula');
        });
        $this->marcarModificacion('llamada_direccion');

        Schema::create('uso_prediccion', function (Blueprint $t) {
            $t->comment('Una fila por estudiante y corte semanal evaluado con la IA: es lo que descuenta del plan');
            $t->foreignId('matricula_id')->constrained('matricula');
            $t->date('corte')->comment('Lunes de la semana evaluada');
            $t->timestamp('created_at')->useCurrent();
            $t->primary(['matricula_id', 'corte']);
            $t->index('corte', 'ix_uso_corte');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('uso_prediccion');
        Schema::dropIfExists('llamada_direccion');
        Schema::table('institucion', function (Blueprint $t) {
            $t->dropConstrainedForeignId('logo_id');
            $t->dropColumn(['mision', 'idioma']);
        });
    }
};
