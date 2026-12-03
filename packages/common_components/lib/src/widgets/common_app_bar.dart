import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/locale.dart';
import 'package:theme/theme.dart';
import 'common_text.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class CommonAppBar extends ConsumerWidget implements PreferredSizeWidget {
  final String? title;
  final Widget? titleWidget;
  final bool centerTitle;
  final List<Widget>? actions;
  final Widget? leading;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double elevation;
  final TextStyle? titleTextStyle;
  final bool showBackButton;
  final VoidCallback? onBackPressed;
  final PreferredSizeWidget? bottom;

  /// Color of the default back arrow. Defaults to the theme's `fontLight`
  /// (right for a dark app bar); pass a contrasting color when the app bar
  /// background is light in some modes.
  final Color? backIconColor;

  const CommonAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.centerTitle = true,
    this.actions,
    this.leading,
    this.backgroundColor,
    this.foregroundColor,
    this.elevation = 0,
    this.titleTextStyle,
    this.showBackButton = false,
    this.onBackPressed,
    this.bottom,
    this.backIconColor,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final appTheme = ref.watch(appThemeProvider);
    final fontLightColor = appTheme.colors.fontLight;

    return AppBar(
      actionsIconTheme: IconThemeData(color: fontLightColor),
      title: titleWidget ??
          (title != null
              ? CommonText(
                  titleText: title!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textStyle: titleTextStyle ??
                      theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        fontSize: 18.sp,
                        color: foregroundColor ?? fontLightColor,
                      ),
                )
              : null),
      centerTitle: centerTitle,
      actions: actions,
      actionsPadding: EdgeInsets.only(right: 8.w),
      automaticallyImplyLeading: false,
      // Back button only when the route can actually pop — screens embedded
      // in a bottom-nav tab (nothing to pop back to) hide it automatically.
      leading: leading ??
          (showBackButton || (ModalRoute.of(context)?.canPop ?? false)
              ? Semantics(
                  button: true,
                  label: 'back_button_label'.tr,
                  child: IconButton(
                    onPressed: onBackPressed ?? () => context.pop(),
                    icon: ExcludeSemantics(
                      child: Icon(
                        Icons.chevron_left,
                        color: backIconColor ?? fontLightColor,
                        size: 22.h,
                      ),
                    ),
                  ),
                )
              : null),
      backgroundColor: backgroundColor ?? theme.appBarTheme.backgroundColor,
      foregroundColor: foregroundColor ?? theme.appBarTheme.foregroundColor,
      elevation: elevation,
      surfaceTintColor: Colors.transparent,
      bottom: bottom,
    );
  }

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));
}

// sliver app bar version
class CommonSliverAppBar extends StatelessWidget {
  final String? title;
  final Widget? flexibleSpace;
  final List<Widget>? actions;
  final Widget? leading;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double expandedHeight;
  final bool pinned;
  final bool floating;
  final double elevation;
  final TextStyle? titleTextStyle;
  final VoidCallback? onBackPressed;
  final Clip clipBehavior;

  const CommonSliverAppBar({
    super.key,
    this.title,
    this.flexibleSpace,
    this.actions,
    this.leading,
    this.backgroundColor,
    this.foregroundColor,
    this.expandedHeight = 250,
    this.pinned = true,
    this.floating = false,
    this.elevation = 0,
    this.titleTextStyle,
    this.onBackPressed,
    this.clipBehavior = Clip.hardEdge,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SliverAppBar(
      expandedHeight: expandedHeight,
      pinned: pinned,
      floating: floating,
      elevation: elevation,
      clipBehavior: clipBehavior,
      backgroundColor: backgroundColor ?? theme.scaffoldBackgroundColor,
      foregroundColor: foregroundColor ?? theme.colorScheme.onSurface,
      title: title != null
          ? CommonText(
              titleText: title!,
              textStyle: titleTextStyle ??
                  theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    fontSize: 18.sp,
                    color: foregroundColor ?? theme.colorScheme.onSurface,
                  ),
            )
          : null,
      leading: leading ??
          Semantics(
            button: true,
            label: 'back_button_label'.tr,
            child: GestureDetector(
              onTap: onBackPressed ?? () => context.pop(),
              child: Container(
                margin: EdgeInsets.all(8.w),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.colorScheme.surface.withValues(alpha: 0.8),
                ),
                child: ExcludeSemantics(
                  child: Icon(
                    Icons.chevron_left,
                    color: theme.colorScheme.onSurface,
                    size: 22.h,
                  ),
                ),
              ),
            ),
          ),
      actions: actions,
      flexibleSpace: flexibleSpace,
      surfaceTintColor: Colors.transparent,
    );
  }
}
