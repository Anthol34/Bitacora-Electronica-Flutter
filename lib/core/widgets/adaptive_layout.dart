import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Clasificación de ancho de ventana siguiendo las guías Material 3.
enum AdaptiveWindowSize { compact, medium, expanded }

/// Breakpoints adaptables oficiales del proyecto:
/// - Compacto: < 600 dp (teléfonos en vertical)
/// - Medio: 600 dp .. 839 dp (teléfonos en horizontal / tablets pequeñas)
/// - Expandido: >= 840 dp (tablets grandes / escritorio)
class AdaptiveBreakpoints {
  const AdaptiveBreakpoints._();

  static const double compactMax = 600.0;
  static const double mediumMax = 840.0;

  static AdaptiveWindowSize fromWidth(double width) {
    if (width < compactMax) return AdaptiveWindowSize.compact;
    if (width < mediumMax) return AdaptiveWindowSize.medium;
    return AdaptiveWindowSize.expanded;
  }

  static AdaptiveWindowSize of(BuildContext context) {
    return fromWidth(MediaQuery.sizeOf(context).width);
  }

  static bool isCompact(double width) => width < compactMax;

  static bool isMedium(double width) =>
      width >= compactMax && width < mediumMax;

  static bool isExpanded(double width) => width >= mediumMax;

  static int columnsForWidth(double width) {
    if (width < compactMax) return 1;
    if (width < mediumMax) return 2;
    return 3;
  }

  static EdgeInsets horizontalPaddingForWidth(double width) {
    if (width < compactMax) {
      return const EdgeInsets.symmetric(horizontal: 16, vertical: 12);
    }
    if (width < mediumMax) {
      return const EdgeInsets.symmetric(horizontal: 24, vertical: 16);
    }
    return const EdgeInsets.symmetric(horizontal: 32, vertical: 20);
  }
}

/// Renderiza una variante de UI distinta según el ancho disponible.
class AdaptiveLayout extends StatelessWidget {
  const AdaptiveLayout({
    super.key,
    required this.compact,
    this.medium,
    this.expanded,
  });

  final WidgetBuilder compact;
  final WidgetBuilder? medium;
  final WidgetBuilder? expanded;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final AdaptiveWindowSize size = AdaptiveBreakpoints.fromWidth(
          constraints.maxWidth,
        );
        switch (size) {
          case AdaptiveWindowSize.compact:
            return compact(context);
          case AdaptiveWindowSize.medium:
            return (medium ?? compact)(context);
          case AdaptiveWindowSize.expanded:
            return (expanded ?? medium ?? compact)(context);
        }
      },
    );
  }
}

/// Listado adaptable que pasa automáticamente de 1 columna (`ListView`)
/// en pantallas compactas a 2 o 3 columnas (`GridView`) en pantallas amplias.
class AdaptiveGrid extends StatelessWidget {
  const AdaptiveGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.padding,
    this.spacing = 12,
    this.mainAxisExtent = 188,
    this.physics = const AlwaysScrollableScrollPhysics(),
    this.shrinkWrap = false,
    this.controller,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final EdgeInsetsGeometry? padding;
  final double spacing;
  final double mainAxisExtent;
  final ScrollPhysics physics;
  final bool shrinkWrap;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final int columns = AdaptiveBreakpoints.columnsForWidth(width);
        final EdgeInsetsGeometry effectivePadding =
            padding ?? AdaptiveBreakpoints.horizontalPaddingForWidth(width);

        if (columns == 1) {
          return ListView.separated(
            controller: controller,
            physics: physics,
            shrinkWrap: shrinkWrap,
            padding: effectivePadding,
            itemCount: itemCount,
            separatorBuilder: (_, _) => SizedBox(height: spacing),
            itemBuilder: itemBuilder,
          );
        }

        final double bodySize =
            Theme.of(context).textTheme.bodyMedium?.fontSize ?? 14.0;
        final double effectiveScale = math.max(
          1.0,
          MediaQuery.textScalerOf(context).scale(bodySize) / 14.0,
        );
        final double effectiveExtent = mainAxisExtent * effectiveScale;

        return GridView.builder(
          controller: controller,
          physics: physics,
          shrinkWrap: shrinkWrap,
          padding: effectivePadding,
          itemCount: itemCount,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: spacing,
            crossAxisSpacing: spacing,
            mainAxisExtent: effectiveExtent,
          ),
          itemBuilder: itemBuilder,
        );
      },
    );
  }
}

/// Contenedor centrado con ancho máximo y scroll seguro para formularios y auth.
class AdaptiveCenteredContainer extends StatelessWidget {
  const AdaptiveCenteredContainer({
    super.key,
    required this.child,
    this.maxWidth = 560,
    this.padding,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final EdgeInsetsGeometry effectivePadding =
            padding ??
            AdaptiveBreakpoints.horizontalPaddingForWidth(constraints.maxWidth);
        return SingleChildScrollView(
          padding: effectivePadding,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: maxWidth,
                minHeight: math.max(
                  0,
                  constraints.maxHeight - effectivePadding.vertical,
                ),
              ),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// Distribución de dos paneles en pantallas >= 600 dp y apilada en compacto,
/// garantizando scroll independiente sin desbordamientos en horizontal.
class AdaptiveTwoPane extends StatelessWidget {
  const AdaptiveTwoPane({
    super.key,
    required this.primary,
    required this.secondary,
    this.breakpoint = AdaptiveBreakpoints.compactMax,
    this.spacing = 24,
    this.primaryFlex = 1,
    this.secondaryFlex = 1,
    this.padding,
  });

  final Widget primary;
  final Widget secondary;
  final double breakpoint;
  final double spacing;
  final int primaryFlex;
  final int secondaryFlex;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final EdgeInsetsGeometry effectivePadding =
            padding ?? AdaptiveBreakpoints.horizontalPaddingForWidth(width);

        if (width < breakpoint) {
          return SingleChildScrollView(
            padding: effectivePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                primary,
                SizedBox(height: spacing),
                secondary,
              ],
            ),
          );
        }

        return Padding(
          padding: effectivePadding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: primaryFlex,
                child: SingleChildScrollView(child: primary),
              ),
              SizedBox(width: spacing),
              Expanded(
                flex: secondaryFlex,
                child: SingleChildScrollView(child: secondary),
              ),
            ],
          ),
        );
      },
    );
  }
}
