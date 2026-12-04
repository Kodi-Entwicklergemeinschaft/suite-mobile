import 'dart:async';

import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:locale/locale.dart';
import 'package:onboarding/data/models/onboarding_form_field_model.dart';
import 'package:onboarding/data/models/onboarding_screen_model.dart';
import 'package:onboarding/data/models/onboarding_submit_result.dart';
import 'package:onboarding/presentation/utils/onboarding_button_metrics.dart';
import 'package:onboarding/presentation/utils/onboarding_scale.dart';
import 'onboarding_description_html.dart';
import 'onboarding_header.dart';

class OnboardingDynamicFormBody extends StatefulWidget {
  final OnboardingScreenModel screen;

  final bool showLoginLink;
  final VoidCallback? onLoginLinkTap;

  final bool showRegisterLink;
  final VoidCallback? onRegisterLinkTap;

  final bool showForgotPasswordLink;
  final VoidCallback? onForgotPasswordTap;

  final Future<OnboardingSubmitResult> Function(Map<String, String> values)
  onSubmit;

  final Color? submitButtonColor;

  final Color? fieldFillColorDark;
  final Color? fieldHintColorDark;
  final Color? fieldFillColorLight;
  final Color? fieldHintColorLight;

  /// Space above the header/logo. Defaults to the carousel's own spacing
  /// (client feedback: logo/fields/button sat too high there) — callers
  /// outside the carousel (e.g. the standalone auth screen) can override
  /// this independently.
  final double? topSpacing;

  const OnboardingDynamicFormBody({
    super.key,
    required this.screen,
    required this.showLoginLink,
    required this.onSubmit,
    this.onLoginLinkTap,
    this.showRegisterLink = false,
    this.onRegisterLinkTap,
    this.showForgotPasswordLink = false,
    this.onForgotPasswordTap,
    this.submitButtonColor,
    this.fieldFillColorDark,
    this.fieldHintColorDark,
    this.fieldFillColorLight,
    this.fieldHintColorLight,
    this.topSpacing,
  });

  @override
  State<OnboardingDynamicFormBody> createState() =>
      _OnboardingDynamicFormBodyState();
}

class _OnboardingDynamicFormBodyState extends State<OnboardingDynamicFormBody>
    with WidgetsBindingObserver {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  double _lastKeyboardInset = 0;
  Timer? _keyboardSettleTimer;
  late final Map<String, TextEditingController> _controllers = {
    for (final field in widget.screen.fields)
      field.key: TextEditingController(),
  };
  // Both local, single-widget UI flags with no cross-widget consumer — a
  // ValueNotifier + its own ValueListenableBuilder (see _buildField/build())
  // rebuilds only the affected subtree instead of the whole form on every
  // password-visibility toggle or submit-state change.
  final _visiblePasswordKeys = ValueNotifier<Set<String>>({});
  final _isSubmitting = ValueNotifier<bool>(false);
  // Key of the registration field whose rule list is showing (password or
  // username), or null. A list shows only while its field is focused, like
  // template_b's own sign-up screen.
  final _focusedRuleListField = ValueNotifier<String?>(null);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  // When the keyboard opens the form shrinks and the submit button ends up
  // below the fold. Wait until the keyboard animation has settled (and the
  // framework's own scroll-to-caret has run), then scroll to the end so the
  // submit button stays visible above the keyboard.
  @override
  void didChangeMetrics() {
    final view = View.maybeOf(context);
    if (view == null) return;
    final inset = view.viewInsets.bottom;
    final opened = inset > _lastKeyboardInset;
    _lastKeyboardInset = inset;
    if (!opened) return;
    _keyboardSettleTimer?.cancel();
    _keyboardSettleTimer = Timer(const Duration(milliseconds: 250), () {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _keyboardSettleTimer?.cancel();
    _scrollController.dispose();
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _visiblePasswordKeys.dispose();
    _isSubmitting.dispose();
    _focusedRuleListField.dispose();
    super.dispose();
  }

  bool _isPasswordField(OnboardingFormFieldModel field) =>
      field.key.toLowerCase().contains('password');

  bool _isConfirmPasswordField(OnboardingFormFieldModel field) =>
      field.key.toLowerCase().contains('confirmpassword');

  bool _isEmailField(OnboardingFormFieldModel field) =>
      field.key.toLowerCase().contains('email');

  bool _isUsernameField(OnboardingFormFieldModel field) =>
      field.key.toLowerCase() == 'username';

  bool _isLoginIdentifier(OnboardingFormFieldModel field) =>
      _isEmailField(field) || _isUsernameField(field);

  /// Whether another login identifier (username vs email) already ensures
  /// one is given: it is filled, or the CMS marks it required (then that
  /// field shows "required" itself, and this optional one never needs to).
  bool _isOtherIdentifierCovered(OnboardingFormFieldModel field) {
    for (final other in widget.screen.fields) {
      if (other.key == field.key || !_isLoginIdentifier(other)) continue;
      if (other.required) return true;
      if (_controllers[other.key]!.text.trim().isNotEmpty) return true;
    }
    return false;
  }

  /// Whether [field]'s label gets " *". Driven by the CMS `required` flag
  /// ("Users must fill this field"). On login, the password and a lone
  /// identifier are marked too: login can't work without them.
  bool _showsRequiredMarker(OnboardingFormFieldModel field) {
    if (field.required) return true;
    if (widget.screen.isRegistration) return false;
    if (_isPasswordField(field)) return true;
    return _isLoginIdentifier(field) &&
        !widget.screen.fields.any(
          (other) => other.key != field.key && _isLoginIdentifier(other),
        );
  }

  bool _isNameField(OnboardingFormFieldModel field) {
    final key = field.key.toLowerCase();
    return key == 'firstname' || key == 'lastname';
  }

  /// Translation key of the rule list shown under [field] while it is
  /// focused, or null. Registration only: login accepts any existing value.
  String? _ruleListKeyFor(OnboardingFormFieldModel field) {
    if (!widget.screen.isRegistration) return null;
    if (_isConfirmPasswordField(field)) return null;
    if (_isPasswordField(field)) return 'onboarding_password_hint';
    if (_isUsernameField(field)) return 'onboarding_username_hint';
    return null;
  }

  Future<void> _handleSubmit() async {
    if (!(_formKey.currentState?.validate() ?? false) || _isSubmitting.value) {
      return;
    }
    _isSubmitting.value = true;
    final values = {
      for (final field in widget.screen.fields)
        field.key: _controllers[field.key]!.text.trim(),
    };
    final result = await widget.onSubmit(values);
    if (!mounted) return;
    _isSubmitting.value = false;
    if (result.success) {
      final message = result.successMessage;
      AppSnackBar.showSuccess(
        context,
        (message != null && message.isNotEmpty)
            ? message
            : (widget.showLoginLink
                  ? 'onboarding_registration_success'.tr
                  : 'onboarding_login_success'.tr),
      );
    } else {
      final message = result.errorMessage;
      AppSnackBar.showError(
        context,
        (message != null && message.isNotEmpty)
            ? message
            : 'onboarding_form_submit_failed'.tr,
      );
    }
  }

  static const _defaultFieldFillColorDark = Color(0xFF303030);
  static const _defaultFieldHintColorDark = Color(0x4DFFFFFF); // white @ 30%
  static const _defaultFieldFillColorLight = Color(0xFFEEEEEE);
  static const _defaultFieldHintColorLight = Color(
    0x991A2B3C,
  ); // dark slate @ 60%
  static const _fieldBorderRadius = 16.0;

  Widget _buildField(OnboardingFormFieldModel field) {
    final isPassword = _isPasswordField(field);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Only the password fields' own visibility toggle needs to react to
    // _visiblePasswordKeys — non-password fields never read it, so they
    // don't need to be inside this ValueListenableBuilder at all.
    final Widget input = isPassword
        ? ValueListenableBuilder<Set<String>>(
            valueListenable: _visiblePasswordKeys,
            builder: (context, visibleKeys, _) => _buildFieldWithVisibility(
              field,
              isPassword: true,
              isDark: isDark,
              isVisible: visibleKeys.contains(field.key),
            ),
          )
        : _buildFieldWithVisibility(
            field,
            isPassword: false,
            isDark: isDark,
            isVisible: false,
          );

    final ruleListKey = _ruleListKeyFor(field);
    if (ruleListKey == null) return input;

    // Registration lists every rule under the password and username fields
    // while they are focused, so users see all requirements up front
    // instead of discovering them one error at a time.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // A Focus wrapper reports focus changes of the TextField inside it,
        // so no FocusNode needs to be threaded through CommonTextField.
        Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onFocusChange: (focused) {
            if (focused) {
              _focusedRuleListField.value = field.key;
            } else if (_focusedRuleListField.value == field.key) {
              _focusedRuleListField.value = null;
            }
          },
          child: input,
        ),
        ValueListenableBuilder<String?>(
          valueListenable: _focusedRuleListField,
          builder: (context, focusedKey, _) => focusedKey == field.key
              ? Padding(
                  padding: EdgeInsets.only(top: 8.h, left: 4.w),
                  child: Text(
                    ruleListKey.tr,
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  // Same rules as template_b's ValidationHelper.validateUsername: 6-15
  // characters, no spaces, only lowercase a-z, ä ö ü ß, digits and
  // underscore.
  String? _validateUsername(String value) {
    if (value.length < 6) return 'onboarding_username_too_short'.tr;
    if (value.length > 15) return 'onboarding_username_too_long'.tr;
    if (value.contains(' ')) return 'onboarding_username_no_spaces'.tr;
    // Lowercase a-z, German umlauts (ä ö ü ß), digits, underscore: the
    // lowercase half of the backend's USERNAME_PATTERN.
    if (!RegExp(r'^[a-z0-9_äöüß]+$').hasMatch(value)) {
      return 'onboarding_username_lowercase_only'.tr;
    }
    return null;
  }

  // Same rule as template_b's ValidationHelper.validateEmail.
  String? _validateEmail(String value) {
    // `+` aliases (name+tag@gmail.com) and `%` are valid and accepted by
    // the backend and the CMS.
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9][a-zA-Z0-9._%+-]*@[a-zA-Z0-9][a-zA-Z0-9.-]*\.[a-zA-Z]{2,}$',
    );
    return emailRegex.hasMatch(value.trim())
        ? null
        : 'onboarding_invalid_email'.tr;
  }

  // Same rule as template_b's ValidationHelper.validateName: letters from
  // any language plus accent marks, digits, spaces, hyphens, apostrophes
  // and periods. Apostrophe variants (’ ‘ ʼ ` ´) are allowed because iOS
  // Smart Punctuation turns ' into ‘ on the German keyboard.
  String? _validateName(String value) {
    final nameRegex = RegExp(r"^[\p{L}\p{M}0-9\s\-\.'’‘ʼ`´]+$", unicode: true);
    return nameRegex.hasMatch(value.trim())
        ? null
        : 'onboarding_invalid_name'.tr;
  }

  // Same rules as template_b's ValidationHelper.validatePassword: no
  // spaces anywhere (start, middle or end), 8-50 characters, all 4 of
  // lowercase/uppercase/digit/special.
  String? _validateNewPassword(String value) {
    if (value.contains(RegExp(r'\s'))) {
      return 'onboarding_password_no_spaces'.tr;
    }
    if (value.length < 8) return 'onboarding_password_too_short'.tr;
    if (value.length > 50) return 'onboarding_password_too_long'.tr;
    final matched = [
      // Any language's lower / uppercase letters count, so umlauts and
      // accents (ä, Ä, ß, é) do too; plain a-z / A-Z rejected e.g. "äBCDEF1!".
      RegExp(r'\p{Ll}', unicode: true).hasMatch(value),
      RegExp(r'\p{Lu}', unicode: true).hasMatch(value),
      RegExp(r'[0-9]').hasMatch(value),
      RegExp(r'''[!@#$%^&*(),.?":{}|<>_\-+=\[\]~`;/\\]''').hasMatch(value),
    ].where((m) => m).length;
    return matched < 4 ? 'onboarding_password_too_weak'.tr : null;
  }

  Widget _buildFieldWithVisibility(
    OnboardingFormFieldModel field, {
    required bool isPassword,
    required bool isDark,
    required bool isVisible,
  }) {
    return CommonTextField(
      key: ValueKey(field.key),
      controller: _controllers[field.key],

      hintText: _showsRequiredMarker(field) ? '${field.label} *' : field.label,
      fillColor: isDark
          ? (widget.fieldFillColorDark ?? _defaultFieldFillColorDark)
          : (widget.fieldFillColorLight ?? _defaultFieldFillColorLight),
      hintTextColor: isDark
          ? (widget.fieldHintColorDark ?? _defaultFieldHintColorDark)
          : (widget.fieldHintColorLight ?? _defaultFieldHintColorLight),
      filled: true,
      // Client-requested: an outline in the theme's secondary color, rather
      // than a plain borderless fill.
      showBorder: true,
      borderColor: Theme.of(context).colorScheme.secondary,
      borderRadius: _fieldBorderRadius,
      hintFontSize: 20.sp,
      hintFontWeight: FontWeight.bold,
      keyboardType: _isEmailField(field)
          ? TextInputType.emailAddress
          : TextInputType.text,
      obscureText: isPassword && !isVisible,
      showClearButton: false,
      // Every field checks while typing once the user has touched it, so
      // errors appear and clear instantly (e.g. a login identifier's
      // "required" clears as soon as the other identifier is typed).
      autovalidateMode: AutovalidateMode.onUserInteraction,
      // confirmPassword also needs to match the sibling `password` field's
      // current value — required-only validation let a mismatched confirm
      // password through silently.
      validator: (value) {
        if (field.required && (value == null || value.trim().isEmpty)) {
          return 'onboarding_field_required'.tr;
        }
        if (_isConfirmPasswordField(field) &&
            value != _controllers['password']?.text) {
          return 'onboarding_passwords_do_not_match'.tr;
        }
        // Login needs one identifier: an optional email/username may stay
        // empty unless no other identifier is filled or required.
        if (!widget.screen.isRegistration &&
            (value == null || value.trim().isEmpty) &&
            _isLoginIdentifier(field) &&
            !_isOtherIdentifierCovered(field)) {
          return 'onboarding_field_required'.tr;
        }
        // Registration only — login must accept whatever was set earlier.
        if (!widget.screen.isRegistration) return null;
        if (isPassword && !_isConfirmPasswordField(field)) {
          return _validateNewPassword(value ?? '');
        }
        // An optional field left empty is fine; format rules apply only to
        // what was typed.
        if (value == null || value.trim().isEmpty) return null;
        if (_isUsernameField(field)) return _validateUsername(value);
        if (_isEmailField(field)) return _validateEmail(value);
        if (_isNameField(field)) return _validateName(value);
        return null;
      },
      suffixIcon: isPassword
          ? CommonIcon(
              icon: isVisible ? Icons.visibility : Icons.visibility_off,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              label: isVisible
                  ? 'hide_password_tooltip'.tr
                  : 'show_password_tooltip'.tr,
              onPressed: () {
                final updated = Set<String>.from(_visiblePasswordKeys.value);
                isVisible ? updated.remove(field.key) : updated.add(field.key);
                _visiblePasswordKeys.value = updated;
              },
            )
          : null,
    );
  }

  /// Renders [screen.fields] in order, one full-width row per field — except
  /// `firstName` and `lastName` (the CMS's own convention for this pair,
  /// matching the reference design — the CMS labels this field "Surname"
  /// but keys it `lastName`, not `surname`), which render side by side in
  /// one row instead, placed at `firstName`'s position, regardless of where
  /// in the backend-sent order `lastName` itself falls — the backend does
  /// not guarantee the two are adjacent. Any other field, in any other
  /// position, stays full-width and generic — this is the one deliberate
  /// exception to "render whatever fields the backend sends generically",
  /// scoped narrowly to this specific, backend-documented key pair.
  List<Widget> _buildFieldRows() {
    final fields = widget.screen.fields;
    OnboardingFormFieldModel? lastName;
    for (final field in fields) {
      if (field.key == 'lastName') {
        lastName = field;
        break;
      }
    }
    final rows = <Widget>[];
    for (final field in fields) {
      if (field.key == 'lastName') continue;
      if (field.key == 'firstName' && lastName != null) {
        rows.add(
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildField(field)),
              SizedBox(width: 10.w),
              Expanded(child: _buildField(lastName)),
            ],
          ),
        );
      } else {
        rows.add(_buildField(field));
      }
    }
    return [
      for (final row in rows)
        Padding(
          padding: EdgeInsets.only(bottom: 12.h),
          child: row,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final screen = widget.screen;

    return SingleChildScrollView(
      controller: _scrollController,
      child: Column(
        children: [
          // Client feedback: logo/fields/button sat too high on screen —
          // push the whole form down.
          SizedBox(height: widget.topSpacing ?? 60.h),
          OnboardingHeader(screen: screen, showDescription: false),
          if (screen.description.isNotEmpty) ...[
            SizedBox(height: 12.h),
            HtmlContentWidget(
              htmlContent: joinDescriptionAsHtml(screen.description),
              fontSize: 16.sp,
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              textAlign: TextAlign.center,
              enableExpand: false,
              preserveCmsFormatting: true,
              linkColor: descriptionLinkColor(context),
            ),
          ],
          SizedBox(height: 24.h),
          // Horizontal padding here (not just on the header/description
          // above) — the field rows, submit button, and the forgot-password/
          // register row below all need it, or the right-hand link in that
          // row runs off the screen edge with no margin (client-reported
          // overflow).
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Form(
              key: _formKey,
              child: Column(children: _buildFieldRows()),
            ),
          ),
          SizedBox(height: 12.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: SizedBox(
              width: double.infinity,
              child: ValueListenableBuilder<bool>(
                valueListenable: _isSubmitting,
                builder: (context, isSubmitting, _) => AppButton(
                  widget.screen.screenType == 'resetPassword'
                      ? 'submit'.tr
                      : (widget.showLoginLink
                            ? 'onboarding_registration_submit'.tr
                            : 'onboarding_login_submit'.tr),
                  mainAxisSize: MainAxisSize.max,
                  height: OnboardingButtonMetrics.height,
                  // Client-reported: default 14.sp read too small.
                  fontSize: OnboardingButtonMetrics.fontSize,
                  loading: isSubmitting,
                  backgroundColor: widget.submitButtonColor,
                  onPressed: _handleSubmit,
                ),
              ),
            ),
          ),
          // On the login screen both the forgot-password and register links
          // show together — side by side (forgot-password left, register
          // right) rather than stacked, per client feedback. Registration's
          // own "Already registered? Log in here" link never appears
          // alongside forgot-password, so it keeps the single centered row.
          if (widget.showForgotPasswordLink && widget.showRegisterLink) ...[
            SizedBox(height: 16.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: TextButton(
                      onPressed: widget.onForgotPasswordTap,
                      child: CommonText(
                        titleText: 'onboarding_forgot_password'.tr,
                        textStyle: TextStyle(
                          fontWeight: FontWeight.w600,
                          color:
                              widget.submitButtonColor ??
                              Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                  Flexible(
                    child: TextButton(
                      onPressed: widget.onRegisterLinkTap,
                      child: CommonText(
                        titleText: 'onboarding_no_account_register'.tr,
                        textStyle: TextStyle(
                          fontWeight: FontWeight.w600,
                          color:
                              widget.submitButtonColor ??
                              Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Column(
                children: [
                  if (widget.showForgotPasswordLink) ...[
                    SizedBox(height: 8.h),
                    TextButton(
                      onPressed: widget.onForgotPasswordTap,
                      child: CommonText(
                        titleText: 'onboarding_forgot_password'.tr,
                        textStyle: TextStyle(
                          fontWeight: FontWeight.w600,
                          color:
                              widget.submitButtonColor ??
                              Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                  if (widget.showLoginLink) ...[
                    SizedBox(height: 16.h),
                    TextButton(
                      onPressed: widget.onLoginLinkTap,
                      child: CommonText(
                        titleText: 'onboarding_already_registered'.tr,
                        textStyle: TextStyle(
                          fontWeight: FontWeight.w600,
                          color:
                              widget.submitButtonColor ??
                              Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                  if (widget.showRegisterLink) ...[
                    SizedBox(height: 16.h),
                    TextButton(
                      onPressed: widget.onRegisterLinkTap,
                      child: CommonText(
                        titleText: 'onboarding_no_account_register'.tr,
                        textStyle: TextStyle(
                          fontWeight: FontWeight.w600,
                          color:
                              widget.submitButtonColor ??
                              Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          SizedBox(height: 24.h),
        ],
      ),
    );
  }
}
