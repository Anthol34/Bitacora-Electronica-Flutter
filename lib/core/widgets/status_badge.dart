import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Badge accesible y de alto contraste para representar el estado de una reparación.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.estado,
    this.compact = false,
  });

  final String estado;
  final bool compact;

  IconData _iconForStatus(String status) {
    switch (status) {
      case 'Pendiente':
        return Icons.schedule_rounded;
      case 'En Diagnóstico':
        return Icons.biotech_rounded;
      case 'Esperando pieza':
        return Icons.hourglass_top_rounded;
      case 'Terminado':
        return Icons.check_circle_outline_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Brightness brightness = Theme.of(context).brightness;
    final StatusColorPair colors = AppColors.statusColors(estado, brightness);
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Semantics(
      label: 'Estado de reparación: $estado',
      child: ExcludeSemantics(
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 10,
            vertical: compact ? 4 : 6,
          ),
          decoration: BoxDecoration(
            color: colors.background,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _iconForStatus(estado),
                size: compact ? 14 : 16,
                color: colors.foreground,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  estado,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: (compact
                          ? textTheme.labelSmall
                          : textTheme.labelMedium)
                      ?.copyWith(
                    color: colors.foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
