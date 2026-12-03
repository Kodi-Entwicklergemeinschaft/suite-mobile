import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:template_c/core/widgets/app_back_button.dart';
import 'package:template_c/feat/home/widgets/home_single_day_view.dart';
import 'package:template_c/router/route_constant.dart';

/// Pushed wrapper around [HomeSingleDayView], reached by tapping a day
/// heading in "Sieben Tage" — adds an app bar and scroll context for use as
/// a standalone route.
class HomeSingleDayScreen extends BaseStatelessWidget {
  final HomeSingleDayView dayView;

  const HomeSingleDayScreen({super.key, required this.dayView});

  @override
  String get screenName => RouteConstant.homeSingleDay.name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Avoid a duplicate banner — "Sieben Tage" already shows one.
    final view = dayView.showBanner ? dayView.copyWithBanner(false) : dayView;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 18.w,
        centerTitle: true,
        leadingWidth: 40.w,
        leading: const AppBackButton(),
        title: CommonText(
          titleText: dayView.sectionTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textStyle: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 16.sp,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => view.refresh(ref),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: view,
        ),
      ),
    );
  }
}
