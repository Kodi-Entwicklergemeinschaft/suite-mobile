import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/localizations.dart';
import 'package:template_b/core/providers/scroll_appbar_notifier.dart';
import 'package:template_b/feat/home/controller/home_controller.dart';
import 'package:template_b/feat/home/data/models/home_config.dart';
import 'package:template_b/feat/services/controller/locality_filter_draft_controller.dart';

final _localityFilterScrollProvider =
    NotifierProvider.autoDispose<ScrollAppBarNotifier, bool>(
      () => ScrollAppBarNotifier(),
    );

/// Full-screen multiselect locality filter, reached from the Services
/// screen's filter icon. Reads and writes the same global [homeProvider]
/// state the Home screen's locality widget uses, so a change made here is
/// immediately reflected on Home and vice versa — no separate state.
class LocalityFilterScreen extends BaseStatefulWidget {
  const LocalityFilterScreen({super.key});

  @override
  ConsumerState<LocalityFilterScreen> createState() =>
      _LocalityFilterScreenState();
}

class _LocalityFilterScreenState
    extends BaseStatefulWidgetState<LocalityFilterScreen> {
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(homeProvider.notifier).loadAllLocalitiesForFilter(),
    );
    _scrollController = ScrollController()..addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    ref
        .read(_localityFilterScrollProvider.notifier)
        .update(_scrollController.offset > 0);
  }

  void _toggle(LocalityItem item, int max) {
    final applied = ref
        .read(localityFilterDraftProvider.notifier)
        .toggle(item.id, max);
    if (!applied) {
      AppSnackBar.showError(
        context,
        'maximum_localities_selected'.tr.replaceFirst('{count}', '$max'),
      );
    }
  }

  void _reset() {
    ref.read(localityFilterDraftProvider.notifier).reset();
  }

  void _apply() {
    final homeState = ref.read(homeProvider);
    final selectedIds = ref.read(localityFilterDraftProvider);
    final selected = homeState.filterLocalityItems
        .where((item) => selectedIds.contains(item.id))
        .toList();
    ref.read(homeProvider.notifier).setSelectedLocalities(selected);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final homeState = ref.watch(homeProvider);
    final localityItems = homeState.filterLocalityItems;
    final maxSelection = homeState.config?.localities?.maxLocalities ?? 3;
    final selectedIds = ref.watch(localityFilterDraftProvider);
    final hasSelection = selectedIds.isNotEmpty;
    final isScrolled = ref.watch(_localityFilterScrollProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: isScrolled
            ? colorScheme.primary.withValues(alpha: 0.1)
            : Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: Semantics(
          button: true,
          label: 'back_button_label'.tr,
          child: IconButton(
            onPressed: () => context.pop(),
            icon: ExcludeSemantics(
              child: Icon(Icons.arrow_back, color: colorScheme.onSurface),
            ),
          ),
        ),
        title: CommonText(
          titleText: 'filter_by_locality'.tr,
          textStyle: TextStyle(
            fontSize: 20.sp,
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
        actions: [
          Semantics(
            button: true,
            label: 'reset'.tr,
            child: IconButton(
              onPressed: hasSelection ? _reset : null,
              icon: ExcludeSemantics(
                child: Icon(
                  Icons.refresh,
                  color: hasSelection
                      ? colorScheme.primary
                      : colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child:
                  homeState.isLoadingFilterLocalities && localityItems.isEmpty
                  ? const Center(child: CommonCircularProgessIndicator())
                  : SingleChildScrollView(
                      controller: _scrollController,
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 16.h,
                      ),
                      child: Wrap(
                        spacing: 10.w,
                        runSpacing: 10.h,
                        children: localityItems
                            .map(
                              (item) => FilterChipWidget(
                                label: item.label ?? '',
                                isSelected: selectedIds.contains(item.id),
                                onTap: () => _toggle(item, maxSelection),
                              ),
                            )
                            .toList(),
                      ),
                    ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 20.h),
              child: AppButton(
                'applyFilters'.tr,
                mainAxisSize: MainAxisSize.max,
                onPressed: _apply,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
