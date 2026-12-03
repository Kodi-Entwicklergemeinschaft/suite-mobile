import 'package:locale/locale_initializer.dart';
import 'package:common_components/src/utils/datetimehelper/localization/date_time_en.dart';
import 'package:common_components/src/utils/datetimehelper/localization/date_time_de.dart';
import 'package:common_components/src/utils/datetimehelper/localization/date_time_ar.dart';
import 'package:common_components/src/utils/datetimehelper/localization/date_time_da.dart';
import 'package:common_components/src/utils/datetimehelper/localization/date_time_fa.dart';
import 'package:common_components/src/utils/datetimehelper/localization/date_time_no.dart';
import 'package:common_components/src/utils/datetimehelper/localization/date_time_ru.dart';
import 'package:common_components/src/utils/datetimehelper/localization/date_time_sv.dart';
import 'package:common_components/src/utils/datetimehelper/localization/date_time_tr.dart';
import 'package:common_components/src/utils/datetimehelper/localization/date_time_uk.dart';
import 'package:common_components/src/utils/datetimehelper/localization/date_time_it.dart';
import 'package:common_components/src/utils/datetimehelper/localization/date_time_ro.dart';
import 'package:common_components/src/utils/datetimehelper/localization/date_time_kmr.dart';

/// Registers shared datetime translation keys with the locale system.
/// Call this once during app startup, before [runApp], alongside other
/// feature localization initializers.
void initializeDateTimeLocalizations() {
  LocaleInitializer.registerFeatureTranslations('en', dateTimeEn);
  LocaleInitializer.registerFeatureTranslations('de', dateTimeDe);
  LocaleInitializer.registerFeatureTranslations('ar', dateTimeAr);
  LocaleInitializer.registerFeatureTranslations('da', dateTimeDa);
  LocaleInitializer.registerFeatureTranslations('fa', dateTimeFa);
  LocaleInitializer.registerFeatureTranslations('no', dateTimeNo);
  LocaleInitializer.registerFeatureTranslations('ru', dateTimeRu);
  LocaleInitializer.registerFeatureTranslations('sv', dateTimeSv);
  LocaleInitializer.registerFeatureTranslations('tr', dateTimeTr);
  LocaleInitializer.registerFeatureTranslations('uk', dateTimeUk);
  LocaleInitializer.registerFeatureTranslations('it', dateTimeIt);
  LocaleInitializer.registerFeatureTranslations('ro', dateTimeRo);
  LocaleInitializer.registerFeatureTranslations('kmr', dateTimeKmr);
}
