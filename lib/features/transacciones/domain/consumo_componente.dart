import '../../inventario/domain/componente.dart';
import '../../reparaciones/domain/reparacion.dart';

/// Entidad de dominio que representa el consumo de un componente en una reparación.
class ConsumoComponente {
  const ConsumoComponente({
    this.id,
    required this.reparacionId,
    required this.componenteId,
    required this.cantidadUtilizada,
    this.precioUnitarioMomento = 0.0,
    this.notasInstalacion = '',
    this.tecnicoId,
    this.fechaAsignacion,
    this.reparacion,
    this.componente,
  });

  final int? id;
  final int reparacionId;
  final int componenteId;
  final int cantidadUtilizada;
  final double precioUnitarioMomento;
  final String notasInstalacion;
  final String? tecnicoId;
  final DateTime? fechaAsignacion;

  /// Datos relacionados de la reparación (cuando se consulta con join en Supabase).
  final Reparacion? reparacion;

  /// Datos relacionados del componente (cuando se consulta con join en Supabase).
  final Componente? componente;

  /// Subtotal calculado al precio unitario registrado en el momento del consumo.
  double get subtotal => cantidadUtilizada * precioUnitarioMomento;

  /// Nombre descriptivo del equipo reparado o identificador de respaldo.
  String get equipoNombre => reparacion?.equipo ?? 'Reparación #$reparacionId';

  /// Nombre del componente utilizado o identificador de respaldo.
  String get componenteNombre =>
      componente?.nombre ?? 'Componente #$componenteId';

  /// Categoría del componente utilizado si está disponible en la relación.
  String get componenteCategoria => componente?.categoria ?? '';

  /// Crea una instancia de [ConsumoComponente] a partir de JSON de Supabase.
  factory ConsumoComponente.fromJson(Map<String, dynamic> json) {
    final rawPrecio = json['precio_unitario_momento'];
    final precio = rawPrecio is num
        ? rawPrecio.toDouble()
        : double.tryParse(rawPrecio?.toString() ?? '') ?? 0.0;

    final rawReparacion = json['reparaciones'];
    final rawComponente = json['componentes'];

    return ConsumoComponente(
      id: (json['id'] as num?)?.toInt(),
      reparacionId: (json['reparacion_id'] as num).toInt(),
      componenteId: (json['componente_id'] as num).toInt(),
      cantidadUtilizada: (json['cantidad_utilizada'] as num).toInt(),
      precioUnitarioMomento: precio,
      notasInstalacion: json['notas_instalacion'] as String? ?? '',
      tecnicoId: json['tecnico_id'] as String?,
      fechaAsignacion: _parseDateTime(json['fecha_asignacion']),
      reparacion: rawReparacion is Map
          ? Reparacion.fromJson(Map<String, dynamic>.from(rawReparacion))
          : null,
      componente: rawComponente is Map
          ? Componente.fromJson(Map<String, dynamic>.from(rawComponente))
          : null,
    );
  }

  /// Serializa los campos propios al formato de `public.reparacion_componente`.
  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'reparacion_id': reparacionId,
      'componente_id': componenteId,
      'cantidad_utilizada': cantidadUtilizada,
      'precio_unitario_momento': precioUnitarioMomento,
      'notas_instalacion': notasInstalacion,
      if (tecnicoId != null) 'tecnico_id': tecnicoId,
      if (fechaAsignacion != null)
        'fecha_asignacion': fechaAsignacion!.toUtc().toIso8601String(),
    };
  }

  /// Devuelve una copia de este registro con los campos indicados modificados.
  ConsumoComponente copyWith({
    int? id,
    int? reparacionId,
    int? componenteId,
    int? cantidadUtilizada,
    double? precioUnitarioMomento,
    String? notasInstalacion,
    String? tecnicoId,
    DateTime? fechaAsignacion,
    Reparacion? reparacion,
    Componente? componente,
  }) {
    return ConsumoComponente(
      id: id ?? this.id,
      reparacionId: reparacionId ?? this.reparacionId,
      componenteId: componenteId ?? this.componenteId,
      cantidadUtilizada: cantidadUtilizada ?? this.cantidadUtilizada,
      precioUnitarioMomento:
          precioUnitarioMomento ?? this.precioUnitarioMomento,
      notasInstalacion: notasInstalacion ?? this.notasInstalacion,
      tecnicoId: tecnicoId ?? this.tecnicoId,
      fechaAsignacion: fechaAsignacion ?? this.fechaAsignacion,
      reparacion: reparacion ?? this.reparacion,
      componente: componente ?? this.componente,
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
    return other is ConsumoComponente &&
        other.id == id &&
        other.reparacionId == reparacionId &&
        other.componenteId == componenteId &&
        other.cantidadUtilizada == cantidadUtilizada &&
        other.precioUnitarioMomento == precioUnitarioMomento &&
        other.notasInstalacion == notasInstalacion &&
        other.tecnicoId == tecnicoId &&
        other.fechaAsignacion == fechaAsignacion &&
        other.reparacion == reparacion &&
        other.componente == componente;
  }

  @override
  int get hashCode => Object.hash(
        id,
        reparacionId,
        componenteId,
        cantidadUtilizada,
        precioUnitarioMomento,
        notasInstalacion,
        tecnicoId,
        fechaAsignacion,
        reparacion,
        componente,
      );

  @override
  String toString() {
    return 'ConsumoComponente(id: $id, reparacionId: $reparacionId, '
        'componenteId: $componenteId, cantidad: $cantidadUtilizada)';
  }
}
