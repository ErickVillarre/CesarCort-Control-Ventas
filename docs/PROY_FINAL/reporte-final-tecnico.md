# Reporte técnico final: CesarControl CRM/ERP

**Curso:** Integrador II: Sistemas, UTP

**Corte de pruebas:** 11 de diciembre de 2026

**Rama de entrega:** `entrega-final-integrador-ii`

**Origen:** rama `apf3-integrador-ii`, commit `41227be1b00744b683ab4909ddd0cf542178e3aa`

**Commit de la aplicación probado:** `562b3c864b085ba87fbd4262c981583b1489aa8a`

## 1. Alcance y conclusión

Se trabajó desde un clon Git nuevo de la rama de Curso Integrador II, en una carpeta de entrega separada. Se instalaron dependencias a partir de los lockfiles y se corrigieron los flujos necesarios para demostrar ventas, autenticación, permisos y registro de incidentes. También quedaron scripts de operación, respaldo/restauración y monitoreo independiente. Las carpetas de instalaciones anteriores no se mezclaron ni sobrescribieron.

La interfaz React compilada, API Laravel y SQLite sintética aislada funcionan en esta PC. Tras dos respuestas HTTP 429, un tercer intento aprovisionó el Quick Tunnel y entregó [https://albany-explanation-movie-grounds.trycloudflare.com/login](https://albany-explanation-movie-grounds.trycloudflare.com/login). La página, los recursos estáticos, `/api/health` y los roles se comprobaron vía HTTPS desde la misma PC, atravesando el hostname público. No hubo prueba desde un segundo equipo o red; esa comprobación física sigue pendiente. El backend sigue escuchando solo en loopback y el túnel está activo al cierre del corte.

## 2. Arquitectura y versiones

| Componente | Versión o estado comprobado |
| --- | --- |
| Frontend | React 19.2.5, Vite 8.3.6, Axios 1.21.0 según lockfile |
| Backend | Laravel 12.77.0, Sanctum 4.x |
| Runtime | PHP 8.4.28 NTS x64; Composer 2.11.4 |
| Base de demo | SQLite, extensión PHP 3.54.1; archivo privado fuera del repositorio |
| Herramientas operativas | Node.js 22.15.0, npm 10.9.2, Python 3.13.0 |
| UI y API | React estático compilado servido desde `backend/public`; Laravel atiende `/api` y rutas SPA bajo un mismo origen |
| Entrada local | `127.0.0.1:8000`; no hay listener en la red local ni MySQL/MariaDB activo |

La versión de Laravel no se cambió de major. Composer resuelve el lockfile con plataforma PHP 8.2 para conservar compatibilidad con `^8.2`, aunque la comprobación local se ejecutó con PHP 8.4.28. La base de demostración es nueva, SQLite y solo contiene datos sintéticos APF3; no es una copia de producción ni una base en la nube.

## 3. Funciones y permisos

- **Administrador:** acceso general al CRM, operaciones, roles, usuarios y panel de incidentes.
- **Gerente:** seguimiento y aprobación operativa, reportes y gestión de incidentes TI/maquinaria.
- **Vendedor:** consulta de catálogo y clientes, creación de ventas, solicitudes comerciales y vistas asignadas. No puede consultar incidentes sin permiso.
- **Caja:** el flujo existente crea una preventa y permite validación/cobro; el stock se actualiza al finalizar el cobro válido.

La API verifica permisos en cada ruta; ocultar una opción del menú no es el control de seguridad. La suite comprueba autenticación correcta e incorrecta, token y cierre de sesión, `401`, `403`, lectura de productos/clientes/alertas/créditos con permiso, y rechazo sin permiso. Las tres cuentas sintéticas tienen credenciales aleatorias diferentes. Las claves no están en Git ni en este paquete.

## 4. Cambios funcionales

1. Login valida usuario activo y contraseña; logout revoca el token. El seeder actualiza las tres cuentas demo para sincronizar los roles y credenciales privadas sin depender de una creación inicial.
2. La venta guarda encabezado y detalles, verifica cantidades y stock agregado por producto, controla cambios de stock al finalizar, y registra pagos y saldos según las reglas existentes. La prueba del seeder confirma cuatro ventas sintéticas, tres pagos y un crédito con saldo de S/ 118 tanto en el crédito como en el cliente.
3. Las pruebas consultan una venta desde otra sesión. Una transferencia no se da por cobrada hasta su validación por caja; repetir el cobro no descuenta stock dos veces.
4. El dashboard se prueba con datos de la base sembrada; devuelve cuatro ventas para el usuario administrador de la prueba.
5. Se añadió el módulo de incidentes persistente, con clasificación `informatica` o `maquinaria`, servicio, fecha, categoría, descripción, impacto, urgencia, prioridad calculada, responsable, estado y resolución. La prioridad se calcula en el servidor; cerrar o resolver requiere describir la resolución. Las rutas están protegidas por `incidentes.ver`, `incidentes.crear` e `incidentes.editar`.
6. `/api/health` comprueba la base con `SELECT 1`, devuelve datos mínimos y usa HTTP 503 ante fallo de dependencia. El monitor Python registra estado, latencia, severidad, fallos consecutivos y un detalle no sensible.
7. Se añadió un servidor PHP de demostración para servir React compilado y Laravel en el mismo origen. La compilación no contiene referencias de API a `localhost:8000`.

## 5. Operación, seguridad y datos

La base está en `%LOCALAPPDATA%\CesarControl\apf3-demo\cesarcontrol-demo.sqlite`; el `.env`, `APP_KEY`, accesos, respaldos y logs operativos permanecen fuera del repositorio. La carpeta de credenciales tiene ACL NTFS restringida a la cuenta Windows que la creó. La ruta de despliegue fija `APP_DEBUG=false`; el proxy confiable se limita a loopback y a cabeceras Forwarded necesarias. La base y el servidor no se exponen directamente a Internet.

La publicación HTTPS depende del proceso `cloudflared` activo delante del listener local. El Quick Tunnel temporal no tiene hostname reservado ni disponibilidad garantizada. No se abrieron puertos del router, no se deshabilitaron firewall/antivirus y no se contrataron servicios. La ruta de un solo origen, el backend local y SQLite son para demostración, no para producción o alta disponibilidad.

El monitoreo se ejecuta cada 60 segundos, con aviso por latencia superior a 1200 ms y severidad CRITICAL al tercer fallo consecutivo. La ventana local previa al túnel tuvo 14 respuestas HTTP 200 entre 13:49:56 y 14:03:01 UTC; latencia 285.23–511.39 ms, todas INFO. En el arranque del túnel, el monitor público registró dos fallos DNS (ERROR); después observó cinco HTTP 200, dos INFO y tres WARNING por latencia entre 1265 y 1315 ms. La API local respondió sana durante el proceso. Estas ventanas son breves y no permiten inferir SLA o disponibilidad mensual.

El simulacro de monitor usó un servidor HTTP aislado que devolvió tres respuestas 503. El registro pasó `ERROR`, `ERROR`, `CRITICAL` sin tocar la API compartida. La práctica de respaldo restauró a una segunda base y comparó integridad, SHA-256 y conteos. No se reemplazó la base activa.

## 6. Accesibilidad y calidad

El panel existente incluye modos normal, protanopia, deuteranopia, tritanopia, acromatopsia y alto contraste, preferencia guardada, estados textuales además de color y guía de voz activable/detenible en español. El código evita anunciar contraseñas y datos privados. El cálculo actual de 15 pares semánticos por modo dio mínimos entre 5.56:1 y 8.01:1; el alcance exacto está en `contraste-accesibilidad.json`. No equivale a una auditoría WCAG completa.

No se ejecutó una prueba actual con navegador automatizado: no se encontró Playwright ni un ejecutable de navegador disponible en el entorno. Las capturas y sondeos de `docs/APF3/evidencias/` son antecedentes del 6/11/2026, no pruebas de este corte. Siguen pendientes la inspección visual y de consola del build actual, el audio realmente audible, el uso físico con teclado/tacto y la prueba en teléfono. No se afirma uso en móvil físico.

## 7. Pruebas ejecutadas

| Comprobación | Resultado actual |
| --- | --- |
| `npm ci` en `frontend` | Completado desde lockfile |
| `npm run lint` | Aprobado |
| `npm run build` | Aprobado; Vite 8.3.6 |
| `npm audit --json` | 0 vulnerabilidades |
| `composer validate --strict` | Válido |
| `composer audit --locked --format=summary` | Sin avisos |
| `php artisan test` | 14 pruebas, 119 aserciones aprobadas |
| `py -3 tests/backup_restore_test.py` | Respaldo/restauración aislados aprobados |
| `py -3 tests/monitor_simulation.py` | Secuencia ERROR/ERROR/CRITICAL aprobada |
| Verificación live local | Login de admin, gerente y vendedor; permisos y salud API correctos |
| Health monitor real | 14/14 respuestas sanas en la ventana registrada; solo local |
| GitHub Actions `APF3 CI` | Exitoso para el commit de aplicación `f97ac3d` y el corte de reportes `933edad`; [ejecución actual](https://github.com/ErickVillarre/CesarCort-Control-Ventas/actions/runs/48801412094) |

Los resultados sanitizados incluyen fecha, entorno, comando, commit de aplicación y límites en `resultados-pruebas.json`. La CI corre lint/build de frontend, backend, construcción y smoke de la imagen PHP, y pruebas operativas de respaldo/monitor. GitHub Actions completó con éxito estos jobs al recibir el push de la rama nueva.

## 8. Scrum, cambios y límites de evidencia

La documentación APF3 existente relaciona el producto con Sprint 6, solicitudes, control de cambios, CI, capacidad y despliegue. Esta entrega añade evidencia técnica reproducible al cierre. No inventa Planning Poker, aprobaciones, asistentes, Planning/Review/Retrospective ni responsables personales que no estén respaldados por los documentos del repositorio. La matriz separa lo implementado, la configuración preparada y lo pendiente.

## 9. Pendientes de cierre

1. Abrir la URL HTTPS desde un segundo equipo o una red distinta y repetir login, catálogo, venta y consulta desde otra sesión. La comprobación actual del hostname público se hizo desde la laptop que aloja la demo.
2. Hacer una comprobación manual final desde un teléfono usando datos móviles. Diferenciarlo de cualquier prueba emulada previa.
3. Inspeccionar con un navegador actual la consola y el flujo completo de venta; no se encontró automatización de navegador en el entorno.
4. Definir almacenamiento externo y retención automatizada antes de usar datos reales. La demo no es producción, usa SQLite local y no ofrece alta disponibilidad.

El enlace HTTPS está activo, pero la verificación desde otra red/dispositivo y el flujo de interfaz en navegador siguen pendientes. Por ello, el acceso remoto no se declara probado de extremo a extremo.
