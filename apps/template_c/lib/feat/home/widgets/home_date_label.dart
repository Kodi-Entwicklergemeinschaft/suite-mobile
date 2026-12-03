import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:template_c/core/utils/template_c_colors.dart';

/// Renders [dateLabel] (e.g. "Mi, 15 Jul 26", or a range "Thu, 6 Aug 26 –
/// Sat, 8 Aug 26") with each weekday prefix bold and the rest at normal
/// weight, splitting on the first ", " of each date.
class HomeDateLabel extends StatelessWidget {
  final String dateLabel;

  const HomeDateLabel({super.key, required this.dateLabel});

  @override
  Widget build(BuildContext context) {
    final parts = dateLabel.split(' – ');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < parts.length; i++) ...[
          if (i > 0)
            CommonText(
              titleText: ' – ',
              textStyle: TextStyle(
                fontWeight: FontWeight.w400,
                fontSize: 14.sp,
                height: 1.2,
                color: TemplateCColors.textGrayV2,
              ),
            ),
          _buildDatePart(parts[i]),
        ],
      ],
    );
  }

  Widget _buildDatePart(String datePart) {
    final separatorIndex = datePart.indexOf(', ');
    if (separatorIndex == -1) {
      return CommonText(
        titleText: datePart,
        textStyle: TextStyle(
          fontWeight: FontWeight.w400,
          fontSize: 14.sp,
          height: 1.2,
          color: TemplateCColors.textGrayV2,
        ),
      );
    }

    final weekday = datePart.substring(0, separatorIndex);
    final rest = datePart.substring(separatorIndex);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CommonText(
          titleText: weekday,
          textStyle: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14.sp,
            height: 1.2,
            color: TemplateCColors.textGrayV2,
          ),
        ),
        CommonText(
          titleText: rest,
          textStyle: TextStyle(
            fontWeight: FontWeight.w400,
            fontSize: 14.sp,
            height: 1.2,
            color: TemplateCColors.textGrayV2,
          ),
        ),
      ],
    );
  }
}
