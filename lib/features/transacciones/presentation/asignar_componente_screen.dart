import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/adaptive_layout.dart';
import '../../../core/widgets/status_badge.dart';
import '../../inventario/domain/componente.dart';
import '../../inventario/presentation/inventario_view_model.dart';
import '../../reparaciones/domain/reparacion.dart';
import '../../reparaciones/presentation/reparaciones_view_model.dart';
import '../domain/registrar_consumo_use_case.dart';
import 'transacciones_view_model.dart';

/// Pantalla adaptable para asignar un componente del inventario a una reparación.
class AsignarComponenteScreen extends StatefulWidget {
  const AsignarComponenteScreen({
    super.key,
    this.initialReparacionId,
    this.onAssigned,
  });

  final int? initialReparacionId;
  final VoidCallback? onAssigned;

  @override
  State<AsignarComponenteScreen> createState() =>
      _AsignarComponenteScreenState();
}

class _AsignarComponenteScreenState extends State<AsignarComponenteScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _cantidadController = TextEditingController(
    text: '1',
  );
  final TextEditingController _notasController = TextEditingController();

  int? _selectedReparacionId;
  int? _selectedComponenteId;

  @override
  void initState() {
    super.initState();
    _selectedReparacionId = widget.initialReparacionId;
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureCatalogsLoaded());
  }

  Future<void> _ensureCatalogsLoaded() async {
    if (!mounted) return;
    final ReparacionesViewModel reparacionesVm =
        context.read<ReparacionesViewModel>();
    final InventarioViewModel inventarioVm =
        context.read<InventarioViewModel>();

    final List<Future<void>> tasks = <Future<void>>[];
    if (reparacionesVm.isEmpty && !reparacionesVm.isLoading) {
      tasks.add(reparacionesVm.loadReparaciones());
    }
    if (inventarioVm.isEmpty && !inventarioVm.isLoading) {
      tasks.add(inventarioVm.loadComponentes());
    }
    if (tasks.isNotEmpty) {
      await Future.wait(tasks);
    }
  }

  @override
  void dispose() {
    _cantidadController.dispose();
    _notasController.dispose();
    super.dispose();
  }

  Reparacion? _findReparacion(List<Reparacion> items, int? id) {
    if (id == null) return null;
    for (final Reparacion item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  Componente? _findComponente(List<Componente> items, int? id) {
    if (id == null) return null;
    for (final Componente item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  void _adjustCantidad(int delta, int maxStock) {
    final int current = int.tryParse(_cantidadController.text.trim()) ?? 1;
    final int upper = maxStock > 0 ? maxStock : 999;
    final int next = (current + delta).clamp(1, upper);
    setState(() {
      _cantidadController.text = next.toString();
    });
  }

  Future<void> _submit(
    Reparacion? reparacion,
    Componente? componente,
  ) async {
    final TransaccionesViewModel transaccionesVm =
        context.read<TransaccionesViewModel>();
    transaccionesVm.clearError();

    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (reparacion == null || componente == null) return;

    final int cantidad = int.tryParse(_cantidadController.text.trim()) ?? 0;

    final bool ok = await transaccionesVm.registrarConsumo(
      reparacion: reparacion,
      componente: componente,
      cantidad: cantidad,
      notas: _notasController.text.trim(),
    );
    if (!mounted || !ok) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Consumo registrado y stock actualizado en inventario.'),
      ),
    );

    if (widget.onAssigned != null) {
      widget.onAssigned!();
      return;
    }

    final GoRouter? router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else {
      router?.go('/transacciones');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ReparacionesViewModel reparacionesVm =
        context.watch<ReparacionesViewModel>();
    final InventarioViewModel inventarioVm =
        context.watch<InventarioViewModel>();
    final TransaccionesViewModel transaccionesVm =
        context.watch<TransaccionesViewModel>();

    final List<Reparacion> reparaciones = reparacionesVm.reparaciones
        .where((Reparacion r) => r.id != null)
        .toList();
    final List<Componente> componentes = inventarioVm.componentes
        .where((Componente c) => c.id != null)
        .toList();

    final Reparacion? selectedReparacion = _findReparacion(
      reparaciones,
      _selectedReparacionId,
    );
    final Componente? selectedComponente = _findComponente(
      componentes,
      _selectedComponenteId,
    );

    final bool catalogsLoading =
        (reparacionesVm.isLoading && reparaciones.isEmpty) ||
        (inventarioVm.isLoading && componentes.isEmpty);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Asignar componente'),
        actions: [
          IconButton(
            tooltip: 'Recargar reparaciones e inventario',
            onPressed: catalogsLoading
                ? null
                : () {
                    reparacionesVm.loadReparaciones();
                    inventarioVm.loadComponentes();
                  },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: catalogsLoading
            ? const Center(child: CircularProgressIndicator())
            : AdaptiveTwoPane(
                primaryFlex: 6,
                secondaryFlex: 5,
                primary: _buildFormCard(
                  context: context,
                  reparaciones: reparaciones,
                  componentes: componentes,
                  selectedReparacion: selectedReparacion,
                  selectedComponente: selectedComponente,
                  transaccionesVm: transaccionesVm,
                ),
                secondary: _ImpactPreviewCard(
                  reparacion: selectedReparacion,
                  componente: selectedComponente,
                  cantidad: int.tryParse(_cantidadController.text.trim()) ?? 0,
                ),
              ),
      ),
    );
  }

  Widget _buildFormCard({
    required BuildContext context,
    required List<Reparacion> reparaciones,
    required List<Componente> componentes,
    required Reparacion? selectedReparacion,
    required Componente? selectedComponente,
    required TransaccionesViewModel transaccionesVm,
  }) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool isReparacionTerminada =
        selectedReparacion?.estado.trim() ==
        RegistrarConsumoUseCase.estadoBloqueado;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Registrar consumo en reparación',
                  style: textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'La operación ejecuta una transacción atómica en Supabase y descuenta el stock automáticamente.',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              if (transaccionesVm.errorMessage != null) ...[
                _TransaccionErrorBanner(message: transaccionesVm.errorMessage!),
                const SizedBox(height: 16),
              ],
              if (reparaciones.isEmpty || componentes.isEmpty) ...[
                _MissingCatalogNotice(
                  missingReparaciones: reparaciones.isEmpty,
                  missingComponentes: componentes.isEmpty,
                ),
                const SizedBox(height: 16),
              ],
              DropdownButtonFormField<int>(
                initialValue: selectedReparacion?.id,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Reparación *',
                  prefixIcon: Icon(Icons.build_outlined),
                ),
                items: [
                  for (final Reparacion rep in reparaciones)
                    DropdownMenuItem<int>(
                      value: rep.id,
                      child: Text(
                        '#${rep.id} · ${rep.equipo} (${rep.estado})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                validator: (int? value) {
                  if (value == null) return 'Selecciona una reparación.';
                  final Reparacion? target = _findReparacion(
                    reparaciones,
                    value,
                  );
                  if (target?.estado.trim() ==
                      RegistrarConsumoUseCase.estadoBloqueado) {
                    return 'No puedes asignar repuestos a una orden Terminada.';
                  }
                  return null;
                },
                onChanged: transaccionesVm.isSaving
                    ? null
                    : (int? value) {
                        transaccionesVm.clearError();
                        setState(() => _selectedReparacionId = value);
                      },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                initialValue: selectedComponente?.id,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Componente del inventario *',
                  prefixIcon: Icon(Icons.memory_rounded),
                ),
                items: [
                  for (final Componente comp in componentes)
                    DropdownMenuItem<int>(
                      value: comp.id,
                      child: Text(
                        '${comp.nombre} · Stock: ${comp.cantidadStock} '
                        '(\$${comp.precioUnitario.toStringAsFixed(2)})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                validator: (int? value) {
                  if (value == null) return 'Selecciona un componente.';
                  final Componente? comp = _findComponente(componentes, value);
                  if (comp != null && comp.cantidadStock <= 0) {
                    return 'Este componente no tiene stock disponible.';
                  }
                  return null;
                },
                onChanged: transaccionesVm.isSaving
                    ? null
                    : (int? value) {
                        transaccionesVm.clearError();
                        setState(() => _selectedComponenteId = value);
                      },
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _cantidadController,
                      enabled: !transaccionesVm.isSaving,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Cantidad utilizada *',
                        prefixIcon: Icon(Icons.numbers_rounded),
                      ),
                      onChanged: (_) {
                        transaccionesVm.clearError();
                        setState(() {});
                      },
                      validator: (String? value) {
                        final int? qty = int.tryParse((value ?? '').trim());
                        if (qty == null || qty <= 0) {
                          return 'Ingresa una cantidad mayor a cero.';
                        }
                        if (selectedComponente != null &&
                            qty > selectedComponente.cantidadStock) {
                          return 'Supera el stock disponible (${selectedComponente.cantidadStock}).';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.outlined(
                    tooltip: 'Disminuir cantidad',
                    onPressed: transaccionesVm.isSaving
                        ? null
                        : () => _adjustCantidad(
                            -1,
                            selectedComponente?.cantidadStock ?? 999,
                          ),
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  IconButton.outlined(
                    tooltip: 'Aumentar cantidad',
                    onPressed: transaccionesVm.isSaving
                        ? null
                        : () => _adjustCantidad(
                            1,
                            selectedComponente?.cantidadStock ?? 999,
                          ),
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notasController,
                enabled: !transaccionesVm.isSaving,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Notas de instalación',
                  hintText:
                      'Ej. Reemplazo en etapa primaria de fuente con pasta térmica nueva',
                  prefixIcon: Icon(Icons.note_alt_outlined),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 24),
              Tooltip(
                message: isReparacionTerminada
                    ? 'No disponible para órdenes en estado Terminado'
                    : 'Registrar consumo y descontar stock en Supabase',
                child: FilledButton.icon(
                  onPressed:
                      transaccionesVm.isSaving ||
                          reparaciones.isEmpty ||
                          componentes.isEmpty ||
                          isReparacionTerminada
                      ? null
                      : () => _submit(selectedReparacion, selectedComponente),
                  icon: transaccionesVm.isSaving
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colorScheme.onPrimary,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline_rounded),
                  label: Text(
                    transaccionesVm.isSaving
                        ? 'Procesando transacción...'
                        : 'Registrar consumo',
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

class _ImpactPreviewCard extends StatelessWidget {
  const _ImpactPreviewCard({
    required this.reparacion,
    required this.componente,
    required this.cantidad,
  });

  final Reparacion? reparacion;
  final Componente? componente;
  final int cantidad;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final int stockActual = componente?.cantidadStock ?? 0;
    final int stockRestante = stockActual - cantidad;
    final double subtotal =
        (componente?.precioUnitario ?? 0.0) * (cantidad > 0 ? cantidad : 0);

    return Card(
      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Resumen de transacción',
                style: textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 14),
            if (reparacion != null) ...[
              Text('Orden seleccionada', style: textTheme.labelSmall),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '#${reparacion!.id} · ${reparacion!.equipo}',
                      style: textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(estado: reparacion!.estado, compact: true),
                ],
              ),
              const SizedBox(height: 2),
              Text(reparacion!.marcaModelo, style: textTheme.bodySmall),
            ] else
              Text(
                'Selecciona una reparación para ver el detalle de la orden.',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 16),
            if (componente != null) ...[
              Text('Componente seleccionado', style: textTheme.labelSmall),
              const SizedBox(height: 4),
              Text(componente!.nombre, style: textTheme.titleMedium),
              Text(
                '${componente!.categoria}'
                '${componente!.ubicacionTaller.isNotEmpty ? ' · ${componente!.ubicacionTaller}' : ''}',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Stock actual'),
                  Text(
                    '$stockActual unidades',
                    style: textTheme.labelLarge,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Semantics(
                liveRegion: true,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Stock tras consumo'),
                    Text(
                      stockRestante >= 0
                          ? '$stockRestante unidades'
                          : 'Stock insuficiente',
                      style: textTheme.labelLarge?.copyWith(
                        color: stockRestante >= 0
                            ? colorScheme.primary
                            : colorScheme.error,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Subtotal estimado', style: textTheme.titleSmall),
                  Text(
                    '\$${subtotal.toStringAsFixed(2)}',
                    style: textTheme.titleLarge?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ] else
              Text(
                'Selecciona un componente del inventario para calcular el impacto en stock.',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MissingCatalogNotice extends StatelessWidget {
  const _MissingCatalogNotice({
    required this.missingReparaciones,
    required this.missingComponentes,
  });

  final bool missingReparaciones;
  final bool missingComponentes;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String message = missingReparaciones && missingComponentes
        ? 'Registra primero al menos una reparación y un componente en inventario.'
        : (missingReparaciones
              ? 'No hay reparaciones disponibles para asignar componentes.'
              : 'No hay componentes registrados en el inventario.');

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: colorScheme.onTertiaryContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onTertiaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TransaccionErrorBanner extends StatelessWidget {
  const _TransaccionErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              Icons.error_outline_rounded,
              color: colorScheme.onErrorContainer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onErrorContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
