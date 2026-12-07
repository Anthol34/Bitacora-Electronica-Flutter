import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/adaptive_layout.dart';
import '../domain/reparacion.dart';
import 'reparaciones_view_model.dart';

/// Formulario adaptable para crear o editar una orden de reparación técnica.
class ReparacionFormScreen extends StatefulWidget {
  const ReparacionFormScreen({
    super.key,
    this.reparacionId,
    this.initialReparacion,
    this.onSaved,
  });

  final int? reparacionId;
  final Reparacion? initialReparacion;
  final ValueChanged<Reparacion>? onSaved;

  @override
  State<ReparacionFormScreen> createState() => _ReparacionFormScreenState();
}

class _ReparacionFormScreenState extends State<ReparacionFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _equipoController;
  late final TextEditingController _marcaModeloController;
  late final TextEditingController _fallaController;
  late final TextEditingController _diagnosticoController;
  late final TextEditingController _medicionesController;
  late final TextEditingController _costoController;

  Reparacion? _editingReparacion;
  String _estado = AppConstants.estadosReparacion.first;
  DateTime? _fechaEntrega;
  bool _loadingInitial = false;

  bool get _isEditing =>
      widget.reparacionId != null || widget.initialReparacion != null;

  @override
  void initState() {
    super.initState();
    _editingReparacion = widget.initialReparacion;
    _equipoController = TextEditingController();
    _marcaModeloController = TextEditingController();
    _fallaController = TextEditingController();
    _diagnosticoController = TextEditingController();
    _medicionesController = TextEditingController();
    _costoController = TextEditingController(text: '0.00');

    if (_editingReparacion != null) {
      _populateFields(_editingReparacion!);
    } else if (widget.reparacionId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadById());
    }
  }

  Future<void> _loadById() async {
    final ReparacionesViewModel vm = context.read<ReparacionesViewModel>();
    Reparacion? existing;
    for (final Reparacion item in vm.reparaciones) {
      if (item.id == widget.reparacionId) {
        existing = item;
        break;
      }
    }
    if (existing != null) {
      setState(() {
        _editingReparacion = existing;
        _populateFields(existing!);
      });
      return;
    }

    setState(() => _loadingInitial = true);
    final Reparacion? loaded = await vm.getReparacionById(widget.reparacionId!);
    if (!mounted) return;
    setState(() {
      _loadingInitial = false;
      if (loaded != null) {
        _editingReparacion = loaded;
        _populateFields(loaded);
      }
    });
  }

  void _populateFields(Reparacion item) {
    _equipoController.text = item.equipo;
    _marcaModeloController.text = item.marcaModelo;
    _fallaController.text = item.fallaReportada;
    _diagnosticoController.text = item.diagnostico;
    _medicionesController.text = item.medicionesTecnicas;
    _costoController.text = item.costoEstimado.toStringAsFixed(2);
    _estado = AppConstants.estadosReparacion.contains(item.estado)
        ? item.estado
        : AppConstants.estadosReparacion.first;
    _fechaEntrega = item.fechaEntrega;
  }

  @override
  void dispose() {
    _equipoController.dispose();
    _marcaModeloController.dispose();
    _fallaController.dispose();
    _diagnosticoController.dispose();
    _medicionesController.dispose();
    _costoController.dispose();
    super.dispose();
  }

  Future<void> _pickFechaEntrega() async {
    final DateTime initial = _fechaEntrega?.toLocal() ?? DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      helpText: 'Seleccionar fecha estimada o real de entrega',
    );
    if (picked != null && mounted) {
      setState(() => _fechaEntrega = picked);
    }
  }

  Future<void> _submit() async {
    final ReparacionesViewModel vm = context.read<ReparacionesViewModel>();
    vm.clearError();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final double costo =
        double.tryParse(_costoController.text.trim().replaceAll(',', '.')) ??
        0.0;

    final Reparacion base = _editingReparacion ??
        const Reparacion(
          equipo: '',
          marcaModelo: '',
          fallaReportada: '',
        );

    final Reparacion payload = base.copyWith(
      id: _editingReparacion?.id ?? widget.reparacionId,
      equipo: _equipoController.text.trim(),
      marcaModelo: _marcaModeloController.text.trim(),
      fallaReportada: _fallaController.text.trim(),
      diagnostico: _diagnosticoController.text.trim(),
      medicionesTecnicas: _medicionesController.text.trim(),
      estado: _estado,
      costoEstimado: costo,
      fechaEntrega: _fechaEntrega,
      clearFechaEntrega: _fechaEntrega == null,
    );

    final bool ok = _isEditing
        ? await vm.updateReparacion(payload)
        : await vm.createReparacion(payload);

    if (!mounted || !ok) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEditing
              ? 'Reparación actualizada correctamente.'
              : 'Nueva orden de reparación registrada.',
        ),
      ),
    );

    if (widget.onSaved != null) {
      widget.onSaved!(payload);
      return;
    }

    final GoRouter? router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else {
      router?.go('/reparaciones');
    }
  }

  String? _validateRequired(String? value, String field) {
    if ((value?.trim() ?? '').isEmpty) {
      return 'El campo "$field" es obligatorio.';
    }
    return null;
  }

  String? _validateCosto(String? value) {
    final String raw = (value ?? '').trim().replaceAll(',', '.');
    if (raw.isEmpty) return 'Ingresa un costo estimado (0 si no aplica).';
    final double? parsed = double.tryParse(raw);
    if (parsed == null || parsed < 0) {
      return 'Ingresa un monto numérico válido mayor o igual a 0.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final ReparacionesViewModel vm = context.watch<ReparacionesViewModel>();
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Editar reparación' : 'Nueva reparación',
        ),
      ),
      body: SafeArea(
        child: _loadingInitial
            ? const Center(child: CircularProgressIndicator())
            : AdaptiveCenteredContainer(
                maxWidth: 760,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Form(
                      key: _formKey,
                      child: LayoutBuilder(
                        builder: (
                          BuildContext context,
                          BoxConstraints constraints,
                        ) {
                          final bool twoColumns =
                              constraints.maxWidth >= AdaptiveBreakpoints.compactMax;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  _isEditing
                                      ? 'Actualizar datos de la orden'
                                      : 'Datos de ingreso del equipo',
                                  style: textTheme.headlineSmall,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Completa la información técnica que se sincronizará con Supabase.',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 20),
                              if (vm.errorMessage != null) ...[
                                _FormErrorBanner(message: vm.errorMessage!),
                                const SizedBox(height: 16),
                              ],
                              _buildResponsivePair(
                                twoColumns: twoColumns,
                                first: TextFormField(
                                  controller: _equipoController,
                                  enabled: !vm.isSaving,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(
                                    labelText: 'Equipo *',
                                    hintText: 'Ej. Laptop Gamer / Fuente ATX',
                                    prefixIcon: Icon(Icons.devices_other_rounded),
                                  ),
                                  validator: (v) =>
                                      _validateRequired(v, 'Equipo'),
                                ),
                                second: TextFormField(
                                  controller: _marcaModeloController,
                                  enabled: !vm.isSaving,
                                  textCapitalization:
                                      TextCapitalization.words,
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(
                                    labelText: 'Marca y modelo *',
                                    hintText: 'Ej. Asus ROG Strix G15',
                                    prefixIcon: Icon(Icons.qr_code_2_rounded),
                                  ),
                                  validator: (v) =>
                                      _validateRequired(v, 'Marca y modelo'),
                                ),
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _fallaController,
                                enabled: !vm.isSaving,
                                maxLines: 3,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: const InputDecoration(
                                  labelText: 'Falla reportada *',
                                  hintText:
                                      'Describe el síntoma reportado por el cliente...',
                                  prefixIcon: Icon(Icons.report_problem_outlined),
                                  alignLabelWithHint: true,
                                ),
                                validator: (v) =>
                                    _validateRequired(v, 'Falla reportada'),
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _diagnosticoController,
                                enabled: !vm.isSaving,
                                maxLines: 3,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: const InputDecoration(
                                  labelText: 'Diagnóstico técnico',
                                  hintText:
                                      'Hallazgos iniciales, cortos en rieles, IC dañado...',
                                  prefixIcon: Icon(Icons.biotech_outlined),
                                  alignLabelWithHint: true,
                                ),
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _medicionesController,
                                enabled: !vm.isSaving,
                                maxLines: 2,
                                decoration: const InputDecoration(
                                  labelText: 'Mediciones técnicas',
                                  hintText:
                                      'Ej. +19V OK, +3.3VALW 0.4 Ω a GND',
                                  prefixIcon: Icon(Icons.electric_meter_outlined),
                                  alignLabelWithHint: true,
                                ),
                              ),
                              const SizedBox(height: 16),
                              _buildResponsivePair(
                                twoColumns: twoColumns,
                                first: DropdownButtonFormField<String>(
                                  initialValue: _estado,
                                  decoration: const InputDecoration(
                                    labelText: 'Estado',
                                    prefixIcon: Icon(Icons.flag_outlined),
                                  ),
                                  items: [
                                    for (final String e
                                        in AppConstants.estadosReparacion)
                                      DropdownMenuItem<String>(
                                        value: e,
                                        child: Text(e),
                                      ),
                                  ],
                                  onChanged: vm.isSaving
                                      ? null
                                      : (String? value) {
                                          if (value != null) {
                                            setState(() => _estado = value);
                                          }
                                        },
                                ),
                                second: TextFormField(
                                  controller: _costoController,
                                  enabled: !vm.isSaving,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: const InputDecoration(
                                    labelText: 'Costo estimado (\$)',
                                    prefixIcon: Icon(Icons.attach_money_rounded),
                                  ),
                                  validator: _validateCosto,
                                ),
                              ),
                              const SizedBox(height: 16),
                              _DeliveryDatePickerTile(
                                fechaEntrega: _fechaEntrega,
                                enabled: !vm.isSaving,
                                onPick: _pickFechaEntrega,
                                onClear: () =>
                                    setState(() => _fechaEntrega = null),
                              ),
                              const SizedBox(height: 24),
                              Tooltip(
                                message: _isEditing
                                    ? 'Guardar cambios de la orden de reparación'
                                    : 'Registrar nueva orden de reparación',
                                child: FilledButton.icon(
                                  onPressed: vm.isSaving ? null : _submit,
                                  icon: vm.isSaving
                                      ? SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: colorScheme.onPrimary,
                                          ),
                                        )
                                      : const Icon(Icons.save_outlined),
                                  label: Text(
                                    vm.isSaving
                                        ? 'Guardando orden...'
                                        : (_isEditing
                                              ? 'Guardar cambios'
                                              : 'Registrar reparación'),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildResponsivePair({
    required bool twoColumns,
    required Widget first,
    required Widget second,
  }) {
    if (!twoColumns) {
      return Column(
        children: [
          first,
          const SizedBox(height: 16),
          second,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        const SizedBox(width: 16),
        Expanded(child: second),
      ],
    );
  }
}

class _DeliveryDatePickerTile extends StatelessWidget {
  const _DeliveryDatePickerTile({
    required this.fechaEntrega,
    required this.enabled,
    required this.onPick,
    required this.onClear,
  });

  final DateTime? fechaEntrega;
  final bool enabled;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String label = fechaEntrega != null
        ? DateFormat('dd/MM/yyyy').format(fechaEntrega!.toLocal())
        : 'Sin fecha asignada';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(Icons.event_available_outlined, color: colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Fecha de entrega', style: textTheme.labelMedium),
                Text(
                  label,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (fechaEntrega != null)
            IconButton(
              tooltip: 'Quitar fecha de entrega',
              onPressed: enabled ? onClear : null,
              icon: const Icon(Icons.close_rounded),
            ),
          Tooltip(
            message: 'Elegir fecha estimada o real de entrega',
            child: TextButton(
              onPressed: enabled ? onPick : null,
              child: const Text('Elegir'),
            ),
          ),
        ],
      ),
    );
  }
}

class _FormErrorBanner extends StatelessWidget {
  const _FormErrorBanner({required this.message});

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
