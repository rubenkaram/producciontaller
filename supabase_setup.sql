-- =====================================================================
-- Producción del Taller · Karam Automotores
-- Estructura de la base en Supabase. Pegar entero en SQL Editor y "Run".
-- Se puede volver a ejecutar sin perder datos.
-- =====================================================================

-- ---------- Usuarios del sistema ----------
create table if not exists public.perfiles (
  id           uuid primary key references auth.users(id) on delete cascade,
  email        text,
  nombre       text,
  rol          text not null default 'usuario' check (rol in ('admin','usuario')),
  sucursales   text[] not null default '{}',      -- códigos de sucursal, ej. {19102}
  puede_cargar boolean not null default false,     -- ausencias y plan de acción de sus sucursales
  activo       boolean not null default false,
  creado       timestamptz not null default now()
);

-- ---------- Datos del DMS ----------
create table if not exists public.lineas (
  id        bigserial primary key,
  suc_code  text not null,
  suc       text not null,
  taller    text,
  operario  text not null,
  ff        date not null,      -- fecha de factura
  fo        date,               -- fecha de salida de la OR
  tipo      text,
  cargo     smallint not null default 0,   -- 0 cliente, 1 garantía, 2 interna
  ht        numeric not null default 0,
  hf        numeric not null default 0,
  comp      text,               -- comprobante (orden de reparación)
  monto     numeric not null default 0
);
create index if not exists lineas_suc_ff on public.lineas (suc_code, ff);
create index if not exists lineas_ff on public.lineas (ff);

create table if not exists public.operarios (
  nombre    text primary key,
  suc_code  text not null,
  suc       text not null,
  datos     jsonb not null default '{}'::jsonb      -- on, hd, dw, alta, baja
);

create table if not exists public.objetivos (
  clave     text primary key,   -- 'grp', 'suc:19102', 'op:NOMBRE'
  suc_code  text,               -- null = grupo
  datos     jsonb not null default '{}'::jsonb
);

create table if not exists public.ausencias (
  id        bigserial primary key,
  operario  text not null,
  suc_code  text not null,
  tipo      text not null,
  desde     date not null,
  hasta     date not null,
  horas     numeric not null default 9,
  nota      text default '',
  creado_por uuid default auth.uid(),
  creado    timestamptz not null default now()
);

create table if not exists public.plan_accion (
  id        bigserial primary key,
  per       text not null,      -- '2026-10' o '2026-anual'
  suc_code  text,               -- null = acción del grupo
  amb       text default '',
  ind       text default 'Otro',
  sit       text default '',
  acc       text default '',
  resp      text default '',
  fecha     date,
  est       text default 'Pendiente',
  seg       text default '',
  auto      boolean default false,
  creado_por uuid default auth.uid(),
  actualizado timestamptz not null default now()
);

create table if not exists public.config (
  id     text primary key,      -- 'global'
  datos  jsonb not null default '{}'::jsonb
);

create table if not exists public.cargas (
  id      bigserial primary key,
  ts      timestamptz not null default now(),
  archivo text,
  meses   text[],
  n       integer,
  monto   numeric,
  modo    text
);

-- ---------- Funciones de permisos ----------
create or replace function public.es_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.perfiles p where p.id = auth.uid() and p.rol = 'admin' and p.activo);
$$;

create or replace function public.puede_ver(code text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.perfiles p where p.id = auth.uid() and p.activo
                 and (p.rol = 'admin' or code = any(p.sucursales)));
$$;

create or replace function public.puede_cargar(code text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.perfiles p where p.id = auth.uid() and p.activo
                 and (p.rol = 'admin' or (p.puede_cargar and code = any(p.sucursales))));
$$;

create or replace function public.es_activo() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.perfiles p where p.id = auth.uid() and p.activo);
$$;

-- ¿Ya existe un administrador? (lo usa la pantalla de ingreso)
create or replace function public.hay_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.perfiles where rol = 'admin');
$$;

-- Perfil automático al crear un usuario. El primero queda como administrador.
create or replace function public.nuevo_usuario() returns trigger
language plpgsql security definer set search_path = public as $$
declare primero boolean;
begin
  select not exists (select 1 from public.perfiles) into primero;
  insert into public.perfiles (id, email, nombre, rol, activo)
  values (new.id, new.email, coalesce(new.raw_user_meta_data->>'nombre', split_part(new.email,'@',1)),
          case when primero then 'admin' else 'usuario' end, primero)
  on conflict (id) do nothing;
  return new;
end $$;
drop trigger if exists al_crear_usuario on auth.users;
create trigger al_crear_usuario after insert on auth.users
  for each row execute function public.nuevo_usuario();

-- Cambiar la clave de otro usuario (sólo administrador)
create or replace function public.admin_set_password(uid uuid, clave text) returns void
language plpgsql security definer set search_path = public, extensions, auth as $$
begin
  if not public.es_admin() then raise exception 'Sólo un administrador puede cambiar claves'; end if;
  if length(clave) < 6 then raise exception 'La clave debe tener al menos 6 caracteres'; end if;
  update auth.users
     set encrypted_password = extensions.crypt(clave, extensions.gen_salt('bf')),
         email_confirmed_at = coalesce(email_confirmed_at, now()),
         updated_at = now()
   where id = uid;
end $$;

-- Confirmar el email de un usuario recién creado (por si la confirmación está activada)
create or replace function public.admin_confirmar(uid uuid) returns void
language plpgsql security definer set search_path = public, auth as $$
begin
  if not public.es_admin() then raise exception 'Sin permiso'; end if;
  update auth.users set email_confirmed_at = coalesce(email_confirmed_at, now()) where id = uid;
end $$;

-- Borrar un usuario (sólo administrador, no a sí mismo)
create or replace function public.admin_borrar_usuario(uid uuid) returns void
language plpgsql security definer set search_path = public, auth as $$
begin
  if not public.es_admin() then raise exception 'Sin permiso'; end if;
  if uid = auth.uid() then raise exception 'No podés borrar tu propio usuario'; end if;
  delete from auth.users where id = uid;
end $$;

revoke all on function public.admin_set_password(uuid,text) from public, anon;
revoke all on function public.admin_confirmar(uuid) from public, anon;
revoke all on function public.admin_borrar_usuario(uuid) from public, anon;
grant execute on function public.admin_set_password(uuid,text) to authenticated;
grant execute on function public.admin_confirmar(uuid) to authenticated;
grant execute on function public.admin_borrar_usuario(uuid) to authenticated;
grant execute on function public.hay_admin() to anon, authenticated;
grant execute on function public.es_admin(), public.puede_ver(text), public.puede_cargar(text), public.es_activo() to authenticated;

-- ---------- Seguridad por fila (RLS) ----------
alter table public.perfiles    enable row level security;
alter table public.lineas      enable row level security;
alter table public.operarios   enable row level security;
alter table public.objetivos   enable row level security;
alter table public.ausencias   enable row level security;
alter table public.plan_accion enable row level security;
alter table public.config      enable row level security;
alter table public.cargas      enable row level security;

do $$ declare r record; begin
  for r in select policyname, tablename from pg_policies where schemaname='public'
           and tablename in ('perfiles','lineas','operarios','objetivos','ausencias','plan_accion','config','cargas')
  loop execute format('drop policy %I on public.%I', r.policyname, r.tablename); end loop;
end $$;

-- perfiles: cada uno ve el suyo; el administrador ve y edita todos
create policy perfiles_ver    on public.perfiles for select to authenticated using (id = auth.uid() or public.es_admin());
create policy perfiles_editar on public.perfiles for update to authenticated using (public.es_admin()) with check (public.es_admin());
create policy perfiles_borrar on public.perfiles for delete to authenticated using (public.es_admin());

-- lineas y operarios: ver según sucursal; cargar sólo administrador
create policy lineas_ver   on public.lineas for select to authenticated using (public.puede_ver(suc_code));
create policy lineas_admin on public.lineas for all    to authenticated using (public.es_admin()) with check (public.es_admin());
create policy operarios_ver   on public.operarios for select to authenticated using (public.puede_ver(suc_code));
create policy operarios_admin on public.operarios for all    to authenticated using (public.es_admin()) with check (public.es_admin());

-- objetivos: los del grupo sólo el administrador; los de sucursal y operario según sucursal
create policy objetivos_ver   on public.objetivos for select to authenticated
  using (case when suc_code is null then public.es_admin() else public.puede_ver(suc_code) end);
create policy objetivos_admin on public.objetivos for all to authenticated using (public.es_admin()) with check (public.es_admin());

-- ausencias: ver según sucursal; cargar quien tenga permiso de carga en esa sucursal
create policy ausencias_ver    on public.ausencias for select to authenticated using (public.puede_ver(suc_code));
create policy ausencias_alta   on public.ausencias for insert to authenticated with check (public.puede_cargar(suc_code));
create policy ausencias_editar on public.ausencias for update to authenticated using (public.puede_cargar(suc_code)) with check (public.puede_cargar(suc_code));
create policy ausencias_borrar on public.ausencias for delete to authenticated using (public.puede_cargar(suc_code));

-- plan de acción: igual que ausencias; las acciones del grupo sólo el administrador
create policy plan_ver on public.plan_accion for select to authenticated
  using (case when suc_code is null then public.es_admin() else public.puede_ver(suc_code) end);
create policy plan_alta on public.plan_accion for insert to authenticated
  with check (case when suc_code is null then public.es_admin() else public.puede_cargar(suc_code) end);
create policy plan_editar on public.plan_accion for update to authenticated
  using (case when suc_code is null then public.es_admin() else public.puede_cargar(suc_code) end)
  with check (case when suc_code is null then public.es_admin() else public.puede_cargar(suc_code) end);
create policy plan_borrar on public.plan_accion for delete to authenticated
  using (case when suc_code is null then public.es_admin() else public.puede_cargar(suc_code) end);

-- configuración general (feriados, objetivos de índices): la leen todos los activos, la cambia el administrador
create policy config_ver   on public.config for select to authenticated using (public.es_activo());
create policy config_admin on public.config for all    to authenticated using (public.es_admin()) with check (public.es_admin());

-- historial de cargas: sólo administrador
create policy cargas_admin on public.cargas for all to authenticated using (public.es_admin()) with check (public.es_admin());

grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant usage, select on all sequences in schema public to authenticated;
revoke all on all tables in schema public from anon;

insert into public.config (id, datos) values ('global', '{}'::jsonb) on conflict (id) do nothing;
