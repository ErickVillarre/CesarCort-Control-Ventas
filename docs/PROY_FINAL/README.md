# Entrega final de CesarControl

Este directorio contiene el corte técnico y académico de la rama `entrega-final-integrador-ii`, con resultados de las pruebas ejecutadas el 11 de diciembre de 2026.

## Archivos

- [Reporte técnico final](reporte-final-tecnico.md): arquitectura, cambios, pruebas, riesgos y estado del despliegue.
- [Matriz de cumplimiento](matriz-cumplimiento.csv): etapas del curso, requisitos, referencias y limitaciones.
- [Resultados de pruebas](resultados-pruebas.json): comandos y resultados actuales sanitizados.
- [Muestra del monitor local](resultados-monitoreo.csv) y [muestra HTTPS](resultados-monitoreo-publico.csv): ventanas reales de salud y latencia.
- [Contraste actual](contraste-accesibilidad.json): cálculo instrumental de 15 pares por modo.
- [Operación de la demo](operacion-demo.md): accesos locales, inicio, recuperación y estado HTTPS.
- [Plan de continuidad](plan-continuidad.md): respaldos, restauración y DRP breve.
- [Resumen académico y guion](resumen-para-informe-y-presentacion.md): ciclo del proyecto y 16 diapositivas sugeridas.
- [ZIP sanitizado](entrega-reportes-sanitizados.zip): paquete pequeño con reportes y evidencias CSV/JSON, sin código ni secretos.

El ZIP no contiene el proyecto, dependencias, `.env`, contraseñas, tokens, bases de datos, respaldos ni logs privados. La URL Quick Tunnel está activa mientras permanezcan los procesos locales; el acceso desde una segunda red todavía no se ha comprobado.
