import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/adaptive_layout.dart';
import '../../../core/widgets/async_state_view.dart';
import '../../reparaciones/domain/reparacion.dart';
import '../../reparaciones/presentation/reparaciones_view_model.dart';
import '../domain/consumo_componente.dart';
import 'consumo_card.dart';
import 'transacciones_view_model.dart';

/// Pantalla adaptable para consultar y revertir consumos de componentes en reparaciones.
class TransaccionesScreen extends StatefulWidget {
  const TransaccionesScreen({
    super.key,
    this.initialReparacionId,
    this.onAssignNew,
    this.onOpenReparacion,
  });

  final int? initialReparacionId;
  final ValueChanged<int?>? onAssignNew;
  final ValueChanged<int>? onOpenReparacion;

  @override
  State<TransaccionesScreen> createState() => _TransaccionesScreenState();
}

class _TransaccionesScreenState extends State<TransaccionesScreen> {
  int? _selectedReparacionId;

  @override
  void initState() {
    super.initState();
    _selectedReparacionId = widget.initialReparacionId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<TransaccionesViewModel>().loadConsumos(
        reparacionId: _selectedReparacionId,
      );
      final ReparacionesViewModel? repVm = _maybeReadReparaciones(context);
      if (repVm != null && repVm.isEmpty && !repVm.isLoading) {
        repVm.loadReparaciones();
      }
    });
  }

  ReparacionesViewModel? _maybeReadReparaciones(BuildContext context) {
    try {
      return context.read<ReparacionesViewModel>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  ReparacionesViewModel? _maybeWatchReparaciones(BuildContext context) {
    try {
      return context.watch<ReparacionesViewModel>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> _reload() {
    return context.read<TransaccionesViewModel>().loadConsumos(
      reparacionId: _selectedReparacionId,
    );
  }

  void _onSelectReparacionFilter(int? reparacionId) {
    if (_selectedReparacionId == reparacionId) return;
    setState(() => _selectedReparacionId = reparacionId);
    context.read<TransaccionesViewModel>().loadConsumos(
      reparacionId: reparacionId,
    );
  }

  void _openAssign() {
    if (widget.onAssignNew != null) {
      widget.onAssignNew!(_selectedReparacionId);
      return;
    }
    final String route = _selectedReparacionId != null
        ? '/transacciones/nueva?reparacionId=$_selectedReparacionId'
        : '/transacciones/nueva';
    GoRouter.maybeOf(context)?.push(route);
  }

  void _openReparacion(int reparacionId) {
    if (widget.onOpenReparacion != null) {
      widget.onOpenReparacion!(reparacionId);
      return;
    }
    GoRouter.maybeOf(context)?.push('/reparaciones/$reparacionId');
  }

  Future<void> _confirmDelete(ConsumoComponente consumo) async {
    final int? consumoId = consumo.id;
    if (consumoId == null) return;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Revertir consumo'),
          content: Text(
            '¿Deseas eliminar el consumo de ${consumo.cantidadUtilizada}x '
            '"${consumo.componenteNombre}"? El stock se devolverá automáticamente '
            'al inventario en Supabase.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Revertir consumo'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    final TransaccionesViewModel vm = context.read<TransaccionesViewModel>();
    final bool ok = await vm.eliminarConsumo(consumoId);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Consumo eliminado y stock restaurado.'
              : (vm.errorMessage ?? 'No se pudo eliminar el consumo.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final TransaccionesViewModel vm = context.watch<TransaccionesViewModel>();
    final ReparacionesViewModel? reparacionesVm = _maybeWatchReparaciones(
      context,
    );
    final List<ConsumoComponente> consumos = vm.consumos;
    final double totalMonto = consumos.fold<double>(
      0,
      (double sum, ConsumoComponente item) => sum + item.subtotal,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Consumos de repuestos'),
        actions: [
          IconButton(
            tooltip: 'Actualizar consumos',
            onPressed: vm.isLoading ? null : _reload,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: Semantics(
        button: true,
        label: 'Registrar nuevo consumo de componente',
        child: FloatingActionButton.extended(
          tooltip: 'Asignar componente a una reparación',
          onPressed: _openAssign,
          icon: const Icon(Icons.add_shopping_cart_rounded),
          label: const Text('Asignar repuesto'),
        ),
      ),
      body: Column(
        children: [
          _TransaccionesHeaderBar(
            reparaciones: reparacionesVm?.reparaciones ?? const <Reparacion>[],
            selectedReparacionId: _selectedReparacionId,
            totalRegistros: consumos.length,
            totalMonto: totalMonto,
            onFilterChanged: _onSelectReparacionFilter,
          ),
          Expanded(
            child: AsyncStateView(
              isLoading: vm.isLoading,
              isEmpty: vm.isEmpty,
              errorMessage: vm.errorMessage,
              onRetry: _reload,
              loadingMessage: 'Cargando consumos de componentes...',
              emptyTitle: 'Sin consumos registrados',
              emptyMessage: _selectedReparacionId != null
                  ? 'Esta reparación aún no tiene componentes asignados.'
                  : 'Asigna componentes del inventario a una reparación activa.',
              emptyIcon: Icons.swap_horiz_rounded,
              emptyAction: FilledButton.icon(
                onPressed: _openAssign,
                icon: const Icon(Icons.add_shopping_cart_rounded),
                label: const Text('Asignar componente'),
              ),
              child: AdaptiveGrid(
                mainAxisExtent: 224,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                itemCount: consumos.length,
                itemBuilder: (BuildContext context, int index) {
                  final ConsumoComponente item = consumos[index];
                  return ConsumoCard(
                    consumo: item,
                    isDeleting: vm.isSaving,
                    onTap: () => _openReparacion(item.reparacionId),
                    onDelete: item.id != null ? () => _confirmDelete(item) : null,
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TransaccionesHeaderBar extends StatelessWidget {
  const _TransaccionesHeaderBar({
    required this.reparaciones,
    required this.selectedReparacionId,
    required this.totalRegistros,
    required this.totalMonto,
    required this.onFilterChanged,
  });

  final List<Reparacion> reparaciones;
  final int? selectedReparacionId;
  final int totalRegistros;
  final double totalMonto;
  final ValueChanged<int?> onFilterChanged;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<Reparacion> validReparaciones = reparaciones
        .where((Reparacion r) => r.id != null)
        .toList();
    final int? safeSelected =
        validReparaciones.any((Reparacion r) => r.id == selectedReparacionId)
        ? selectedReparacionId
        : null;

    return Material(
      color: colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool wide =
                    constraints.maxWidth >= AdaptiveBreakpoints.compactMax;
                final Widget filterDropdown = DropdownButtonFormField<int?>(
                  initialValue: safeSelected,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Filtrar por reparación',
                    prefixIcon: Icon(Icons.filter_list_rounded),
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Todas las reparaciones'),
                    ),
                    for (final Reparacion rep in validReparaciones)
                      DropdownMenuItem<int?>(
                        value: rep.id,
                        child: Text(
                          '#${rep.id} · ${rep.equipo} (${rep.estado})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: onFilterChanged,
                );

                final Widget summaryPill = Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        size: 20,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$totalRegistros movimientos · \$${totalMonto.toStringAsFixed(2)}',
                        style: textTheme.labelLarge?.copyWith(
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                );

                if (!wide) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (validReparaciones.isNotEmpty) ...[
                        filterDropdown,
                        const SizedBox(height: 10),
                      ],
                      summaryPill,
                    ],
                  );
                }

                return Row(
                  children: [
                    if (validReparaciones.isNotEmpty)
                      Expanded(child: filterDropdown)
                    else
                      const Spacer(),
                    const SizedBox(width: 16),
                    summaryPill,
                  ],
                );
              },
            ),
          ),
          const Divider(),
        ],
      ),
    );
  }
}
