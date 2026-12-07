import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/adaptive_layout.dart';
import '../../../core/widgets/async_state_view.dart';
import '../domain/reparacion.dart';
import 'reparacion_card.dart';
import 'reparaciones_view_model.dart';

/// Pantalla principal adaptable del listado de órdenes de reparación.
class ReparacionesScreen extends StatefulWidget {
  const ReparacionesScreen({
    super.key,
    this.onCreateReparacion,
    this.onOpenReparacion,
  });

  final VoidCallback? onCreateReparacion;
  final ValueChanged<Reparacion>? onOpenReparacion;

  @override
  State<ReparacionesScreen> createState() => _ReparacionesScreenState();
}

class _ReparacionesScreenState extends State<ReparacionesScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    final ReparacionesViewModel vm = context.read<ReparacionesViewModel>();
    _searchController = TextEditingController(text: vm.searchQuery);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ReparacionesViewModel current = context.read<ReparacionesViewModel>();
      if (current.isEmpty && !current.isLoading && current.errorMessage == null) {
        current.loadReparaciones();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openCreate() {
    if (widget.onCreateReparacion != null) {
      widget.onCreateReparacion!();
      return;
    }
    GoRouter.maybeOf(context)?.push('/reparaciones/nueva');
  }

  void _openDetail(Reparacion reparacion) {
    if (widget.onOpenReparacion != null) {
      widget.onOpenReparacion!(reparacion);
      return;
    }
    if (reparacion.id == null) return;
    GoRouter.maybeOf(context)?.push('/reparaciones/${reparacion.id}');
  }

  void _clearFilters(ReparacionesViewModel vm) {
    _searchController.clear();
    vm.setSearchQuery('');
    vm.setEstadoFilter(ReparacionesViewModel.allEstadoFilter);
  }

  @override
  Widget build(BuildContext context) {
    final ReparacionesViewModel vm = context.watch<ReparacionesViewModel>();
    final List<Reparacion> filtered = vm.filteredReparaciones;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reparaciones'),
        actions: [
          IconButton(
            tooltip: 'Actualizar listado de reparaciones',
            onPressed: vm.isLoading ? null : () => vm.loadReparaciones(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: Semantics(
        button: true,
        label: 'Registrar nueva reparación',
        child: FloatingActionButton.extended(
          tooltip: 'Crear nueva orden de reparación',
          onPressed: _openCreate,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Nueva orden'),
        ),
      ),
      body: Column(
        children: [
          _ReparacionesFilterBar(
            searchController: _searchController,
            selectedEstado: vm.selectedEstado,
            totalCount: vm.reparaciones.length,
            filteredCount: filtered.length,
            onSearchChanged: vm.setSearchQuery,
            onClearSearch: () {
              _searchController.clear();
              vm.setSearchQuery('');
            },
            onEstadoSelected: vm.setEstadoFilter,
          ),
          Expanded(
            child: AsyncStateView(
              isLoading: vm.isLoading,
              isEmpty: vm.isEmpty,
              errorMessage: vm.errorMessage,
              onRetry: vm.loadReparaciones,
              loadingMessage: 'Cargando órdenes de reparación...',
              emptyTitle: 'Sin reparaciones registradas',
              emptyMessage:
                  'Aún no hay equipos ingresados en la bitácora del taller.',
              emptyIcon: Icons.build_circle_outlined,
              emptyAction: FilledButton.icon(
                onPressed: _openCreate,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Registrar reparación'),
              ),
              child: filtered.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(24),
                      children: [
                        const SizedBox(height: 36),
                        Icon(
                          Icons.filter_alt_off_outlined,
                          size: 48,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(height: 12),
                        Semantics(
                          header: true,
                          child: Text(
                            'Sin coincidencias para el filtro actual',
                            textAlign: TextAlign.center,
                            style: textTheme.titleMedium,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Prueba con otro término de búsqueda o restablece el estado.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: Tooltip(
                            message: 'Restablecer búsqueda y filtro de estado',
                            child: OutlinedButton.icon(
                              onPressed: () => _clearFilters(vm),
                              icon: const Icon(Icons.clear_all_rounded),
                              label: const Text('Limpiar filtros'),
                            ),
                          ),
                        ),
                      ],
                    )
                  : AdaptiveGrid(
                      mainAxisExtent: 216,
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                      itemCount: filtered.length,
                      itemBuilder: (BuildContext context, int index) {
                        final Reparacion item = filtered[index];
                        return ReparacionCard(
                          reparacion: item,
                          onTap: () => _openDetail(item),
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

class _ReparacionesFilterBar extends StatelessWidget {
  const _ReparacionesFilterBar({
    required this.searchController,
    required this.selectedEstado,
    required this.totalCount,
    required this.filteredCount,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onEstadoSelected,
  });

  final TextEditingController searchController;
  final String selectedEstado;
  final int totalCount;
  final int filteredCount;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<String> onEstadoSelected;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<String> estados = <String>[
      ReparacionesViewModel.allEstadoFilter,
      ...AppConstants.estadosReparacion,
    ];

    return Material(
      color: colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: searchController,
              onChanged: onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Buscar por equipo, marca, falla o diagnóstico...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: searchController.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Limpiar búsqueda',
                        onPressed: onClearSearch,
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(
            height: 54,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: estados.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (BuildContext context, int index) {
                final String estado = estados[index];
                final bool selected = selectedEstado == estado;
                return Tooltip(
                  message: 'Filtrar reparaciones por estado $estado',
                  child: FilterChip(
                    label: Text(estado),
                    selected: selected,
                    onSelected: (_) => onEstadoSelected(estado),
                  ),
                );
              },
            ),
          ),
          if (totalCount > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  'Mostrando $filteredCount de $totalCount órdenes',
                  style: textTheme.labelSmall,
                ),
              ),
            ),
          const Divider(),
        ],
      ),
    );
  }
}
