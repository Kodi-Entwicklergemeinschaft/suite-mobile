import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:locale/locale.dart';
import 'package:template_b/routes/app_routes.dart';
import 'package:common_components/common_components.dart';
import 'package:common_components/src/handler/launcher_handler.dart';
import 'package:template_b/feat/handler/template_b_handler.dart';
import 'package:template_b/feat/legal/constant/legal_type.dart';
import 'package:template_b/feat/legal/controller/legal_controller.dart';
import 'package:template_b/feat/legal/model/response/legal_response_model.dart';
import 'package:template_b/feat/legal/state/legal_state.dart';
import '../widgets/menu_item_widget.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class LegalScreen extends BaseStatefulWidget {
  const LegalScreen({super.key});

  @override
  String get screenName => AppRouteConstants.legal.name;

  @override
  ConsumerState<LegalScreen> createState() => _LegalScreenState();
}

class _LegalScreenState extends BaseStatefulWidgetState<LegalScreen> {
  @override
  void initState() {
    Future.microtask(() {
      final controller = ref.read(legalControllerProvider.notifier);

      controller.getLegal(
        legalType: LegalType.imprint,
        onError: (message) {
          AppSnackBar.showError(context, message);
        },
      );
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.read(legalControllerProvider.notifier);
    final state = ref.watch(legalControllerProvider);

    return Scaffold(
      appBar: CommonAppBar(title: 'legal'.tr),
      body: Stack(
        fit: StackFit.expand,
        children: [
          SingleChildScrollView(
            child: Column(
              children: [
                MenuItemWidget(
                  title: 'imprint'.tr,
                  leading: Icon(Icons.info_outlined, size: 24.w),
                  onTap: () async {
                    _executeAction(LegalType.imprint, 'imprint'.tr);
                  },
                ),
                MenuItemWidget(
                  title: 'privacy_policy'.tr,
                  leading: Icon(Icons.privacy_tip_outlined, size: 24.w),
                  onTap: () async {
                    _executeAction(
                      LegalType.privacyPolicy,
                      'privacy_policy'.tr,
                    );
                  },
                ),
                MenuItemWidget(
                  title: 'terms_of_use'.tr,
                  leading: Icon(Icons.article_outlined, size: 24.w),
                  onTap: () async {
                    _executeAction(LegalType.termsOfUse, 'terms_of_use'.tr);
                  },
                ),
                if (_hasLegalData(state, LegalType.accessibility))
                  MenuItemWidget(
                    title: 'accessibility'.tr,
                    leading: Icon(Icons.accessibility_new, size: 24.w),
                    onTap: () async {
                      _executeAction(
                        LegalType.accessibility,
                        'accessibility'.tr,
                      );
                    },
                  ),
              ],
            ),
          ),
          if (state.isLoading)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.5),
                child: CommonCircularProgessIndicator(),
              ),
            ),
        ],
      ),
    );
  }

  bool _hasLegalData(LegalState state, LegalType legalType) {
    return state.legalResponseModel?.data?.any(
          (element) => element.key == legalType.name && element.action != null,
        ) ??
        false;
  }

  _executeAction(LegalType legalType, String title) {
    final state = ref.watch(legalControllerProvider);

    final legalData = state.legalResponseModel?.data?.firstWhere(
      (element) => element.key == legalType.name,
      orElse: () => LegalData(),
    );
    if (legalData?.action != null) {
      ref
          .read(templateBHandlerProvider)
          .executeAction(context, legalData!.action!, title: title);
    }
  }
}
