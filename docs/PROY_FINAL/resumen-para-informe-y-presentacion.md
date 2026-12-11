# Resumen integrado para el informe y guion de sustentación

## Resumen académico

CesarControl CRM/ERP responde a la necesidad de registrar y consultar operaciones de venta de melamina, accesorios y servicios con roles diferenciados. La base APF3 utiliza React/Vite para la interfaz y Laravel/Sanctum para la API, autenticación y permisos. La entrega final prioriza demostrar flujos de negocio reproducibles y controles de operación sobre una migración grande o un rediseño total.

Se verificaron instalación de dependencias, inicio de sesión, cierre de sesión, permisos de tres roles, consulta de productos/clientes/inventario/créditos, ventas y sus detalles, control de stock y pagos, dashboard, solicitudes públicas e incidentes. El seeder mantiene un conjunto sintético pequeño y coherente, con clientes, productos, ventas, pagos y crédito; no carga datos personales reales.

La arquitectura final de demo compila React y lo sirve desde el mismo origen que Laravel. En esta PC utiliza una base SQLite aislada en `%LOCALAPPDATA%`, con el backend ligado a loopback. Quick Tunnel devolvió HTTP 429 en los dos primeros intentos y entregó una URL HTTPS temporal en el tercero. La página, recursos, health API y permisos por rol respondieron vía HTTPS desde la PC anfitriona. No se ha verificado desde una segunda red o teléfono.

La calidad se respalda con 14 pruebas backend y 119 aserciones, lint/build, auditorías de dependencias sin avisos y pruebas de respaldo y monitor. Una ventana local de 14 muestras registró salud HTTP 200, severidad INFO y latencias entre 285.23 y 511.39 ms. El monitor del túnel observó dos fallos DNS en el arranque y luego salud HTTP 200. Se restauró una copia a otro archivo SQLite y se comparó integridad, conteos y SHA-256. Estos resultados no sustentan disponibilidad mensual ni alta disponibilidad.

Scrum, sprints, cambios, solicitudes, CI y capacidad se relacionan con los documentos APF3 existentes. La entrega no inventa ceremonias, decisiones o evidencias. Se mantienen como limitaciones la prueba desde otra red, la inspección actual del build con navegador, la comprobación física con teclado/voz y la prueba en teléfono. El informe académico final debe incluir las evidencias pertinentes dentro del cuerpo y no llevar anexos.

## Guion de 16 diapositivas

1. **Título y contexto:** CesarControl CRM/ERP, Curso Integrador II, integrantes documentados y fecha; no agregar nombres no autorizados.
2. **Problema y oportunidad:** necesidad de registrar ventas, inventario y clientes de una operación de melamina con trazabilidad.
3. **Objetivo:** construir un CRM/ERP modular que permita operación por roles y datos verificables.
4. **Alcance funcional:** catálogo, clientes, ventas, caja, créditos, solicitudes, mantenimiento, reportes e incidentes.
5. **Requerimientos y aceptación:** acceso autenticado, consultas por permiso, registro de venta, consistencia de stock/pago y consulta posterior.
6. **Proceso Scrum/APF3:** referir el Sprint 6 y artefactos existentes; distinguir tareas documentadas de ceremonias sin evidencia.
7. **Arquitectura:** React/Vite, Laravel/Sanctum, API y base de datos; mostrar ruta local y dejar claro el límite remoto.
8. **Modelo de datos:** productos, clientes, ventas/detalles, pagos, créditos y movimientos; datos de exposición sintéticos.
9. **Flujo comercial:** consulta, selección, registro, preventa/cobro, validación y actualización de stock.
10. **Roles y seguridad:** administrador, gerente y vendedor; el servidor valida permisos y Laravel protege operaciones.
11. **Solicitudes y eventos:** flujo documentado, asignación y resolución; los eventos dejan trazabilidad sin conceder permisos automáticamente.
12. **Incidentes:** tipos TI y maquinaria, prioridad derivada de impacto/urgencia, responsable, estado y resolución obligatoria.
13. **Calidad:** 14 pruebas/119 aserciones, lint/build y auditorías sin vulnerabilidades reportadas en el lockfile actual.
14. **Monitoreo y continuidad:** health check, 14 muestras locales, simulacro aislado y restauración validada a otra SQLite.
15. **Despliegue y límites:** mismo origen compilado, base local y URL Quick Tunnel activa; el acceso desde otra red aún no está probado.
16. **Conclusiones y siguientes pasos:** probar desde otra red, revisión visual/teclado/voz y definir backup externo antes de producción.

La presentación existente APF3 tiene 15 diapositivas; este guion final ofrece una secuencia de 16. Puede adaptarse a la plantilla del curso sin agregar anexos o capturas que no existan.
