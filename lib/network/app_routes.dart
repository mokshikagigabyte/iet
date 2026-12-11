import 'package:flutter/material.dart';

import '../screen/ExploreScreen/explore_screen.dart';
import '../screen/HomeScreen/home_screen.dart';
import '../screen/OnboardScreen/onboard_screen.dart';
import '../screen/RegisterScreen/register_screen.dart';
import '../screen/ai_planner_screen/ai_planner_screen.dart';
import '../screen/login/login_screen.dart';
import '../screen/my_itineraries_screen/my_itineraries_screen.dart';
import '../screen/splash/splash_screen.dart';

class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String onboard = '/onboard';
  static const String home = '/home';
  static const String explore = '/explore';
  static const String aiPlanner      = '/ai-planner';
  static const String myItineraries  = '/my-itineraries';

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return MaterialPageRoute(builder: (_) => const SplashScreen());
      case login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case register:
        return MaterialPageRoute(builder: (_) => const RegisterScreen());
      case onboard:
        return MaterialPageRoute(builder: (_) => const OnboardScreen());
      case home:
        return MaterialPageRoute(builder: (_) => const HomeScreen());
      case explore:                                       // ⬅ NEW
        return MaterialPageRoute(builder: (_) => const ExploreScreen());
      case aiPlanner:                                       // ⬅ NEW
        return MaterialPageRoute(builder: (_) => const AIPlannerScreen());
      case myItineraries:                                       // ⬅ NEW
        return MaterialPageRoute(builder: (_) => const MyItinerariesScreen());
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(child: Text('No route defined for ${settings.name}')),
          ),
        );
    }
  }
}