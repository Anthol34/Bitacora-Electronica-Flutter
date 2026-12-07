import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../domain/consumo_componente.dart';

/// Tarjeta accesible y adaptable para mostrar un consumo de componente en una reparación.
class ConsumoCard extends StatelessWidget {
  const ConsumoCard({
    super.key,
    required this.consumo,
    this.onTap,
    this.onDelete,
    this.isDeleting = false,
  });

  final ConsumoComponente consumo;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final bool isDeleting;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final String fechaTexto = consumo.fechaAsignacion != null
        ? DateFormat('dd/MM/yyyy HH:mm').format(
            consumo.fechaAsignacion!.toLocal(),
          )
        : 'Fecha pendiente';
    final String subtotalTexto = '\$${consumo.subtotal.toStringAsFixed(2)}';
    final String unitarioTexto =
        '\$${consumo.precioUnitarioMomento.toStringAsFixed(2)} c/u';

    return Semantics(
      container: true,
      explicitChildNodes: true,
      button: onTap != null,
      label:
          '${consumo.componenteNombre}, cantidad ${consumo.cantidadUtilizada}, '
          'usado en ${consumo.equipoNombre}, subtotal $subtotalTexto',
      hint: onTap != null ? 'Toca para ver la orden de reparación' : null,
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
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'x${consumo.cantidadUtilizada}',
                        style: textTheme.labelLarge?.copyWith(
                          color: colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            consumo.componenteNombre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            consumo.componenteCategoria.isNotEmpty
                                ? '${consumo.equipoNombre} · ${consumo.componenteCategoria}'
                                : consumo.equipoNombre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (onDelete != null)
                      IconButton(
                        tooltip: 'Eliminar consumo y devolver stock',
                        onPressed: isDeleting ? null : onDelete,
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: colorScheme.error,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  consumo.notasInstalacion.trim().isNotEmpty
                      ? consumo.notasInstalacion
                      : 'Sin notas de instalación.',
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
                      Icons.schedule_rounded,
                      size: 15,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '$fechaTexto · $unitarioTexto',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      subtotalTexto,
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
