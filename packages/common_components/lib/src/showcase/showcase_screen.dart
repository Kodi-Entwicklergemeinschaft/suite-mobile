import 'dart:io';

import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:locale/localizations.dart';
import 'package:theme/theme.dart';

class CommonShowcaseScreen extends BaseStatelessWidget {
  final String title;
  final String? imageUrl;
  final String? description;
  final ShowcaseMode? mode;
  final List<ShowcaseAccordionModel> accordions;
  final ShowcaseAppLinkModel? appStore;
  final ShowcaseAppLinkModel? playStore;

  const CommonShowcaseScreen({
    super.key,
    required this.title,
    this.imageUrl,
    this.description,
    required this.mode,
    required this.accordions,
    this.appStore,
    this.playStore,
  });

  /// Whether the body card (accordions or app-store links, depending on
  /// [mode]) has anything to show. When false, the whole card and its
  /// spacing are omitted rather than rendering an empty "no data" box.
  bool get _hasBodyContent {
    switch (mode) {
      case ShowcaseMode.accordion:
        return accordions.isNotEmpty;
      case ShowcaseMode.appLinks:
        final hasAppStore = Platform.isIOS && (appStore?.url ?? '').isNotEmpty;
        final hasPlayStore =
            Platform.isAndroid && (playStore?.url ?? '').isNotEmpty;
        return hasAppStore || hasPlayStore;
      case null:
        return false;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final appTheme = ref.watch(appThemeProvider);
    final bgColor = appTheme.colors.getBackground(isDark);
    final surfaceColor = appTheme.colors.getSurface(isDark);
    final hasBodyContent = _hasBodyContent;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: CommonAppBar(title: title),
      body: ListView(
        padding: EdgeInsets.only(bottom: 24.h),
        children: [
          _HeaderImageCard(title: title, imageUrl: imageUrl ?? ''),
          SizedBox(height: 16.h),
          if ((description ?? '').isNotEmpty)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: ExpandableText(description!, collapsedMaxLines: 8),
            ),
          if (hasBodyContent) ...[
            SizedBox(height: 16.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Container(
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(20.r),
                ),
                clipBehavior: Clip.antiAlias,
                child: _buildBody(context, ref, surfaceColor),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, Color surfaceColor) {
    switch (mode) {
      case ShowcaseMode.accordion:
        return _AccordionContent(
          accordions: accordions,
          surfaceColor: surfaceColor,
        );
      case ShowcaseMode.appLinks:
        return _AppLinksContent(
          appStore: appStore,
          playStore: playStore,
          onTapLink: (url) =>
              ref.read(launcherHandler).executeAction(context, url),
        );
      case null:
        return const SizedBox.shrink();
    }
  }
}

class _HeaderImageCard extends StatelessWidget {
  final String title;
  final String imageUrl;

  const _HeaderImageCard({required this.title, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.only(
        bottomLeft: Radius.circular(20.r),
        bottomRight: Radius.circular(20.r),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 200.h,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CommonImage(imagePath: imageUrl, fit: BoxFit.cover),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.55),
                  ],
                  stops: const [0.45, 1.0],
                ),
              ),
            ),
            Positioned(
              bottom: 16.h,
              left: 16.w,
              right: 16.w,
              child: Text(
                title,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccordionContent extends StatelessWidget {
  final List<ShowcaseAccordionModel> accordions;
  final Color surfaceColor;

  const _AccordionContent({
    required this.accordions,
    required this.surfaceColor,
  });

  @override
  Widget build(BuildContext context) {
    if (accordions.isEmpty) {
      return Center(child: CommonText(titleText: 'no_data'.tr));
    }

    final dividerColor = Theme.of(context).dividerColor.withValues(alpha: 0.5);

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 8.h),
      itemCount: accordions.length,
      separatorBuilder: (_, __) =>
          Divider(height: 1, thickness: 0.5, color: dividerColor),
      itemBuilder: (_, i) =>
          _AccordionTile(accordion: accordions[i], surfaceColor: surfaceColor),
    );
  }
}

class _AccordionTile extends StatelessWidget {
  final ShowcaseAccordionModel accordion;
  final Color surfaceColor;

  const _AccordionTile({required this.accordion, required this.surfaceColor});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Theme(
      data: theme.copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
        childrenPadding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 12.h),
        backgroundColor: surfaceColor,
        collapsedBackgroundColor: surfaceColor,
        title: CommonText(
          titleText: accordion.title,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
          overflow: TextOverflow.visible,
          softWrap: true,
        ),
        iconColor: theme.colorScheme.primary,
        collapsedIconColor: theme.colorScheme.onSurface.withValues(alpha: 0.5),
        children: [
          for (final item in accordion.items)
            SizedBox(
              width: double.infinity,
              child: Padding(
                padding: EdgeInsets.only(bottom: 12.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CommonText(
                      titleText: item.heading,
                      textStyle: const TextStyle(fontWeight: FontWeight.w700),
                      overflow: TextOverflow.visible,
                      softWrap: true,
                    ),
                    SizedBox(height: 2.h),
                    CommonText(
                      titleText: item.description,
                      textStyle: TextStyle(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.6,
                        ),
                      ),
                      overflow: TextOverflow.visible,
                      softWrap: true,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AppLinksContent extends StatelessWidget {
  final ShowcaseAppLinkModel? appStore;
  final ShowcaseAppLinkModel? playStore;
  final void Function(String url) onTapLink;

  const _AppLinksContent({
    required this.appStore,
    required this.playStore,
    required this.onTapLink,
  });

  @override
  Widget build(BuildContext context) {
    // A store link's url can be an empty string even when the object itself
    // is present (seen in live tenant data) — treat that the same as absent
    // rather than rendering a button that opens nothing. Also only show the
    // link matching the current platform — an iOS device has no use for a
    // Play Store button and vice versa.
    final hasAppStore = Platform.isIOS && (appStore?.url ?? '').isNotEmpty;
    final hasPlayStore =
        Platform.isAndroid && (playStore?.url ?? '').isNotEmpty;

    if (!hasAppStore && !hasPlayStore) {
      return Center(child: CommonText(titleText: 'no_data'.tr));
    }

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 24.h, horizontal: 16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (hasAppStore)
            Padding(
              padding: EdgeInsets.only(bottom: 12.h),
              child: _StoreLinkButton(
                label: appStore!.label,
                icon: Icons.apple,
                onPressed: () => onTapLink(appStore!.url),
              ),
            ),
          if (hasPlayStore)
            _StoreLinkButton(
              label: playStore!.label,
              icon: Icons.android,
              onPressed: () => onTapLink(playStore!.url),
            ),
        ],
      ),
    );
  }
}

class _StoreLinkButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  const _StoreLinkButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        CommonText(titleText: label, textAlign: TextAlign.center),
        SizedBox(height: 8.h),
        AppButton(
          'download_app'.tr,
          type: ButtonType.outline,
          icon: Icon(icon),
          borderRadius: 30.r,
          onPressed: onPressed,
        ),
      ],
    );
  }
}
