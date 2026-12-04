import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/locale.dart';
import 'package:common_components/common_components.dart';
import 'package:onboarding/onboarding.dart' as onboarding_pkg;
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/feat/auth/controller/signup_controller.dart';
import 'package:template_b/feat/auth/state/signup_state.dart';
import 'package:template_b/core/utils/validation_helper.dart';
import 'package:template_b/routes/app_routes.dart';
import 'package:theme/theme.dart';

class SignUpScreen extends BaseStatefulWidget {
  const SignUpScreen({super.key});

  @override
  String get screenName => AppRouteConstants.signUp.name;

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends BaseStatefulWidgetState<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();

  final _usernameController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _emailController = TextEditingController();

  final _usernameFocus = FocusNode();
  final _firstNameFocus = FocusNode();
  final _lastNameFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmPasswordFocus = FocusNode();
  final _emailFocus = FocusNode();

  final _loader = LoadingDialog();

  @override
  void initState() {
    super.initState();
    _usernameFocus.addListener(_onUsernameFocusChange);
    _passwordFocus.addListener(_onPasswordFocusChange);
    // Same memoized fetch the onboarding carousel itself triggers — reached
    // directly (e.g. from the sign-in screen's "Sign up" link) this screen
    // may not have loaded screens yet, so this is a no-op when it already
    // has.
    // The CMS login and registration pages belong to onboarding: without it
    // there is nothing to fetch, so the fallback fields show right away.
    if (!_cmsFormsEnabled) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(onboarding_pkg.onboardingControllerProvider.notifier)
          .loadScreens();
    });
  }

  void _onUsernameFocusChange() {
    ref
        .read(signUpControllerProvider.notifier)
        .setUsernameFocused(_usernameFocus.hasFocus);
  }

  void _onPasswordFocusChange() {
    ref
        .read(signUpControllerProvider.notifier)
        .setPasswordFocused(_passwordFocus.hasFocus);
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _emailController.dispose();
    _usernameFocus.removeListener(_onUsernameFocusChange);
    _passwordFocus.removeListener(_onPasswordFocusChange);
    _usernameFocus.dispose();
    _firstNameFocus.dispose();
    _lastNameFocus.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
    _emailFocus.dispose();
    super.dispose();
  }

  void _handleSignUp() {
    FocusScope.of(context).unfocus();

    if (_formKey.currentState?.validate() ?? false) {
      trackEvent(
        AnalyticsEvent(
          category: 'auth',
          action: 'sign_up_submit_click',
          name: 'signup_screen',
        ),
      );
      ref
          .read(signUpControllerProvider.notifier)
          .signUp(
            username: _usernameController.text.trim().toLowerCase(),
            firstName: _firstNameController.text.trim(),
            lastName: _lastNameController.text.trim(),
            email: _emailController.text.trim(),
            // Sent as typed: the rules already reject any whitespace, and
            // the backend stores the password exactly as received.
            password: _passwordController.text,
            confirmPassword: _confirmPasswordController.text,
          );
    }
  }

  void _togglePasswordVisibility() {
    final savedOffset = _passwordController.selection.baseOffset;
    ref.read(signUpControllerProvider.notifier).toggleShowPassword();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final maxOffset = _passwordController.text.length;
      _passwordController.selection = TextSelection.collapsed(
        offset: savedOffset.clamp(0, maxOffset),
      );
    });
  }

  void _toggleConfirmPasswordVisibility() {
    final savedOffset = _confirmPasswordController.selection.baseOffset;
    ref.read(signUpControllerProvider.notifier).toggleShowConfirmPassword();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final maxOffset = _confirmPasswordController.text.length;
      _confirmPasswordController.selection = TextSelection.collapsed(
        offset: savedOffset.clamp(0, maxOffset),
      );
    });
  }

  // Where the current touch started; cleared once it moves far enough to be
  // a scroll. The keyboard is dismissed on a tap outside the field, not on
  // touch-down: dismissing on touch-down closed the keyboard as soon as the
  // user started scrolling, which hid the password rule list mid-scroll.
  Offset? _tapDownPosition;

  void _onPointerDown(PointerDownEvent event) {
    _tapDownPosition = event.position;
  }

  void _onPointerMove(PointerMoveEvent event) {
    final start = _tapDownPosition;
    if (start != null && (event.position - start).distance > kTouchSlop) {
      _tapDownPosition = null;
    }
  }

  void _onPointerUp(PointerUpEvent event) {
    final start = _tapDownPosition;
    _tapDownPosition = null;
    if (start != null) _handleTapOutside(start);
  }

  void _handleTapOutside(Offset position) {
    final result = HitTestResult();
    WidgetsBinding.instance.renderView.hitTest(result, position: position);

    // Tapping directly on the text editing area
    if (result.path.any((entry) => entry.target is RenderEditable)) return;

    // Tapping within the focused field's decoration (suffix/prefix icons, label)
    final primaryFocus = FocusManager.instance.primaryFocus;
    if (primaryFocus?.context != null) {
      final formFieldState = primaryFocus!.context!
          .findAncestorStateOfType<FormFieldState<dynamic>>();
      if (formFieldState != null) {
        final fieldRenderBox =
            formFieldState.context.findRenderObject() as RenderBox?;
        if (fieldRenderBox != null && fieldRenderBox.hasSize) {
          final localPos = fieldRenderBox.globalToLocal(position);
          if (fieldRenderBox.size.contains(localPos)) return;
        }
      }
    }

    FocusScope.of(context).unfocus();
  }

  // CMS-driven fields: the backend can send a `registration` screen (via the
  // onboarding config) with its own field order/labels; when it doesn't (or
  // sends none), these mirror the previous hardcoded layout exactly. Keys
  // match what [SignUpNotifier.signUp] expects.
  static const _fieldKeyUsername = 'username';
  static const _fieldKeyFirstName = 'firstName';
  static const _fieldKeyLastName = 'lastName';
  static const _fieldKeyPassword = 'password';
  static const _fieldKeyConfirmPassword = 'confirmPassword';
  static const _fieldKeyEmail = 'email';

  List<onboarding_pkg.OnboardingFormFieldModel> _defaultRegistrationFields() =>
      [
        onboarding_pkg.OnboardingFormFieldModel(
          key: _fieldKeyUsername,
          label: '',
          required: true,
        ),
        onboarding_pkg.OnboardingFormFieldModel(
          key: _fieldKeyFirstName,
          label: '',
          required: true,
        ),
        onboarding_pkg.OnboardingFormFieldModel(
          key: _fieldKeyLastName,
          label: '',
          required: true,
        ),
        onboarding_pkg.OnboardingFormFieldModel(
          key: _fieldKeyPassword,
          label: '',
          required: true,
        ),
        onboarding_pkg.OnboardingFormFieldModel(
          key: _fieldKeyConfirmPassword,
          label: '',
          required: true,
        ),
        onboarding_pkg.OnboardingFormFieldModel(
          key: _fieldKeyEmail,
          label: '',
          required: true,
        ),
      ];

  /// True while the CMS config is still loading and has no registration page
  /// yet. The screen shows a loader instead of the fallback fields, so they
  /// don't flash and then swap to the CMS ones. Same as template_a's
  /// standalone auth screen.
  bool _fieldsLoading(
    onboarding_pkg.OnboardingState onboardingState, {
    required bool cmsFormsEnabled,
  }) =>
      cmsFormsEnabled &&
      onboardingState.isLoading &&
      _findRegistrationScreen(onboardingState.screens) == null;

  /// Whether the tenant has onboarding on. The CMS registration page is only
  /// used then; otherwise this screen always shows the fallback fields.
  bool get _cmsFormsEnabled => ref.read(appThemeProvider).onboardingEnabled;

  onboarding_pkg.OnboardingScreenModel? _findRegistrationScreen(
    List<onboarding_pkg.OnboardingScreenModel> screens,
  ) {
    for (final screen in screens) {
      if (screen.isRegistration) return screen;
    }
    return null;
  }

  FocusNode? _focusNodeForKey(String key) {
    switch (key.toLowerCase()) {
      case 'username':
        return _usernameFocus;
      case 'firstname':
        return _firstNameFocus;
      case 'lastname':
        return _lastNameFocus;
      case 'password':
        return _passwordFocus;
      case 'confirmpassword':
        return _confirmPasswordFocus;
      case 'email':
        return _emailFocus;
      default:
        return null;
    }
  }

  /// Builds the field widgets for [fields] in the order the CMS (or the
  /// default fallback) sent them, chaining each field's `onSubmitted` to the
  /// next field's focus node generically — the last field submits the form.
  /// Any field whose key doesn't match one of this screen's six known slots
  /// is skipped: this screen only has room for those six, so an unexpected
  /// CMS key would have nowhere to render.
  List<Widget> _buildFields(
    List<onboarding_pkg.OnboardingFormFieldModel> fields,
    SignUpState state,
  ) {
    final recognized = fields
        .where((f) => _focusNodeForKey(f.key) != null)
        .toList();
    final widgets = <Widget>[];
    for (var i = 0; i < recognized.length; i++) {
      final field = recognized[i];
      final isLast = i == recognized.length - 1;
      final onSubmitted = isLast
          ? (String _) => _handleSignUp()
          : (String _) =>
                _focusNodeForKey(recognized[i + 1].key)?.requestFocus();
      widgets.add(
        _buildField(
          field,
          isLast: isLast,
          state: state,
          onSubmitted: onSubmitted,
        ),
      );
      widgets.add(_buildFieldHint(field.key, state));
      if (!isLast) widgets.add(SizedBox(height: 19.h));
    }
    return widgets;
  }

  Widget _buildFieldHint(String key, SignUpState state) {
    switch (key.toLowerCase()) {
      case 'username':
        return state.isUsernameFocused
            ? _buildHint('username_hint'.tr)
            : const SizedBox.shrink();
      case 'password':
        return state.isPasswordFocused
            ? _buildHint('password_hint'.tr)
            : const SizedBox.shrink();
      default:
        return const SizedBox.shrink();
    }
  }

  /// The CMS decides per tenant whether a field must be filled in. An
  /// optional field left empty skips its rules (and is left out of the
  /// register request). Email and password are always required, as in the
  /// CMS and the backend.
  bool _isRequired(onboarding_pkg.OnboardingFormFieldModel field) {
    final key = field.key.toLowerCase();
    return field.required || key == 'email' || key == 'password';
  }

  /// The placeholder: the CMS field text ("Field label (shown in the app)"),
  /// as on the onboarding forms, or [fallbackKey]'s translation when the
  /// field isn't from the CMS. Fallback fields carry no label.
  String _hintFor(
    onboarding_pkg.OnboardingFormFieldModel field,
    String fallbackKey,
  ) => field.label.isNotEmpty ? field.label : fallbackKey.tr;

  /// The field name ([fallbackKey]'s translation), with " *" when the
  /// field must be filled in — the same marker the onboarding sign-up uses.
  String _labelFor(
    onboarding_pkg.OnboardingFormFieldModel field,
    String fallbackKey,
  ) {
    final label = fallbackKey.tr;
    return _isRequired(field) ? '$label *' : label;
  }

  FormFieldValidator<String> _validatorFor(
    onboarding_pkg.OnboardingFormFieldModel field,
    FormFieldValidator<String> rules,
  ) {
    if (_isRequired(field)) return rules;
    return (value) =>
        (value == null || value.trim().isEmpty) ? null : rules(value);
  }

  Widget _buildField(
    onboarding_pkg.OnboardingFormFieldModel field, {
    required bool isLast,
    required SignUpState state,
    required ValueChanged<String> onSubmitted,
  }) {
    final action = isLast ? TextInputAction.done : TextInputAction.next;
    switch (field.key.toLowerCase()) {
      case 'username':
        return CommonTextField(
          key: ValueKey(field.key),
          label: _labelFor(field, 'username'),
          hintText: _hintFor(field, 'input_id'),
          controller: _usernameController,
          focusNode: _usernameFocus,
          textInputAction: action,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: _validatorFor(field, ValidationHelper.validateUsername),
          onSubmitted: onSubmitted,
        );
      case 'firstname':
        return CommonTextField(
          key: ValueKey(field.key),
          label: _labelFor(field, 'first_name'),
          hintText: _hintFor(field, 'input_fname'),
          controller: _firstNameController,
          focusNode: _firstNameFocus,
          textInputAction: action,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: _validatorFor(field, ValidationHelper.validateName),
          onSubmitted: onSubmitted,
        );
      case 'lastname':
        return CommonTextField(
          key: ValueKey(field.key),
          label: _labelFor(field, 'last_name'),
          hintText: _hintFor(field, 'input_lname'),
          controller: _lastNameController,
          focusNode: _lastNameFocus,
          textInputAction: action,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: _validatorFor(field, ValidationHelper.validateName),
          onSubmitted: onSubmitted,
        );
      case 'password':
        return CommonTextField(
          key: ValueKey(field.key),
          label: _labelFor(field, 'password'),
          hintText: _hintFor(field, 'input_your_password'),
          controller: _passwordController,
          focusNode: _passwordFocus,
          obscureText: !state.showPassword,
          textInputAction: action,
          // Validate while typing so password rules give instant feedback.
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: ValidationHelper.validatePassword,
          suffixIcon: _buildVisibilityToggle(
            state.showPassword,
            _togglePasswordVisibility,
          ),
          onSubmitted: onSubmitted,
        );
      case 'confirmpassword':
        return CommonTextField(
          key: ValueKey(field.key),
          label: _labelFor(field, 'confirm_password'),
          hintText: _hintFor(field, 'input_your_cpassword'),
          controller: _confirmPasswordController,
          focusNode: _confirmPasswordFocus,
          obscureText: !state.showConfirmPassword,
          textInputAction: action,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          // Not wrapped in _validatorFor: even when the CMS makes confirm
          // optional, an empty confirm must not skip the match check once a
          // password is typed (an unconfirmed typo would become the password).
          validator: (value) {
            final password = _passwordController.text;
            if (!_isRequired(field) && (value == null || value.isEmpty)) {
              return password.isEmpty ? null : 'error_passwords_dont_match';
            }
            return ValidationHelper.validateConfirmPassword(value, password);
          },
          suffixIcon: _buildVisibilityToggle(
            state.showConfirmPassword,
            _toggleConfirmPasswordVisibility,
          ),
          onSubmitted: onSubmitted,
        );
      case 'email':
        return CommonTextField(
          key: ValueKey(field.key),
          label: _labelFor(field, 'email'),
          hintText: _hintFor(field, 'input_email'),
          controller: _emailController,
          focusNode: _emailFocus,
          keyboardType: TextInputType.emailAddress,
          textInputAction: action,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: ValidationHelper.validateEmail,
          onSubmitted: onSubmitted,
        );
      default:
        // Unreachable — _buildFields filters to recognized keys only.
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<SignUpState>(signUpControllerProvider, (previous, next) {
      if (previous?.state == next.state) return;
      next.state == StateEnum.loadingDialog
          ? _loader.show(context)
          : _loader.hide();

      if (next.isSuccess && next.message != null) {
        trackEvent(
          AnalyticsEvent(
            category: 'auth',
            action: 'sign_up_success',
            name: 'signup_screen',
          ),
        );
        AppSnackBar.showSuccess(context, next.message);
        context.pop();
      } else if (next.state == StateEnum.errorSnackBar) {
        AppSnackBar.showError(context, next.message?.tr ?? 'error'.tr);
      }
    });

    final state = ref.watch(signUpControllerProvider);

    final onboardingState = ref.watch(
      onboarding_pkg.onboardingControllerProvider,
    );
    final cmsFormsEnabled = ref.watch(appThemeProvider).onboardingEnabled;
    final registrationScreen = cmsFormsEnabled
        ? _findRegistrationScreen(onboardingState.screens)
        : null;
    final registrationFields =
        (registrationScreen != null && registrationScreen.fields.isNotEmpty)
        ? registrationScreen.fields
        : _defaultRegistrationFields();

    return Scaffold(
      appBar: CommonAppBar(
        title: 'sign_up'.tr,
        actions: [
          Padding(
            padding: EdgeInsets.only(right: 16.w),
            child: Tooltip(
              message: 'signup_info_tooltip'.tr,
              triggerMode: TooltipTriggerMode.tap,
              showDuration: const Duration(seconds: 10),
              preferBelow: true,
              margin: EdgeInsets.all(12.w),
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onSurface,
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Icon(Icons.info_outline, size: 22.h),
            ),
          ),
        ],
      ),
      body: _fieldsLoading(onboardingState, cmsFormsEnabled: cmsFormsEnabled)
          ? const CommonCircularProgessIndicator()
          : Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: _onPointerDown,
              onPointerMove: _onPointerMove,
              onPointerUp: _onPointerUp,
              onPointerCancel: (_) => _tapDownPosition = null,
              child: SafeArea(
                child: Form(
                  key: _formKey,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 5.h,
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: 32.h),

                          ..._buildFields(registrationFields, state),
                          SizedBox(height: 16.h),

                          // Sign Up Button
                          AppButton(
                            'sign_up'.tr,
                            mainAxisSize: MainAxisSize.max,
                            onPressed: _handleSignUp,
                          ),
                          SizedBox(height: 16.h),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildHint(String text) {
    return Padding(
      padding: EdgeInsets.only(top: 8.h),
      child: Text(
        text,
        style: TextStyle(color: Colors.grey, fontSize: 12.sp),
      ),
    );
  }

  Widget _buildVisibilityToggle(bool isVisible, VoidCallback onTap) {
    return Semantics(
      button: true,
      label: isVisible
          ? 'hide_password_tooltip'.tr
          : 'show_password_tooltip'.tr,
      child: GestureDetector(
        onTap: onTap,
        child: ExcludeSemantics(
          child: Icon(
            isVisible ? Icons.visibility : Icons.visibility_off,
            size: 22.h,
          ),
        ),
      ),
    );
  }
}
