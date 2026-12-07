import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/adaptive_layout.dart';
import '../../../core/widgets/async_state_view.dart';
import '../domain/componente.dart';
import 'componente_card.dart';
import 'inventario_view_model.dart';

/// Pantalla principal adaptable del inventario de componentes del taller.
class InventarioScreen extends StatefulWidget {
  const InventarioScreen({
    super.key,
    this.onCreateComponente,
    this.onEditComponente,
  });

  final VoidCallback? onCreateComponente;
  final ValueChanged<Componente>? onEditComponente;

  @override
  State<InventarioScreen> createState() => _InventarioScreenState();
}

class _InventarioScreenState extends State<InventarioScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    final InventarioViewModel vm = context.read<InventarioViewModel>();
    _searchController = TextEditingController(text: vm.searchQuery);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final InventarioViewModel current = context.read<InventarioViewModel>();
      if (current.isEmpty && !current.isLoading && current.errorMessage == null) {
        current.loadComponentes();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openCreate() {
    if (widget.onCreateComponente != null) {
      widget.onCreateComponente!();
      return;
    }
    GoRouter.maybeOf(context)?.push('/inventario/nuevo');
  }

  void _openEdit(Componente item) {
    if (widget.onEditComponente != null) {
      widget.onEditComponente!(item);
      return;
    }
    if (item.id == null) return;
    GoRouter.maybeOf(context)?.push('/inventario/${item.id}/editar');
  }

  void _clearFilters(InventarioViewModel vm) {
    _searchController.clear();
    vm.setSearchQuery('');
    vm.setCategoriaFilter(InventarioViewModel.allCategoriaFilter);
  }

  @override
  Widget build(BuildContext context) {
    final InventarioViewModel vm = context.watch<InventarioViewModel>();
    final List<Componente> filtered = vm.filteredComponentes;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventario'),
        actions: [
          IconButton(
            tooltip: 'Actualizar inventario',
            onPressed: vm.isLoading ? null : () => vm.loadComponentes(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: Semantics(
        button: true,
        label: 'Agregar nuevo componente al inventario',
        child: FloatingActionButton.extended(
          tooltip: 'Registrar nuevo componente',
          onPressed: _openCreate,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Nuevo repuesto'),
        ),
      ),
      body: Column(
        children: [
          _InventarioFilterBar(
            searchController: _searchController,
            selectedCategoria: vm.selectedCategoria,
            totalCount: vm.componentes.length,
            filteredCount: filtered.length,
            onSearchChanged: vm.setSearchQuery,
            onClearSearch: () {
              _searchController.clear();
              vm.setSearchQuery('');
            },
            onCategoriaSelected: vm.setCategoriaFilter,
          ),
          Expanded(
            child: AsyncStateView(
              isLoading: vm.isLoading,
              isEmpty: vm.isEmpty,
              errorMessage: vm.errorMessage,
              onRetry: vm.loadComponentes,
              loadingMessage: 'Cargando inventario de componentes...',
              emptyTitle: 'Inventario vacío',
              emptyMessage:
                  'Aún no hay componentes o insumos registrados en el taller.',
              emptyIcon: Icons.memory_outlined,
              emptyAction: FilledButton.icon(
                onPressed: _openCreate,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Agregar componente'),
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
                            'Sin componentes que coincidan',
                            textAlign: TextAlign.center,
                            style: textTheme.titleMedium,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Cambia el criterio de búsqueda o selecciona otra categoría.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: Tooltip(
                            message: 'Restablecer búsqueda y filtro de categoría',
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
                        final Componente item = filtered[index];
                        return ComponenteCard(
                          componente: item,
                          onTap: () => _openEdit(item),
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

class _InventarioFilterBar extends StatelessWidget {
  const _InventarioFilterBar({
    required this.searchController,
    required this.selectedCategoria,
    required this.totalCount,
    required this.filteredCount,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onCategoriaSelected,
  });

  final TextEditingController searchController;
  final String selectedCategoria;
  final int totalCount;
  final int filteredCount;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<String> onCategoriaSelected;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<String> categorias = <String>[
      InventarioViewModel.allCategoriaFilter,
      ...AppConstants.categoriasComponente,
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
                hintText:
                    'Buscar por nombre, categoría, especificación o ubicación...',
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
              itemCount: categorias.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (BuildContext context, int index) {
                final String categoria = categorias[index];
                final bool selected = selectedCategoria == categoria;
                return Tooltip(
                  message: 'Filtrar inventario por categoría $categoria',
                  child: FilterChip(
                    label: Text(categoria),
                    selected: selected,
                    onSelected: (_) => onCategoriaSelected(categoria),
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
                  'Mostrando $filteredCount de $totalCount componentes',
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
