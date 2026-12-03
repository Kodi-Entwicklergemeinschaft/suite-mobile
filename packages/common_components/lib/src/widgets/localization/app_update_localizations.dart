import 'package:locale/locale_initializer.dart';
import 'package:common_components/src/widgets/localization/app_update_en.dart';
import 'package:common_components/src/widgets/localization/app_update_de.dart';
import 'package:common_components/src/widgets/localization/app_update_ar.dart';
import 'package:common_components/src/widgets/localization/app_update_da.dart';
import 'package:common_components/src/widgets/localization/app_update_fa.dart';
import 'package:common_components/src/widgets/localization/app_update_no.dart';
import 'package:common_components/src/widgets/localization/app_update_ru.dart';
import 'package:common_components/src/widgets/localization/app_update_sv.dart';
import 'package:common_components/src/widgets/localization/app_update_tr.dart';
import 'package:common_components/src/widgets/localization/app_update_uk.dart';
import 'package:common_components/src/widgets/localization/app_update_it.dart';
import 'package:common_components/src/widgets/localization/app_update_ro.dart';
import 'package:common_components/src/widgets/localization/app_update_kmr.dart';

/// Registers app-update overlay translation keys with the locale system.
/// Call this once during app startup alongside other localization initializers.
void initializeAppUpdateLocalizations() {
  LocaleInitializer.registerFeatureTranslations('en', appUpdateEn);
  LocaleInitializer.registerFeatureTranslations('de', appUpdateDe);
  LocaleInitializer.registerFeatureTranslations('ar', appUpdateAr);
  LocaleInitializer.registerFeatureTranslations('da', appUpdateDa);
  LocaleInitializer.registerFeatureTranslations('fa', appUpdateFa);
  LocaleInitializer.registerFeatureTranslations('no', appUpdateNo);
  LocaleInitializer.registerFeatureTranslations('ru', appUpdateRu);
  LocaleInitializer.registerFeatureTranslations('sv', appUpdateSv);
  LocaleInitializer.registerFeatureTranslations('tr', appUpdateTr);
  LocaleInitializer.registerFeatureTranslations('uk', appUpdateUk);
  LocaleInitializer.registerFeatureTranslations('it', appUpdateIt);
  LocaleInitializer.registerFeatureTranslations('ro', appUpdateRo);
  LocaleInitializer.registerFeatureTranslations('kmr', appUpdateKmr);
}
