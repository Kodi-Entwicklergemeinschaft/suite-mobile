import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:common_components/common_components.dart';

class ProfileCardWidget extends StatelessWidget {
  final VoidCallback onTap;
  final String? image;
  final String? username;
  final String? email;

  final double elevation;
  final Color? backgroundColor;
  final Color? shadowColor;
  final double avatarSize;
  final Color? avatarBackgroundColor;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;
  final TextStyle? usernameStyle;
  final TextStyle? emailStyle;
  final Color? iconColor;

  const ProfileCardWidget({
    required this.onTap,
    this.image,
    this.username,
    this.email,
    this.elevation = 4,
    this.backgroundColor,
    this.shadowColor,
    this.avatarSize = 80,
    this.avatarBackgroundColor,
    this.margin,
    this.padding,
    this.usernameStyle,
    this.emailStyle,
    this.iconColor,

    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final semanticLabel = [
      username,
      email,
    ].where((s) => s != null && s.isNotEmpty).join(', ');

    return Semantics(
      button: true,
      label: semanticLabel,
      child: GestureDetector(
        onTap: onTap,
        child: ExcludeSemantics(
          child: Card(
            elevation: elevation,
            color: backgroundColor,
            shadowColor: shadowColor,
            margin:
                margin ??
                EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            child: Container(
              padding: padding ?? EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Row(
                children: [
                  Container(
                    width: avatarSize.r,
                    height: avatarSize.r,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color:
                          avatarBackgroundColor ??
                          Theme.of(context).colorScheme.surfaceContainerHighest,
                    ),
                    child: ClipOval(
                      child: image != null && image!.isNotEmpty
                          ? CommonImage(
                              imagePath: image!,
                              fit: BoxFit.cover,
                              cacheWidth: 200,
                              cacheHeight: 200,
                              loadingWidget: Center(
                                child: SizedBox(
                                  width: 28.r,
                                  height: 28.r,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                  ),
                                ),
                              ),
                            )
                          : Icon(
                              Icons.person,
                              size: avatarSize.r * 0.5,
                              color: iconColor,
                            ),
                    ),
                  ),
                  SizedBox(width: 16.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CommonText(
                          titleText: username ?? '-',
                          textStyle:
                              usernameStyle ??
                              TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.bold,
                                overflow: TextOverflow.ellipsis,
                              ),
                        ),
                        SizedBox(height: 4.h),
                        CommonText(
                          titleText: email ?? '-',
                          textStyle:
                              emailStyle ??
                              TextStyle(
                                fontSize: 12.sp,
                                color: Colors.grey,
                                overflow: TextOverflow.ellipsis,
                              ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 20,
                    color: iconColor,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
