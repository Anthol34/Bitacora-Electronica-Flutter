import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/adaptive_layout.dart';
import '../../../core/widgets/async_state_view.dart';
import '../../../core/widgets/status_badge.dart';
import '../../transacciones/domain/consumo_componente.dart';
import '../../transacciones/domain/registrar_consumo_use_case.dart';
import '../../transacciones/presentation/transacciones_view_model.dart';
import '../domain/reparacion.dart';
import 'reparaciones_view_model.dart';

/// Pantalla adaptable de detalle técnico de una orden de reparación.
class ReparacionDetailScreen extends StatefulWidget {
  const ReparacionDetailScreen({
    super.key,
    required this.reparacionId,
    this.onEdit,
    this.onAssignComponent,
    this.onDeleted,
  });

  final int reparacionId;
  final ValueChanged<Reparacion>? onEdit;
  final ValueChanged<Reparacion>? onAssignComponent;
  final VoidCallback? onDeleted;

  @override
  State<ReparacionDetailScreen> createState() => _ReparacionDetailScreenState();
}

class _ReparacionDetailScreenState extends State<ReparacionDetailScreen> {
  bool _loadingDetail = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _loadingDetail = true);
    final ReparacionesViewModel reparacionesVm =
        context.read<ReparacionesViewModel>();
    final TransaccionesViewModel? transaccionesVm = _maybeReadTransacciones(
      context,
    );

    await reparacionesVm.getReparacionById(widget.reparacionId);
    if (transaccionesVm != null && mounted) {
      await transaccionesVm.loadConsumos(reparacionId: widget.reparacionId);
    }
    if (mounted) {
      setState(() => _loadingDetail = false);
    }
  }

  TransaccionesViewModel? _maybeReadTransacciones(BuildContext context) {
    try {
      return context.read<TransaccionesViewModel>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  TransaccionesViewModel? _maybeWatchTransacciones(BuildContext context) {
    try {
      return context.watch<TransaccionesViewModel>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  Reparacion? _findCurrent(ReparacionesViewModel vm) {
    for (final Reparacion item in vm.reparaciones) {
      if (item.id == widget.reparacionId) return item;
    }
    return null;
  }

  Future<void> _changeEstado(Reparacion reparacion, String nuevoEstado) async {
    if (reparacion.estado == nuevoEstado) return;
    final ReparacionesViewModel vm = context.read<ReparacionesViewModel>();
    final DateTime? fechaEntrega =
        nuevoEstado == RegistrarConsumoUseCase.estadoBloqueado &&
            reparacion.fechaEntrega == null
        ? DateTime.now()
        : reparacion.fechaEntrega;

    final bool ok = await vm.updateReparacion(
      reparacion.copyWith(
        estado: nuevoEstado,
        fechaEntrega: fechaEntrega,
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Estado actualizado a "$nuevoEstado".'
              : (vm.errorMessage ?? 'No se pudo actualizar el estado.'),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Reparacion reparacion) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Eliminar reparación'),
          content: Text(
            '¿Deseas eliminar la orden de "${reparacion.equipo}"? '
            'Esta acción no se puede deshacer.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    final ReparacionesViewModel vm = context.read<ReparacionesViewModel>();
    final bool ok = await vm.deleteReparacion(widget.reparacionId);
    if (!mounted) return;

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            vm.errorMessage ?? 'No se pudo eliminar la reparación.',
          ),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Reparación eliminada.')),
    );
    if (widget.onDeleted != null) {
      widget.onDeleted!();
      return;
    }
    final GoRouter? router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else {
      router?.go('/reparaciones');
    }
  }

  void _openEdit(Reparacion reparacion) {
    if (widget.onEdit != null) {
      widget.onEdit!(reparacion);
      return;
    }
    GoRouter.maybeOf(context)?.push('/reparaciones/${widget.reparacionId}/editar');
  }

  void _openAssignComponent(Reparacion reparacion) {
    if (widget.onAssignComponent != null) {
      widget.onAssignComponent!(reparacion);
      return;
    }
    GoRouter.maybeOf(context)?.push(
      '/transacciones/nueva?reparacionId=${widget.reparacionId}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final ReparacionesViewModel vm = context.watch<ReparacionesViewModel>();
    final TransaccionesViewModel? transaccionesVm = _maybeWatchTransacciones(
      context,
    );
    final Reparacion? reparacion = _findCurrent(vm);

    return Scaffold(
      appBar: AppBar(
        title: Text('Orden #${widget.reparacionId}'),
        actions: [
          if (reparacion != null) ...[
            IconButton(
              tooltip: 'Editar reparación',
              onPressed: vm.isSaving ? null : () => _openEdit(reparacion),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Eliminar reparación',
              onPressed: vm.isSaving ? null : () => _confirmDelete(reparacion),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ],
      ),
      body: SafeArea(
        child: AsyncStateView(
          isLoading: _loadingDetail || vm.isLoading,
          isEmpty: reparacion == null,
          errorMessage: vm.errorMessage,
          onRetry: _loadData,
          loadingMessage: 'Cargando detalle técnico...',
          emptyTitle: 'Reparación no encontrada',
          emptyMessage:
              'La orden #${widget.reparacionId} no está disponible o fue eliminada.',
          emptyIcon: Icons.search_off_rounded,
          child: reparacion == null
              ? const SizedBox.shrink()
              : _DetailBody(
                  reparacion: reparacion,
                  isSaving: vm.isSaving,
                  transaccionesVm: transaccionesVm,
                  onChangeEstado: (String estado) =>
                      _changeEstado(reparacion, estado),
                  onAssignComponent: () => _openAssignComponent(reparacion),
                ),
        ),
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({
    required this.reparacion,
    required this.isSaving,
    required this.transaccionesVm,
    required this.onChangeEstado,
    required this.onAssignComponent,
  });

  final Reparacion reparacion;
  final bool isSaving;
  final TransaccionesViewModel? transaccionesVm;
  final ValueChanged<String> onChangeEstado;
  final VoidCallback onAssignComponent;

  @override
  Widget build(BuildContext context) {
    final List<ConsumoComponente> consumos = transaccionesVm != null
        ? transaccionesVm!.consumosForReparacion(reparacion.id ?? -1)
        : const <ConsumoComponente>[];

    final Widget primaryPane = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TechnicalInfoCard(reparacion: reparacion),
        const SizedBox(height: 16),
        _StatusLifecycleCard(
          currentEstado: reparacion.estado,
          isSaving: isSaving,
          onSelectEstado: onChangeEstado,
        ),
      ],
    );

    final Widget secondaryPane = _ConsumedComponentsCard(
      reparacion: reparacion,
      consumos: consumos,
      isLoading: transaccionesVm?.isLoading ?? false,
      onAssignComponent: onAssignComponent,
    );

    return AdaptiveTwoPane(
      primaryFlex: 6,
      secondaryFlex: 5,
      primary: primaryPane,
      secondary: secondaryPane,
    );
  }
}

class _TechnicalInfoCard extends StatelessWidget {
  const _TechnicalInfoCard({required this.reparacion});

  final Reparacion reparacion;

  String _formatDate(DateTime? date) {
    if (date == null) return 'Pendiente';
    return DateFormat('dd/MM/yyyy HH:mm').format(date.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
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
                      Semantics(
                        header: true,
                        child: Text(
                          reparacion.equipo,
                          style: textTheme.headlineSmall,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        reparacion.marcaModelo,
                        style: textTheme.titleSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                StatusBadge(estado: reparacion.estado),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 14),
            _DetailField(
              icon: Icons.report_problem_outlined,
              label: 'Falla reportada',
              value: reparacion.fallaReportada,
            ),
            _DetailField(
              icon: Icons.biotech_outlined,
              label: 'Diagnóstico técnico',
              value: reparacion.diagnostico.trim().isNotEmpty
                  ? reparacion.diagnostico
                  : 'Sin diagnóstico registrado todavía.',
            ),
            _DetailField(
              icon: Icons.electric_meter_outlined,
              label: 'Mediciones técnicas',
              value: reparacion.medicionesTecnicas.trim().isNotEmpty
                  ? reparacion.medicionesTecnicas
                  : 'Sin mediciones registradas.',
            ),
            const Divider(),
            const SizedBox(height: 12),
            Wrap(
              spacing: 20,
              runSpacing: 12,
              children: [
                _MetaMetric(
                  label: 'Costo estimado',
                  value: '\$${reparacion.costoEstimado.toStringAsFixed(2)}',
                  highlight: true,
                ),
                _MetaMetric(
                  label: 'Ingreso',
                  value: _formatDate(reparacion.fechaIngreso),
                ),
                _MetaMetric(
                  label: 'Entrega',
                  value: _formatDate(reparacion.fechaEntrega),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailField extends StatelessWidget {
  const _DetailField({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(value, style: textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaMetric extends StatelessWidget {
  const _MetaMetric({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: textTheme.labelSmall),
        const SizedBox(height: 2),
        Text(
          value,
          style: textTheme.titleSmall?.copyWith(
            color: highlight ? colorScheme.primary : colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _StatusLifecycleCard extends StatelessWidget {
  const _StatusLifecycleCard({
    required this.currentEstado,
    required this.isSaving,
    required this.onSelectEstado,
  });

  final String currentEstado;
  final bool isSaving;
  final ValueChanged<String> onSelectEstado;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Cambiar estado de la orden',
                style: textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Actualiza el avance de la reparación en Supabase.',
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final String estado in AppConstants.estadosReparacion)
                  Tooltip(
                    message: 'Cambiar estado a $estado',
                    child: ChoiceChip(
                      label: Text(estado),
                      selected: currentEstado == estado,
                      onSelected: isSaving
                          ? null
                          : (bool selected) {
                              if (selected) onSelectEstado(estado);
                            },
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ConsumedComponentsCard extends StatelessWidget {
  const _ConsumedComponentsCard({
    required this.reparacion,
    required this.consumos,
    required this.isLoading,
    required this.onAssignComponent,
  });

  final Reparacion reparacion;
  final List<ConsumoComponente> consumos;
  final bool isLoading;
  final VoidCallback onAssignComponent;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool isLocked =
        reparacion.estado.trim() == RegistrarConsumoUseCase.estadoBloqueado;
    final double totalRepuestos = consumos.fold<double>(
      0,
      (double sum, ConsumoComponente item) => sum + item.subtotal,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Componentes consumidos',
                      style: textTheme.titleMedium,
                    ),
                  ),
                ),
                if (consumos.isNotEmpty)
                  Text(
                    '\$${totalRepuestos.toStringAsFixed(2)}',
                    style: textTheme.titleSmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              isLocked
                  ? 'Orden en estado Terminado: no admite nuevos consumos.'
                  : 'Asigna repuestos del inventario con descuento automático de stock.',
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            if (isLoading && consumos.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (consumos.isEmpty)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.45,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Aún no se han asignado componentes a esta orden.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              Column(
                children: [
                  for (final ConsumoComponente item in consumos) ...[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Semantics(
                        label: 'Cantidad utilizada: ${item.cantidadUtilizada}',
                        child: ExcludeSemantics(
                          child: CircleAvatar(
                            backgroundColor: colorScheme.primaryContainer,
                            foregroundColor: colorScheme.onPrimaryContainer,
                            child: Text('${item.cantidadUtilizada}'),
                          ),
                        ),
                      ),
                      title: Text(item.componenteNombre),
                      subtitle: item.notasInstalacion.trim().isNotEmpty
                          ? Text(item.notasInstalacion)
                          : null,
                      trailing: Text(
                        '\$${item.subtotal.toStringAsFixed(2)}',
                        style: textTheme.labelLarge?.copyWith(
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                    const Divider(),
                  ],
                ],
              ),
            const SizedBox(height: 16),
            Tooltip(
              message: isLocked
                  ? 'No disponible en reparaciones terminadas'
                  : 'Asignar un componente del inventario a esta reparación',
              child: FilledButton.icon(
                onPressed: isLocked ? null : onAssignComponent,
                icon: const Icon(Icons.add_shopping_cart_rounded),
                label: const Text('Asignar componente'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
