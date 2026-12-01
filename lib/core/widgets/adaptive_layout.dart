import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// El marco de navegación ocupa la ventana; solo los formularios limitan ancho.
class AppViewport extends StatelessWidget {
  const AppViewport({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
      builder: (context, constraints) => Theme(
          data: AppTheme.light(desktop: constraints.maxWidth >= 1000),
          child: SizedBox.expand(child: child)));
}

class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.child, this.maxWidth = 1120});
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: SizedBox(width: double.infinity, child: child)));
}

/// Distribuye tarjetas sin alturas fijas: el texto puede crecer sin recortarse.
class AdaptiveCardList extends StatelessWidget {
  const AdaptiveCardList(
      {super.key,
      required this.itemCount,
      required this.itemBuilder,
      this.minCardWidth = 340,
      this.padding = const EdgeInsets.all(20)});

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double minCardWidth;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, constraints) {
        final width = (constraints.maxWidth - padding.horizontal)
            .clamp(0.0, double.infinity);
        final scale = MediaQuery.textScalerOf(context).scale(1);
        final columns =
            ((width + 16) / (minCardWidth * scale.clamp(1.0, 1.6) + 16))
                .floor()
                .clamp(1, 3);
        final cardWidth = (width - (columns - 1) * 16) / columns;
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: padding,
          child: Wrap(spacing: 16, runSpacing: 16, children: [
            for (var i = 0; i < itemCount; i++)
              SizedBox(width: cardWidth, child: itemBuilder(context, i)),
          ]),
        );
      });
}

/// Navegación lateral en escritorio; barra inferior en teléfono.
class AdaptiveNavigationFrame extends StatelessWidget {
  const AdaptiveNavigationFrame(
      {super.key,
      required this.destinations,
      required this.selectedIndex,
      required this.onSelected,
      required this.child,
      required this.accountName,
      required this.roleLabel});

  final List<NavigationDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Widget child;
  final String accountName;
  final String roleLabel;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1000;
        final desktop = constraints.maxWidth >= 720;
        return Scaffold(
            bottomNavigationBar: desktop
                ? null
                : NavigationBar(
                    selectedIndex: selectedIndex,
                    onDestinationSelected: onSelected,
                    destinations: [
                        for (final destination in destinations)
                          NavigationDestination(
                              icon: destination.icon,
                              selectedIcon: destination.selectedIcon,
                              label: destination.label == 'Marketplace'
                                  ? 'Tienda'
                                  : destination.label)
                      ]),
            body: Row(children: [
              if (desktop)
                Container(
                    width: wide ? 232 : 88,
                    color: AppColors.sidebar,
                    child: SafeArea(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                          Padding(
                              padding: EdgeInsets.all(wide ? 24 : 20),
                              child: Row(children: [
                                Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                        color: AppColors.primary,
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                    child: const Icon(Icons.favorite_rounded,
                                        color: Colors.white, size: 22)),
                                if (wide)
                                  const Expanded(
                                      child: Padding(
                                          padding: EdgeInsets.only(left: 12),
                                          child: Text('AgeCare',
                                              style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 23,
                                                  fontWeight:
                                                      FontWeight.w800)))),
                              ])),
                          if (wide)
                            const Padding(
                                padding: EdgeInsets.fromLTRB(24, 12, 24, 16),
                                child: Text('MI ESPACIO',
                                    style: TextStyle(
                                        color: Color(0xFFB8C4D3),
                                        fontSize: 11,
                                        letterSpacing: 1.4))),
                          Expanded(
                              child: ListView(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12),
                                  children: [
                                for (var i = 0; i < destinations.length; i++)
                                  Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Tooltip(
                                        message: destinations[i].label,
                                        child: Material(
                                            color: i == selectedIndex
                                                ? AppColors.primary
                                                : Colors.transparent,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            child: InkWell(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              onTap: () => onSelected(i),
                                              child: Semantics(
                                                selected: i == selectedIndex,
                                                button: true,
                                                label: destinations[i].label,
                                                child: Padding(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 16,
                                                        vertical: 16),
                                                    child: Row(
                                                        mainAxisAlignment: wide
                                                            ? MainAxisAlignment
                                                                .start
                                                            : MainAxisAlignment
                                                                .center,
                                                        children: [
                                                          IconTheme(
                                                              data: IconThemeData(
                                                                  color: i == selectedIndex
                                                                      ? Colors
                                                                          .white
                                                                      : const Color(
                                                                          0xFFB8C4D3)),
                                                              child: i ==
                                                                      selectedIndex
                                                                  ? (destinations[
                                                                              i]
                                                                          .selectedIcon ??
                                                                      destinations[
                                                                              i]
                                                                          .icon)
                                                                  : destinations[
                                                                          i]
                                                                      .icon),
                                                          if (wide)
                                                            Expanded(
                                                                child: Padding(
                                                                    padding: const EdgeInsets
                                                                        .only(
                                                                        left:
                                                                            12),
                                                                    child: Text(
                                                                        destinations[i]
                                                                            .label,
                                                                        style: TextStyle(
                                                                            color: i == selectedIndex
                                                                                ? Colors.white
                                                                                : const Color(0xFFCFD8E6),
                                                                            fontWeight: FontWeight.w600)))),
                                                        ])),
                                              ),
                                            )),
                                      )),
                              ])),
                          if (wide)
                            Container(
                                padding: const EdgeInsets.all(24),
                                decoration: const BoxDecoration(
                                    border: Border(
                                        top: BorderSide(
                                            color: Color(0xFF2D3B4E)))),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(accountName,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700)),
                                      const SizedBox(height: 4),
                                      Text(roleLabel,
                                          style: const TextStyle(
                                              color: Color(0xFFB8C4D3))),
                                    ])),
                        ])))
              else
                const SizedBox.shrink(),
              Expanded(child: child),
            ]));
      });
}
