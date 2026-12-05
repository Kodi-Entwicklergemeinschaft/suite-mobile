import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/locale.dart';
import 'package:common_components/common_components.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:theme/theme.dart';
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/core/constants/storage_keys.dart';
import 'package:template_b/feat/auth/controller/signin_controller.dart';
import 'package:template_b/feat/auth/state/signin_state.dart';
import 'package:template_b/core/utils/validation_helper.dart';
import 'package:onboarding/onboarding.dart' as onboarding_pkg;
import 'package:template_b/feat/bottom_navigation/controller/bottom_navigation_controller.dart';
import 'package:template_b/feat/onboarding/presentation/template_b_onboarding_screen.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:template_b/routes/app_routes.dart';

class SignInScreen extends BaseStatefulWidget {
  const SignInScreen({super.key});

  @override
  String get screenName => AppRouteConstants.signIn.name;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends BaseStatefulWidgetState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();

  // A CMS login page can show a username field, an email field, or both,
  // so each gets its own input. The fallback layout's single
  // "username or email" field uses the username one.
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _usernameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  final _loader = LoadingDialog();

  @override
  void initState() {
    super.initState();
    // Same memoized fetch the onboarding carousel itself triggers — reached
    // directly (e.g. from Profile) this screen may not have loaded screens
    // yet, so this is a no-op when it already has.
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

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _usernameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  /// Signing in directly from a route with no onboarding context (e.g.
  /// Profile) goes straight to bottom nav, same as before. Signing in from
  /// the onboarding `auth` screen instead resumes the carousel at whatever
  /// screen comes after it — unless that was the last screen, in which case
  /// onboarding is now actually complete and this finishes it before
  /// entering bottom nav.
  Future<void> _navigateAfterSignIn(BuildContext context) async {
    final resumeParams = GoRouterState.of(context).extra;

    if (resumeParams is! OnboardingResumeParams) {
      context.goNamed(AppRouteConstants.bottomNavigation.name);
      return;
    }

    if (resumeParams.isLastScreen) {
      final prefs = ref.read(preferenceManagerProvider);
      await prefs.saveBool(StorageKeys.onboardingCompleted, true);
      if (!context.mounted) return;
      context.goNamed(AppRouteConstants.bottomNavigation.name);
      return;
    }

    ref
        .read(onboarding_pkg.onboardingControllerProvider.notifier)
        .setCurrentIndex(resumeParams.nextIndex);
    context.goNamed(AppRouteConstants.onboarding.name);
  }

  void _handleSignIn() {
    FocusScope.of(context).unfocus();

    if (_formKey.currentState?.validate() ?? false) {
      trackEvent(
        AnalyticsEvent(
          category: 'auth',
          action: 'email_sign_in_click',
          name: 'login_screen',
        ),
      );
      ref
          .read(signInControllerProvider.notifier)
          .signIn(
            // The backend's login takes one identifier: whichever was filled.
            usernameOrEmail: _emailController.text.trim().isNotEmpty
                ? _emailController.text.trim()
                : _usernameController.text.trim(),
            password: _passwordController.text.trim(),
          );
    }
  }

  void _togglePasswordVisibility() {
    final savedOffset = _passwordController.selection.baseOffset;
    ref.read(signInControllerProvider.notifier).toggleShowPassword();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final maxOffset = _passwordController.text.length;
      _passwordController.selection = TextSelection.collapsed(
        offset: savedOffset.clamp(0, maxOffset),
      );
    });
  }

  void _handlePointerDown(PointerDownEvent event) {
    final result = HitTestResult();
    WidgetsBinding.instance.renderView.hitTest(
      result,
      position: event.position,
    );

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
          final localPos = fieldRenderBox.globalToLocal(event.position);
          if (fieldRenderBox.size.contains(localPos)) return;
        }
      }
    }

    FocusScope.of(context).unfocus();
  }

  void _showInfoDialog() {
    CommonSheet.showWithChild(
      context,
      cancelButtonText: 'cancel'.tr,
      child: Padding(
        padding: EdgeInsets.all(16.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Subtitle
            Center(
              child: CommonText(
                titleText: 'info_title'.tr,
                isHeader: true,
                textStyle: TextStyle(
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            10.verticalSpace,
            Center(
              child: Text(
                'registration_instructions_title'.tr,
                style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w600),
              ),
            ),
            SizedBox(height: 12.h),
            _buildInfoItem(
              label: 'registration_step1_label'.tr,
              description: 'registration_step1_text'.tr,
            ),
            SizedBox(height: 12.h),
            _buildInfoItem(
              label: 'registration_step2_label'.tr,
              description: 'registration_step2_text'.tr,
            ),
            SizedBox(height: 12.h),
            _buildInfoItem(
              label: 'registration_step3_label'.tr,
              description: 'registration_step3_text'.tr,
            ),
            SizedBox(height: 12.h),
            _buildInfoItem(
              label: 'registration_step4_label'.tr,
              description: 'registration_step4_text'.tr,
            ),
            SizedBox(height: 12.h),
            // Closing text
            Text(
              'registration_closing_text'.tr,
              style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w400),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem({required String label, required String description}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '$label ',
                style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700),
              ),
              TextSpan(
                text: description,
                style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w400),
              ),
            ],
          ),
          softWrap: true,
          maxLines: null,
        ),
      ],
    );
  }

  // CMS-driven fields: the backend can send a `login` screen (via the
  // onboarding config) with its own field order/labels; when it doesn't
  // (or sends none), these mirror the previous hardcoded layout exactly.
  static const _fieldKeyIdentifier = 'usernameOrEmail';
  static const _fieldKeyPassword = 'password';

  /// Login identifier keys, lowercased for matching: the CMS login page's
  /// `username` and `email` (a fixed set in the CMS and backend), plus the
  /// fallback layout's combined field.
  static final _identifierKeys = {
    _fieldKeyIdentifier.toLowerCase(),
    'username',
    'email',
  };

  List<onboarding_pkg.OnboardingFormFieldModel> _defaultLoginFields() => [
    onboarding_pkg.OnboardingFormFieldModel(
      key: _fieldKeyIdentifier,
      label: '',
      required: true,
    ),
    onboarding_pkg.OnboardingFormFieldModel(
      key: _fieldKeyPassword,
      label: '',
      required: true,
    ),
  ];

  onboarding_pkg.OnboardingScreenModel? _findLoginScreen(
    List<onboarding_pkg.OnboardingScreenModel> screens,
  ) {
    for (final screen in screens) {
      if (screen.isLogin) return screen;
    }
    return null;
  }

  /// True while the CMS config is still loading and has no login page
  /// yet. The screen shows a loader instead of the fallback fields, so they
  /// don't flash and then swap to the CMS ones. Same as template_a's
  /// standalone auth screen.
  bool _fieldsLoading(
    onboarding_pkg.OnboardingState onboardingState, {
    required bool cmsFormsEnabled,
  }) =>
      cmsFormsEnabled &&
      onboardingState.isLoading &&
      _findLoginScreen(onboardingState.screens) == null;

  /// Whether the tenant has onboarding on. The CMS login page is only
  /// used then; otherwise this screen always shows the fallback fields.
  bool get _cmsFormsEnabled => ref.read(appThemeProvider).onboardingEnabled;

  FocusNode? _focusNodeForKey(String key) {
    switch (key.toLowerCase()) {
      case 'usernameoremail':
      case 'username':
        return _usernameFocus;
      case 'email':
        return _emailFocus;
      case 'password':
        return _passwordFocus;
      default:
        return null;
    }
  }

  /// Builds the field widgets for [fields] in the order the CMS (or the
  /// default fallback) sent them, chaining each field's `onSubmitted` to the
  /// next field's focus node generically — the last field submits the form.
  /// Any field whose key doesn't match one of this screen's two known slots
  /// (identifier/password) is skipped: this screen only has room for those
  /// two, so an unexpected CMS key would have nowhere to render.
  List<Widget> _buildFields(
    List<onboarding_pkg.OnboardingFormFieldModel> fields,
    bool showPassword,
  ) {
    final recognized = fields
        .where((f) => _focusNodeForKey(f.key) != null)
        .toList();
    final widgets = <Widget>[];
    for (var i = 0; i < recognized.length; i++) {
      final field = recognized[i];
      final isLast = i == recognized.length - 1;
      final onSubmitted = isLast
          ? (String _) => _handleSignIn()
          : (String _) =>
                _focusNodeForKey(recognized[i + 1].key)?.requestFocus();
      widgets.add(
        _buildField(
          field,
          fields: recognized,
          isLast: isLast,
          showPassword: showPassword,
          onSubmitted: onSubmitted,
        ),
      );
      if (!isLast) widgets.add(SizedBox(height: 19.h));
    }
    return widgets;
  }

  bool _isIdentifierKey(String key) =>
      _identifierKeys.contains(key.toLowerCase());

  /// The placeholder: the CMS field text ("Field label (shown in the app)"),
  /// as on the onboarding forms, or [fallbackKey]'s translation when the
  /// field isn't from the CMS. Fallback fields carry no label.
  String _hintFor(
    onboarding_pkg.OnboardingFormFieldModel field,
    String fallbackKey,
  ) => field.label.isNotEmpty ? field.label : fallbackKey.tr;

  /// The field name ([fallbackKey]'s translation), with " *" when the
  /// field must be filled in. Driven by the CMS `required` flag ("Users must
  /// fill this field"), like the onboarding forms; the password and a lone
  /// identifier are marked too, since login can't work without them.
  String _labelFor(
    onboarding_pkg.OnboardingFormFieldModel field,
    List<onboarding_pkg.OnboardingFormFieldModel> fields,
    String fallbackKey,
  ) {
    final label = fallbackKey.tr;
    final key = field.key.toLowerCase();
    final loneIdentifier =
        _isIdentifierKey(key) &&
        !fields.any(
          (other) => other.key != field.key && _isIdentifierKey(other.key),
        );
    final marked = field.required || key == 'password' || loneIdentifier;
    return marked ? '$label *' : label;
  }

  /// Login needs one identifier. A field the CMS marks required must be
  /// filled; an optional one may stay empty as long as the other
  /// identifier (username / email) is required or filled. Login checks no
  /// format rules: it must accept whatever was set at sign-up.
  String? _validateIdentifier(
    onboarding_pkg.OnboardingFormFieldModel field,
    List<onboarding_pkg.OnboardingFormFieldModel> fields,
    String? value,
  ) {
    if (value != null && value.trim().isNotEmpty) return null;
    if (field.required) return ValidationHelper.validateField(value);
    // Another identifier the CMS requires already ensures one is given (it
    // shows "required" itself), so this optional one may stay empty.
    final otherIsRequired = fields.any(
      (other) =>
          other.key != field.key &&
          _isIdentifierKey(other.key) &&
          other.required,
    );
    if (otherIsRequired) return null;
    final isEmail = field.key.toLowerCase() == 'email';
    final other = isEmail ? _usernameController : _emailController;
    return other.text.trim().isEmpty
        ? ValidationHelper.validateField(value)
        : null;
  }

  /// [fields] is the list being shown (CMS or fallback), so a field can tell
  /// whether it is the page's only identifier.
  Widget _buildField(
    onboarding_pkg.OnboardingFormFieldModel field, {
    required List<onboarding_pkg.OnboardingFormFieldModel> fields,
    required bool isLast,
    required bool showPassword,
    required ValueChanged<String> onSubmitted,
  }) {
    switch (field.key.toLowerCase()) {
      case 'usernameoremail':
      case 'username':
      case 'email':
        final key = field.key.toLowerCase();
        final isEmail = key == 'email';
        // Each identifier gets its own name; the fallback layout's single
        // combined field keeps "Username or email".
        final (labelKey, hintKey) = switch (key) {
          'email' => ('email', 'input_email'),
          'username' => ('username', 'input_id'),
          _ => ('account_or_email', 'account_or_email'),
        };
        return CommonTextField(
          key: ValueKey(field.key),
          label: _labelFor(field, fields, labelKey),
          hintText: _hintFor(field, hintKey),
          controller: isEmail ? _emailController : _usernameController,
          focusNode: isEmail ? _emailFocus : _usernameFocus,
          keyboardType: isEmail
              ? TextInputType.emailAddress
              : TextInputType.text,
          autofillHints: [
            isEmail ? AutofillHints.email : AutofillHints.username,
          ],
          textInputAction: isLast ? TextInputAction.done : TextInputAction.next,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (value) => _validateIdentifier(field, fields, value),
          onSubmitted: onSubmitted,
        );
      case 'password':
        return CommonTextField(
          key: ValueKey(field.key),
          label: _labelFor(field, fields, 'password'),
          hintText: _hintFor(field, 'password'),
          controller: _passwordController,
          focusNode: _passwordFocus,
          obscureText: !showPassword,
          autofillHints: const [AutofillHints.password],
          textInputAction: isLast ? TextInputAction.done : TextInputAction.next,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: ValidationHelper.validateField,
          suffixIcon: Semantics(
            button: true,
            label: showPassword
                ? 'hide_password_tooltip'.tr
                : 'show_password_tooltip'.tr,
            child: GestureDetector(
              onTap: _togglePasswordVisibility,
              child: ExcludeSemantics(
                child: Icon(
                  showPassword ? Icons.visibility : Icons.visibility_off,
                  size: 22.h,
                ),
              ),
            ),
          ),
          onSubmitted: onSubmitted,
        );
      default:
        // Unreachable — _buildFields filters to recognized keys only.
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<SignInState>(signInControllerProvider, (previous, next) {
      if (previous?.state == next.state) return;

      next.state == StateEnum.loadingDialog
          ? _loader.show(context)
          : _loader.hide();

      if (next.isSuccess) {
        // Real backend role slug (super_admin, city_admin, citizen, ...) —
        // authRole is already persisted by the time signIn() resolves
        // successfully (AuthService.saveTokens awaits the write before
        // AuthRepositoryImpl.login returns), so it's safe to read here.
        final role = ref
            .read(preferenceManagerProvider)
            .getStringOrNull(StorageKeys.authRole);
        trackEvent(
          AnalyticsEvent(
            category: 'auth',
            action: 'sign_in_success',
            name: role ?? UserRole.guest.value,
          ),
        );
        if (next.message != null) {
          AppSnackBar.showSuccess(context, next.message!);
        }

        ref.invalidate(profileControllerProvider);
        ref.read(bottomNavigationProvider.notifier).loadConfig();
        ref
            .read(bottomNavigationProvider.notifier)
            .setSelectedIndexBySlug(AppRouteConstants.myProfile.name);
        ref.read(bottomNavigationProvider.notifier).refreshIndexedStack();
        _navigateAfterSignIn(context);
      } else if (next.state == StateEnum.errorSnackBar) {
        AppSnackBar.showError(context, next.message ?? 'error'.tr);
      }
    });

    final signInState = ref.watch(signInControllerProvider);

    final onboardingState = ref.watch(
      onboarding_pkg.onboardingControllerProvider,
    );
    final cmsFormsEnabled = ref.watch(appThemeProvider).onboardingEnabled;
    final loginScreen = cmsFormsEnabled
        ? _findLoginScreen(onboardingState.screens)
        : null;
    final loginFields = (loginScreen != null && loginScreen.fields.isNotEmpty)
        ? loginScreen.fields
        : _defaultLoginFields();

    return Scaffold(
      appBar: CommonAppBar(
        title: 'sign_in'.tr,
        showBackButton: context.canPop(),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: 16.w),
            child: Tooltip(
              message: 'signin_info_tooltip'.tr,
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
              onPointerDown: _handlePointerDown,
              child: SafeArea(
                child: Form(
                  key: _formKey,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    child: Center(
                      child: SingleChildScrollView(
                        child: AutofillGroup(
                          child: Column(
                            children: [
                              ..._buildFields(
                                loginFields,
                                signInState.showPassword,
                              ),
                              SizedBox(height: 16.h),

                              // Sign In Button
                              AppButton(
                                'sign_in'.tr,
                                mainAxisSize: MainAxisSize.max,
                                onPressed: _handleSignIn,
                              ),
                              SizedBox(height: 4.h),

                              // Forgot Password & Sign Up Row
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: AppButton(
                                      textOverflow: TextOverflow.visible,
                                      'forgot_password'.tr,
                                      type: ButtonType.text,
                                      onPressed: () {
                                        trackEvent(
                                          AnalyticsEvent(
                                            category: 'auth',
                                            action: 'forgot_password_click',
                                            name: 'login_screen',
                                          ),
                                        );
                                        context.pushNamed(
                                          AppRouteConstants.forgotPassword.name,
                                        );
                                      },
                                    ),
                                  ),
                                  Flexible(
                                    child: AppButton(
                                      'sign_up'.tr,
                                      type: ButtonType.text,
                                      onPressed: () {
                                        trackEvent(
                                          AnalyticsEvent(
                                            category: 'auth',
                                            action: 'sign_up_click',
                                            name: 'login_screen',
                                          ),
                                        );
                                        context.pushNamed(
                                          AppRouteConstants.signUp.name,
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),

                              // Info Button
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  AppButton(
                                    'info'.tr,
                                    onPressed: _showInfoDialog,
                                    type: ButtonType.text,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
