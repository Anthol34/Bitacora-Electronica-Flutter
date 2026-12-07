# Bitácora Electrónica — Flutter + Supabase

Aplicación Android desarrollada en **Dart y Flutter (Material Design 3)** para la gestión técnica remota de órdenes de reparación microelectrónica, control de inventario de repuestos y registro transaccional de consumo de componentes, aplicando **Clean Architecture**, **MVVM (`provider` + `ChangeNotifier`)**, **Repository Pattern**, navegación protegida con **`go_router`** y backend remoto en **Supabase** (Auth + PostgreSQL + RLS + RPC).

---

## Datos Académicos

- **Institución:** Universidad Laica Eloy Alfaro de Manabí (ULEAM)
- **Carrera:** Tecnologías de la Información — Nivel 7
- **Asignatura:** Desarrollo de Aplicaciones Móviles
- **Docente:** Ing. Edgardo Panchana
- **Repositorio Etapa 1 (Android Nativo — Kotlin/Compose/Room):** [Bitacora-Electronica](https://github.com/Anthol34/Bitacora-Electronica)
- **Repositorio Etapa 2 (Flutter + Supabase):** [Bitacora-Electronica-Flutter](https://github.com/Anthol34/Bitacora-Electronica-Flutter)

### Equipo de Desarrollo
- **Anthony Josue Solórzano Roldán** (`Anthol34`) — Configuración base, `AppFailure`, `SecureLocalStorage` (`flutter_secure_storage`), capa `auth` + `AuthViewModel`, `go_router`, `MultiProvider`, pruebas unitarias de autenticación y liberación Android.
- **Juan David Mendoza Vélez** (`jutdavid`) — Esquema PostgreSQL en Supabase (`supabase/schema.sql`, `seed.sql`, RLS, RPCs atómicas), modelos de dominio, servicios y repositorios remotos de `reparaciones`, `inventario` y `transacciones`, pruebas de repositorios con `mocktail` y documentación backend.
- **Israel Chávez** (`Israel-13-1`) — `SettingsRepository` (`shared_preferences` exclusivo para preferencias visuales), `SettingsViewModel`, `ReparacionesViewModel`, `InventarioViewModel`, `RegistrarConsumoUseCase`, `TransaccionesViewModel` y pruebas unitarias de ViewModels y caso de uso con `mocktail`.
- **Mario Andrés Soriano Gutiérrez** (`Mario Soriano`) — Sistema de diseño Material 3 (paleta Verde Esmeralda `#00875A`), diseño adaptable (`AppShell`, `AdaptiveGrid`, `AdaptiveTwoPane`), todas las pantallas/tarjetas UI, auditoría de accesibilidad (WCAG AA, `Semantics`, 48 dp) y pruebas de widgets adaptables/accesibilidad.

---

## Arquitectura del Sistema

El proyecto aplica **Clean Architecture práctica + MVVM** organizada por funcionalidades (`lib/features/`):

```text
Presentation (Screens & Cards)
   │  context.watch / context.read
   ▼
ViewModel (ChangeNotifier)
   │  inyectado por MultiProvider (sin acceso directo al SDK)
   ▼
Domain (Entities, UseCases, Repository Contracts)
   │
   ▼
Data (Supabase*Repository → traduce errores a AppFailure)
   │
   ▼
Remote Service (Supabase*Service → único punto que usa SupabaseClient)
   │
   ▼
Supabase Cloud (Auth + PostgreSQL + RLS + RPC)
```

### Política estricta de datos y seguridad
- **Sin base de datos local ni modo offline de negocio:** Todas las consultas y mutaciones de `reparaciones`, `componentes` y `reparacion_componente` requieren conexión activa a Supabase. Ante fallos de red se informa al usuario con `AppFailure` y una opción de **Reintentar** (`AsyncStateView`).
- **Sesión segura sin `shared_preferences`:** `SecureLocalStorage` y `SecureGotrueAsyncStorage` (`lib/core/storage/secure_local_storage.dart`) persisten la sesión JWT y los verificadores PKCE sobre `flutter_secure_storage`.
- **Preferencias no críticas:** `shared_preferences` se utiliza únicamente en `SharedPrefsSettingsRepository` para el tema oscuro y la escala tipográfica.
- **Credenciales fuera del repositorio:** `SUPABASE_URL` y `SUPABASE_ANON_KEY` se inyectan exclusivamente en tiempo de compilación/ejecución mediante `--dart-define`.

---

## Modelo de Datos Remoto (Supabase)

El esquema completo, políticas RLS y datos semilla se encuentran en [`supabase/schema.sql`](supabase/schema.sql), [`supabase/seed.sql`](supabase/seed.sql) y la guía detallada en [`supabase/README.md`](supabase/README.md):

1. **Maestra 1 — `public.reparaciones`:** Órdenes técnicas del taller (`equipo`, `marca_modelo`, `falla_reportada`, `diagnostico`, `mediciones_tecnicas`, `estado`, `costo_estimado`, `fecha_ingreso`, `fecha_entrega`, `created_by`).
2. **Maestra 2 — `public.componentes`:** Inventario de repuestos (`nombre`, `categoria`, `especificacion_tecnica`, `cantidad_stock`, `ubicacion_taller`, `precio_unitario`, `fecha_registro`).
3. **Transaccional N:M — `public.reparacion_componente`:** Registro de consumos de repuestos asociados a una reparación (`reparacion_id`, `componente_id`, `cantidad_utilizada`, `precio_unitario_momento`, `notas_instalacion`, `tecnico_id`, `fecha_asignacion`).
4. **Integridad atómica (RPCs):** `registrar_consumo_componente` valida stock con bloqueo `FOR UPDATE`, inserta el consumo y descuenta `cantidad_stock` en una sola transacción; `eliminar_consumo_componente` revierte el registro y restaura el stock.
5. **Row Level Security (RLS):** Acceso denegado a `anon`; habilitado únicamente para usuarios autenticados (`authenticated`).

---

## Navegación Protegida (`go_router`)

Definida en [`lib/app/router.dart`](lib/app/router.dart) con `redirect` y `refreshListenable: authViewModel`:

| Ruta | Pantalla | Acceso |
| :--- | :--- | :--- |
| `/splash` | `SplashScreen` | Pública (restauración inicial de sesión) |
| `/login` | `LoginScreen` | Pública (redirige a `/reparaciones` si autenticado) |
| `/register` | `RegisterScreen` | Pública (redirige a `/reparaciones` si autenticado) |
| `/reparaciones` | `ReparacionesScreen` | Protegida (Shell tab 1) |
| `/reparaciones/nueva` | `ReparacionFormScreen` | Protegida |
| `/reparaciones/:id` | `ReparacionDetailScreen` | Protegida (parámetro `:id`) |
| `/reparaciones/:id/editar` | `ReparacionFormScreen` | Protegida (parámetro `:id`) |
| `/inventario` | `InventarioScreen` | Protegida (Shell tab 2) |
| `/inventario/nuevo` | `ComponenteFormScreen` | Protegida |
| `/inventario/:id/editar` | `ComponenteFormScreen` | Protegida (parámetro `:id`) |
| `/transacciones` | `TransaccionesScreen` | Protegida (Shell tab 3, query `?reparacionId=`) |
| `/transacciones/nueva` | `AsignarComponenteScreen` | Protegida (query `?reparacionId=`) |
| `/configuracion` | `ConfiguracionScreen` | Protegida (Shell tab 4) |

---

## Criterios Opcionales Implementados

- **Diseño adaptable:** `AppShell` alterna entre `NavigationBar` (`< 600 dp`) y `NavigationRail` (`>= 600 dp`, extendido en `>= 840 dp`); listados cambian automáticamente de `ListView` (1 columna) a `GridView` (2–3 columnas); `Login`, `Register`, `ReparacionDetail` y `AsignarComponente` pasan a distribución de dos paneles en orientación horizontal sin desbordamientos.
- **Pruebas automatizadas (`flutter_test` + `mocktail`):** **86 pruebas** unitarias y de widgets ejecutables sin conexión activa a Supabase (Auth, Reparaciones, Inventario, Transacciones, `RegistrarConsumoUseCase`, Configuración, repositorios, adaptación de pantalla y guías de accesibilidad).
- **Accesibilidad:** Etiquetas `Semantics` (`label`, `header`, `liveRegion`), `Tooltip` en acciones, objetivos táctiles mínimos de `48×48 dp`, paleta verificada WCAG AA (`>= 4.5:1`), soporte de modo oscuro y escala tipográfica (`Pequeño`, `Mediano`, `Grande`), verificados mediante `androidTapTargetGuideline`, `labeledTapTargetGuideline` y `textContrastGuideline`.

---

## Ejecución, Pruebas y Compilación Android

### 1. Requisitos previos
- Flutter SDK `3.47+` (Dart `3.13+`)
- Proyecto configurado en Supabase ejecutando `supabase/schema.sql` y `supabase/seed.sql` (ver [`supabase/README.md`](supabase/README.md)).

### 2. Instalar dependencias
```powershell
flutter pub get
```

### 3. Ejecutar en emulador o dispositivo Android
```powershell
flutter run `
  --dart-define=SUPABASE_URL=https://TU-PROYECTO.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=TU_CLAVE_PUBLICA_SUPABASE
```

### 4. Análisis estático y pruebas automatizadas
```powershell
flutter analyze
flutter test
```

### 5. Generar APK Android ejecutable (release)
```powershell
flutter build apk --release `
  --dart-define=SUPABASE_URL=https://TU-PROYECTO.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=TU_CLAVE_PUBLICA_SUPABASE
```
El ejecutable se genera en `build/app/outputs/flutter-apk/app-release.apk`.
