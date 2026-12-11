# Plan de continuidad y recuperación

## Alcance actual

La demo usa una laptop Windows, PHP/Laravel, el CRM React compilado y una base SQLite sintética bajo `%LOCALAPPDATA%\CesarControl\apf3-demo`. La carpeta privada tiene permisos NTFS limitados a la cuenta Windows que la creó. El backend escucha solo en `127.0.0.1:8000`; MySQL/MariaDB no está disponible en este equipo y no se reutiliza la base de datos histórica.

Hay un proceso de API y un proceso de monitor; los dos dependen de la misma laptop, energía, disco, cuenta Windows y red. Esto no constituye alta disponibilidad. El túnel HTTPS no está activo y no hay copia remota.

## Procedimiento de respaldo y restauración

Crear una copia SQLite coherente sin detener la API:

```powershell
py -3 scripts/db_backup.py backup "$env:LOCALAPPDATA\CesarControl\apf3-demo\cesarcontrol-demo.sqlite"
```

El comando valida `PRAGMA integrity_check`, calcula SHA-256 y registra conteos por tabla. Para restaurar, especifica un destino nuevo; el script rechaza sobrescribir archivos existentes:

```powershell
py -3 scripts/db_backup.py restore <archivo.sqlite> --to <destino-nuevo.sqlite>
```

La restauración de prueba del 11/12/2026 copió 46 tablas a otra base, mantuvo `integrity_check=ok`, iguales los conteos y el SHA-256. Se midieron 281.71 ms para la copia y validación de respaldo, y 176.25 ms para la restauración y validación local de prueba. Estos tiempos son mediciones de operaciones de archivo en esta laptop, no el tiempo medido para recuperar una aplicación completa.

## Política propuesta

La política siguiente es una propuesta de operación; no hay todavía rotación automática ni respaldo fuera del equipo.

- **Frecuencia:** una copia diaria mientras dure la demo y otra antes de migraciones o cambios importantes.
- **Retención propuesta:** siete copias diarias y cuatro semanales, eliminando manualmente las más antiguas después de verificar la nueva copia.
- **Ubicación:** `%LOCALAPPDATA%\CesarControl\apf3-demo\backups`, dentro de la carpeta privada con ACL NTFS para la cuenta operadora.
- **Responsable:** la persona que inicia y presenta la demo. Registrar fecha, tamaño y resultado de integridad.
- **Protección:** no copiar a Git, al ZIP de informes ni a una carpeta pública. No se ha verificado cifrado del volumen ni una copia remota.
- **Prueba de restauración:** antes de un cambio importante y al menos una vez por entrega, restaurar a un archivo nuevo y comparar integridad, hash y conteos; nunca usar el archivo de prueba como sustituto de la base activa.

## DRP breve

1. Si `/api/health` falla, revisar primero que la laptop siga encendida, el proceso PHP registrado esté activo y el archivo SQLite exista. No borrar ni reemplazar la base.
2. Revisar `%LOCALAPPDATA%\CesarControl\apf3-demo\logs` y la última fila de `monitor.csv`; esos logs pueden contener rutas locales y no se publican.
3. Si SQLite informa corrupción, detener solo los procesos registrados con `scripts/stop-demo.ps1`, preservar el archivo dañado para diagnóstico y restaurar una copia validada a una ruta nueva.
4. Actualizar `DB_DATABASE` en el `.env` privado únicamente después de validar la copia, ejecutar migraciones pendientes y revisar `/api/health` antes de reiniciar.
5. Si el túnel falla, mantener la demo local. Una nueva publicación requiere iniciar `scripts/start-tunnel.ps1` y comprobar la API y el frontend desde otra red.

## RTO/RPO

Metas iniciales propuestas: **RPO ≤ 24 horas** (desde la última copia diaria verificada) y **RTO ≤ 2 horas** para volver a levantar la demo en la misma laptop. No se han medido esos objetivos de recuperación integral. Solo se midieron las dos operaciones locales de archivo de la prueba indicada arriba; la dependencia de un único equipo, el inicio manual y la falta de una segunda máquina siguen siendo puntos únicos de fallo.

Para redundancia futura harían falta, como mínimo, una API desplegada en dos instancias o plataforma gestionada, almacenamiento de base de datos con recuperación probada, almacenamiento de respaldos separado, alertas fuera del equipo y una prueba de recuperación completa. No se configura ahora como parte de una demo gratuita temporal.
