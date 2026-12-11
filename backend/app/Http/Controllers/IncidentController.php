<?php

namespace App\Http\Controllers;

use App\Models\Incident;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class IncidentController extends Controller
{
    private const IMPACT_LEVELS = ['bajo', 'medio', 'alto', 'critico'];

    private const STATES = ['abierto', 'en_progreso', 'resuelto', 'cerrado'];

    public function index()
    {
        return Incident::query()
            ->with('reportadoPor:id,name')
            ->latest('fecha')
            ->get();
    }

    public function store(Request $request)
    {
        $data = $request->validate([
            'tipo' => ['required', Rule::in(['informatica', 'maquinaria'])],
            'servicio_afectado' => ['required', 'string', 'max:160'],
            'fecha' => ['required', 'date'],
            'categoria' => ['required', 'string', 'max:100'],
            'descripcion' => ['required', 'string', 'max:3000'],
            'impacto' => ['required', Rule::in(self::IMPACT_LEVELS)],
            'urgencia' => ['required', Rule::in(self::IMPACT_LEVELS)],
            'responsable' => ['nullable', 'string', 'max:160'],
        ]);

        $incident = Incident::create([
            ...$data,
            'prioridad' => $this->priority($data['impacto'], $data['urgencia']),
            'estado' => 'abierto',
            'reportado_por_id' => $request->user()->id,
        ]);

        return response()->json($incident->load('reportadoPor:id,name'), 201);
    }

    public function update(Request $request, Incident $incident)
    {
        $data = $request->validate([
            'estado' => ['sometimes', Rule::in(self::STATES)],
            'resolucion' => ['nullable', 'string', 'max:3000'],
            'responsable' => ['sometimes', 'nullable', 'string', 'max:160'],
            'impacto' => ['sometimes', Rule::in(self::IMPACT_LEVELS)],
            'urgencia' => ['sometimes', Rule::in(self::IMPACT_LEVELS)],
        ]);

        $impact = $data['impacto'] ?? $incident->impacto;
        $urgency = $data['urgencia'] ?? $incident->urgencia;
        $state = $data['estado'] ?? $incident->estado;
        $resolution = $data['resolucion'] ?? $incident->resolucion;

        if (in_array($state, ['resuelto', 'cerrado'], true) && blank($resolution)) {
            return response()->json([
                'message' => 'Describe la resolución antes de cerrar el incidente.',
                'errors' => ['resolucion' => ['La resolución es obligatoria para cerrar el incidente.']],
            ], 422);
        }

        $incident->fill($data);
        $incident->prioridad = $this->priority($impact, $urgency);
        $incident->save();

        return response()->json($incident->fresh()->load('reportadoPor:id,name'));
    }

    private function priority(string $impact, string $urgency): string
    {
        $rank = array_flip(self::IMPACT_LEVELS);
        $impactRank = $rank[$impact];
        $urgencyRank = $rank[$urgency];

        if ($impactRank === 3 || $urgencyRank === 3 || ($impactRank === 2 && $urgencyRank === 2)) {
            return 'critico';
        }

        if ($impactRank === 2 || $urgencyRank === 2) {
            return 'alto';
        }

        if ($impactRank === 1 || $urgencyRank === 1) {
            return 'medio';
        }

        return 'bajo';
    }
}
