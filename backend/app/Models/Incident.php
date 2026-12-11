<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Incident extends Model
{
    protected $table = 'incidentes';

    protected $fillable = [
        'tipo',
        'servicio_afectado',
        'fecha',
        'categoria',
        'descripcion',
        'impacto',
        'urgencia',
        'prioridad',
        'responsable',
        'estado',
        'resolucion',
        'reportado_por_id',
    ];

    protected function casts(): array
    {
        return [
            'fecha' => 'datetime',
        ];
    }

    public function reportadoPor(): BelongsTo
    {
        return $this->belongsTo(User::class, 'reportado_por_id');
    }
}
