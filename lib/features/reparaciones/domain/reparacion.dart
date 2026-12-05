import '../../../core/constants/app_constants.dart';

/// Entidad de dominio que representa una orden de reparación técnica.
class Reparacion {
  const Reparacion({
    this.id,
    required this.equipo,
    required this.marcaModelo,
    required this.fallaReportada,
    this.diagnostico = '',
    this.medicionesTecnicas = '',
    this.estado = 'Pendiente',
    this.costoEstimado = 0.0,
    this.fechaIngreso,
    this.fechaEntrega,
    this.createdBy,
  });

  final int? id;
  final String equipo;
  final String marcaModelo;
  final String fallaReportada;
  final String diagnostico;
  final String medicionesTecnicas;
  final String estado;
  final double costoEstimado;
  final DateTime? fechaIngreso;
  final DateTime? fechaEntrega;
  final String? createdBy;

  /// Crea una instancia de [Reparacion] a partir de una fila JSON de Supabase.
  factory Reparacion.fromJson(Map<String, dynamic> json) {
    final rawCosto = json['costo_estimado'];
    final costo = rawCosto is num
        ? rawCosto.toDouble()
        : double.tryParse(rawCosto?.toString() ?? '') ?? 0.0;

    return Reparacion(
      id: (json['id'] as num?)?.toInt(),
      equipo: json['equipo'] as String? ?? '',
      marcaModelo: json['marca_modelo'] as String? ?? '',
      fallaReportada: json['falla_reportada'] as String? ?? '',
      diagnostico: json['diagnostico'] as String? ?? '',
      medicionesTecnicas: json['mediciones_tecnicas'] as String? ?? '',
      estado:
          json['estado'] as String? ?? AppConstants.estadosReparacion.first,
      costoEstimado: costo,
      fechaIngreso: _parseDateTime(json['fecha_ingreso']),
      fechaEntrega: _parseDateTime(json['fecha_entrega']),
      createdBy: json['created_by'] as String?,
    );
  }

  /// Serializa todos los campos al formato de columnas de `public.reparaciones`.
  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'equipo': equipo,
      'marca_modelo': marcaModelo,
      'falla_reportada': fallaReportada,
      'diagnostico': diagnostico,
      'mediciones_tecnicas': medicionesTecnicas,
      'estado': estado,
      'costo_estimado': costoEstimado,
      if (fechaIngreso != null)
        'fecha_ingreso': fechaIngreso!.toUtc().toIso8601String(),
      'fecha_entrega': fechaEntrega?.toUtc().toIso8601String(),
      if (createdBy != null) 'created_by': createdBy,
    };
  }

  /// Payload para inserción en Supabase dejando `id`, `fecha_ingreso` y
  /// `created_by` a los valores por defecto/triggers de PostgreSQL si son nulos.
  Map<String, dynamic> toInsertJson() {
    return {
      'equipo': equipo,
      'marca_modelo': marcaModelo,
      'falla_reportada': fallaReportada,
      'diagnostico': diagnostico,
      'mediciones_tecnicas': medicionesTecnicas,
      'estado': estado,
      'costo_estimado': costoEstimado,
      if (fechaIngreso != null)
        'fecha_ingreso': fechaIngreso!.toUtc().toIso8601String(),
      if (fechaEntrega != null)
        'fecha_entrega': fechaEntrega!.toUtc().toIso8601String(),
      if (createdBy != null) 'created_by': createdBy,
    };
  }

  /// Payload para actualización en Supabase sin sobreescribir `id` ni auditoría.
  Map<String, dynamic> toUpdateJson() {
    return {
      'equipo': equipo,
      'marca_modelo': marcaModelo,
      'falla_reportada': fallaReportada,
      'diagnostico': diagnostico,
      'mediciones_tecnicas': medicionesTecnicas,
      'estado': estado,
      'costo_estimado': costoEstimado,
      'fecha_entrega': fechaEntrega?.toUtc().toIso8601String(),
    };
  }

  /// Devuelve una copia de esta reparación con los campos indicados modificados.
  Reparacion copyWith({
    int? id,
    String? equipo,
    String? marcaModelo,
    String? fallaReportada,
    String? diagnostico,
    String? medicionesTecnicas,
    String? estado,
    double? costoEstimado,
    DateTime? fechaIngreso,
    DateTime? fechaEntrega,
    bool clearFechaEntrega = false,
    String? createdBy,
  }) {
    return Reparacion(
      id: id ?? this.id,
      equipo: equipo ?? this.equipo,
      marcaModelo: marcaModelo ?? this.marcaModelo,
      fallaReportada: fallaReportada ?? this.fallaReportada,
      diagnostico: diagnostico ?? this.diagnostico,
      medicionesTecnicas: medicionesTecnicas ?? this.medicionesTecnicas,
      estado: estado ?? this.estado,
      costoEstimado: costoEstimado ?? this.costoEstimado,
      fechaIngreso: fechaIngreso ?? this.fechaIngreso,
      fechaEntrega:
          clearFechaEntrega ? null : (fechaEntrega ?? this.fechaEntrega),
      createdBy: createdBy ?? this.createdBy,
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
    return other is Reparacion &&
        other.id == id &&
        other.equipo == equipo &&
        other.marcaModelo == marcaModelo &&
        other.fallaReportada == fallaReportada &&
        other.diagnostico == diagnostico &&
        other.medicionesTecnicas == medicionesTecnicas &&
        other.estado == estado &&
        other.costoEstimado == costoEstimado &&
        other.fechaIngreso == fechaIngreso &&
        other.fechaEntrega == fechaEntrega &&
        other.createdBy == createdBy;
  }

  @override
  int get hashCode => Object.hash(
        id,
        equipo,
        marcaModelo,
        fallaReportada,
        diagnostico,
        medicionesTecnicas,
        estado,
        costoEstimado,
        fechaIngreso,
        fechaEntrega,
        createdBy,
      );

  @override
  String toString() {
    return 'Reparacion(id: $id, equipo: $equipo, estado: $estado)';
  }
}
