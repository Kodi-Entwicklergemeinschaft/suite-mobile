import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/locale.dart';
import 'package:common_components/common_components.dart';
import 'package:template_b/feat/home/controller/home_controller.dart';
import 'package:template_b/routes/app_routes.dart';
import '../widgets/menu_item_widget.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Hilfe & Support's content — Feedback and FAQ — is
/// hardcoded here rather than sourced from the Profile API's children, since
/// the drawer entry itself is now a fixed app-side item (see app_drawer.dart)
/// instead of one of the dynamic CMS-driven profilePageItems.
class HelpSupportScreenParams {
  final String title;

  HelpSupportScreenParams({required this.title});
}

class HelpSupportScreen extends ConsumerWidget {
  final HelpSupportScreenParams params;

  const HelpSupportScreen({super.key, required this.params});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeState = ref.watch(homeProvider);
    final faqUrl = homeState.faqData?.action?.config?.url;

    return Scaffold(
      appBar: CommonAppBar(title: params.title),
      body: SingleChildScrollView(
        child: Column(
          children: [
            MenuItemWidget(
              title: 'feedback'.tr,
              leading: Icon(Icons.contact_mail_outlined, size: 24.w),
              onTap: () {
                context.pushNamed(AppRouteConstants.feedback.name);
              },
            ),
            if (faqUrl != null && faqUrl.isNotEmpty)
              MenuItemWidget(
                title: homeState.faqData?.title ?? 'faq'.tr,
                leading: Icon(Icons.help_center_outlined, size: 24.w),
                onTap: () {
                  ref
                      .read(analyticsServiceProvider)
                      .logEvent(
                        const AnalyticsEvent(
                          category: 'account',
                          action: 'faq_open_click',
                          name: 'help_support_screen',
                        ),
                      );
                  ref
                      .read(webViewHandlerProvider)
                      .executeAction(
                        context,
                        CommonWebViewWidgetParams(
                          url: faqUrl,
                          title: homeState.faqData?.title ?? 'faq'.tr,
                        ),
                      );
                },
              ),
          ],
        ),
      ),
    );
  }
}
