import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/adaptive_layout.dart';
import '../domain/componente.dart';
import 'inventario_view_model.dart';

/// Formulario adaptable para crear, editar o eliminar un componente de inventario.
class ComponenteFormScreen extends StatefulWidget {
  const ComponenteFormScreen({
    super.key,
    this.componenteId,
    this.initialComponente,
    this.onSaved,
    this.onDeleted,
  });

  final int? componenteId;
  final Componente? initialComponente;
  final ValueChanged<Componente>? onSaved;
  final VoidCallback? onDeleted;

  @override
  State<ComponenteFormScreen> createState() => _ComponenteFormScreenState();
}

class _ComponenteFormScreenState extends State<ComponenteFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _nombreController;
  late final TextEditingController _especificacionController;
  late final TextEditingController _stockController;
  late final TextEditingController _precioController;
  late final TextEditingController _ubicacionController;

  Componente? _editingComponente;
  String _categoria = AppConstants.categoriasComponente.first;
  bool _loadingInitial = false;

  bool get _isEditing =>
      widget.componenteId != null || widget.initialComponente != null;

  @override
  void initState() {
    super.initState();
    _editingComponente = widget.initialComponente;
    _nombreController = TextEditingController();
    _especificacionController = TextEditingController();
    _stockController = TextEditingController(text: '0');
    _precioController = TextEditingController(text: '0.00');
    _ubicacionController = TextEditingController();

    if (_editingComponente != null) {
      _populateFields(_editingComponente!);
    } else if (widget.componenteId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadById());
    }
  }

  Future<void> _loadById() async {
    final InventarioViewModel vm = context.read<InventarioViewModel>();
    Componente? existing;
    for (final Componente item in vm.componentes) {
      if (item.id == widget.componenteId) {
        existing = item;
        break;
      }
    }
    if (existing != null) {
      setState(() {
        _editingComponente = existing;
        _populateFields(existing!);
      });
      return;
    }

    setState(() => _loadingInitial = true);
    final Componente? loaded = await vm.getComponenteById(widget.componenteId!);
    if (!mounted) return;
    setState(() {
      _loadingInitial = false;
      if (loaded != null) {
        _editingComponente = loaded;
        _populateFields(loaded);
      }
    });
  }

  void _populateFields(Componente item) {
    _nombreController.text = item.nombre;
    _especificacionController.text = item.especificacionTecnica;
    _stockController.text = item.cantidadStock.toString();
    _precioController.text = item.precioUnitario.toStringAsFixed(2);
    _ubicacionController.text = item.ubicacionTaller;
    _categoria = AppConstants.categoriasComponente.contains(item.categoria)
        ? item.categoria
        : AppConstants.categoriasComponente.first;
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _especificacionController.dispose();
    _stockController.dispose();
    _precioController.dispose();
    _ubicacionController.dispose();
    super.dispose();
  }

  void _adjustStock(int delta) {
    final int current = int.tryParse(_stockController.text.trim()) ?? 0;
    final int next = (current + delta).clamp(0, 999999);
    _stockController.text = next.toString();
  }

  Future<void> _submit() async {
    final InventarioViewModel vm = context.read<InventarioViewModel>();
    vm.clearError();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final int stock = int.tryParse(_stockController.text.trim()) ?? 0;
    final double precio =
        double.tryParse(_precioController.text.trim().replaceAll(',', '.')) ??
        0.0;

    final Componente base =
        _editingComponente ??
        Componente(nombre: '', categoria: _categoria);

    final Componente payload = base.copyWith(
      id: _editingComponente?.id ?? widget.componenteId,
      nombre: _nombreController.text.trim(),
      categoria: _categoria,
      especificacionTecnica: _especificacionController.text.trim(),
      cantidadStock: stock,
      ubicacionTaller: _ubicacionController.text.trim(),
      precioUnitario: precio,
    );

    final bool ok = _isEditing
        ? await vm.updateComponente(payload)
        : await vm.createComponente(payload);

    if (!mounted || !ok) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEditing
              ? 'Componente actualizado en inventario.'
              : 'Componente registrado en inventario.',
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
      router?.go('/inventario');
    }
  }

  Future<void> _confirmDelete() async {
    final int? targetId = _editingComponente?.id ?? widget.componenteId;
    if (targetId == null) return;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Eliminar componente'),
          content: Text(
            '¿Deseas eliminar "${_nombreController.text.trim()}" del inventario? '
            'Si está vinculado a consumos previos, Supabase bloqueará su borrado.',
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

    final InventarioViewModel vm = context.read<InventarioViewModel>();
    final bool ok = await vm.deleteComponente(targetId);
    if (!mounted) return;

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            vm.errorMessage ?? 'No se pudo eliminar el componente.',
          ),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Componente eliminado del inventario.')),
    );
    if (widget.onDeleted != null) {
      widget.onDeleted!();
      return;
    }
    final GoRouter? router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else {
      router?.go('/inventario');
    }
  }

  String? _validateNombre(String? value) {
    if ((value?.trim() ?? '').isEmpty) {
      return 'Ingresa el nombre del componente o repuesto.';
    }
    return null;
  }

  String? _validateStock(String? value) {
    final int? parsed = int.tryParse((value ?? '').trim());
    if (parsed == null || parsed < 0) {
      return 'Ingresa un número entero mayor o igual a 0.';
    }
    return null;
  }

  String? _validatePrecio(String? value) {
    final String raw = (value ?? '').trim().replaceAll(',', '.');
    final double? parsed = double.tryParse(raw);
    if (parsed == null || parsed < 0) {
      return 'Ingresa un precio válido mayor o igual a 0.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final InventarioViewModel vm = context.watch<InventarioViewModel>();
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar componente' : 'Nuevo componente'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Eliminar componente',
              onPressed: vm.isSaving ? null : _confirmDelete,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
        ],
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
                                      ? 'Actualizar componente'
                                      : 'Registrar componente o insumo',
                                  style: textTheme.headlineSmall,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Define stock, ubicación y precio unitario para asignarlo a reparaciones.',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 20),
                              if (vm.errorMessage != null) ...[
                                _InventarioErrorBanner(message: vm.errorMessage!),
                                const SizedBox(height: 16),
                              ],
                              _buildResponsivePair(
                                twoColumns: twoColumns,
                                first: TextFormField(
                                  controller: _nombreController,
                                  enabled: !vm.isSaving,
                                  textCapitalization: TextCapitalization.words,
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(
                                    labelText: 'Nombre *',
                                    hintText: 'Ej. MOSFET IRF540N',
                                    prefixIcon: Icon(Icons.memory_rounded),
                                  ),
                                  validator: _validateNombre,
                                ),
                                second: DropdownButtonFormField<String>(
                                  initialValue: _categoria,
                                  decoration: const InputDecoration(
                                    labelText: 'Categoría *',
                                    prefixIcon: Icon(Icons.category_outlined),
                                  ),
                                  items: [
                                    for (final String cat
                                        in AppConstants.categoriasComponente)
                                      DropdownMenuItem<String>(
                                        value: cat,
                                        child: Text(cat),
                                      ),
                                  ],
                                  onChanged: vm.isSaving
                                      ? null
                                      : (String? value) {
                                          if (value != null) {
                                            setState(() => _categoria = value);
                                          }
                                        },
                                ),
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _especificacionController,
                                enabled: !vm.isSaving,
                                maxLines: 2,
                                decoration: const InputDecoration(
                                  labelText: 'Especificación técnica',
                                  hintText: 'Ej. 100V 33A Canal N TO-220',
                                  prefixIcon: Icon(Icons.tune_rounded),
                                  alignLabelWithHint: true,
                                ),
                              ),
                              const SizedBox(height: 16),
                              _buildResponsivePair(
                                twoColumns: twoColumns,
                                first: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller: _stockController,
                                        enabled: !vm.isSaving,
                                        keyboardType: TextInputType.number,
                                        decoration: const InputDecoration(
                                          labelText: 'Stock disponible *',
                                          prefixIcon: Icon(
                                            Icons.inventory_2_outlined,
                                          ),
                                        ),
                                        validator: _validateStock,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    IconButton.outlined(
                                      tooltip: 'Disminuir stock en 1',
                                      onPressed: vm.isSaving
                                          ? null
                                          : () => _adjustStock(-1),
                                      icon: const Icon(Icons.remove_rounded),
                                    ),
                                    IconButton.outlined(
                                      tooltip: 'Aumentar stock en 1',
                                      onPressed: vm.isSaving
                                          ? null
                                          : () => _adjustStock(1),
                                      icon: const Icon(Icons.add_rounded),
                                    ),
                                  ],
                                ),
                                second: TextFormField(
                                  controller: _precioController,
                                  enabled: !vm.isSaving,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: const InputDecoration(
                                    labelText: 'Precio unitario (\$)',
                                    prefixIcon: Icon(Icons.attach_money_rounded),
                                  ),
                                  validator: _validatePrecio,
                                ),
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _ubicacionController,
                                enabled: !vm.isSaving,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: const InputDecoration(
                                  labelText: 'Ubicación en taller',
                                  hintText: 'Ej. Gaveta B-04 / Estante 2',
                                  prefixIcon: Icon(Icons.place_outlined),
                                ),
                              ),
                              const SizedBox(height: 24),
                              Tooltip(
                                message: _isEditing
                                    ? 'Guardar cambios del componente'
                                    : 'Registrar componente en inventario',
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
                                        ? 'Guardando componente...'
                                        : (_isEditing
                                              ? 'Guardar cambios'
                                              : 'Registrar componente'),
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

class _InventarioErrorBanner extends StatelessWidget {
  const _InventarioErrorBanner({required this.message});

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
