import 'package:common_components/common_components.dart';
import 'package:network/network.dart';

import '../../presentation/utils/onboarding_dark_assets.dart';
import 'onboarding_choice_option_model.dart';
import 'onboarding_form_field_model.dart';

/// Discriminator for [OnboardingScreenModel.screenType].
class OnboardingScreenType {
  OnboardingScreenType._();

  static const String content = 'content';
  static const String consent = 'consent';
  static const String auth = 'auth';
  static const String accountChoice = 'accountChoice';
  static const String registration = 'registration';
  static const String login = 'login';
}

/// A single onboarding screen.
///
/// The backend sends every screen with the full flat field set regardless of
/// [screenType] (unused fields are `null`/`[]`) rather than a per-type shape,
/// so this model mirrors that flat schema instead of a sealed union.
class OnboardingScreenModel implements BaseModel<OnboardingScreenModel> {
  final String? id;
  final String screenType;
  final String? logoImage;

  /// Fixed logo box height in logical px (not scaled). Not part of the
  /// backend schema: a host app sets it on screens it builds itself. Null
  /// keeps the default full-width, aspect-ratio height.
  final double? logoHeight;

  /// Dark-mode variants (template_b only). Keys are omitted by the backend
  /// when not uploaded, so absent == null / empty here.
  final String? logoImageDark;
  final String? heading;
  final List<String> description;
  final List<String> image;
  final List<String> imageDark;
  final bool? termsOfUse;
  final bool? privacyPolicy;

  final String? privacyPolicyHeading;

  final String? termsOfUseHeading;
  final bool? pushNotification;

  final bool? newsletter;

  final String? checkboxDescription;

  final bool? checkboxRequired;
  final CommonOnboardingButtonModel? button;
  final CommonOnboardingButtonModel? secondaryButton;
  final CommonOnboardingButtonModel? signinButton;
  final CommonOnboardingButtonModel? signupButton;

  final String? hint;

  final List<OnboardingChoiceOptionModel> options;

  final List<OnboardingFormFieldModel> fields;

  OnboardingScreenModel({
    this.id,
    this.screenType = '',
    this.logoImage,
    this.logoHeight,
    this.logoImageDark,
    this.heading,
    this.description = const [],
    this.image = const [],
    this.imageDark = const [],
    this.termsOfUse,
    this.privacyPolicy,
    this.privacyPolicyHeading,
    this.termsOfUseHeading,
    this.pushNotification,
    this.newsletter,
    this.checkboxDescription,
    this.checkboxRequired,
    this.button,
    this.secondaryButton,
    this.signinButton,
    this.signupButton,
    this.hint,
    this.options = const [],
    this.fields = const [],
  });

  /// `screenType` is CMS-authored free text, so it arrives with whatever
  /// casing and padding the editor typed ("Registration", " consent ").
  /// Every navigation decision in [OnboardingController] keys off these
  /// getters, and a single mismatched character silently demotes a
  /// registration screen to an ordinary one — which makes Skip advance one
  /// page into the adjacent login screen instead of jumping past it. Compare
  /// case-insensitively so content entry can't change navigation behaviour.
  bool _typeIs(String expected) =>
      screenType.trim().toLowerCase() == expected.toLowerCase();

  bool get isContent => _typeIs(OnboardingScreenType.content);
  bool get isConsent => _typeIs(OnboardingScreenType.consent);
  bool get isAuth => _typeIs(OnboardingScreenType.auth);
  bool get isAccountChoice => _typeIs(OnboardingScreenType.accountChoice);
  bool get isRegistration => _typeIs(OnboardingScreenType.registration);
  bool get isLogin => _typeIs(OnboardingScreenType.login);

  /// Logo for the current mode. See [pickOnboardingAsset].
  String? logoFor({required bool? dark}) => pickOnboardingAsset(
    light: logoImage,
    darkValue: logoImageDark,
    dark: dark,
  );

  /// Slide images for the current mode. See [pickOnboardingAssetList].
  List<String> imagesFor({required bool? dark}) =>
      pickOnboardingAssetList(light: image, darkValue: imageDark, dark: dark);

  bool get isCombinedConsent => termsOfUse == true && privacyPolicy == true;

  static List<String> _parseDescription(dynamic value) {
    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }
    if (value is String && value.isNotEmpty) {
      return [value];
    }
    return const [];
  }

  @override
  OnboardingScreenModel fromJson(Map<String, dynamic> json) {
    return OnboardingScreenModel(
      id: json['id'] as String?,
      screenType: json['screenType'] as String? ?? '',
      logoImage: json['logoImage'] as String?,
      logoImageDark: json['logoImageDark'] as String?,
      heading: json['heading'] as String?,
      description: _parseDescription(json['description']),
      image:
          (json['image'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
      imageDark:
          (json['imageDark'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
      termsOfUse: json['termsOfUse'] as bool?,
      privacyPolicy: json['privacyPolicy'] as bool?,
      privacyPolicyHeading: json['privacyPolicyHeading'] as String?,
      termsOfUseHeading: json['termsOfUseHeading'] as String?,
      pushNotification: json['pushNotification'] as bool?,
      newsletter: json['newsletter'] as bool?,
      checkboxDescription: json['checkboxDescription'] as String?,
      checkboxRequired: json['checkboxRequired'] as bool?,
      button: CommonOnboardingButtonModel.fromJsonOrNull(json['button']),
      secondaryButton: CommonOnboardingButtonModel.fromJsonOrNull(
        json['secondaryButton'],
      ),
      signinButton: CommonOnboardingButtonModel.fromJsonOrNull(
        json['signinButton'],
      ),
      signupButton: CommonOnboardingButtonModel.fromJsonOrNull(
        json['signupButton'],
      ),
      hint: json['hint'] as String?,
      options:
          (json['options'] as List?)
              ?.map(
                (e) => OnboardingChoiceOptionModel().fromJson(
                  e as Map<String, dynamic>,
                ),
              )
              .toList() ??
          const [],
      fields:
          (json['fields'] as List?)
              ?.map(
                (e) => OnboardingFormFieldModel().fromJson(
                  e as Map<String, dynamic>,
                ),
              )
              .toList() ??
          const [],
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'screenType': screenType,
      'logoImage': logoImage,
      'logoImageDark': logoImageDark,
      'heading': heading,
      'description': description,
      'image': image,
      'imageDark': imageDark,
      'termsOfUse': termsOfUse,
      'privacyPolicy': privacyPolicy,
      'privacyPolicyHeading': privacyPolicyHeading,
      'termsOfUseHeading': termsOfUseHeading,
      'pushNotification': pushNotification,
      'newsletter': newsletter,
      'checkboxDescription': checkboxDescription,
      'checkboxRequired': checkboxRequired,
      'button': button?.toJson(),
      'secondaryButton': secondaryButton?.toJson(),
      'signinButton': signinButton?.toJson(),
      'signupButton': signupButton?.toJson(),
      'hint': hint,
      'options': options.map((e) => e.toJson()).toList(),
      'fields': fields.map((e) => e.toJson()).toList(),
    };
  }
}
