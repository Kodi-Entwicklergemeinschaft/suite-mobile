import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'app_image.dart';
import 'common_bottom_sheet_header.dart';
import 'common_text.dart';
import 'pdf_thumbnail.dart';
import 'package:theme/theme.dart';

/// Card image size — bigger than a typical list thumbnail, matching the
/// hero-style image on the browse listings screen (`ListingItemWidget`).
const double _cardImageSize = 126;

/// Listing card shared by "My Listings", "All Listings", and "Requests" —
/// swipe left to reveal Edit/Delete (mirrors the ported app's own dashboard
/// list cards), tap the card body for details, and — when [onStatusTap] is
/// given — tap the status pill itself to change status (admin screens only;
/// My Listings passes null since owners can't self-moderate). The status
/// pill renders as a plain badge when [onStatusTap] is null and as a
/// tappable chip (with a chevron affordance) when it isn't, so read-only vs.
/// actionable is obvious at a glance — e.g. the caller passes null for a
/// `scheduled` listing, which can still be edited but shouldn't be
/// re-moderated. The Edit swipe action is likewise omitted entirely when
/// [onEdit] is null, leaving just Delete. When [isRejectedStatus] is true
/// and [reviewNote] is non-empty (My Listings, for a `rejected` listing), a
/// "Show comment" button appears below the main row, styled in
/// [statusColor], that opens the full note text in a sheet.
class ListingSwipeableCard extends StatelessWidget {
  final String? imageUrl;

  /// Shown if [imageUrl] is empty or fails to load — same category-image
  /// fallback `ListingItemWidget` uses on the browse listings screen, so a
  /// listing without its own photo still renders something recognizable
  /// instead of the generic placeholder. Also used when [imageUrl] is a PDF
  /// and [PdfThumbnail] fails to render its first page.
  final String? fallbackImageUrl;
  final String? location;
  final String title;

  /// Short summary shown under the title (e.g. the listing's `summary`
  /// field). Omitted entirely when null/empty.
  final String? description;
  final String? dateRangeText;

  /// Pre-formatted view-count label (e.g. "Views: 3"), shown pinned to the
  /// card's top-right corner. Omitted entirely when null/empty — only My
  /// Listings passes it; the admin queues don't surface view counts.
  final String? viewCountText;
  final String statusText;
  final Color? statusColor;
  final VoidCallback? onStatusTap;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback onDelete;
  final String editLabel;
  final String deleteLabel;

  /// Admin's note (e.g. rejection reason). Only ever rendered when
  /// [isRejectedStatus] is also true — this widget has no notion of
  /// moderation status itself, so the caller passes a plain bool for
  /// whichever status should surface the note (currently `rejected` only).
  /// Omitted whenever [isRejectedStatus] is false, or [reviewNote] itself is
  /// null/empty.
  final String? reviewNote;

  /// Whether the current listing's status is one that should surface
  /// [reviewNote] — defaults to false so callers that never pass a review
  /// note (e.g. the admin queues) don't need to think about it.
  final bool isRejectedStatus;

  /// Sheet title shown above [reviewNote] once opened (e.g. "Rejection
  /// reason"). Ignored when [reviewNote] is null/empty.
  final String reviewNoteLabel;

  /// Label for the button that opens [reviewNote] in a sheet titled with
  /// [reviewNoteLabel] (e.g. "Show comment").
  final String reviewNoteShowMoreLabel;

  const ListingSwipeableCard({
    super.key,
    required this.imageUrl,
    this.fallbackImageUrl,
    required this.location,
    required this.title,
    this.description,
    required this.dateRangeText,
    this.viewCountText,
    required this.statusText,
    this.statusColor,
    this.onStatusTap,
    required this.onTap,
    this.onEdit,
    required this.onDelete,
    this.editLabel = 'Edit',
    this.deleteLabel = 'Delete',
    this.reviewNote,
    this.isRejectedStatus = false,
    this.reviewNoteLabel = 'Note',
    this.reviewNoteShowMoreLabel = 'Show comment',
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(8.r);
    final onEdit = this.onEdit;
    final isPdfHero = (imageUrl?.isNotEmpty == true) &&
        imageUrl!.toLowerCase().endsWith('.pdf');

    final slidableActions = [
      if (onEdit != null)
        CustomSlidableAction(
          onPressed: (_) => onEdit(),
          backgroundColor: Colors.transparent,
          // Zero out OutlinedButton's own default horizontal padding —
          // otherwise it leaves a gap around each button on top of
          // whatever spacing _SwipeActionButton itself adds.
          padding: EdgeInsets.zero,
          child: _SwipeActionButton(
            icon: Icons.edit_outlined,
            label: editLabel,
            backgroundColor: context.featureFill,
            foregroundColor: context.onFeatureFill,
            borderRadius: radius,
          ),
        ),
      CustomSlidableAction(
        onPressed: (_) => onDelete(),
        backgroundColor: Colors.transparent,
        padding: EdgeInsets.zero,
        child: _SwipeActionButton(
          icon: Icons.delete_outline,
          label: deleteLabel,
          backgroundColor: colorScheme.error,
          foregroundColor: colorScheme.onError,
          borderRadius: radius,
        ),
      ),
    ];

    return Slidable(
      endActionPane: ActionPane(
        motion: const ScrollMotion(),
        // Narrower than a plain SlidableAction's default. The buttons now
        // have zero internal padding/margin, so this shrinks both evenly
        // without opening a gap between or around them; the label's
        // FittedBox keeps text legible if this gets tight.
        extentRatio: 0.27 * slidableActions.length,
        children: slidableActions,
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: 16.h),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 6.h),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12.r),
                        child: SizedBox(
                          height: _cardImageSize.h,
                          width: _cardImageSize.w,
                          // A PDF hero URL can't be decoded as an image at all —
                          // AppImage/CachedNetworkImage would just fail and fall
                          // back to the generic fallback image, discarding the
                          // PDF entirely. Render its first page instead, same as
                          // AddListingHeroImageCard does for the upload form.
                          child: isPdfHero
                              ? PdfThumbnail(
                                  url: imageUrl,
                                  width: _cardImageSize.w,
                                  height: _cardImageSize.h,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context) => AppImage(
                                    imagePath: fallbackImageUrl ?? '',
                                    height: _cardImageSize.h,
                                    width: _cardImageSize.w,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : AppImage(
                                  imagePath: (imageUrl?.isNotEmpty == true)
                                      ? imageUrl!
                                      : (fallbackImageUrl ?? ''),
                                  height: _cardImageSize.h,
                                  width: _cardImageSize.w,
                                  fit: BoxFit.cover,
                                  errorWidget: (imageUrl?.isNotEmpty == true &&
                                          fallbackImageUrl?.isNotEmpty == true)
                                      ? (context, error, stack) => AppImage(
                                            imagePath: fallbackImageUrl!,
                                            height: _cardImageSize.h,
                                            width: _cardImageSize.w,
                                            fit: BoxFit.cover,
                                          )
                                      : null,
                                ),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        // Fixed ~55/45 split of the remaining width (vs. the
                        // status badge below) so a long status label can't
                        // balloon and squeeze the title/description/date —
                        // it wraps to a second line within its own share
                        // instead.
                        flex: 5,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CommonText(
                              titleText: title,
                              maxLines: 2,
                              textStyle: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            if (location != null && location!.isNotEmpty) ...[
                              SizedBox(height: 4.h),
                              _MetaChip(
                                icon: Icons.place_outlined,
                                text: location!,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ],
                            if (dateRangeText != null &&
                                dateRangeText!.isNotEmpty) ...[
                              SizedBox(height: 8.h),
                              _DateBadge(
                                text: dateRangeText!,
                                backgroundColor: context.featureFill,
                                textColor: context.onFeatureFill,
                              ),
                            ],
                            if (description != null &&
                                description!.isNotEmpty) ...[
                              SizedBox(height: 8.h),
                              CommonText(
                                titleText: description!,
                                maxLines: 2,
                                textStyle: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                            // Nested under the title/description instead of
                            // spanning the full card width below the Row —
                            // otherwise, with no card border to contain it,
                            // a full-width note (and the divider above it)
                            // reads as its own row sitting between this
                            // listing and the next one rather than part of
                            // this listing's content.
                            if (isRejectedStatus &&
                                reviewNote != null &&
                                reviewNote!.trim().isNotEmpty) ...[
                              SizedBox(height: 8.h),
                              _ReviewNoteSection(
                                note: reviewNote!.trim(),
                                label: reviewNoteLabel,
                                showCommentLabel: reviewNoteShowMoreLabel,
                                accentColor: statusColor ?? colorScheme.error,
                              ),
                            ],
                          ],
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        flex: 4,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: _StatusBadge(
                            text: statusText,
                            color: statusColor ?? colorScheme.primary,
                            isDark: isDark,
                            onTap: onStatusTap,
                            textStyle: theme.textTheme.labelSmall,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (viewCountText != null && viewCountText!.isNotEmpty)
                    Positioned(
                      top: 0,
                      right: 0,
                      child: CommonText(
                        titleText: viewCountText!,
                        textStyle: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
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

/// The Edit/Delete swipe action button. Sized and margined to match the
/// listing card itself (same height as the card's image, same border
/// radius) rather than filling the whole reveal strip edge-to-edge, so it
/// reads as a button sitting on the card instead of a raw color block.
class _SwipeActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final BorderRadius borderRadius;

  const _SwipeActionButton({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        height: _cardImageSize.h,
        width: double.infinity,
        margin: EdgeInsets.symmetric(horizontal: 2.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: borderRadius,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: foregroundColor, size: 20.sp),
            SizedBox(height: 4.h),
            // FittedBox rather than a bare maxLines:1 CommonText — shrinks
            // "Delete" to fit instead of ellipsizing it down to one letter
            // if the reveal strip ends up narrower than expected.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: CommonText(
                titleText: label,
                maxLines: 1,
                textStyle: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: foregroundColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small icon + label pair used for the location metadata row.
class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _MetaChip({
    required this.icon,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      // start, not center — once text wraps to a second line, centering
      // the icon against both lines pushes it away from the first line.
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 13.sp, color: color),
        SizedBox(width: 4.w),
        Flexible(
          child: CommonText(
            titleText: text,
            maxLines: 1,
            textStyle: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

/// The event date/date-range shown as a solid primary-color pill — mirrors
/// the browse listings screen's date badge (`ListingItemWidget`) rather than
/// an icon + plain-text meta row.
class _DateBadge extends StatelessWidget {
  final String text;
  final Color backgroundColor;
  final Color textColor;

  const _DateBadge({
    required this.text,
    required this.backgroundColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(4.r),
      ),
      child: CommonText(
        titleText: text,
        textStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

/// The status indicator on the right of the card. Renders as a static badge
/// when [onTap] is null (My Listings — owners can't self-moderate) and as a
/// tappable chip with a chevron when it isn't (Requests/All Listings admin
/// screens), so it's visually obvious whether tapping it does anything.
class _StatusBadge extends StatelessWidget {
  final String text;
  final Color color;
  final bool isDark;
  final VoidCallback? onTap;
  final TextStyle? textStyle;

  const _StatusBadge({
    required this.text,
    required this.color,
    required this.isDark,
    required this.onTap,
    required this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    final isInteractive = onTap != null;
    final pillRadius = BorderRadius.circular(5.r);

    final pill = Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.24 : 0.12),
        borderRadius: pillRadius,
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.55 : 0.35),
        ),
      ),
      // Column, not Row — the chevron sits on its own centered line below
      // the label instead of squeezed in beside it. The pill still sizes
      // to its own text (no fixed width), so a long label just wraps
      // within whatever space its Expanded share gives it.
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CommonText(
            titleText: text,
            textAlign: TextAlign.center,
            textStyle: textStyle?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (isInteractive) ...[
            SizedBox(height: 2.h),
            Icon(Icons.keyboard_arrow_down_rounded, size: 14.sp, color: color),
          ],
        ],
      ),
    );

    if (!isInteractive) return pill;

    return Material(
      color: Colors.transparent,
      borderRadius: pillRadius,
      child: InkWell(borderRadius: pillRadius, onTap: onTap, child: pill),
    );
  }
}

/// Admin's note (rejection reason / requested changes) — collapsed behind a
/// single "Show comment" button (styled in [accentColor], the same color as
/// the status badge above it) rather than a preview, since the full note is
/// only ever a tap away in the sheet.
class _ReviewNoteSection extends StatelessWidget {
  final String note;
  final String label;
  final String showCommentLabel;
  final Color accentColor;

  const _ReviewNoteSection({
    required this.note,
    required this.label,
    required this.showCommentLabel,
    required this.accentColor,
  });

  // A real modal bottom sheet (not CommonSheet.showWithChild, which uses
  // showCupertinoSheet and can't be dismissed by tapping outside it) so the
  // note closes on outside-tap like every other bottom sheet in the app,
  // with the same CommonBottomSheetHeader close (X) button.
  void _showFullNote(BuildContext context, TextStyle? bodyStyle) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      builder: (sheetContext) => Container(
        decoration: BoxDecoration(
          color: sheetContext.featureSurface,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(36),
            topRight: Radius.circular(36),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CommonBottomSheetHeader(
              title: label,
              onClose: () => Navigator.of(sheetContext).pop(),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(24.w, 20.h, 24.w, 24.h),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(sheetContext).size.height * 0.4,
                ),
                child: SingleChildScrollView(
                  child: CommonText(titleText: note, textStyle: bodyStyle),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () => _showFullNote(
        context,
        theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurface,
        ),
      ),
      child: CommonText(
        titleText: showCommentLabel,
        textStyle: theme.textTheme.labelSmall?.copyWith(
          color: accentColor,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
