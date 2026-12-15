import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/localization/app_localizations.dart';
import '../../core/widgets/page_scaffold.dart';
import '../comparison/compare_tab.dart';
import '../favorites/favorites_tab.dart';
import '../ingredients/ingredient_library_tab.dart';

/// Discover = ingredient library + favorites + product comparison, in tabs.
/// `initialTab` (query parameter `?tab=favorites|compare|ingredients`) is data passed through the route.
class DiscoverScreen extends ConsumerStatefulWidget {
  final String? initialTab;

  const DiscoverScreen({super.key, this.initialTab});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> with SingleTickerProviderStateMixin {
  static const _tabs = ['ingredients', 'favorites', 'compare'];
  late final TabController _controller = TabController(
    length: _tabs.length,
    vsync: this,
    initialIndex: _indexOf(widget.initialTab),
  );

  int _indexOf(String? tab) {
    final i = _tabs.indexOf(tab ?? '');
    return i < 0 ? 0 : i;
  }

  @override
  void didUpdateWidget(DiscoverScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) _controller.animateTo(_indexOf(widget.initialTab));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: context.t('nav_discover'),
      bottom: TabBar(
        controller: _controller,
        tabs: [
          Tab(text: context.t('tab_ingredients')),
          Tab(text: context.t('favorites')),
          Tab(text: context.t('tab_compare')),
        ],
      ),
      body: TabBarView(controller: _controller, children: const [IngredientLibraryTab(), FavoritesTab(), CompareTab()]),
    );
  }
}
