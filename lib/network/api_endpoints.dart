class ApiEndpoints {
  // ✅ Main Backend URL (User, Save, Chat)
  static const String baseUrl = 'https://iet.bugsbon.com/api.php';

  // ✅ Dedicated Explore URL (Guest Allowed)
  static const String exploreBaseUrl = 'https://iet.bugsbon.com/explore.php';

  // ✅ AI Planner URL (Guest generate allowed, save/list need auth)
  static const String aiPlannerBaseUrl =
      'https://iet.bugsbon.com/ai_planner.php';

  // ---------- ACTIONS ----------
  static const String actionSync   = 'sync';
  static const String actionMe     = 'me';
  static const String actionUpdate = 'update';
  static const String actionDelete = 'delete';
  static const String actionList   = 'list';

  // explore.php (guest allowed)
  static const String actionCategories = 'categories';
  static const String actionExplore    = 'explore';

  // ai_planner.php
  static const String actionGenerateItinerary = 'generate_itinerary';
  static const String actionSaveItinerary     = 'save_itinerary';
  static const String actionListMyItineraries = 'list_my_itineraries';
  static const String actionGetItinerary      = 'get_itinerary';
  static const String actionDeleteItinerary   = 'delete_itinerary';

  // api.php (auth required)
  static const String actionDestination = 'destination';
  static const String actionSaveDest    = 'save_destination';
  static const String actionUnsaveDest  = 'unsave_destination';
  static const String actionSavedList   = 'saved_destinations';
  static const String actionChat        = 'chat';

  // ---------- TIMEOUTS ----------
// ---------- TIMEOUTS ----------
  static const Duration timeout     = Duration(seconds: 20);

// 🔧 AI planner: Gemini + 4-model fallback + PHP execution → 180s chahiye
  static const Duration chatTimeout = Duration(seconds: 180);

  // ---------- URI BUILDERS ----------
  static Uri getUri(String action, [Map<String, String>? query]) {
    final params = <String, String>{'action': action, ...?query};
    return Uri.parse(baseUrl).replace(queryParameters: params);
  }

  static Uri getExploreUri(String action, [Map<String, String>? query]) {
    final params = <String, String>{'action': action, ...?query};
    return Uri.parse(exploreBaseUrl).replace(queryParameters: params);
  }

  /// 🆕 AI Planner endpoint
  static Uri getAiPlannerUri(String action, [Map<String, String>? query]) {
    final params = <String, String>{'action': action, ...?query};
    return Uri.parse(aiPlannerBaseUrl).replace(queryParameters: params);
  }
}