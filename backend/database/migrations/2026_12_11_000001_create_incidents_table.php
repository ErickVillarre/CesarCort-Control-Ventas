<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('incidentes', function (Blueprint $table) {
            $table->id();
            $table->string('tipo', 20);
            $table->string('servicio_afectado', 160);
            $table->dateTime('fecha');
            $table->string('categoria', 100);
            $table->text('descripcion');
            $table->string('impacto', 20);
            $table->string('urgencia', 20);
            $table->string('prioridad', 20);
            $table->string('responsable', 160)->nullable();
            $table->string('estado', 20)->default('abierto');
            $table->text('resolucion')->nullable();
            $table->foreignId('reportado_por_id')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
            $table->index(['tipo', 'estado', 'prioridad']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('incidentes');
    }
};
