import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/status_badge.dart';
import '../domain/reparacion.dart';

/// Tarjeta accesible y adaptable para mostrar una orden de reparación.
class ReparacionCard extends StatelessWidget {
  const ReparacionCard({
    super.key,
    required this.reparacion,
    required this.onTap,
  });

  final Reparacion reparacion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final String fechaTexto = reparacion.fechaIngreso != null
        ? DateFormat('dd/MM/yyyy').format(reparacion.fechaIngreso!.toLocal())
        : 'Sin fecha';
    final String costoTexto = '\$${reparacion.costoEstimado.toStringAsFixed(2)}';
    final String ordenLabel = reparacion.id != null ? '#${reparacion.id}' : 'Nueva';

    return Semantics(
      button: true,
      label:
          'Orden $ordenLabel, ${reparacion.equipo}, ${reparacion.marcaModelo}, '
          'estado ${reparacion.estado}, costo estimado $costoTexto',
      hint: 'Toca para ver el detalle técnico de la reparación',
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reparacion.equipo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            reparacion.marcaModelo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(estado: reparacion.estado, compact: true),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  reparacion.fallaReportada,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                const SizedBox(height: 10),
                const Divider(),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 15,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '$ordenLabel · $fechaTexto',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      costoTexto,
                      style: textTheme.titleSmall?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
