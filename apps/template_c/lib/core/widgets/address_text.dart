import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:template_c/core/utils/template_c_colors.dart';
import 'package:template_c/feat/listing/data/models/listing_metadata_model.dart';
import 'package:theme/theme.dart';

class AddressText extends StatelessWidget {
  const AddressText({
    super.key,
    required this.meta,
    required this.fallback,
    required this.letterSpacing,
    this.maxLines,
  });

  final ListingMetaAddress? meta;
  final String fallback;
  final double letterSpacing;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final cityColor = isDarkMode
        ? TemplateCColors.textDescriptionLight
        : TemplateCColors.textDark;

    final baseFamily = Theme.of(context).textTheme.bodyMedium?.fontFamily;

    TextStyle spanStyle(Color color, FontWeight weight) {
      final resolvedFamily =
          FontResolver.resolveVariantFamily(baseFamily, weight) ?? baseFamily;
      return TextStyle(
        fontWeight: weight,
        fontSize: 14.sp,
        letterSpacing: letterSpacing,
        fontFamily: resolvedFamily,
        color: color,
      );
    }

    final overflow = maxLines != null ? TextOverflow.ellipsis : null;

    // Some records have the literal string "None" instead of a null street.
    final street = meta?.street;
    final hasStreet = street != null && street.isNotEmpty && street != 'None';

    if (!hasStreet) {
      return Text(
        fallback,
        maxLines: maxLines,
        overflow: overflow,
        style: spanStyle(TemplateCColors.subHeadingGrey, FontWeight.w400),
      );
    }

    final cityLine = [
      meta?.locality,
      meta?.postalCode,
    ].where((s) => s != null && s.isNotEmpty).join(' ');

    return Text.rich(
      TextSpan(
        children: [
          if (cityLine.isNotEmpty == true)
            TextSpan(
              text: '$cityLine · ',
              style: spanStyle(cityColor, FontWeight.w500),
            ),
          if (street.isNotEmpty)
            TextSpan(
              text: street,
              style: spanStyle(TemplateCColors.subHeadingGrey, FontWeight.w400),
            ),
        ],
      ),
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}
