import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:locale/localizations.dart';
import 'package:template_c/core/constant/action_constant.dart';
import 'package:template_c/core/model/action_response_model.dart';
import 'package:template_c/core/utils/template_c_colors.dart';

/// Icon + label for one `action.more` entry.
class _MoreLinkSpec {
  final String icon;
  final String labelKey;
  const _MoreLinkSpec(this.icon, this.labelKey);
}

const _mapLink = _MoreLinkSpec(
  'assets/icons/map_pin_icon.svg',
  'listing_card_to_map',
);
const _infoLink = _MoreLinkSpec(
  'assets/svg/box_arrow_up.svg',
  'listing_card_more_info',
);

/// Known `more` keys get their own look; an unknown key falls back on what the
/// action does, so a new backend key still renders a sensible link.
_MoreLinkSpec _specFor(String key, ActionResponseModel action) {
  switch (key) {
    case 'poi':
      return _mapLink;
    case 'participation':
      return _infoLink;
  }
  final type = ActionConstant.fromName(action.type);
  final isExternal =
      type == ActionConstant.urlWebview || type == ActionConstant.urlBrowser;
  return isExternal ? _infoLink : _mapLink;
}

/// The underlined secondary links on a listing card ("To map", "More info").
/// Each link has its own tap target, separate from the card's own tap.
class ListingMoreLinks extends StatelessWidget {
  final Map<String, ActionResponseModel> links;
  final void Function(String key) onTap;

  const ListingMoreLinks({super.key, required this.links, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final iconTint = ColorFilter.mode(
      Theme.of(context).textTheme.bodyMedium?.color ?? Colors.black,
      BlendMode.srcIn,
    );
    final textStyle = TextStyle(
      fontWeight: FontWeight.w500,
      fontSize: 13.sp,
      letterSpacing: 0.26,
      // Same color as the card heading (CardTitleText).
      color: context.isDarkMode
          ? TemplateCColors.textAndIconWhite
          : TemplateCColors.textDark,
      decoration: TextDecoration.underline,
    );

    return Wrap(
      spacing: 12.w,
      children: [
        for (final entry in links.entries)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onTap(entry.key),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 4.h),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SvgPicture.asset(
                    _specFor(entry.key, entry.value).icon,
                    width: 12.w,
                    height: 12.h,
                    colorFilter: iconTint,
                  ),
                  SizedBox(width: 4.w),
                  Flexible(
                    child: CommonText(
                      titleText: _specFor(entry.key, entry.value).labelKey.tr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textStyle: textStyle,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
