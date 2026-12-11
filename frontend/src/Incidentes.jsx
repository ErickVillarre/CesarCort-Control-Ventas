/* eslint-disable react-hooks/set-state-in-effect */
import { useCallback, useEffect, useMemo, useState } from "react";
import { AlertTriangle, Check, RefreshCw, Send } from "lucide-react";
import toast from "react-hot-toast";
import api from "./api/axios";

const levels = [
  ["bajo", "Bajo"],
  ["medio", "Medio"],
  ["alto", "Alto"],
  ["critico", "Crítico"],
];

const categories = {
  informatica: ["Disponibilidad", "Red", "Aplicación", "Equipo", "Seguridad", "Datos", "Otro"],
  maquinaria: ["Mecánica", "Eléctrica", "Calibración", "Seguridad", "Repuesto", "Otro"],
};

function localDateTime() {
  const date = new Date(Date.now() - new Date().getTimezoneOffset() * 60_000);
  return date.toISOString().slice(0, 16);
}

const blankForm = () => ({
  tipo: "informatica",
  servicio_afectado: "",
  fecha: localDateTime(),
  categoria: "Disponibilidad",
  descripcion: "",
  impacto: "medio",
  urgencia: "medio",
  responsable: "",
});

const priorityLabel = {
  bajo: "Baja",
  medio: "Media",
  alto: "Alta",
  critico: "Crítica",
};

const statusLabel = {
  abierto: "Abierto",
  en_progreso: "En progreso",
  resuelto: "Resuelto",
  cerrado: "Cerrado",
};

export default function Incidentes() {
  const [form, setForm] = useState(blankForm);
  const [items, setItems] = useState([]);
  const [resolutionDrafts, setResolutionDrafts] = useState({});
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);

  const openCount = useMemo(() => items.filter((item) => !["resuelto", "cerrado"].includes(item.estado)).length, [items]);

  const loadIncidents = useCallback(async () => {
    try {
      const response = await api.get("/incidentes");
      setItems(response.data);
    } catch (error) {
      toast.error(error.response?.data?.message || "No se pudieron cargar los incidentes");
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadIncidents();
  }, [loadIncidents]);

  const updateField = (event) => {
    const { name, value } = event.target;
    setForm((current) => ({
      ...current,
      [name]: value,
      ...(name === "tipo" ? { categoria: categories[value][0] } : {}),
    }));
  };

  const submit = async (event) => {
    event.preventDefault();
    setSaving(true);
    try {
      await api.post("/incidentes", { ...form, fecha: new Date(form.fecha).toISOString() });
      toast.success("Incidente registrado");
      setForm(blankForm());
      await loadIncidents();
    } catch (error) {
      toast.error(error.response?.data?.message || "No se pudo registrar el incidente");
    } finally {
      setSaving(false);
    }
  };

  const updateStatus = async (item, estado) => {
    const resolucion = resolutionDrafts[item.id] || "";
    if (estado === "resuelto" && !resolucion.trim()) {
      toast.error("Escribe la resolución antes de cerrar el incidente");
      return;
    }
    try {
      await api.patch(`/incidentes/${item.id}`, { estado, resolucion: estado === "resuelto" ? resolucion : item.resolucion });
      toast.success(estado === "resuelto" ? "Incidente resuelto" : "Estado actualizado");
      await loadIncidents();
    } catch (error) {
      toast.error(error.response?.data?.message || "No se pudo actualizar el incidente");
    }
  };

  return (
    <div className="space-y-5">
      <section className="grid gap-4 sm:grid-cols-2">
        <div className="rounded-lg border border-[var(--ui-border)] bg-[var(--ui-surface)] p-5">
          <div className="flex items-center gap-3">
            <div className="rounded bg-[var(--ui-primary)] p-2 text-white"><AlertTriangle size={22} /></div>
            <div>
              <h2 className="text-lg font-semibold">Incidentes informáticos</h2>
              <p className="text-sm text-[var(--ui-muted)]">Registro protegido para soporte de aplicaciones, red y equipos.</p>
            </div>
          </div>
        </div>
        <div className="rounded-lg border border-[var(--ui-border)] bg-[var(--ui-surface)] p-5">
          <p className="text-sm text-[var(--ui-muted)]">Incidentes abiertos o en atención</p>
          <p className="mt-2 text-3xl font-semibold">{openCount}</p>
          <p className="text-sm text-[var(--ui-muted)]">Las fallas de maquinaria se registran como un tipo distinto.</p>
        </div>
      </section>

      <form onSubmit={submit} className="space-y-4 rounded-lg border border-[var(--ui-border)] bg-[var(--ui-surface)] p-5">
        <div>
          <h3 className="text-lg font-semibold">Registrar incidente</h3>
          <p className="text-sm text-[var(--ui-muted)]">La prioridad se calcula con el impacto y la urgencia.</p>
        </div>
        <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          <label className="space-y-1 text-sm font-medium">
            <span>Tipo</span>
            <select name="tipo" value={form.tipo} onChange={updateField} className="w-full rounded border border-[var(--ui-border)] bg-[var(--ui-surface)] px-3 py-2">
              <option value="informatica">Incidente informático</option>
              <option value="maquinaria">Falla de maquinaria industrial</option>
            </select>
          </label>
          <label className="space-y-1 text-sm font-medium">
            <span>Servicio o activo afectado</span>
            <input name="servicio_afectado" required maxLength="160" value={form.servicio_afectado} onChange={updateField} className="w-full rounded border border-[var(--ui-border)] bg-[var(--ui-surface)] px-3 py-2" placeholder="API de ventas / Escuadradora 1" />
          </label>
          <label className="space-y-1 text-sm font-medium">
            <span>Fecha y hora</span>
            <input name="fecha" type="datetime-local" required value={form.fecha} onChange={updateField} className="w-full rounded border border-[var(--ui-border)] bg-[var(--ui-surface)] px-3 py-2" />
          </label>
          <label className="space-y-1 text-sm font-medium">
            <span>Categoría</span>
            <select name="categoria" value={form.categoria} onChange={updateField} className="w-full rounded border border-[var(--ui-border)] bg-[var(--ui-surface)] px-3 py-2">
              {categories[form.tipo].map((category) => <option key={category}>{category}</option>)}
            </select>
          </label>
          <label className="space-y-1 text-sm font-medium">
            <span>Impacto</span>
            <select name="impacto" value={form.impacto} onChange={updateField} className="w-full rounded border border-[var(--ui-border)] bg-[var(--ui-surface)] px-3 py-2">
              {levels.map(([value, label]) => <option key={value} value={value}>{label}</option>)}
            </select>
          </label>
          <label className="space-y-1 text-sm font-medium">
            <span>Urgencia</span>
            <select name="urgencia" value={form.urgencia} onChange={updateField} className="w-full rounded border border-[var(--ui-border)] bg-[var(--ui-surface)] px-3 py-2">
              {levels.map(([value, label]) => <option key={value} value={value}>{label}</option>)}
            </select>
          </label>
          <label className="space-y-1 text-sm font-medium sm:col-span-2 lg:col-span-3">
            <span>Descripción</span>
            <textarea name="descripcion" required maxLength="3000" rows="3" value={form.descripcion} onChange={updateField} className="w-full rounded border border-[var(--ui-border)] bg-[var(--ui-surface)] px-3 py-2" placeholder="Describe el síntoma, alcance y acciones iniciales." />
          </label>
          <label className="space-y-1 text-sm font-medium sm:col-span-2 lg:col-span-3">
            <span>Responsable asignado (opcional)</span>
            <input name="responsable" maxLength="160" value={form.responsable} onChange={updateField} className="w-full rounded border border-[var(--ui-border)] bg-[var(--ui-surface)] px-3 py-2" placeholder="Nombre o equipo responsable" />
          </label>
        </div>
        <button disabled={saving} className="inline-flex items-center gap-2 rounded bg-[var(--ui-primary)] px-4 py-2 font-medium text-white disabled:opacity-60">
          <Send size={16} /> Registrar incidente
        </button>
      </form>

      <section className="space-y-3" aria-labelledby="incident-list-title">
        <div className="flex items-center justify-between">
          <h3 id="incident-list-title" className="text-lg font-semibold">Incidentes registrados</h3>
          <button type="button" onClick={loadIncidents} className="inline-flex items-center gap-2 rounded border border-[var(--ui-border)] bg-[var(--ui-surface)] px-3 py-2 text-sm">
            <RefreshCw size={15} /> Actualizar
          </button>
        </div>
        {loading ? <p role="status">Cargando incidentes…</p> : items.length === 0 ? (
          <p className="rounded-lg border border-[var(--ui-border)] bg-[var(--ui-surface)] p-5 text-sm text-[var(--ui-muted)]">Todavía no hay incidentes registrados.</p>
        ) : items.map((item) => (
          <article key={item.id} className="space-y-3 rounded-lg border border-[var(--ui-border)] bg-[var(--ui-surface)] p-4">
            <div className="flex flex-wrap items-start justify-between gap-3">
              <div>
                <p className="font-semibold">{item.servicio_afectado}</p>
                <p className="text-sm text-[var(--ui-muted)]">{item.tipo === "maquinaria" ? "Falla de maquinaria" : "Incidente informático"} · {item.categoria} · {new Date(item.fecha).toLocaleString("es-PE")}</p>
              </div>
              <div className="flex flex-wrap gap-2 text-sm">
                <span className="rounded border border-[var(--ui-border)] px-2 py-1">Prioridad: {priorityLabel[item.prioridad] || item.prioridad}</span>
                <span className="rounded border border-[var(--ui-border)] px-2 py-1">Estado: {statusLabel[item.estado] || item.estado}</span>
              </div>
            </div>
            <p className="text-sm">{item.descripcion}</p>
            <p className="text-sm text-[var(--ui-muted)]">Impacto: {priorityLabel[item.impacto] || item.impacto} · Urgencia: {priorityLabel[item.urgencia] || item.urgencia} · Responsable: {item.responsable || "Sin asignar"}</p>
            {item.resolucion && <p className="rounded bg-[var(--ui-subtle)] p-3 text-sm"><strong>Resolución:</strong> {item.resolucion}</p>}
            {!['resuelto', 'cerrado'].includes(item.estado) && (
              <div className="flex flex-col gap-2 sm:flex-row">
                {item.estado === "abierto" && <button type="button" onClick={() => updateStatus(item, "en_progreso")} className="rounded border border-[var(--ui-border)] px-3 py-2 text-sm">Marcar en progreso</button>}
                <textarea aria-label={`Resolución para ${item.servicio_afectado}`} rows="2" value={resolutionDrafts[item.id] || ""} onChange={(event) => setResolutionDrafts((drafts) => ({ ...drafts, [item.id]: event.target.value }))} placeholder="Resolución requerida para cerrar" className="min-w-0 flex-1 rounded border border-[var(--ui-border)] bg-[var(--ui-surface)] px-3 py-2 text-sm" />
                <button type="button" onClick={() => updateStatus(item, "resuelto")} className="inline-flex items-center justify-center gap-2 rounded bg-[var(--ui-primary)] px-3 py-2 text-sm text-white"><Check size={15} /> Resolver</button>
              </div>
            )}
          </article>
        ))}
      </section>
    </div>
  );
}
