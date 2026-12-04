import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:locale/locale.dart';
import '../profile/presentation/widgets/menu_item_widget.dart';
import '../profile/presentation/widgets/profile_card_widget.dart';

class CommonDrawerItem {
  final String title;
  final VoidCallback onTap;
  final Widget? leading;
  const CommonDrawerItem({
    required this.title,
    required this.onTap,
    this.leading,
  });
}

class CommonDrawer extends StatelessWidget {
  final String title;
  final List<CommonDrawerItem> items;
  final VoidCallback? onLogout;
  final String logoutLabel;
  final bool isLoggedIn;
  final String? profileImage;
  final String? profileUsername;
  final String? profileEmail;
  final VoidCallback? onProfileTap;
  final VoidCallback? onSignIn;
  final String signInLabel;

  const CommonDrawer({
    super.key,
    this.title = 'Menu Bar',
    required this.items,
    this.onLogout,
    this.logoutLabel = 'Logout',
    this.isLoggedIn = false,
    this.profileImage,
    this.profileUsername,
    this.profileEmail,
    this.onProfileTap,
    this.onSignIn,
    this.signInLabel = 'Sign In',
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = Color.alphaBlend(
      theme.colorScheme.onSurface.withValues(alpha: isDark ? 0.12 : 0.10),
      theme.colorScheme.surface,
    );
    final avatarColor = Color.alphaBlend(
      theme.colorScheme.onSurface.withValues(alpha: isDark ? 0.20 : 0.16),
      theme.colorScheme.surface,
    );
    return Drawer(
      backgroundColor: Colors.transparent,
      child: Container(
        width: MediaQuery.sizeOf(context).width * 0.75,
        margin: EdgeInsets.zero,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadiusDirectional.only(
            topEnd: Radius.circular(10.r),
            bottomEnd: Radius.circular(10.r),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.transparent,
              blurRadius: 12,
              offset: const Offset(-2, 0),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          bottom: false,
          child: Padding(
            padding: EdgeInsets.only(top: 35.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    SizedBox(width: 16.w),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: 'close_drawer'.tr,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: ExcludeSemantics(
                          child: Icon(
                            Icons.close,
                            size: 28.r,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        padding: EdgeInsets.zero,
                        constraints: BoxConstraints(
                          minWidth: 40.w,
                          minHeight: 40.h,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8.h),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      if (isLoggedIn)
                        ProfileCardWidget(
                          image: profileImage,
                          username: profileUsername,
                          email: profileEmail,
                          elevation: 2,
                          backgroundColor: cardColor,
                          shadowColor: theme.colorScheme.shadow.withValues(
                            alpha: 0.25,
                          ),
                          avatarSize: 56,
                          avatarBackgroundColor: avatarColor,
                          iconColor: theme.colorScheme.onSurfaceVariant,
                          margin: EdgeInsets.only(
                            left: 16.w,
                            right: 16.w,
                            top: 2.h,
                            bottom: 8.h,
                          ),
                          padding: EdgeInsets.all(12.w),
                          usernameStyle: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                            overflow: TextOverflow.ellipsis,
                          ),
                          emailStyle: TextStyle(
                            fontSize: 12.sp,
                            color: theme.colorScheme.onSurfaceVariant,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () {
                            Navigator.of(context).pop();
                            onProfileTap?.call();
                          },
                        ),
                      ...items.map(
                        (item) => MenuItemWidget(
                          title: item.title,
                          leading: item.leading,
                          onTap: () {
                            Navigator.of(context).pop();
                            item.onTap();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                if (onLogout != null || onSignIn != null) ...[
                  Divider(
                    thickness: 1.3,
                    color: theme.dividerColor.withValues(alpha: 0.18),
                    indent: 14,
                    endIndent: 20,
                  ),
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: 20.h,
                      left: 16.w,
                      right: 16.w,
                      top: 8.h,
                    ),
                    child: Semantics(
                      button: true,
                      label: isLoggedIn ? logoutLabel : signInLabel,
                      child: InkWell(
                        onTap: () {
                          Navigator.of(context).pop();
                          isLoggedIn ? onLogout?.call() : onSignIn?.call();
                        },
                        borderRadius: BorderRadius.circular(8.r),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: 12.h,
                            horizontal: 16.w,
                          ),
                          child: ExcludeSemantics(
                            child: Text(
                              isLoggedIn ? logoutLabel : signInLabel,
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w500,
                                color: isLoggedIn
                                    ? theme.colorScheme.error
                                    : theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
