import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:locale/localizations.dart';
import 'package:template_b/routes/app_routes.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:template_b/feat/handler/template_b_handler.dart';
import 'package:template_b/feat/sub_service/controller/sub_service_search_controller.dart';
import 'package:template_b/feat/sub_service/presentation/service_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';

class SubServiceScreenParams {
  final String title;
  List<ServiceResponseModel>? services;
  // True when this screen is rendered directly as a bottom-nav tab (e.g. a
  // "service_hub" nav item) — uses the tab-style header (no AppBar, matches
  // ServiceScreen) instead of the pushed-route CommonAppBar.
  final bool isBottomBarTab;
  // When true, a themed image (lightBgImage/darkBgImage) renders below the
  // services grid.
  final bool showBgImage;
  final String? lightBgImage;
  final String? darkBgImage;
  SubServiceScreenParams({
    required this.title,
    this.services,
    this.isBottomBarTab = false,
    this.showBgImage = false,
    this.lightBgImage,
    this.darkBgImage,
  });
}

class SubServiceScreen extends BaseStatefulWidget {
  final SubServiceScreenParams params;
  const SubServiceScreen({super.key, required this.params});

  // Falls back to the generic route name only if the hub didn't pass a
  // title — otherwise every service hub (Job Matching, Business Community,
  // ...) reported the same generic 'sub_service' screen name in Matomo,
  // making them indistinguishable in the dashboard.
  @override
  String get screenName => params.title.isNotEmpty
      ? params.title
      : AppRouteConstants.subService.name;

  @override
  ConsumerState<SubServiceScreen> createState() => _SubServiceScreenState();
}

class _SubServiceScreenState extends BaseStatefulWidgetState<SubServiceScreen> {
  late TextEditingController _searchTEC;
  late final Object _instanceKey;

  @override
  void initState() {
    super.initState();
    _instanceKey = Object();
    _searchTEC = TextEditingController();
    // Deferred — Riverpod disallows mutating a provider synchronously from
    // initState (still considered "mid widget-tree-build"), same reasoning
    // as the Future.microtask usage in locality_filter_screen.dart.
    Future.microtask(
      () => ref
          .read(subServiceSearchProvider(_instanceKey).notifier)
          .seed(widget.params.services ?? []),
    );
  }

  @override
  void didUpdateWidget(covariant SubServiceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Re-derive the filtered list if the underlying services changed (e.g.
    // this screen's params were rebuilt with fresh hub data) — otherwise the
    // search results would keep showing stale results from initState.
    // Deferred for the same reason as initState above — didUpdateWidget is
    // also disallowed for synchronous provider mutation.
    if (widget.params.services != oldWidget.params.services) {
      Future.microtask(
        () => ref
            .read(subServiceSearchProvider(_instanceKey).notifier)
            .seed(widget.params.services ?? []),
      );
    }
  }

  @override
  void dispose() {
    _searchTEC.dispose();
    super.dispose();
  }

  // Client-side filter — `services` is already the full list handed down from
  // the bottom-nav config (no separate search endpoint exists for a hub's
  // nested children), so matching happens locally instead of a network call.
  void _onSearchChanged(String query) {
    ref.read(subServiceSearchProvider(_instanceKey).notifier).search(query);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.params.isBottomBarTab) {
      // No AppBar here (matches ServiceScreen/HomeScreen tab styling), so the
      // status bar icon color isn't auto-derived the way it is when an AppBar
      // is present — set it explicitly from the current theme brightness.
      final isDark = Theme.of(context).brightness == Brightness.dark;
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Scaffold(body: _buildTabBody(context)),
      );
    }
    return Scaffold(
      appBar: CommonAppBar(title: widget.params.title),
      body: _buildPushedBody(context),
    );
  }

  Widget _buildTabBody(BuildContext context) {
    final header = [
      42.verticalSpace,
      _buildSearchHeader(context),
      12.verticalSpace,
      CommonText(
        titleText: widget.params.title,
        isHeader: true,
        textAlign: TextAlign.center,
        textStyle: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w900),
      ),
      18.verticalSpace,
    ];

    // With a themed bg-image, everything (including the grid) scrolls
    // together so the image can sit below the grid instead of being fought
    // over by two competing scroll views. ConstrainedBox forces the column
    // to be at least viewport-tall, and spaceBetween pushes the logo group
    // to the bottom when the grid is short — while still growing/scrolling
    // normally once there are enough services to overflow the viewport.
    if (widget.params.showBgImage) {
      return SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ...header,
                        _buildGrid(context, scrollable: false),
                      ],
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        24.verticalSpace,
                        _buildThemedBgImage(context),
                        20.verticalSpace,
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    }

    return SafeArea(child: Column(children: [...header, _buildGrid(context)]));
  }

  Widget _buildThemedBgImage(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final imageUrl = isDark
        ? widget.params.darkBgImage
        : widget.params.lightBgImage;
    if (imageUrl == null || imageUrl.isEmpty) return const SizedBox.shrink();

    return CommonImage(imagePath: imageUrl, fit: BoxFit.contain);
  }

  Widget _buildSearchHeader(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsetsDirectional.only(start: 22.w, end: 16.w),
      child: Row(
        children: [
          Expanded(
            child: SearchBarWidget(
              controller: _searchTEC,
              showBorder: true,
              borderColor: theme.colorScheme.inverseSurface.withOpacity(0.5),
              focusColor: theme.colorScheme.inverseSurface.withOpacity(0.6),
              filled: false,
              onChanged: _onSearchChanged,
              onClear: () {
                _searchTEC.clear();
                _onSearchChanged('');
              },
              permanentSuffixIcon: Icon(
                Icons.search,
                color: theme.colorScheme.inverseSurface,
                size: 26.r,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget? _buildPushedBody(BuildContext context) {
    return SafeArea(
      child: Column(children: [22.verticalSpace, _buildGrid(context)]),
    );
  }

  // `scrollable: true` (default) lets the grid own its own scroll, sized to
  // fill the remaining space via Expanded — used when this is the whole body.
  // `scrollable: false` sizes the grid to its content instead, for use
  // inside an outer SingleChildScrollView (e.g. alongside the themed bg-image).
  Widget _buildGrid(BuildContext context, {bool scrollable = true}) {
    final services = widget.params.isBottomBarTab
        ? ref.watch(subServiceSearchProvider(_instanceKey))
        : widget.params.services;

    // Same empty-state treatment as ServiceScreen — most commonly hit here
    // when a search query matches nothing.
    if (services == null || services.isEmpty) {
      final emptyState = SizedBox(
        height: MediaQuery.of(context).size.height * 0.5,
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
      return scrollable ? Expanded(child: emptyState) : emptyState;
    }

    final grid = GridView.builder(
      shrinkWrap: true,
      physics: scrollable ? null : const NeverScrollableScrollPhysics(),
      itemCount: services.length,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
      // Two columns on phones, more on tablets.
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 200.w,
        crossAxisSpacing: 16.w,
        mainAxisSpacing: 24.h,
        childAspectRatio: 164.h / 240.w,
      ),
      itemBuilder: (context, index) {
        final data = services[index];
        return ServiceCard(
          titleText: data.label ?? '',
          imageUrl: data.serviceImage ?? '',
          onTap: () {
            trackEvent(
              AnalyticsEvent(
                // BE matches name back to their own DB slug for
                // translation — bare slug, not the display label.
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
                  // Already tracked as subservice_open above — don't let
                  // executeAction fire a second event for the same tap.
                  emitOpenEvent: false,
                );
          },
        );
      },
    );

    return scrollable ? Expanded(child: grid) : grid;
  }
}
