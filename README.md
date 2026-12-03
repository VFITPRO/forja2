# FORJA2

La fuerza se construye. App de entrenamiento (alumno) + panel del entrenador.

- `index.html` — app del alumno (biblioteca, rutina, sesión extra)
- `panel.html` — panel del entrenador (alumnos, planes, seguimiento, biblioteca)
- `shared.js` — conexión con Supabase y pantalla de acceso
- `supabase/` — esquema de base de datos y carga de ejercicios

La clave de Supabase incluida es la pública (publishable); el acceso a los datos lo controlan las reglas RLS.
