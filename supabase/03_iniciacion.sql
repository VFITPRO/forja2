-- FORJA2 · Rutinas de iniciación (las ve cualquier alumno en «Empieza aquí»; solo el entrenador las edita)
create table if not exists public.rutinas_guiadas (
  id bigint generated always as identity primary key,
  titulo text not null,
  descripcion text not null default '',
  orden smallint not null default 0,
  visible boolean not null default true,
  creado timestamptz not null default now()
);
create table if not exists public.rutina_guiada_ejercicios (
  id bigint generated always as identity primary key,
  rutina_id bigint not null references public.rutinas_guiadas(id) on delete cascade,
  ejercicio_id integer not null references public.ejercicios(id),
  orden smallint not null default 0,
  series smallint not null default 2,
  modo text not null default 'reps' check (modo in ('reps','tiempo')),
  cantidad text not null default '',
  descanso text not null default '',
  notas text not null default ''
);
create index if not exists idx_rge_rutina on public.rutina_guiada_ejercicios(rutina_id);
alter table public.rutinas_guiadas enable row level security;
alter table public.rutina_guiada_ejercicios enable row level security;
create policy "guiadas: ver" on public.rutinas_guiadas for select using (auth.uid() is not null and (visible or public.es_entrenador()));
create policy "guiadas: entrenador escribe" on public.rutinas_guiadas for all using (public.es_entrenador()) with check (public.es_entrenador());
create policy "guiadas ej: ver" on public.rutina_guiada_ejercicios for select using (auth.uid() is not null);
create policy "guiadas ej: entrenador escribe" on public.rutina_guiada_ejercicios for all using (public.es_entrenador()) with check (public.es_entrenador());
grant select, insert, update, delete on public.rutinas_guiadas, public.rutina_guiada_ejercicios to authenticated;
grant usage, select on all sequences in schema public to authenticated;
revoke all on public.rutinas_guiadas, public.rutina_guiada_ejercicios from anon;
