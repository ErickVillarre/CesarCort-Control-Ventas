<?php

namespace Tests\Feature;

use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class IncidentWorkflowTest extends TestCase
{
    use RefreshDatabase;

    public function test_health_check_confirms_database_without_disclosing_configuration(): void
    {
        $this->getJson('/api/health')
            ->assertOk()
            ->assertExactJson(['status' => 'ok', 'database' => 'ok']);
    }

    public function test_public_routes_are_reachable_and_public_request_is_validated(): void
    {
        $this->get('/login')->assertOk();
        $this->postJson('/api/public/solicitudes', [
            'nombre' => 'Solicitud demo',
            'telefono' => '999000111',
            'producto' => 'Tablero sintético',
            'cantidad_aproximada' => 2,
        ])->assertCreated()->assertJsonPath('estado', 'pendiente');

        $this->postJson('/api/public/solicitudes', [
            'nombre' => 'Solicitud inválida',
            'telefono' => '999000111',
            'cantidad_aproximada' => 0,
        ])->assertUnprocessable();
    }

    public function test_incident_routes_require_an_authorized_role_and_derive_priority(): void
    {
        $seller = $this->userWithPermissions('vendedor', []);
        $manager = $this->userWithPermissions('gerente', ['incidentes.ver', 'incidentes.crear', 'incidentes.editar']);

        $this->getJson('/api/incidentes')->assertUnauthorized();

        Sanctum::actingAs($seller);
        $this->getJson('/api/incidentes')->assertForbidden();
        $this->postJson('/api/incidentes', $this->incidentData())->assertForbidden();

        Sanctum::actingAs($manager);
        $created = $this->postJson('/api/incidentes', [
            ...$this->incidentData(),
            'prioridad' => 'bajo',
        ])->assertCreated()
            ->assertJsonPath('tipo', 'informatica')
            ->assertJsonPath('prioridad', 'alto')
            ->assertJsonPath('estado', 'abierto');

        $incidentId = $created->json('id');
        $this->assertDatabaseHas('incidentes', [
            'id' => $incidentId,
            'servicio_afectado' => 'API de ventas',
            'impacto' => 'alto',
            'urgencia' => 'medio',
            'prioridad' => 'alto',
            'responsable' => 'Soporte TI',
            'reportado_por_id' => $manager->id,
        ]);

        $this->getJson('/api/incidentes')->assertOk()->assertJsonCount(1);
        $this->patchJson("/api/incidentes/{$incidentId}", ['estado' => 'resuelto'])
            ->assertUnprocessable();

        $this->patchJson("/api/incidentes/{$incidentId}", [
            'estado' => 'resuelto',
            'resolucion' => 'Se reinició el servicio y se validó el flujo de consulta.',
        ])->assertOk()->assertJsonPath('estado', 'resuelto');

        $this->assertDatabaseHas('incidentes', [
            'id' => $incidentId,
            'estado' => 'resuelto',
            'resolucion' => 'Se reinició el servicio y se validó el flujo de consulta.',
        ]);
    }

    public function test_machine_failure_is_separate_and_low_priority_requires_low_impact_and_urgency(): void
    {
        $manager = $this->userWithPermissions('gerente', ['incidentes.ver', 'incidentes.crear']);
        Sanctum::actingAs($manager);

        $this->postJson('/api/incidentes', $this->incidentData([
            'tipo' => 'maquinaria',
            'servicio_afectado' => 'Canteadora industrial 1',
            'categoria' => 'Mecánica',
            'impacto' => 'bajo',
            'urgencia' => 'bajo',
        ]))->assertCreated()
            ->assertJsonPath('tipo', 'maquinaria')
            ->assertJsonPath('prioridad', 'bajo');

        $this->getJson('/api/incidentes')->assertOk()->assertJsonCount(1);
        $this->assertDatabaseHas('incidentes', [
            'tipo' => 'maquinaria',
            'servicio_afectado' => 'Canteadora industrial 1',
            'prioridad' => 'bajo',
        ]);
    }

    private function userWithPermissions(string $roleName, array $permissions): User
    {
        $role = Role::firstOrCreate(['name' => $roleName], ['label' => ucfirst($roleName)]);
        foreach ($permissions as $name) {
            $permission = Permission::firstOrCreate(['name' => $name], [
                'label' => $name,
                'category' => 'Operaciones',
            ]);
            $role->permissions()->syncWithoutDetaching($permission->id);
        }

        return User::factory()->create([
            'role_id' => $role->id,
            'rol' => $roleName,
            'is_active' => true,
        ]);
    }

    private function incidentData(array $overrides = []): array
    {
        return array_replace([
            'tipo' => 'informatica',
            'servicio_afectado' => 'API de ventas',
            'fecha' => '2026-12-11T10:30:00Z',
            'categoria' => 'Disponibilidad',
            'descripcion' => 'El endpoint de consultas responde con latencia elevada.',
            'impacto' => 'alto',
            'urgencia' => 'medio',
            'responsable' => 'Soporte TI',
        ], $overrides);
    }
}
