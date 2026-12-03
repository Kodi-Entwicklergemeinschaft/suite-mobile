import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:template_c/core/widgets/common_calendar.dart';
import 'package:template_c/core/widgets/floating_header_slivers.dart';
import 'package:template_c/core/widgets/lazy_indexed_stack.dart';
import 'package:template_c/feat/home/controller/home_controller.dart';
import 'package:template_c/feat/home/state/home_state.dart';
import 'package:template_c/feat/home/widgets/home_app_bar.dart';
import 'package:template_c/feat/home/widgets/home_default_view.dart';
import 'package:template_c/feat/home/widgets/home_single_day_view.dart';
import 'package:template_c/feat/home/widgets/home_tab_bar_widget.dart';
import 'package:template_c/feat/home/widgets/seven_days_preview_row.dart';
import 'package:template_c/feat/home/widgets/seven_days_view.dart';
import 'package:template_c/feat/location_selection/presentation/location_selection_params.dart';
import 'package:template_c/feat/profile/presentation/profile_bottom_sheet.dart';
import 'package:go_router/go_router.dart';
import 'package:template_c/router/route_constant.dart';

import '../../profile/controllers/profile_controller.dart';

class HomeScreen extends BaseStatefulWidget {
  const HomeScreen({super.key});

  @override
  String get screenName => RouteConstant.home.name;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends BaseStatefulWidgetState<HomeScreen> {
  static const int _indexDefault = 0;
  static const int _indexToday = 1;
  static const int _indexTomorrow = 2;
  static const int _indexSevenDays = 3;
  static const int _indexCustom = 4;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(homeControllerProvider.notifier).loadHomeConfig(),
    );
  }

  int _activeIndex(HomeTab? tab) => switch (tab) {
    HomeTab.heute => _indexToday,
    HomeTab.morgen => _indexTomorrow,
    HomeTab.siebenTage => _indexSevenDays,
    HomeTab.customDate => _indexCustom,
    null => _indexDefault,
  };

  Future<void> _refreshActiveTab(WidgetRef ref, HomeState state) {
    final tab = state.activeTab;
    if (tab == null) return HomeDefaultView.refresh(ref);
    if (tab == HomeTab.customDate) {
      final range = state.selectedDateRange;
      if (range == null) return HomeDefaultView.refresh(ref);
      return HomeSingleDayView.customRange(range).refresh(ref);
    }
    if (tab == HomeTab.siebenTage) {
      return Future.wait(
        SevenDaysView.days().map(
          (day) => SevenDaysPreviewRow.refresh(ref, day.dayKey),
        ),
      );
    }
    final dayView = _dayViewFor(tab);
    return dayView?.refresh(ref) ?? HomeDefaultView.refresh(ref);
  }

  HomeSingleDayView? _dayViewFor(HomeTab tab) {
    if (tab == HomeTab.heute) return HomeSingleDayView.today();
    if (tab == HomeTab.morgen) return HomeSingleDayView.tomorrow();
    return null;
  }

  void _openDay(BuildContext context, HomeSingleDayView dayView) {
    context.pushNamed(RouteConstant.homeSingleDay.name, extra: dayView);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(homeControllerProvider);
    final controller = ref.read(homeControllerProvider.notifier);

    ref.listen(profileControllerProvider, (previous, next) {});

    return Scaffold(
      appBar: HomeAppBar(
        onLocationTap: () {
          context.pushNamed(
            RouteConstant.locationSelection.name,
            extra: LocationSelectionParams(
              onConfirm: (context) {
                ref
                    .read(homeControllerProvider.notifier)
                    .refreshAfterLocationOrInterestChange();
                context.pop();
              },
            ),
          );
        },
        onProfileTap: () {
          showProfileBottomSheet(context);
        },
      ),
      body: RefreshIndicator(
        onRefresh: () => _refreshActiveTab(ref, state),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            ...floatingHeaderSlivers(
              childHeight: HomeTabBarWidget.chipHeight,
              child: HomeTabBarWidget(
                activeTab: state.activeTab,
                isDatepickerActive: state.activeTab == HomeTab.customDate,
                onTabSelected: controller.selectTab,
                onDatepickerTap: () async {
                  if (state.activeTab == HomeTab.customDate) {
                    controller.clearDateSelection();
                    return;
                  }
                  final range = await CommonCalendar.show<DateTimeRange>(
                    context,
                    selectionMode: CalendarSelectionMode.range,
                  );
                  if (range != null) {
                    controller.selectDateRange(range);
                  }
                },
              ),
            ),
            SliverToBoxAdapter(
              child: LazyIndexedStack(
                useOffstage: true,
                index: _activeIndex(state.activeTab),
                resetKey: state.resetGeneration,
                children: [
                  HomeDefaultView(state: state),
                  HomeSingleDayView.today(),
                  HomeSingleDayView.tomorrow(),
                  SevenDaysView(
                    onOpenDay: (dayView) => _openDay(context, dayView),
                  ),
                  if (state.selectedDateRange != null)
                    HomeSingleDayView.customRange(state.selectedDateRange!)
                  else
                    const SizedBox.shrink(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
