import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:locale/locale.dart';
import 'package:onboarding/controller/onboarding_controller.dart';
import 'package:onboarding/data/models/onboarding_screen_model.dart';
import 'package:onboarding/presentation/utils/onboarding_dark_assets.dart';
import 'package:onboarding/presentation/utils/onboarding_scale.dart';
import 'package:onboarding/state/onboarding_state.dart';
import 'onboarding_header.dart';
import 'onboarding_description_html.dart';
import 'onboarding_image_carousel.dart';

/// Consent screen has a swapped field mapping vs. content/auth screens:
/// `description` renders as the large top heading, while `heading` is the
/// label inside the "View terms of use" tappable row on a single-agreement
/// screen. On the combined page (`termsOfUse` and `privacyPolicy` both
/// true — see [OnboardingScreenModel.isCombinedConsent]) two rows render
/// instead, using `privacyPolicyHeading` and `termsOfUseHeading`, and a
/// single checkbox accepts both agreements at once.
///
/// The pushNotification checkbox mirrors the OS-level notification
/// permission rather than being an independent preference — same pattern as
/// a typical Settings notification toggle. It starts checked if the
/// permission is already granted. Tapping it while granted just unchecks
/// the local preference (nothing to ask the OS to change in that
/// direction); tapping it while not granted opens app settings, since
/// granting can't be done from inside the app. The app-settings round-trip
/// and resume-resync are handled by the parent onboarding screen
/// (route-level State registered on the Navigator stack) rather than here,
/// since this body is a child of that screen's PageView and isn't
/// guaranteed to be the widget instance still mounted by the time the
/// app-resumed lifecycle event is delivered.
class OnboardingConsentBody extends ConsumerStatefulWidget {
  final OnboardingScreenModel screen;
  final VoidCallback onPushNotificationTap;
  final ValueChanged<bool> onTermsOfUseToggle;

  /// Awaited by the row itself so it can show a loading spinner (in place of
  /// the info icon) for the duration of the host app's legal-doc fetch —
  /// mirrors template_b's behavior for the same row.
  final Future<void> Function() onViewTermsOfUseTap;

  /// Toggles the privacy-policy consent checkbox on a single-agreement
  /// Privacy Policy screen. On the combined page (see
  /// [OnboardingScreenModel.isCombinedConsent]) there is one shared
  /// checkbox, and ticking it calls both this and [onTermsOfUseToggle].
  final ValueChanged<bool> onPrivacyPolicyToggle;

  /// Tap handler for the "View Privacy Policy" row — same role as
  /// [onViewTermsOfUseTap].
  final Future<void> Function() onViewPrivacyPolicyTap;

  /// Outline/fill color for the consent checkboxes and the "View terms of
  /// use" row's border/icon. Host app decides which theme color this should
  /// be; falls back to `colorScheme.primary` when null.
  final Color? accentColor;

  final Color? fieldFillColorDark;
  final Color? fieldHintColorDark;
  final Color? fieldFillColorLight;
  final Color? fieldHintColorLight;

  const OnboardingConsentBody({
    super.key,
    required this.screen,
    required this.onPushNotificationTap,
    required this.onTermsOfUseToggle,
    required this.onViewTermsOfUseTap,
    required this.onPrivacyPolicyToggle,
    required this.onViewPrivacyPolicyTap,
    this.accentColor,
    this.fieldFillColorDark,
    this.fieldHintColorDark,
    this.fieldFillColorLight,
    this.fieldHintColorLight,
  });

  @override
  ConsumerState<OnboardingConsentBody> createState() =>
      _OnboardingConsentBodyState();
}

class _OnboardingConsentBodyState extends ConsumerState<OnboardingConsentBody> {
  late final TextEditingController _emailController;

  // Neutral fallback only — used when the host app doesn't supply its own

  static const _defaultFieldFillColorDark = Color(0xFF303030);
  static const _defaultFieldHintColorDark = Color(0x4DFFFFFF); // white @ 30%
  static const _defaultFieldFillColorLight = Color(0xFFEEEEEE);
  static const _defaultFieldHintColorLight = Color(
    0x991A2B3C,
  ); // dark slate @ 60%

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(
      text: ref.read(onboardingControllerProvider).newsletterEmail,
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  OnboardingScreenModel get screen => widget.screen;
  Color? get accentColor => widget.accentColor;

  String _checkboxText(String fallback) =>
      screen.checkboxDescription?.isNotEmpty == true
      ? _stripOuterParagraph(screen.checkboxDescription!)
      : fallback;

  static String _stripOuterParagraph(String html) {
    var trimmed = html.trim();
    // Trailing empty block(s) left after the content — e.g. `<div><br></div>`
    // or `<p><br></p>` — possibly repeated, and/or a bare trailing `<br>`.
    final trailingEmptyBlock = RegExp(
      r'(?:\s*<(div|p)[^>]*>(?:\s|<br\s*/?>)*</\1>)+\s*$',
      caseSensitive: false,
    );
    trimmed = trimmed.replaceAll(trailingEmptyBlock, '');
    trimmed = trimmed.replaceAll(
      RegExp(r'(?:\s*<br\s*/?>)+\s*$', caseSensitive: false),
      '',
    );
    trimmed = trimmed.trim();
    final match = RegExp(
      r'^<p[^>]*>([\s\S]*)</p>$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    return match?.group(1) ?? trimmed;
  }

  /// Plain-text accessible name for a checkbox row's [Semantics.label].
  ///
  /// [_buildConsentCheckbox] renders its visible text via [HtmlContentWidget]
  /// (a `flutter_html` render tree), not a plain `Text`/`CommonText` — so
  /// unlike before that switch, there's no single semantics node guaranteed
  /// to carry this row's name. This strips tags with a plain regex (a full
  /// HTML parser is overkill for a one-line accessible label, and this
  /// package has no HTML-parsing dependency already) so `Semantics.label` can
  /// state it explicitly rather than depending on flutter_html's own
  /// semantics wiring for the announced name.
  static String _plainTextFor(String html) => html
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  @override
  Widget build(BuildContext context) {
    final OnboardingState state = ref.watch(onboardingControllerProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final assetsDark = OnboardingDarkAssetsScope.isDarkOf(context);
    final logo = screen.logoFor(dark: assetsDark);
    final images = screen.imagesFor(dark: assetsDark);

    if (_emailController.text != state.newsletterEmail) {
      _emailController.text = state.newsletterEmail;
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          SizedBox(height: 24.h),
          if (logo != null && logo.isNotEmpty) ...[
            OnboardingLogo(imagePath: logo),
            SizedBox(height: 16.h),
          ],
          if (screen.description.isNotEmpty)
            HtmlContentWidget(
              htmlContent: joinDescriptionAsHtml(screen.description),
              fontSize: 16.sp,
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              textAlign: TextAlign.center,
              enableExpand: false,
              preserveCmsFormatting: true,
              linkColor: descriptionLinkColor(context),
            ),
          if (screen.isCombinedConsent) ...[
            if (screen.privacyPolicyHeading != null &&
                screen.privacyPolicyHeading!.isNotEmpty) ...[
              SizedBox(height: 16.h),
              _ViewLegalDocRow(
                label: screen.privacyPolicyHeading!,
                onTap: widget.onViewPrivacyPolicyTap,
                accentColor: accentColor,
              ),
            ],
            if (screen.termsOfUseHeading != null &&
                screen.termsOfUseHeading!.isNotEmpty) ...[
              SizedBox(height: 16.h),
              _ViewLegalDocRow(
                label: screen.termsOfUseHeading!,
                onTap: widget.onViewTermsOfUseTap,
                accentColor: accentColor,
              ),
            ],
          ] else ...[
            if (screen.heading != null && screen.heading!.isNotEmpty) ...[
              SizedBox(height: 16.h),
              _ViewLegalDocRow(
                label: screen.heading!,
                onTap: screen.privacyPolicy == true
                    ? widget.onViewPrivacyPolicyTap
                    : widget.onViewTermsOfUseTap,
                accentColor: accentColor,
              ),
            ],
          ],
          if (images.isNotEmpty) ...[
            SizedBox(height: 24.h),
            OnboardingImageCarousel(images: images),
          ],
          SizedBox(height: 24.h),
          if (screen.isCombinedConsent)
            // One checkbox accepts both agreements at once — ticking it
            // sets both acceptance flags together.
            Padding(
              padding: EdgeInsets.only(bottom: 12.h),
              child: _buildConsentCheckbox(
                context: context,
                value: state.termsOfUseAccepted && state.privacyPolicyAccepted,
                text: _checkboxText('onboarding_terms_of_use'.tr),
                onTap: () {
                  final next =
                      !(state.termsOfUseAccepted &&
                          state.privacyPolicyAccepted);
                  widget.onTermsOfUseToggle(next);
                  widget.onPrivacyPolicyToggle(next);
                },
              ),
            )
          else ...[
            if (screen.termsOfUse == true)
              Padding(
                padding: EdgeInsets.only(bottom: 12.h),
                child: _buildConsentCheckbox(
                  context: context,
                  value: state.termsOfUseAccepted,
                  text: _checkboxText('onboarding_terms_of_use'.tr),
                  onTap: () =>
                      widget.onTermsOfUseToggle(!state.termsOfUseAccepted),
                ),
              ),
            if (screen.privacyPolicy == true)
              Padding(
                padding: EdgeInsets.only(bottom: 12.h),
                child: _buildConsentCheckbox(
                  context: context,
                  value: state.privacyPolicyAccepted,
                  text: _checkboxText('onboarding_privacy_policy'.tr),
                  onTap: () => widget.onPrivacyPolicyToggle(
                    !state.privacyPolicyAccepted,
                  ),
                ),
              ),
          ],
          if (screen.pushNotification == true)
            Padding(
              padding: EdgeInsets.only(bottom: 12.h),
              child: _buildConsentCheckbox(
                context: context,
                value: state.pushNotificationAccepted,
                text: _checkboxText('onboarding_push_notification'.tr),
                onTap: widget.onPushNotificationTap,
              ),
            ),
          if (screen.newsletter == true) ...[
            _buildConsentCheckbox(
              context: context,
              value: state.newsletterAccepted,
              text: _checkboxText('onboarding_newsletter'.tr),
              onTap: () => ref
                  .read(onboardingControllerProvider.notifier)
                  .setNewsletterAccepted(!state.newsletterAccepted),
            ),
            if (state.newsletterAccepted) ...[
              SizedBox(height: 12.h),
              CommonTextField(
                controller: _emailController,
                hintText: 'onboarding_newsletter_email_hint'.tr,

                fillColor: isDark
                    ? (widget.fieldFillColorDark ?? _defaultFieldFillColorDark)
                    : (widget.fieldFillColorLight ??
                          _defaultFieldFillColorLight),
                hintTextColor: isDark
                    ? (widget.fieldHintColorDark ?? _defaultFieldHintColorDark)
                    : (widget.fieldHintColorLight ??
                          _defaultFieldHintColorLight),
                filled: true,
                showBorder: true,
                borderColor: Theme.of(context).colorScheme.secondary,
                borderRadius: 16,
                hintFontSize: 16.sp,
                keyboardType: TextInputType.emailAddress,
                showClearButton: false,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'onboarding_field_required'.tr;
                  }
                  if (!OnboardingState.newsletterEmailRegex.hasMatch(
                    value.trim(),
                  )) {
                    return 'onboarding_newsletter_email_invalid'.tr;
                  }
                  return null;
                },
                onChanged: (value) => ref
                    .read(onboardingControllerProvider.notifier)
                    .setNewsletterEmail(value),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildConsentCheckbox({
    required BuildContext context,
    required bool value,
    required String text,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final resolvedAccentColor = accentColor ?? theme.colorScheme.primary;

    return Semantics(
      button: true,
      selected: value,

      label: _plainTextFor(text),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8.r),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 14.h),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            border: Border.all(color: resolvedAccentColor),
            borderRadius: BorderRadius.circular(8.r),
          ),
          child: ExcludeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  height: 26.r,
                  width: 26.r,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: value ? resolvedAccentColor : Colors.transparent,
                    border: Border.all(color: resolvedAccentColor, width: 2),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                  child: value
                      ? const Icon(Icons.check, size: 14, color: Colors.white)
                      : null,
                ),
                SizedBox(width: 14.w),
                Expanded(
                  child: HtmlContentWidget(
                    htmlContent: text,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    enableExpand: false,
                    preserveCmsFormatting: true,
                    linkColor: resolvedAccentColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tappable row showing an info icon + [label] ("View terms of use").
/// Delegates the actual tap handling to [onTap] — supplied by the parent
/// onboarding screen, which routes it through
/// `OnboardingScreen.onButtonAction` so the host app decides what "view
/// terms of use" means (open a legal webview, navigate to a static screen,
/// etc.) since that destination isn't known to this package. Shows a
/// loading spinner (in [accentColor]) in place of the info icon while
/// [onTap] is in flight — mirrors template_b's behavior for this row.
class _ViewLegalDocRow extends StatefulWidget {
  final String label;
  final Future<void> Function() onTap;
  final Color? accentColor;

  const _ViewLegalDocRow({
    required this.label,
    required this.onTap,
    this.accentColor,
  });

  @override
  State<_ViewLegalDocRow> createState() => _ViewLegalDocRowState();
}

class _ViewLegalDocRowState extends State<_ViewLegalDocRow> {
  // Local, single-widget loading flag with no cross-widget consumer — a
  // ValueNotifier + ValueListenableBuilder rebuilds just this row's own icon/
  // label instead  on the whole row.
  final _isLoading = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _isLoading.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    if (_isLoading.value) return;
    _isLoading.value = true;
    await widget.onTap();
    if (!mounted) return;
    _isLoading.value = false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final resolvedAccentColor = widget.accentColor ?? colorScheme.primary;

    return ValueListenableBuilder<bool>(
      valueListenable: _isLoading,
      builder: (context, isLoading, _) => Semantics(
        button: true,
        // While a fetch is in flight the visible icon swaps to a spinner with
        // no text change, so without this a screen-reader user gets no
        // feedback at all that their tap did anything — unlike the top-level
        // loading state, which does announce via CommonCircularProgessIndicator.
        label: isLoading
            ? '${widget.label}. ${'onboarding_legal_doc_loading'.tr}'
            : widget.label,
        child: InkWell(
          onTap: _handleTap,
          borderRadius: BorderRadius.circular(8.r),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 14.h),
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor,
              border: Border.all(color: resolvedAccentColor),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: ExcludeSemantics(
              child: Row(
                children: [
                  if (isLoading)
                    SizedBox(
                      width: 22.r,
                      height: 22.r,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: resolvedAccentColor,
                      ),
                    )
                  else
                    Icon(Icons.info, color: resolvedAccentColor, size: 22.r),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: CommonText(
                      titleText: widget.label,
                      textAlign: TextAlign.start,
                      textStyle: TextStyle(
                        color: colorScheme.onSurface,
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w600,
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
