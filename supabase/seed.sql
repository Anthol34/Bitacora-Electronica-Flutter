-- ============================================================================
-- Bitácora Electrónica (Flutter + Supabase)
-- Datos semilla realistas para taller electrónico
-- Ejecutar en Supabase SQL Editor después de supabase/schema.sql
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Reparaciones iniciales (cubre todos los estados válidos)
-- ----------------------------------------------------------------------------

insert into public.reparaciones (
  equipo,
  marca_modelo,
  falla_reportada,
  diagnostico,
  mediciones_tecnicas,
  estado,
  costo_estimado,
  fecha_ingreso,
  fecha_entrega
)
values
  (
    'Fuente Conmutada Industrial',
    'Mean Well LRS-350-24',
    'No entrega voltaje de salida de 24V DC; LED indicador apagado.',
    'Fusible de entrada abierto y MOSFET de conmutación primaria en corto por pico de red.',
    'Vbus rectificado = 0V por F1 abierto; Q1 D-S = 0.4 Ω; NTC1 = 5.2 Ω.',
    'En Diagnóstico',
    38.50,
    now() - interval '3 days',
    null
  ),
  (
    'Amplificador de Audio Estéreo',
    'Yamaha A-S301',
    'Entra en modo protección a los 3 segundos de encender.',
    'Transistor de potencia del canal derecho con fuga Colector-Emisor y capacitor de desacoplo seco.',
    'Offset DC canal R = +1.85V antes de relé; R_CE(Q108) = 42 Ω; C214 ESR = 14.2 Ω.',
    'Esperando pieza',
    65.00,
    now() - interval '5 days',
    null
  ),
  (
    'Placa Madre Portátil',
    'Lenovo IdeaPad 3 15ALC6',
    'No enciende ni carga batería al conectar el cargador de 20V.',
    'Pendiente de inspección térmica y medición de rieles principales.',
    'Consumo inicial en fuente de banco = 0.02A a 20V; pendiente revisar B+ y 3.3V_ALW.',
    'Pendiente',
    45.00,
    now() - interval '1 day',
    null
  ),
  (
    'Tarjeta Inverter Aire Acondicionado',
    'LG Dual Inverter EBR8369',
    'Código de error CH05 de comunicación y ausencia de 12V auxiliares.',
    'Controlador PWM de fuente auxiliar dañado junto con diodo de clamp y optoacoplador.',
    'VCC en IC101 = 6.4V pulsante; salida 12V = 0V; tras reemplazo 12.04V estables y 5.01V en regulador.',
    'Terminado',
    54.00,
    now() - interval '8 days',
    now() - interval '2 days'
  ),
  (
    'Monitor LED 27 pulgadas',
    'Dell P2722H',
    'Imagen parpadea y se apaga el backlight tras 10 minutos de uso.',
    'Capacitores de filtrado en etapa boost de retroiluminación desvalorizados.',
    'V_LED = 44.8V con rizado de 2.3Vpp; C401 medido en 380uF (nominal 1000uF) con ESR alto.',
    'En Diagnóstico',
    29.00,
    now() - interval '2 days',
    null
  ),
  (
    'Estación de Soldadura Digital',
    'Hakko FX-888D',
    'No calienta el cautín y muestra error de sensor H-E.',
    'Cableado interno de resistencia calefactora reparado y ajuste de etapa de potencia.',
    'Resistencia calefactora = 3.1 Ω; sensor térmico = 48.5 Ω a 25 °C; calibración a 350 °C OK.',
    'Terminado',
    22.00,
    now() - interval '10 days',
    now() - interval '6 days'
  );

-- ----------------------------------------------------------------------------
-- 2. Inventario inicial de componentes (cubre las 5 categorías válidas)
-- ----------------------------------------------------------------------------

insert into public.componentes (
  nombre,
  categoria,
  especificacion_tecnica,
  cantidad_stock,
  ubicacion_taller,
  precio_unitario
)
values
  (
    'MOSFET IRFZ44N',
    'Semiconductores',
    'Canal N, 55V, 49A, Rds(on) 17.5 mΩ, encapsulado TO-220',
    18,
    'Gaveta A-01',
    1.45
  ),
  (
    'MOSFET IRF840',
    'Semiconductores',
    'Canal N, 500V, 8A, Rds(on) 0.85 Ω, encapsulado TO-220',
    10,
    'Gaveta A-02',
    2.10
  ),
  (
    'Diodo Schottky MBR20100CT',
    'Semiconductores',
    'Doble cátodo común, 100V, 20A, encapsulado TO-220AB',
    14,
    'Gaveta A-05',
    1.80
  ),
  (
    'Capacitor Electrolítico 1000uF 35V',
    'Pasivos',
    'Low ESR 105 °C, radial 12.5x20 mm, tolerancia ±20%',
    32,
    'Gaveta B-01',
    0.75
  ),
  (
    'Resistencia Metal Film 10 Ω 2W',
    'Pasivos',
    '1% tolerancia, película metálica axial para arranque/snubber',
    45,
    'Gaveta B-04',
    0.25
  ),
  (
    'Termistor NTC 5D-15',
    'Pasivos',
    '5 Ω a 25 °C, corriente máxima 6A, limitador de corriente inrush',
    16,
    'Gaveta B-07',
    0.90
  ),
  (
    'Fusible Cerámico 5A 250V Lento',
    'Protección',
    '5x20 mm retardo de tiempo (T5AL250V)',
    28,
    'Gaveta C-01',
    0.45
  ),
  (
    'Varistor MOV 14D471K',
    'Protección',
    '470V DC / 300V AC RMS, diámetro 14 mm, protección contra sobretensión',
    20,
    'Gaveta C-02',
    0.65
  ),
  (
    'Diodo TVS SMBJ15A',
    'Protección',
    'Unidireccional 15V, 600W pico, encapsulado SMB',
    22,
    'Gaveta C-04',
    0.55
  ),
  (
    'Controlador PWM UC3842B',
    'Circuitos Integrados',
    'Modo corriente hasta 500 kHz, DIP-8, fuentes conmutadas',
    12,
    'Estante D-01',
    1.60
  ),
  (
    'Optoacoplador PC817C',
    'Circuitos Integrados',
    'Aislamiento 5000 Vrms, transistor fotocoupler DIP-4',
    25,
    'Estante D-02',
    0.40
  ),
  (
    'Regulador Lineal AMS1117-3.3',
    'Circuitos Integrados',
    'Salida fija 3.3V, 1A máx, encapsulado SOT-223',
    19,
    'Estante D-04',
    0.50
  ),
  (
    'Amplificador Operacional LM358P',
    'Circuitos Integrados',
    'Doble Op-Amp propósito general, 3V a 32V, DIP-8',
    15,
    'Estante D-05',
    0.60
  ),
  (
    'Malla Desoldadora 2.5mm x 1.5m',
    'Herramienta',
    'Cobre trenzado con flux RMA para limpieza de pads SMD y THT',
    9,
    'Cajón H-01',
    2.80
  ),
  (
    'Pasta Térmica Jeringa 4g',
    'Herramienta',
    'Conductividad térmica 8.5 W/m·K, no conductiva eléctricamente',
    7,
    'Cajón H-03',
    4.50
  );

-- ----------------------------------------------------------------------------
-- 3. Consumos iniciales de ejemplo (referenciando registros sembrados)
-- ----------------------------------------------------------------------------

insert into public.reparacion_componente (
  reparacion_id,
  componente_id,
  cantidad_utilizada,
  precio_unitario_momento,
  notas_instalacion
)
select
  r.id,
  c.id,
  1,
  c.precio_unitario,
  'Reemplazo de controlador PWM en fuente auxiliar de 12V.'
from public.reparaciones r
join public.componentes c on c.nombre = 'Controlador PWM UC3842B'
where r.equipo = 'Tarjeta Inverter Aire Acondicionado'
limit 1;

insert into public.reparacion_componente (
  reparacion_id,
  componente_id,
  cantidad_utilizada,
  precio_unitario_momento,
  notas_instalacion
)
select
  r.id,
  c.id,
  1,
  c.precio_unitario,
  'Cambio de optoacoplador en lazo de retroalimentación.'
from public.reparaciones r
join public.componentes c on c.nombre = 'Optoacoplador PC817C'
where r.equipo = 'Tarjeta Inverter Aire Acondicionado'
limit 1;

insert into public.reparacion_componente (
  reparacion_id,
  componente_id,
  cantidad_utilizada,
  precio_unitario_momento,
  notas_instalacion
)
select
  r.id,
  c.id,
  2,
  c.precio_unitario,
  'Sustitución preventiva de capacitores en etapa boost del backlight.'
from public.reparaciones r
join public.componentes c on c.nombre = 'Capacitor Electrolítico 1000uF 35V'
where r.equipo = 'Monitor LED 27 pulgadas'
limit 1;
