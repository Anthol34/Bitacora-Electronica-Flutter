import 'package:flutter/material.dart';

import '../domain/componente.dart';

/// Tarjeta accesible y adaptable para mostrar un componente del inventario.
class ComponenteCard extends StatelessWidget {
  const ComponenteCard({
    super.key,
    required this.componente,
    required this.onTap,
  });

  final Componente componente;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final String precioTexto =
        '\$${componente.precioUnitario.toStringAsFixed(2)}';
    final String ubicacionTexto = componente.ubicacionTaller.trim().isNotEmpty
        ? componente.ubicacionTaller.trim()
        : 'Sin ubicación';

    return Semantics(
      button: true,
      label:
          '${componente.nombre}, categoría ${componente.categoria}, '
          'stock disponible ${componente.cantidadStock}, '
          'precio unitario $precioTexto, ubicación $ubicacionTexto',
      hint: 'Toca para editar este componente',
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
                            componente.nombre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            componente.categoria,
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
                    const SizedBox(width: 8),
                    _StockBadge(stock: componente.cantidadStock),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  componente.especificacionTecnica.trim().isNotEmpty
                      ? componente.especificacionTecnica
                      : 'Sin especificación técnica registrada.',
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
                      Icons.place_outlined,
                      size: 15,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        ubicacionTexto,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      precioTexto,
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

class _StockBadge extends StatelessWidget {
  const _StockBadge({required this.stock});

  final int stock;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    late final Color bg;
    late final Color fg;
    late final IconData icon;
    late final String label;

    if (stock <= 0) {
      bg = colorScheme.errorContainer;
      fg = colorScheme.onErrorContainer;
      icon = Icons.warning_amber_rounded;
      label = 'Sin stock';
    } else if (stock <= 3) {
      bg = colorScheme.tertiaryContainer;
      fg = colorScheme.onTertiaryContainer;
      icon = Icons.inventory_outlined;
      label = 'Stock: $stock';
    } else {
      bg = colorScheme.primaryContainer;
      fg = colorScheme.onPrimaryContainer;
      icon = Icons.check_circle_outline_rounded;
      label = 'Stock: $stock';
    }

    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
            Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
