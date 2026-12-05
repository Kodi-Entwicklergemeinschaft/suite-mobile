import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:template_b/core/actions/services_actions.dart';
import 'package:template_b/routes/app_routes.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:locale/localizations.dart';
import 'package:template_b/feat/common_drawer/app_drawer.dart';
import 'package:template_b/feat/handler/template_b_handler.dart';
import 'package:template_b/feat/profile/presentation/widgets/profile_logout_listener.dart';
import 'package:template_b/feat/services/controller/service_screen_controller.dart';
import 'package:template_b/feat/sub_service/presentation/service_card.dart';
import 'package:template_b/feat/home/controller/home_controller.dart';

class ServiceScreenParams {
  // Header title — falls back to the generic 'services'.tr translation when
  // not supplied (e.g. the standalone /services route in app_routes.dart).
  // When reached from the bottom nav, the controller passes the nav item's
  // own label/nickname so the header matches the nav bar tab (see
  // SubServiceScreen, which always did this correctly via `params.title`).
  final String? title;
  // True when this screen is rendered directly as a bottom-nav tab — keeps
  // the hamburger-only header (no back button), matching SubServiceScreen's
  // isBottomBarTab convention.
  final bool isBottomBarTab;
  // When true, a themed image (lightBgImage/darkBgImage) renders below the
  // services grid — same `action.config` keys as the service_hub bottom-nav
  // tab (see SubServiceScreen).
  final bool showBgImage;
  final String? lightBgImage;
  final String? darkBgImage;

  ServiceScreenParams({
    this.title,
    this.isBottomBarTab = false,
    this.showBgImage = false,
    this.lightBgImage,
    this.darkBgImage,
  });
}

class ServiceScreen extends BaseStatefulWidget {
  final ServiceScreenParams params;

  const ServiceScreen({Key? key, required this.params}) : super(key: key);

  @override
  String get screenName => AppRouteConstants.services.name;

  @override
  ConsumerState<ServiceScreen> createState() => _ServiceScreenState();
}

class _ServiceScreenState extends BaseStatefulWidgetState<ServiceScreen> {
  final scaffoldKey = GlobalKey<ScaffoldState>();
  late TextEditingController searchTEC;
  late ScrollController scrollController;
  final _loader = LoadingDialog();

  @override
  void initState() {
    super.initState();
    searchTEC = TextEditingController();
    scrollController = ScrollController();

    // Initial Fetch
    Future.microtask(() {
      final controller = ref.read(serviceScreenProvider.notifier);
      final state = ref.read(serviceScreenProvider);
      controller.getServiceConfig(pageNumer: state.pageNumber);
    });

    // Pagination Listener
    scrollController.addListener(_scrollListener);
  }

  void _scrollListener() {
    if (scrollController.position.pixels >=
        scrollController.position.maxScrollExtent - 200.h) {
      final controller = ref.read(serviceScreenProvider.notifier);
      final state = ref.read(serviceScreenProvider);

      // Only trigger if not loading, we have data, and there is a next page
      if (!state.isLoading && state.services.isNotEmpty && state.hasNextPage) {
        // Must carry the active search term — otherwise the next page comes
        // back from the unfiltered list instead of continuing the search.
        controller.getServiceConfig(
          pageNumer: state.pageNumber,
          searchValue: searchTEC.text.isEmpty ? null : searchTEC.text,
        );
      }
    }
  }

  @override
  void dispose() {
    scrollController.removeListener(_scrollListener);
    scrollController.dispose();
    searchTEC.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(homeProvider.select((s) => s.localityToggleVersion), (
      previous,
      next,
    ) {
      _loader.show(context);
      ref.read(serviceScreenProvider.notifier).getServiceConfig(pageNumer: 1);
    });

    ref.listen(serviceScreenProvider.select((s) => s.isLoading), (
      previous,
      next,
    ) {
      if (previous == true && next == false) _loader.hide();
    });

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final homeState = ref.watch(homeProvider);
    final showHamburgerMenu = homeState.config?.hamburgerMenu?.visible ?? false;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: LogoutListener(
        child: Scaffold(
          key: scaffoldKey,
          drawer: showHamburgerMenu ? buildAppDrawer(context, ref) : null,
          body: _buildBody(context),
        ),
      ),
    );
  }

  _buildBody(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          42.verticalSpace,
          _buildHeader(context),
          12.verticalSpace,
          CommonText(
            titleText: widget.params.title ?? 'services'.tr,
            isHeader: true,
            textAlign: TextAlign.center,
            textStyle: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w900),
          ),
          18.verticalSpace,
          _buildGrid(context),
        ],
      ),
    );
  }

  _buildHeader(BuildContext context) {
    final controller = ref.read(serviceScreenProvider.notifier);
    final theme = Theme.of(context);
    final homeState = ref.watch(homeProvider);
    final serviceState = ref.watch(serviceScreenProvider);

    // Check if hamburger menu should be visible from home config
    final showHamburgerMenu = homeState.config?.hamburgerMenu?.visible ?? false;
    final isBottomBarTab = widget.params.isBottomBarTab;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Row(
        children: [
          // Show hamburger menu only if visible in config, and only when
          // this is the bottom-nav tab — otherwise show a back button.
          if (!isBottomBarTab && showHamburgerMenu)
            IconButton(
              onPressed: () => scaffoldKey.currentState?.openDrawer(),
              icon: Icon(Icons.menu, size: 32.h.w),
            )
          else if (!isBottomBarTab)
            Semantics(
              button: true,
              label: 'back_button_label'.tr,
              child: IconButton(
                onPressed: () => context.pop(),
                icon: ExcludeSemantics(
                  child: Icon(Icons.chevron_left, size: 32.h.w),
                ),
              ),
            ),
          Expanded(
            child: SearchBarWidget(
              controller: searchTEC,
              showBorder: true,
              borderColor: theme.colorScheme.inverseSurface.withOpacity(0.5),
              focusColor: theme.colorScheme.inverseSurface.withOpacity(0.6),
              filled: false,
              onChanged: (value) {
                controller.getServiceConfig(pageNumer: 1, searchValue: value);
              },
              onClear: () {
                searchTEC.clear();
                controller.getServiceConfig(pageNumer: 1);
              },
              permanentSuffixIcon: Icon(
                Icons.search,
                color: theme.colorScheme.inverseSurface,
                size: 26.r,
              ),
            ),
          ),
          // Sourced from the Services endpoint's own
          // config.filters.locality.enabled — not homeState's
          // localities.visible, which only gates the Home screen's widget.
          if (serviceState.showLocalityFilter)
            Semantics(
              button: true,
              label: 'filter_icon_label'.tr,
              child: IconButton(
                onPressed: () =>
                    context.pushNamed(AppRouteConstants.localityFilter.name),
                icon: const ExcludeSemantics(child: Icon(Icons.filter_list)),
              ),
            ),
        ],
      ),
    );
  }

  // POI map entry card, configured in `ServicesActions`. Hidden while the user
  // is searching so it doesn't pollute search results.
  bool get _showPoiCard =>
      ServicesActions.isPoiIncluded &&
      ServicesActions.poiRoute.isNotEmpty &&
      searchTEC.text.isEmpty;

  _buildGrid(BuildContext context) {
    final serviceState = ref.watch(serviceScreenProvider);
    final controller = ref.read(serviceScreenProvider.notifier);

    // Only show full-screen loader on the first ever load
    if (serviceState.isLoading && serviceState.services.isEmpty) {
      return Expanded(child: Center(child: CommonCircularProgessIndicator()));
    }

    final grid = GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: serviceState.services.length + (_showPoiCard ? 1 : 0),
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
      // Two columns on phones, more on tablets.
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 200.w,
        crossAxisSpacing: 16.w,
        mainAxisSpacing: 24.h,
        childAspectRatio: 164.w / 240.h, // Fixed your aspect ratio logic
      ),
      itemBuilder: (context, index) {
        if (_showPoiCard && index == 0) {
          return ServiceCard(
            titleText: 'poi_title'.tr,
            imageUrl: 'assets/images/poi_map_card.png',
            onTap: () => context.pushNamed(ServicesActions.poiRoute),
          );
        }
        final data = serviceState.services[_showPoiCard ? index - 1 : index];
        return ServiceCard(
          titleText: data.label ?? '',
          imageUrl: data.serviceImage ?? '',
          onTap: () {
            trackEvent(
              AnalyticsEvent(
                // BE matches name back to tenant_services.slug
                // for translation — must be the bare slug, no
                // "service_" prefix, no UUID fallback.
                category: 'Service',
                action: 'click',
                name: data.slug ?? data.id ?? '',
              ),
            );
            final action = data.action!
              ..tenantServiceId = data.id
              ..serviceSlug = data.slug
              ..serviceImage = data.serviceImage
              ..serviceDescription = data.description;
            ref
                .read(templateBHandlerProvider)
                .executeAction(
                  context,
                  action,
                  title: data.label,
                  // Already tracked as service_card_click above —
                  // don't let executeAction fire a second event
                  // for the same tap.
                  emitOpenEvent: false,
                );
          },
        );
      },
    );

    return Expanded(
      child: RefreshIndicator(
        onRefresh: () async {
          await controller.getServiceConfig(
            pageNumer: 1,
            searchValue: searchTEC.text,
          );
        },
        // LayoutBuilder + ConstrainedBox(minHeight) + spaceBetween pins the
        // bg-image/logo to the bottom when the grid is short, while still
        // growing/scrolling normally once there are enough services to
        // overflow the viewport — same pattern as SubServiceScreen.
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              controller: scrollController,
              // AlwaysScrollableScrollPhysics is key for RefreshIndicator to work on empty screens
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              // The bg-image/logo must render below the grid *and* below the
              // empty state — previously the empty check short-circuited
              // before `showBgImage` was ever consulted, so the logo vanished
              // whenever the service list came back empty.
              child: widget.params.showBgImage
                  ? ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              serviceState.services.isEmpty && !_showPoiCard
                                  ? _buildEmptyState(context, heightFactor: 0.3)
                                  : grid,
                            ],
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              24.verticalSpace,
                              _buildThemedBgImage(
                                context,
                                serviceState.isLoading,
                              ),
                              20.verticalSpace,
                            ],
                          ),
                        ],
                      ),
                    )
                  : serviceState.services.isEmpty && !_showPoiCard
                  ? _buildEmptyState(context)
                  : grid,
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, {double heightFactor = 0.5}) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * heightFactor,
      width: double.infinity,
      child: Center(
        child: CommonText(
          titleText: 'no_data'.tr,
          isLiveRegion: true,
          textAlign: TextAlign.center,
          textStyle: TextStyle(fontWeight: FontWeight.w900, fontSize: 16.sp),
        ),
      ),
    );
  }

  // Shown below the grid when `showBgImage` is enabled — same theme-aware
  // image pattern as SubServiceScreen. While a next page is loading
  // (`isPaginating`), a loading indicator overlays the image so the user
  // sees the image is still there while new items load in above it.
  Widget _buildThemedBgImage(BuildContext context, bool isPaginating) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final imageUrl = isDark
        ? widget.params.darkBgImage
        : widget.params.lightBgImage;
    if (imageUrl == null || imageUrl.isEmpty) return const SizedBox.shrink();

    return Stack(
      alignment: Alignment.center,
      children: [
        CommonImage(imagePath: imageUrl, fit: BoxFit.contain),
        if (isPaginating) const CommonCircularProgessIndicator(),
      ],
    );
  }
}
