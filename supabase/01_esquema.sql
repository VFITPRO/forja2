-- ============================================================
-- FORJA · Esquema de base de datos para Supabase
-- Pegar entero en: Supabase > SQL Editor > New query > Run
-- Después ejecutar 02_ejercicios.sql (carga la biblioteca)
-- ============================================================

-- ---------- Perfiles (uno por usuario) ----------
create table if not exists public.perfiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  nombre      text not null default '',
  email       text,
  rol         text not null default 'alumno' check (rol in ('alumno','entrenador')),
  activo      boolean not null default true,
  acepta_privacidad timestamptz,
  creado      timestamptz not null default now()
);

-- Cada usuario nuevo que se registra entra como ALUMNO.
-- El entrenador se nombra a mano una sola vez (ver final del archivo).
create or replace function public.crear_perfil()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.perfiles (id, email, nombre)
  values (new.id, new.email, coalesce(new.raw_user_meta_data->>'nombre', ''));
  return new;
end $$;

drop trigger if exists al_registrarse on auth.users;
create trigger al_registrarse after insert on auth.users
  for each row execute function public.crear_perfil();

create or replace function public.es_entrenador()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.perfiles where id = auth.uid() and rol = 'entrenador');
$$;

-- ---------- Biblioteca de ejercicios ----------
create table if not exists public.ejercicios (
  id        integer primary key,              -- código del Excel (100, 101, …)
  bloque    text not null,                    -- Fuerza General / Analítico / Movilidad
  zona      text not null,
  nombre    text not null,
  material  text not null default '',
  nivel     smallint not null check (nivel between 1 and 3),
  video     text not null,                    -- id del vídeo de YouTube
  estado    text not null default 'ok',       -- ok / revisar / propuesta
  visible   boolean not null default true,
  actualizado timestamptz not null default now()
);

-- ---------- Planes, sesiones y ejercicios pautados ----------
create table if not exists public.planes (
  id         bigint generated always as identity primary key,
  alumno_id  uuid not null references public.perfiles(id) on delete cascade,
  titulo     text not null,                   -- p. ej. «Diciembre 2026»
  inicio     date,
  creado     timestamptz not null default now()
);

create table if not exists public.sesiones (
  id        bigint generated always as identity primary key,
  plan_id   bigint not null references public.planes(id) on delete cascade,
  numero    smallint not null,
  titulo    text not null default '',
  unique (plan_id, numero)
);

create table if not exists public.sesion_ejercicios (
  id           bigint generated always as identity primary key,
  sesion_id    bigint not null references public.sesiones(id) on delete cascade,
  ejercicio_id integer not null references public.ejercicios(id),
  orden        smallint not null default 0,
  series       smallint not null default 3,
  modo         text not null default 'reps' check (modo in ('reps','tiempo')),
  cantidad     text not null default '',      -- «10» reps o «40 s»
  descanso     text not null default '',      -- «90 s»
  notas        text not null default ''
);

-- ---------- Lo que registra el alumno ----------
create table if not exists public.registros (
  id                  bigint generated always as identity primary key,
  alumno_id           uuid not null references public.perfiles(id) on delete cascade,
  sesion_ejercicio_id bigint not null references public.sesion_ejercicios(id) on delete cascade,
  hecho               boolean not null default false,
  kilos               numeric[] not null default '{}',   -- un valor por serie
  actualizado         timestamptz not null default now(),
  unique (alumno_id, sesion_ejercicio_id)
);

create table if not exists public.sesion_extra (
  alumno_id    uuid not null references public.perfiles(id) on delete cascade,
  ejercicio_id integer not null references public.ejercicios(id) on delete cascade,
  hecho        boolean not null default false,
  primary key (alumno_id, ejercicio_id)
);

create table if not exists public.favoritos (
  alumno_id    uuid not null references public.perfiles(id) on delete cascade,
  ejercicio_id integer not null references public.ejercicios(id) on delete cascade,
  primary key (alumno_id, ejercicio_id)
);

create index if not exists idx_planes_alumno on public.planes(alumno_id);
create index if not exists idx_sesiones_plan on public.sesiones(plan_id);
create index if not exists idx_se_sesion on public.sesion_ejercicios(sesion_id);
create index if not exists idx_reg_alumno on public.registros(alumno_id);

-- ============================================================
-- SEGURIDAD (Row Level Security)
-- Alumno: ve SOLO lo suyo y NO puede tocar sus rutinas.
--         Solo escribe sus registros (hecho + kilos), extra y favoritos.
-- Entrenador: lo ve y lo gestiona todo.
-- ============================================================
alter table public.perfiles          enable row level security;
alter table public.ejercicios        enable row level security;
alter table public.planes            enable row level security;
alter table public.sesiones          enable row level security;
alter table public.sesion_ejercicios enable row level security;
alter table public.registros         enable row level security;
alter table public.sesion_extra      enable row level security;
alter table public.favoritos         enable row level security;

-- Perfiles
create policy "perfil: ver el propio o entrenador" on public.perfiles
  for select using (id = auth.uid() or public.es_entrenador());
create policy "perfil: entrenador gestiona" on public.perfiles
  for update using (public.es_entrenador());
-- El alumno solo puede guardar su nombre y la aceptación de privacidad (no el rol):
create or replace function public.actualizar_mi_perfil(p_nombre text, p_acepta boolean)
returns void language sql security definer set search_path = public as $$
  update public.perfiles
     set nombre = p_nombre,
         acepta_privacidad = case when p_acepta then coalesce(acepta_privacidad, now()) else acepta_privacidad end
   where id = auth.uid();
$$;

-- Ejercicios: todos los usuarios con sesión ven los visibles; solo el entrenador edita
create policy "ejercicios: ver" on public.ejercicios
  for select using (auth.uid() is not null and (visible or public.es_entrenador()));
create policy "ejercicios: entrenador escribe" on public.ejercicios
  for all using (public.es_entrenador()) with check (public.es_entrenador());

-- Planes / sesiones / ejercicios pautados: alumno solo LEE lo suyo
create policy "planes: ver" on public.planes
  for select using (alumno_id = auth.uid() or public.es_entrenador());
create policy "planes: entrenador escribe" on public.planes
  for all using (public.es_entrenador()) with check (public.es_entrenador());

create policy "sesiones: ver" on public.sesiones
  for select using (public.es_entrenador() or exists (
    select 1 from public.planes p where p.id = plan_id and p.alumno_id = auth.uid()));
create policy "sesiones: entrenador escribe" on public.sesiones
  for all using (public.es_entrenador()) with check (public.es_entrenador());

create policy "pautados: ver" on public.sesion_ejercicios
  for select using (public.es_entrenador() or exists (
    select 1 from public.sesiones s join public.planes p on p.id = s.plan_id
    where s.id = sesion_id and p.alumno_id = auth.uid()));
create policy "pautados: entrenador escribe" on public.sesion_ejercicios
  for all using (public.es_entrenador()) with check (public.es_entrenador());

-- Registros: el alumno escribe los suyos (y solo de ejercicios de SU plan)
create policy "registros: ver" on public.registros
  for select using (alumno_id = auth.uid() or public.es_entrenador());
create policy "registros: alumno escribe" on public.registros
  for insert with check (alumno_id = auth.uid() and exists (
    select 1 from public.sesion_ejercicios se join public.sesiones s on s.id = se.sesion_id
    join public.planes p on p.id = s.plan_id
    where se.id = sesion_ejercicio_id and p.alumno_id = auth.uid()));
create policy "registros: alumno actualiza" on public.registros
  for update using (alumno_id = auth.uid()) with check (alumno_id = auth.uid());

-- Sesión extra y favoritos: cada alumno los suyos; el entrenador los ve
create policy "extra: ver" on public.sesion_extra
  for select using (alumno_id = auth.uid() or public.es_entrenador());
create policy "extra: alumno gestiona" on public.sesion_extra
  for all using (alumno_id = auth.uid()) with check (alumno_id = auth.uid());
create policy "favoritos: ver" on public.favoritos
  for select using (alumno_id = auth.uid() or public.es_entrenador());
create policy "favoritos: alumno gestiona" on public.favoritos
  for all using (alumno_id = auth.uid()) with check (alumno_id = auth.uid());


-- Permisos de acceso para usuarios con sesión (las reglas RLS de arriba deciden qué filas)
grant usage on schema public to authenticated;
grant select, insert, update, delete on public.perfiles, public.ejercicios, public.planes, public.sesiones,
  public.sesion_ejercicios, public.registros, public.sesion_extra, public.favoritos to authenticated;
grant usage, select on all sequences in schema public to authenticated;
grant execute on function public.es_entrenador(), public.actualizar_mi_perfil(text, boolean) to authenticated;
revoke all on public.perfiles, public.ejercicios, public.planes, public.sesiones,
  public.sesion_ejercicios, public.registros, public.sesion_extra, public.favoritos from anon;

-- ============================================================
-- NOMBRAR AL ENTRENADOR (una sola vez, después de que Seve se registre en la app)
-- Cambia el email y ejecuta solo esta línea:
-- update public.perfiles set rol = 'entrenador' where email = 'EMAIL_DE_SEVE';
-- ============================================================
