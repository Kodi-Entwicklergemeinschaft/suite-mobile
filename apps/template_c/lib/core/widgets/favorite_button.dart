import 'dart:ui';
import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:template_c/feat/listing/controller/listing_controller.dart';
import 'package:theme/theme.dart';

class FavoriteButton extends BaseStatelessWidget {
  final bool isFavorite;
  final VoidCallback? onTap;

  final Color backgroundColor;
  final double size;
  final double blurSigma;
  final bool useBackdropFilter;

  const FavoriteButton({
    super.key,
    this.isFavorite = false,
    this.onTap,

    this.backgroundColor = const Color(0x33FFFFFF),
    this.size = 36,
    this.blurSigma = 12,
    this.useBackdropFilter = true,
  });

  @override
  Widget build(BuildContext context, ref) {
    if (!ref.watch(isFavouritesEnabledProvider)) return const SizedBox.shrink();

    final child = Container(
      width: size.w,
      height: size.w,
      decoration: BoxDecoration(color: backgroundColor, shape: BoxShape.circle),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.only(top: 1),
          child: isFavorite
              ? Icon(Icons.favorite, color: Colors.white, size: 22.sp)
              : Stack(
                  alignment: Alignment.center,
                  children: [
                    // #151B23 @ 40% fill inside the heart keeps the white
                    // outline readable on bright images.
                    Icon(
                      Icons.favorite,
                      color: const Color(0x66151B23),
                      size: 22.sp,
                    ),
                    Icon(
                      Icons.favorite_border,
                      color: Colors.white,
                      size: 22.sp,
                    ),
                  ],
                ),
        ),
      ),
    );

    if (!useBackdropFilter) {
      return GestureDetector(onTap: onTap, child: child);
    }

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular((size / 2).r),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: child,
        ),
      ),
    );
  }
}
