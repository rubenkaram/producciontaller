# Producción del Taller · Karam Automotores

Sistema web para medir utilización, eficiencia, productividad y monto facturado del taller (Casa Central, Sucursal Catamarca y Quick Lane La Rioja), a partir del reporte "Rendimiento de operarios" (Technician performance) del DMS.

## Uso
Abrir `index.html` (o la página de GitHub Pages). Los datos de enero a octubre de 2026 vienen incluidos. Para actualizar, ir a **Cargar datos** y subir el Excel exportado del DMS.

## Fórmulas
- Utilización = horas trabajadas ÷ horas disponibles × 100
- Eficiencia = horas facturadas ÷ horas trabajadas × 100
- Productividad = horas facturadas ÷ horas disponibles × 100
- Horas disponibles = días hábiles × horas por día − feriados − ausencias
- Si una línea no tiene horas trabajadas, se toman las facturadas.
- Monto: total de la hoja "Tiempos y montos" repartido según las horas facturadas de cada operario.
- Vehículos: órdenes de reparación distintas.

Las ausencias, feriados y configuración se guardan en el navegador de cada usuario. Usar **Descargar respaldo** para no perderlos.
