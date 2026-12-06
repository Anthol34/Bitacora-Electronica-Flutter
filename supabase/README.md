# Backend Supabase — Bitácora Electrónica (Flutter + Supabase)

Documentación de despliegue, seguridad (RLS), funciones RPC atómicas y flujo de verificación en Supabase para el proyecto **Bitácora Electrónica**.

---

## 1. Orden de Ejecución en Supabase SQL Editor

1. Crear el proyecto en [Supabase](https://supabase.com).
2. En el panel **Authentication → Providers → Email**, desactivar temporalmente **Confirm email** si se requiere registro instantáneo (*Sign Up*) durante pruebas o demostraciones en vivo.
3. Abrir **SQL Editor → New query** y ejecutar los scripts **en este orden estricto**:
   1. [`supabase/schema.sql`](./schema.sql): crea tablas, índices, triggers `BEFORE INSERT`, políticas RLS y funciones RPC atómicas.
   2. [`supabase/seed.sql`](./seed.sql): inserta datos iniciales realistas de taller electrónico (6 reparaciones en los 4 estados válidos, 15 componentes en las 5 categorías válidas y 3 consumos iniciales de ejemplo).

> [!IMPORTANT]
> Nunca subir ni registrar llaves privadas (`service_role`), `SUPABASE_URL`, `SUPABASE_ANON_KEY` ni contraseñas reales en el repositorio Git. Para ejecutar la aplicación Flutter se utilizan banderas `--dart-define`:
> ```powershell
> flutter run `
>   --dart-define=SUPABASE_URL=https://TU-PROYECTO.supabase.co `
>   --dart-define=SUPABASE_ANON_KEY=TU_SUPABASE_ANON_KEY
> ```

---

## 2. Estructura de Tablas, Restricciones `CHECK` y Triggers

### 2.1 Tablas Principales (`schema public`)

| Tabla | Rol | Columnas clave y relaciones |
| :--- | :--- | :--- |
| `public.reparaciones` | **Maestra 1** | `id` (`bigint` PK identity), `equipo`, `marca_modelo`, `falla_reportada`, `diagnostico`, `mediciones_tecnicas`, `estado`, `costo_estimado` (`numeric(10,2)`), `fecha_ingreso`, `fecha_entrega`, `created_by` (`uuid` FK → `auth.users(id)` `ON DELETE SET NULL`). |
| `public.componentes` | **Maestra 2** | `id` (`bigint` PK identity), `nombre`, `categoria`, `especificacion_tecnica`, `cantidad_stock` (`integer`), `ubicacion_taller`, `precio_unitario` (`numeric(10,2)`), `fecha_registro`. |
| `public.reparacion_componente` | **Transaccional N:M** | `id` (`bigint` PK identity), `reparacion_id` (`bigint` FK → `reparaciones(id)` `ON DELETE CASCADE`), `componente_id` (`bigint` FK → `componentes(id)` `ON DELETE RESTRICT`), `cantidad_utilizada` (`integer`), `precio_unitario_momento` (`numeric(10,2)`), `notas_instalacion`, `tecnico_id` (`uuid` FK → `auth.users(id)` `ON DELETE SET NULL`), `fecha_asignacion`. |

### 2.2 Restricciones `CHECK` e Índices

- **`reparaciones.estado`**: solo acepta `'Pendiente'`, `'En Diagnóstico'`, `'Esperando pieza'`, `'Terminado'`.
- **`componentes.categoria`**: solo acepta `'Semiconductores'`, `'Pasivos'`, `'Protección'`, `'Herramienta'`, `'Circuitos Integrados'`.
- **Integridad numérica**:
  - `reparaciones.costo_estimado >= 0`
  - `componentes.cantidad_stock >= 0`
  - `componentes.precio_unitario >= 0`
  - `reparacion_componente.cantidad_utilizada > 0`
  - `reparacion_componente.precio_unitario_momento >= 0`
- **Índices creados**: `idx_reparaciones_estado`, `idx_reparaciones_fecha_ingreso`, `idx_componentes_categoria`, `idx_reparacion_componente_reparacion_id` e `idx_reparacion_componente_componente_id`.

### 2.3 Triggers `BEFORE INSERT`

Para garantizar trazabilidad incluso cuando el cliente envía valores nulos en inserciones autenticadas:

- `trg_reparaciones_set_created_by` (`set_reparacion_created_by()`): si `NEW.created_by IS NULL`, asigna `auth.uid()`.
- `trg_reparacion_componente_set_tecnico_id` (`set_consumo_tecnico_id()`): si `NEW.tecnico_id IS NULL`, asigna `auth.uid()`.

---

## 3. Políticas Row Level Security (RLS) y Verificación

Las tres tablas tienen RLS habilitado (`ALTER TABLE ... ENABLE ROW LEVEL SECURITY`):

- **Rol `anon`**: **0 políticas**. Toda consulta, inserción, actualización o eliminación sin sesión iniciada queda denegada por PostgreSQL.
- **Rol `authenticated`**: CRUD completo (`SELECT`, `INSERT`, `UPDATE`, `DELETE`) cuando `auth.role() = 'authenticated'`.
  - En `reparaciones` (`INSERT`): exige además `created_by = auth.uid()`.
  - En `reparacion_componente` (`INSERT`): exige además `tecnico_id = auth.uid()`.

### Cómo verificar RLS en Supabase

1. **Prueba sin sesión (`anon`)**: realizar una petición `GET` al endpoint REST `/rest/v1/reparaciones` o `/rest/v1/componentes` enviando únicamente el header `apikey: <TU_ANON_KEY>` (sin `Authorization: Bearer <USER_JWT>`). Con RLS activo y 0 políticas para `anon`, la respuesta no debe exponer ni permitir mutar registros.
2. **Prueba con sesión (`authenticated`)**: iniciar sesión desde la app Flutter (o mediante `Authentication → Users` con una cuenta de prueba creada manualmente) y verificar que las pantallas cargan los registros sembrados y permiten crear/editar/eliminar.
3. **Verificación en SQL Editor** (inspección de catálogo):
   ```sql
   select tablename, rowsecurity
   from pg_tables
   where schemaname = 'public'
     and tablename in ('reparaciones', 'componentes', 'reparacion_componente');

   select tablename, policyname, roles, cmd
   from pg_policies
   where schemaname = 'public'
   order by tablename, cmd;
   ```

---

## 4. Funciones RPC Atómicas de Stock

Ambas funciones están definidas con `SECURITY INVOKER` y `SET search_path = public`. Su ejecución está revocada para `public` y `anon`, y concedida exclusivamente al rol `authenticated`.

### 4.1 `registrar_consumo_componente(p_reparacion_id, p_componente_id, p_cantidad, p_notas)`

1. Valida que `auth.uid()` no sea `NULL` y que `p_cantidad > 0`.
2. Verifica que exista la reparación (`p_reparacion_id`).
3. Ejecuta un **bloqueo pesimista** sobre el componente con `SELECT ... FOR UPDATE` en `public.componentes` para evitar condiciones de carrera ante solicitudes simultáneas.
4. Valida `cantidad_stock >= p_cantidad`; si no alcanza, lanza una excepción SQL (`P0001`) con el detalle de stock disponible y solicitado.
5. Descuenta `p_cantidad` de `componentes.cantidad_stock`.
6. Inserta la fila en `reparacion_componente` guardando `precio_unitario_momento` (snapshot del precio actual) y `tecnico_id = auth.uid()`, retornando el `id` creado (`bigint`).

### 4.2 `eliminar_consumo_componente(p_consumo_id)`

1. Valida que `auth.uid()` no sea `NULL`.
2. Bloquea la fila de `reparacion_componente` con `FOR UPDATE` para leer `componente_id` y `cantidad_utilizada`.
3. Elimina el consumo y suma nuevamente `cantidad_utilizada` a `componentes.cantidad_stock` en la misma transacción.

---

## 5. Flujo de Verificación Demo (Paso a Paso)

1. **Autenticación**: crear una cuenta de técnico desde la pantalla de registro de la app (o crear un usuario de prueba directamente en el panel **Authentication → Users** de Supabase) e iniciar sesión.
2. **Lectura de Maestras**: abrir las pestañas **Reparaciones** e **Inventario** y confirmar que aparecen los registros cargados por `seed.sql`.
3. **Transacción atómica (descuento de stock)**:
   - Anotar el `cantidad_stock` actual de un componente (por ejemplo, `MOSFET IRFZ44N` con `18` unidades).
   - Asignar `2` unidades de ese componente a una reparación activa desde la app.
   - Confirmar que en **Table Editor → `reparacion_componente`** aparece la nueva fila con `precio_unitario_momento` y `tecnico_id`, y que en **`componentes`** el stock bajó a `16`.
4. **Validación de stock insuficiente**: intentar asignar una cantidad mayor al stock disponible y verificar que la RPC bloquea la operación y la app muestra el mensaje legible de `AppFailure`.
5. **Reversión de consumo (restauración de stock)**: eliminar el consumo de prueba desde la app y confirmar en **Table Editor** que la fila desaparece de `reparacion_componente` y el stock regresa a `18`.
6. **Prueba de red / error**: activar modo avión en el dispositivo, pulsar actualizar/reintentar y comprobar que la app muestra el mensaje de error de red traducido por `ExceptionMapper` sin perder sesión ni usar base de datos local.
