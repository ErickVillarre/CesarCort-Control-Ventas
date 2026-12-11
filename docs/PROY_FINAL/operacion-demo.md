# Operación de la demostración

## Dirección y estado

- **URL HTTPS pública activa:** [https://albany-explanation-movie-grounds.trycloudflare.com/login](https://albany-explanation-movie-grounds.trycloudflare.com/login).
- **URL local activa en esta PC:** [http://127.0.0.1:8000/login](http://127.0.0.1:8000/login). Esta dirección no funciona desde un teléfono, otra PC ni otra red.
- **Estado:** API, túnel y monitor activos en esta laptop al cierre del informe. La API escucha únicamente en loopback. Se comprobaron la página, recursos compilados, health API y login/permisos de los tres roles vía HTTPS desde esta laptop.

El hostname se obtuvo en el tercer intento controlado; los dos primeros recibieron HTTP 429. El monitor público registró dos errores DNS durante el primer intervalo de aprovisionamiento y después respuestas sanas. La comprobación desde un teléfono o una segunda red sigue pendiente.

No se detectó una cuenta de hosting gratuita autenticada ni un proveedor con credenciales disponibles en el equipo. La alternativa temporal autorizada fue Cloudflare Quick Tunnel, que no requiere cuenta y entrega un hostname aleatorio cuando logra aprovisionar. Un Quick Tunnel depende de que la laptop, red, API y proceso `cloudflared` sigan activos; el hostname cambia al reiniciar el túnel. Cloudflare no ofrece garantía de disponibilidad para esta ruta de prueba. Véase [documentación de Quick Tunnels](https://developers.cloudflare.com/tunnel/get-started/quick-tunnels/).

## Accesos privados

Las cuentas sintéticas son administrador, gerente y vendedor. La ubicación privada de sus datos de acceso es:

```text
%LOCALAPPDATA%\CesarControl\apf3-demo\credenciales-demo.txt
```

No copies ese archivo a capturas, informes, mensajería ni Git. El formato JSON de máquina también está en esa carpeta privada. Se generó una contraseña aleatoria diferente para cada rol.

## Requisitos

- Windows con la carpeta de demo bajo `%LOCALAPPDATA%`.
- Dependencias del proyecto instaladas desde `frontend/package-lock.json` y `backend/composer.lock`.
- PHP 8.4.28 y Python 3.13 instalados en el runtime local de la demo.
- Para Quick Tunnel, `cloudflared` está guardado bajo `%LOCALAPPDATA%\CesarControl\runtime`.
- Mantener la laptop encendida, despierta, conectada a Internet y con los procesos de demo activos. Si Windows suspende o la red cae, la demo no responde.

## Inicio local

Desde la raíz del repositorio, en PowerShell:

```powershell
scripts/prepare-demo.ps1
scripts/start-demo.ps1 -LocalOnly
```

El iniciador aplica migraciones a la SQLite privada, siembra los datos sintéticos, compila React y levanta Laravel en `127.0.0.1:8000`; después inicia el monitor de 60 segundos. No modifica otras bases de datos.

## Recuperación y Quick Tunnel

Para volver a conectar un túnel después de que se detenga, sin reconstruir ni detener la API local:

```powershell
scripts/start-tunnel.ps1
```

Usa la URL HTTPS que muestre el script. Si el hostname cambia, reemplaza el enlace compartido. Comprueba `/login`, inicia sesión con cada rol, consulta catálogo/créditos, registra una venta sintética y confirma la operación desde otra sesión. Verifica también desde otra red.

Si se cae el túnel, la dirección local permanece accesible en la laptop. No se recomienda hacer intentos repetidos rápidos después de una respuesta HTTP 429. Una URL nueva requiere compartir el hostname nuevo y volver a probarlo.

## Parada

```powershell
scripts/stop-demo.ps1
```

El script valida PID, ejecutable y marcador antes de detener solo el monitor, túnel y API que esta demo registró. La base, respaldos y logs privados permanecen en disco.

## Límites de uso

La base y el backend están en una laptop; no son servicios en la nube. SQLite tiene un único archivo local. No hay failover, almacenamiento de backup fuera del equipo, rotación automática, renovación del hostname ni disponibilidad garantizada. No usar información real ni presentar pagos de prueba como confirmación bancaria o comprobantes como facturación electrónica autorizada. La URL pública sigue pendiente, así que la prueba final desde datos móviles también.
