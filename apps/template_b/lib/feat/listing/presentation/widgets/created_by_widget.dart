import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:common_components/common_components.dart';
import 'package:locale/localizations.dart';
import '../../data/models/listing_creator_model.dart';

/// "Created By" section shown at the end of the listing detail screen.
/// Tapping it opens the creator's profile listings screen.
class CreatedByWidget extends StatelessWidget {
  final ListingCreatorModel creator;
  final VoidCallback? onTap;

  const CreatedByWidget({super.key, required this.creator, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = creator.name;
    if (name == null || name.isEmpty) return const SizedBox.shrink();

    final avatar = creator.avatar;
    final hasAvatar = avatar != null && avatar.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CommonText(
          titleText: 'createdBy'.tr,
          isHeader: true,
          textStyle: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 12.h),
        Semantics(
          button: onTap != null,
          label: name,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8.r),
            child: ExcludeSemantics(
              child: Row(
                children: [
                  Container(
                    width: 48.w,
                    height: 48.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: theme.colorScheme.primary.withValues(alpha: 0.2),
                    ),
                    child: hasAvatar
                        ? ClipOval(
                            child: CommonImage(
                              imagePath: avatar,
                              fit: BoxFit.cover,
                            ),
                          )
                        : Icon(
                            Icons.person,
                            color: theme.colorScheme.primary,
                            size: 28,
                          ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: CommonText(
                      titleText: name,
                      textStyle: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.primary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (onTap != null)
                    Icon(
                      Icons.chevron_right,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
