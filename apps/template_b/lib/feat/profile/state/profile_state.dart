import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/feat/profile/data/models/profile_model.dart';
import 'package:template_b/feat/profile/data/models/profile_page_config_model.dart';

class ProfileState {
  final StateEnum state;
  final String? message;
  final ProfileModel? data;
  final List<ProfilePageItemModel> profilePageItems;
  final List<String> enabledLanguages;
  final String? defaultLanguage;
  final String? preferredLanguage;
  final bool isLoadingLanguages;
  final bool isChangingLanguage;

  ProfileState({
    this.state = StateEnum.initial,
    this.message,
    this.data,
    this.profilePageItems = const [],
    this.enabledLanguages = const [],
    this.defaultLanguage,
    this.preferredLanguage,
    this.isLoadingLanguages = false,
    this.isChangingLanguage = false,
  });

  ProfileState copyWith({
    StateEnum? state,
    String? message,
    ProfileModel? data,
    List<ProfilePageItemModel>? profilePageItems,
    List<String>? enabledLanguages,
    String? defaultLanguage,
    String? preferredLanguage,
    bool? isLoadingLanguages,
    bool? isChangingLanguage,
  }) => ProfileState(
    state: state ?? this.state,
    message: message,
    data: data ?? this.data,
    profilePageItems: profilePageItems ?? this.profilePageItems,
    enabledLanguages: enabledLanguages ?? this.enabledLanguages,
    defaultLanguage: defaultLanguage ?? this.defaultLanguage,
    preferredLanguage: preferredLanguage ?? this.preferredLanguage,
    isLoadingLanguages: isLoadingLanguages ?? this.isLoadingLanguages,
    isChangingLanguage: isChangingLanguage ?? this.isChangingLanguage,
  );
}
