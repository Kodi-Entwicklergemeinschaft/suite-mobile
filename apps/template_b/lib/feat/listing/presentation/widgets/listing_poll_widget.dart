import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:common_components/common_components.dart';
import 'package:locale/localizations.dart';
import '../../controllers/listing_detail_provider.dart';

/// Poll options for a poll-type listing — shown below the description on
/// the listing detail screen whenever the listing carries `pollOptions`.
/// Visual shape (bordered rows, title left / vote count right, highlighted
/// border on the selected option) mirrors the ported app's own poll UI;
/// the vote/retract logic behind it is new.
///
/// Tapping an unselected option casts a vote for it — the backend allows
/// only one active vote per listing per user, so casting a vote for a
/// different option than the one currently selected switches it in a single
/// call. Tapping the already-selected option retracts it instead. Either
/// action re-fetches the listing (see [ListingDetailNotifier.vote]/
/// [ListingDetailNotifier.retractVote]) so every option's vote count/
/// percentage reflects the server's latest tally.
class ListingPollWidget extends BaseStatefulWidget {
  /// The id (or slug) the listing detail provider is keyed by — not
  /// necessarily [listing.id] when the screen was opened by slug.
  final String listingId;
  final List<PollOptionModel> pollOptions;

  const ListingPollWidget({
    super.key,
    required this.listingId,
    required this.pollOptions,
  });

  @override
  ConsumerState<ListingPollWidget> createState() => _ListingPollWidgetState();
}

class _ListingPollWidgetState
    extends BaseStatefulWidgetState<ListingPollWidget> {
  Future<void> _onOptionTap(PollOptionModel option) async {
    final optionId = option.id;
    if (optionId == null) return;

    final wasSelected = option.votedByMe == true;
    final notifier = ref.read(listingDetailProvider(widget.listingId).notifier);

    trackEvent(
      AnalyticsEvent(
        category: 'listing',
        action: wasSelected
            ? 'listing_poll_retract_click'
            : 'listing_poll_vote_click',
        name: widget.listingId,
      ),
    );

    final success = wasSelected
        ? await notifier.retractVote(widget.listingId)
        : await notifier.vote(widget.listingId, optionId);

    if (!mounted) return;

    if (success) {
      // Retract has no explicit success feedback requirement — only a
      // freshly cast vote is confirmed with a snackbar.
      if (!wasSelected) {
        AppSnackBar.showSuccess(context, 'pollVoteSuccess'.tr);
      }
    } else {
      AppSnackBar.showError(
        context,
        wasSelected ? 'pollRetractFailed'.tr : 'pollVoteFailed'.tr,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.pollOptions.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final isVoting = ref.watch(
      listingDetailProvider(widget.listingId).select((s) => s.isVoting),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CommonText(
          titleText: 'pollOptions'.tr,
          isHeader: true,
          textStyle: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 12.h),
        for (final option in widget.pollOptions) ...[
          _buildOption(theme, option, isVoting),
          SizedBox(height: 8.h),
        ],
      ],
    );
  }

  Widget _buildOption(ThemeData theme, PollOptionModel option, bool isVoting) {
    final isSelected = option.votedByMe == true;
    final borderColor = isSelected
        ? theme.colorScheme.primary
        : theme.colorScheme.outlineVariant;

    return Semantics(
      button: true,
      selected: isSelected,
      label: option.title,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: isVoting || option.id == null
            ? null
            : () => _onOptionTap(option),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
          decoration: BoxDecoration(
            border: Border.all(color: borderColor, width: isSelected ? 2 : 1),
            borderRadius: BorderRadius.circular(8.r),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: CommonText(
                  titleText: option.title,
                  textStyle: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected ? theme.colorScheme.primary : null,
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              CommonText(
                titleText: '${option.voteCount ?? 0}',
                textStyle: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
