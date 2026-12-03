import 'package:locale/locale_initializer.dart';
import 'package:common_components/src/widgets/localization/common_calendar_en.dart';
import 'package:common_components/src/widgets/localization/common_calendar_de.dart';
import 'package:common_components/src/widgets/localization/common_calendar_ar.dart';
import 'package:common_components/src/widgets/localization/common_calendar_da.dart';
import 'package:common_components/src/widgets/localization/common_calendar_fa.dart';
import 'package:common_components/src/widgets/localization/common_calendar_no.dart';
import 'package:common_components/src/widgets/localization/common_calendar_ru.dart';
import 'package:common_components/src/widgets/localization/common_calendar_sv.dart';
import 'package:common_components/src/widgets/localization/common_calendar_tr.dart';
import 'package:common_components/src/widgets/localization/common_calendar_uk.dart';
import 'package:common_components/src/widgets/localization/common_calendar_it.dart';
import 'package:common_components/src/widgets/localization/common_calendar_ro.dart';
import 'package:common_components/src/widgets/localization/common_calendar_kmr.dart';

/// Registers CommonCalendar's translation keys with the locale system.
/// Call this once during app startup alongside other localization initializers.
void initializeCommonCalendarLocalizations() {
  LocaleInitializer.registerFeatureTranslations('en', commonCalendarEn);
  LocaleInitializer.registerFeatureTranslations('de', commonCalendarDe);
  LocaleInitializer.registerFeatureTranslations('ar', commonCalendarAr);
  LocaleInitializer.registerFeatureTranslations('da', commonCalendarDa);
  LocaleInitializer.registerFeatureTranslations('fa', commonCalendarFa);
  LocaleInitializer.registerFeatureTranslations('no', commonCalendarNo);
  LocaleInitializer.registerFeatureTranslations('ru', commonCalendarRu);
  LocaleInitializer.registerFeatureTranslations('sv', commonCalendarSv);
  LocaleInitializer.registerFeatureTranslations('tr', commonCalendarTr);
  LocaleInitializer.registerFeatureTranslations('uk', commonCalendarUk);
  LocaleInitializer.registerFeatureTranslations('it', commonCalendarIt);
  LocaleInitializer.registerFeatureTranslations('ro', commonCalendarRo);
  LocaleInitializer.registerFeatureTranslations('kmr', commonCalendarKmr);
}
