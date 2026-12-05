import 'package:template_b/feat/legal/constant/legal_type.dart';
import 'package:template_b/feat/legal/controller/legal_controller.dart';
import 'package:template_b/feat/legal/model/response/legal_response_model.dart';
import 'package:template_b/feat/legal/state/legal_state.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:template_b/feat/profile/data/models/faq_model.dart';
import 'package:template_b/feat/profile/state/profile_state.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';

/// Profile notifier with no network; records the calls screens make.
class UiProfileNotifier extends ProfileNotifier {
  UiProfileNotifier([ProfileState? initial])
    : _initial = initial ?? ProfileState();
  final ProfileState _initial;
  int logoutCalls = 0;
  int getProfileCalls = 0;
  int pageConfigCalls = 0;
  int cityLanguageCalls = 0;
  int languagePreferenceCalls = 0;
  final updatedLanguages = <String>[];

  @override
  ProfileState build() => _initial;

  @override
  Future<void> logout() async => logoutCalls++;

  @override
  Future<void> getProfile() async => getProfileCalls++;

  @override
  Future<void> getProfilePageConfig() async => pageConfigCalls++;

  @override
  Future<void> loadCityLanguages() async => cityLanguageCalls++;

  @override
  Future<void> loadLanguagePreference() async => languagePreferenceCalls++;

  @override
  Future<void> updateLanguage(String code) async => updatedLanguages.add(code);

  void emit(ProfileState s) => state = s;
}

/// Legal notifier that serves a canned response without network.
class UiLegalNotifier extends LegalController {
  UiLegalNotifier({this.response, this.error, this.loading = false});
  final bool loading;
  final LegalResponseModel? response;
  final String? error;
  final requested = <LegalType>[];

  @override
  LegalState build() => LegalState(null, loading);

  @override
  getLegal({required legalType, required Function(String) onError}) async {
    requested.add(legalType as LegalType);
    if (loading) return;
    if (error != null) {
      onError(error!);
      return;
    }
    state = LegalState(response, false);
  }
}

FAQModel faqWithUrl(String url, {String title = 'FAQ title'}) => FAQModel(
  title: title,
  action: ActionResponseModel(
    type: 'url_webview',
    config: ConfigResponseModel(url: url),
  ),
);
