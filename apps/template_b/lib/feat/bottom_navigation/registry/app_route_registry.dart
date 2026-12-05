import 'package:template_b/feat/contact/presentation/contact_screen.dart';
import 'package:template_b/feat/dashbboard/presentation/dashboard_screen.dart';
import 'package:template_b/feat/fav/presentation/fav_screen.dart';
import 'package:template_b/feat/feedback/presentation/feedback_screen.dart';
import 'package:template_b/feat/home/ui/home_screen.dart';
import 'package:template_b/feat/listing/presentation/screens/listing_screen.dart';
import 'package:template_b/feat/parking/presentation/parking_screen.dart';
import 'package:template_b/feat/upload_ad/presentation/upload_ad_screen.dart';
import '../../../routes/app_routes.dart';

// Services and Profile are NOT included here — they need per-item
// `action.config` (showBgImage/lightBgImage/darkBgImage), so they're built
// inline in `_generateUIObject` instead of as static const instances.
Map<String, dynamic> appRouteRgistry = {
  AppRouteConstants.home.name: const HomeScreen(),
  AppRouteConstants.dashboardScreen.name: const DashboardScreen(),
  AppRouteConstants.parking.name: const ParkingScreen(),
  AppRouteConstants.uploadAd.name: const UploadAdScreen(),
  AppRouteConstants.contact.name: const ContactScreen(),
  AppRouteConstants.feedback.name: const FeedbackScreen(),
  AppRouteConstants.featureListing.name: const ListingScreen(),
  AppRouteConstants.favourites.name: const FavScreen(),
};
