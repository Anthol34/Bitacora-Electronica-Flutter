import '../../../core/constants/app_constants.dart';

/// Entidad de dominio que representa un componente o insumo del taller.
class Componente {
  const Componente({
    this.id,
    required this.nombre,
    required this.categoria,
    this.especificacionTecnica = '',
    this.cantidadStock = 0,
    this.ubicacionTaller = '',
    this.precioUnitario = 0.0,
    this.fechaRegistro,
  });

  final int? id;
  final String nombre;
  final String categoria;
  final String especificacionTecnica;
  final int cantidadStock;
  final String ubicacionTaller;
  final double precioUnitario;
  final DateTime? fechaRegistro;

  /// Crea una instancia de [Componente] a partir de una fila JSON de Supabase.
  factory Componente.fromJson(Map<String, dynamic> json) {
    final rawPrecio = json['precio_unitario'];
    final precio = rawPrecio is num
        ? rawPrecio.toDouble()
        : double.tryParse(rawPrecio?.toString() ?? '') ?? 0.0;

    return Componente(
      id: (json['id'] as num?)?.toInt(),
      nombre: json['nombre'] as String? ?? '',
      categoria: json['categoria'] as String? ??
          AppConstants.categoriasComponente.first,
      especificacionTecnica: json['especificacion_tecnica'] as String? ?? '',
      cantidadStock: (json['cantidad_stock'] as num?)?.toInt() ?? 0,
      ubicacionTaller: json['ubicacion_taller'] as String? ?? '',
      precioUnitario: precio,
      fechaRegistro: _parseDateTime(json['fecha_registro']),
    );
  }

  /// Serializa todos los campos al formato de columnas de `public.componentes`.
  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'nombre': nombre,
      'categoria': categoria,
      'especificacion_tecnica': especificacionTecnica,
      'cantidad_stock': cantidadStock,
      'ubicacion_taller': ubicacionTaller,
      'precio_unitario': precioUnitario,
      if (fechaRegistro != null)
        'fecha_registro': fechaRegistro!.toUtc().toIso8601String(),
    };
  }

  /// Payload para inserción en Supabase dejando `id` y `fecha_registro` a PostgreSQL.
  Map<String, dynamic> toInsertJson() {
    return {
      'nombre': nombre,
      'categoria': categoria,
      'especificacion_tecnica': especificacionTecnica,
      'cantidad_stock': cantidadStock,
      'ubicacion_taller': ubicacionTaller,
      'precio_unitario': precioUnitario,
      if (fechaRegistro != null)
        'fecha_registro': fechaRegistro!.toUtc().toIso8601String(),
    };
  }

  /// Payload para actualización en Supabase sin sobreescribir `id` ni `fecha_registro`.
  Map<String, dynamic> toUpdateJson() {
    return {
      'nombre': nombre,
      'categoria': categoria,
      'especificacion_tecnica': especificacionTecnica,
      'cantidad_stock': cantidadStock,
      'ubicacion_taller': ubicacionTaller,
      'precio_unitario': precioUnitario,
    };
  }

  /// Devuelve una copia de este componente con los campos indicados modificados.
  Componente copyWith({
    int? id,
    String? nombre,
    String? categoria,
    String? especificacionTecnica,
    int? cantidadStock,
    String? ubicacionTaller,
    double? precioUnitario,
    DateTime? fechaRegistro,
  }) {
    return Componente(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      categoria: categoria ?? this.categoria,
      especificacionTecnica:
          especificacionTecnica ?? this.especificacionTecnica,
      cantidadStock: cantidadStock ?? this.cantidadStock,
      ubicacionTaller: ubicacionTaller ?? this.ubicacionTaller,
      precioUnitario: precioUnitario ?? this.precioUnitario,
      fechaRegistro: fechaRegistro ?? this.fechaRegistro,
    );
  }

  static DateTime? _parseDateTime(Object? value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Componente &&
        other.id == id &&
        other.nombre == nombre &&
        other.categoria == categoria &&
        other.especificacionTecnica == especificacionTecnica &&
        other.cantidadStock == cantidadStock &&
        other.ubicacionTaller == ubicacionTaller &&
        other.precioUnitario == precioUnitario &&
        other.fechaRegistro == fechaRegistro;
  }

  @override
  int get hashCode => Object.hash(
        id,
        nombre,
        categoria,
        especificacionTecnica,
        cantidadStock,
        ubicacionTaller,
        precioUnitario,
        fechaRegistro,
      );

  @override
  String toString() {
    return 'Componente(id: $id, nombre: $nombre, stock: $cantidadStock)';
  }
}
