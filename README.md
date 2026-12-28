# Producción del Taller · Karam Automotores

Sistema web multiusuario para medir utilización, eficiencia, productividad, monto facturado y vehículos atendidos del taller (Casa Central, Sucursal Catamarca y Quick Lane La Rioja), a partir del reporte "Rendimiento de operarios" (Technician performance) del DMS.

- Cada usuario entra sólo con su email, sin clave.
- El administrador ve todo, carga el Excel, fija objetivos y da permisos.
- Un usuario de sucursal ve sólo sus sucursales y, si tiene permiso, carga ausencias y el plan de acción de ellas.
- Los datos viven en una base Supabase con seguridad por fila: el servidor sólo entrega a cada usuario las filas de sus sucursales.

## Puesta en marcha (una sola vez)

1. **Crear el proyecto.** Entrá a https://supabase.com, tocá *Start your project* e ingresá con tu cuenta de GitHub. Tocá *New project* y completá:
   - Name: `produccion-taller`
   - Database password: inventá una y guardala.
   - Region: *South America (São Paulo)*

   Esperá a que termine de crearse (1–2 minutos).
2. **Crear las tablas.** En el menú izquierdo entrá a *SQL Editor* y tocá *New query*. Pegá todo el contenido de [`supabase_setup.sql`](supabase_setup.sql) y tocá *Run*. Tiene que decir "Success".
3. **Desactivar la confirmación por email.** Entrá a *Authentication → Sign In / Providers → Email*, desactivá **Confirm email** y guardá. Así los usuarios que crees pueden entrar enseguida.
3b. **Dirección del sistema (para el link del primer ingreso).** En *Authentication → URL Configuration* poné en **Site URL** `https://rubenkaram.github.io/producciontaller/` y agregala también en **Redirect URLs**. Así el link del correo vuelve al sistema.
4. **Copiar los datos de conexión.** En *Project Settings → API* copiá la **Project URL** y la clave **anon public** (o *publishable*). Esa clave es pública por diseño: la seguridad la da la base.
5. **Entrar al sistema.** Abrí https://rubenkaram.github.io/producciontaller/
   - Si te pide la URL y la clave, pegalas.
   - Después te pide crear el primer administrador (sólo nombre y email).
6. **Cargar los datos.** En *Cargar datos* podés:
   - Subir el Excel del DMS, o
   - Usar *Subir un respaldo a la base* con el respaldo descargado de la versión anterior.
7. **Crear los usuarios.** En *Usuarios y permisos*, para cada persona elegí nombre, email, sucursales y si puede cargar.

## Fórmulas
- Utilización = horas trabajadas ÷ horas disponibles × 100
- Eficiencia = horas facturadas ÷ horas trabajadas × 100
- Productividad = horas facturadas ÷ horas disponibles × 100
- Horas disponibles = días hábiles × horas por día − feriados − ausencias
- Si una línea no tiene horas trabajadas, se toman las facturadas.
- Monto: total de la hoja "Tiempos y montos" repartido según las horas facturadas de cada operario.
- Vehículos: órdenes de reparación distintas.

## Costo de mano de obra (sólo administrador)
- Rubros: Garantías y campañas = comprobantes CIPW; Chapa y pintura = CHAPA1 y PINT1; Accesorios = ACCE1; Servicios generales = el resto.
- Costo del rubro = sueldos de la sucursal × horas del rubro ÷ horas totales de la sucursal.
- Período del cálculo: 1, 2, 3, 6 o 12 meses que terminan en el mes elegido arriba, todo el año, o desde y hasta. El costo suma el cálculo de cada mes. Las horas son siempre de todo el período; si a un mes le faltan sueldos, se usan los de noviembre 2026 (se puede elegir otro mes o no estimar) y se marca como estimado.
- La base guarda sólo el total de sueldos por sucursal y mes. El detalle por persona queda en el navegador donde se carga. Nunca escribir sueldos en este repositorio: es público.
