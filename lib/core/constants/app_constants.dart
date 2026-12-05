class AppConstants {
  const AppConstants._();

  static const String appTitle = 'Bitácora Electrónica';
  static const String appSubtitle = 'Gestión Técnica de Taller';

  static const List<String> estadosReparacion = [
    'Pendiente',
    'En Diagnóstico',
    'Esperando pieza',
    'Terminado',
  ];

  static const List<String> categoriasComponente = [
    'Semiconductores',
    'Pasivos',
    'Protección',
    'Herramienta',
    'Circuitos Integrados',
  ];
}
