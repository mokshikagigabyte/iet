import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'api_endpoints.dart';

// ============================================================
//  RESULT WRAPPER
// ============================================================
class ApiResult<T> {
  final bool ok;
  final T? data;
  final String? error;
  final int statusCode;

  ApiResult({required this.ok, this.data, this.error, this.statusCode = 200});

  factory ApiResult.fail(String error, {int statusCode = 0}) =>
      ApiResult(ok: false, error: error, statusCode: statusCode);
}

// ============================================================
//  MODELS
// ============================================================

// ---------- AppUser ----------
class AppUser {
  final int userId;
  final String firebaseUid;
  final String fullName;
  final String email;
  final String? phoneNumber;
  final String? countryCode;
  final String? profileImage;
  final String role;
  final String preferredLanguage;
  final String preferredCurrency;
  final String accountStatus;
  final bool emailVerified;

  AppUser({
    required this.userId,
    required this.firebaseUid,
    required this.fullName,
    required this.email,
    this.phoneNumber,
    this.countryCode,
    this.profileImage,
    required this.role,
    required this.preferredLanguage,
    required this.preferredCurrency,
    required this.accountStatus,
    required this.emailVerified,
  });

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
    userId: int.tryParse(j['user_id'].toString()) ?? 0,
    firebaseUid: j['firebase_uid'] as String? ?? '',
    fullName: j['full_name'] as String? ?? '',
    email: j['email'] as String? ?? '',
    phoneNumber: j['phone_number'] as String?,
    countryCode: j['country_code'] as String?,
    profileImage: j['profile_image'] as String?,
    role: j['role'] as String? ?? 'traveler',
    preferredLanguage: j['preferred_language'] as String? ?? 'en',
    preferredCurrency: j['preferred_currency'] as String? ?? 'INR',
    accountStatus: j['account_status'] as String? ?? 'active',
    emailVerified: (j['email_verified'] == 1 || j['email_verified'] == true),
  );
}

// ---------- DestinationCategory ----------
class DestinationCategory {
  final int categoryId;
  final String name;
  final String slug;
  final String? iconName;

  DestinationCategory({
    required this.categoryId,
    required this.name,
    required this.slug,
    this.iconName,
  });

  factory DestinationCategory.fromJson(Map<String, dynamic> j) =>
      DestinationCategory(
        categoryId: int.tryParse(j['category_id'].toString()) ?? 0,
        name: j['category_name'] as String? ?? '',
        slug: j['slug'] as String? ?? '',
        iconName: j['icon_name'] as String?,
      );
}

// ---------- Destination ----------
class Destination {
  final int destinationId;
  final String name;
  final String slug;
  final String destinationType;
  final String? shortDescription;
  final String? description;
  final String? address;
  final String? state;
  final String? coverImage;
  final bool isFeatured;
  final double rating;
  final bool isSaved;
  final double? latitude;
  final double? longitude;
  final String? bestTimeToVisit;
  final double? estimatedDailyBudget;
  final List<DestinationCategory> categories;

  Destination({
    required this.destinationId,
    required this.name,
    required this.slug,
    required this.destinationType,
    this.shortDescription,
    this.description,
    this.address,
    this.state,
    this.coverImage,
    required this.isFeatured,
    required this.rating,
    required this.isSaved,
    this.latitude,
    this.longitude,
    this.bestTimeToVisit,
    this.estimatedDailyBudget,
    required this.categories,
  });

  factory Destination.fromJson(Map<String, dynamic> j) {
    final rawCats = (j['categories'] as List?) ?? const [];
    return Destination(
      destinationId: int.tryParse(j['destination_id'].toString()) ?? 0,
      name: j['name'] as String? ?? '',
      slug: j['slug'] as String? ?? '',
      destinationType: j['destination_type'] as String? ?? 'attraction',
      shortDescription: j['short_description'] as String?,
      description: j['description'] as String?,
      address: j['address'] as String?,
      state: j['state'] as String?,
      coverImage: j['cover_image_url'] as String?,
      isFeatured: j['is_featured'] == true || j['is_featured'] == 1,
      rating: (j['rating'] is num)
          ? (j['rating'] as num).toDouble()
          : double.tryParse(j['rating']?.toString() ?? '') ?? 0.0,
      isSaved: j['is_saved'] == true || j['is_saved'] == 1,
      latitude: (j['latitude'] as num?)?.toDouble(),
      longitude: (j['longitude'] as num?)?.toDouble(),
      bestTimeToVisit: j['best_time_to_visit'] as String?,
      estimatedDailyBudget: (j['estimated_daily_budget'] as num?)?.toDouble(),
      categories: rawCats
          .map((e) => DestinationCategory.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

// ============================================================
//  API SERVICE
// ============================================================
class ApiService {
  // ---------- INTERNAL: HEADERS ----------
  static Future<Map<String, String>> _headers() async {
    final user = FirebaseAuth.instance.currentUser;
    final token = await user?.getIdToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // ---------- INTERNAL: GET (api.php) ----------
  static Future<ApiResult<Map<String, dynamic>>> _get(
      String action, Map<String, String> query) async {
    try {
      final uri = ApiEndpoints.getUri(action, query);
      final res = await http
          .get(uri, headers: await _headers())
          .timeout(ApiEndpoints.timeout);

      debugPrint("✅ API ($action): ${res.statusCode} | ${res.body}");

      if (res.body.trim().isEmpty) {
        return ApiResult.fail(
          'Server Error (${res.statusCode}): Empty response',
          statusCode: res.statusCode,
        );
      }
      if (res.body.trim().startsWith('<')) {
        return ApiResult.fail(
          'Server Error (${res.statusCode}): HTML received',
          statusCode: res.statusCode,
        );
      }

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200 && data['ok'] == true) {
        return ApiResult(ok: true, data: data, statusCode: res.statusCode);
      }

      final errorMsg = data['details'] ?? data['error'] ?? 'request_failed';
      return ApiResult.fail(errorMsg.toString(), statusCode: res.statusCode);
    } catch (e) {
      debugPrint("❌ API Error ($action): $e");
      return ApiResult.fail('network_error: $e');
    }
  }

  // ---------- INTERNAL: GET via explore.php (guest allowed) ----------
  static Future<ApiResult<Map<String, dynamic>>> _getExplore(
      String action,
      Map<String, String> query, {
        Duration? timeout,
      }) async {
    try {
      final uri = ApiEndpoints.getExploreUri(action, query);
      final res = await http
          .get(uri, headers: await _headers())
          .timeout(timeout ?? ApiEndpoints.timeout);

      debugPrint("✅ EXPLORE ($action): ${res.statusCode} | ${res.body}");

      if (res.body.trim().isEmpty) {
        return ApiResult.fail(
          'Server Error (${res.statusCode}): Empty response',
          statusCode: res.statusCode,
        );
      }
      if (res.body.trim().startsWith('<')) {
        return ApiResult.fail(
          'Server Error (${res.statusCode}): HTML received',
          statusCode: res.statusCode,
        );
      }

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200 && data['ok'] == true) {
        return ApiResult(ok: true, data: data, statusCode: res.statusCode);
      }
      return ApiResult.fail(
        (data['details'] ?? data['error'] ?? 'request_failed').toString(),
        statusCode: res.statusCode,
      );
    } catch (e) {
      debugPrint("❌ EXPLORE Error ($action): $e");
      return ApiResult.fail('network_error: $e');
    }
  }

  // ---------- INTERNAL: GET via ai_planner.php ----------
  static Future<ApiResult<Map<String, dynamic>>> _getAiPlanner(
      String action,
      Map<String, String> query, {
        Duration? timeout,
      }) async {
    try {
      final uri = ApiEndpoints.getAiPlannerUri(action, query);
      final res = await http
          .get(uri, headers: await _headers())
          .timeout(timeout ?? ApiEndpoints.timeout);

      debugPrint("✅ AI_PLANNER(GET) ($action): ${res.statusCode} | ${res.body}");

      if (res.body.trim().isEmpty) {
        return ApiResult.fail(
          'Server Error (${res.statusCode}): Empty response',
          statusCode: res.statusCode,
        );
      }
      if (res.body.trim().startsWith('<')) {
        return ApiResult.fail(
          'Server Error (${res.statusCode}): HTML received',
          statusCode: res.statusCode,
        );
      }

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200 && data['ok'] == true) {
        return ApiResult(ok: true, data: data, statusCode: res.statusCode);
      }
      return ApiResult.fail(
        (data['details'] ?? data['error'] ?? 'request_failed').toString(),
        statusCode: res.statusCode,
      );
    } catch (e) {
      debugPrint("❌ AI_PLANNER(GET) Error ($action): $e");
      return ApiResult.fail('network_error: $e');
    }
  }

  // ---------- INTERNAL: POST / PUT / DELETE (api.php) ----------
  static Future<ApiResult<Map<String, dynamic>>> _send(
      String method, String action, [Map<String, dynamic>? body]) async {
    try {
      final uri = ApiEndpoints.getUri(action);
      final headers = await _headers();
      final payload = body != null ? jsonEncode(body) : null;

      debugPrint("🌐 API Request: $method $uri");

      late http.Response res;
      switch (method) {
        case 'POST':
          res = await http
              .post(uri, headers: headers, body: payload)
              .timeout(ApiEndpoints.timeout);
          break;
        case 'PUT':
          res = await http
              .put(uri, headers: headers, body: payload)
              .timeout(ApiEndpoints.timeout);
          break;
        case 'DELETE':
          res = await http
              .delete(uri, headers: headers, body: payload)
              .timeout(ApiEndpoints.timeout);
          break;
        default:
          return ApiResult.fail('invalid_method');
      }

      debugPrint("✅ API ($action): ${res.statusCode} | ${res.body}");

      if (res.statusCode == 301 || res.statusCode == 302) {
        return ApiResult.fail(
          'Server Error (${res.statusCode}): Redirect. Check .htaccess',
          statusCode: res.statusCode,
        );
      }
      if (res.body.trim().isEmpty) {
        return ApiResult.fail(
          'Server Error (${res.statusCode}): Empty response (PHP Crash)',
          statusCode: res.statusCode,
        );
      }
      if (res.body.trim().startsWith('<')) {
        return ApiResult.fail(
          'Server Error (${res.statusCode}): HTML received',
          statusCode: res.statusCode,
        );
      }

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200 && data['ok'] == true) {
        return ApiResult(ok: true, data: data, statusCode: res.statusCode);
      }

      final errorMsg = data['details'] ?? data['error'] ?? 'request_failed';
      return ApiResult.fail(errorMsg.toString(), statusCode: res.statusCode);
    } catch (e) {
      debugPrint("❌ API Error ($action): $e");
      return ApiResult.fail('network_error: $e');
    }
  }

  // ---------- INTERNAL: POST / DELETE via explore.php ----------
  static Future<ApiResult<Map<String, dynamic>>> _sendExplore(
      String method, String action, [Map<String, dynamic>? body]) async {
    try {
      final uri = ApiEndpoints.getExploreUri(action, {});
      final headers = await _headers();
      final payload = body != null ? jsonEncode(body) : null;

      late http.Response res;
      switch (method) {
        case 'POST':
          res = await http
              .post(uri, headers: headers, body: payload)
              .timeout(ApiEndpoints.chatTimeout);
          break;
        case 'DELETE':
          res = await http
              .delete(uri, headers: headers, body: payload)
              .timeout(ApiEndpoints.timeout);
          break;
        default:
          return ApiResult.fail('invalid_method');
      }

      debugPrint("✅ EXPLORE($method) ($action): ${res.statusCode}");

      if (res.body.trim().isEmpty) {
        return ApiResult.fail(
          'Server Error (${res.statusCode}): Empty response',
          statusCode: res.statusCode,
        );
      }
      if (res.body.trim().startsWith('<')) {
        return ApiResult.fail(
          'Server Error (${res.statusCode}): HTML received',
          statusCode: res.statusCode,
        );
      }

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200 && data['ok'] == true) {
        return ApiResult(ok: true, data: data, statusCode: res.statusCode);
      }
      return ApiResult.fail(
        (data['details'] ?? data['error'] ?? 'request_failed').toString(),
        statusCode: res.statusCode,
      );
    } catch (e) {
      debugPrint("❌ EXPLORE($method) Error ($action): $e");
      return ApiResult.fail('network_error: $e');
    }
  }

  // ---------- INTERNAL: POST / DELETE via ai_planner.php ----------
  static Future<ApiResult<Map<String, dynamic>>> _sendAiPlanner(
      String method, String action, [Map<String, dynamic>? body]) async {
    try {
      final uri = ApiEndpoints.getAiPlannerUri(action, {});
      final headers = await _headers();
      final payload = body != null ? jsonEncode(body) : null;

      late http.Response res;
      switch (method) {
        case 'POST':
          res = await http
              .post(uri, headers: headers, body: payload)
              .timeout(ApiEndpoints.chatTimeout);
          break;
        case 'DELETE':
          res = await http
              .delete(uri, headers: headers, body: payload)
              .timeout(ApiEndpoints.timeout);
          break;
        default:
          return ApiResult.fail('invalid_method');
      }

      debugPrint(
          "✅ AI_PLANNER($method) ($action): ${res.statusCode} | ${res.body}");

      if (res.body.trim().isEmpty) {
        return ApiResult.fail(
          'Server Error (${res.statusCode}): Empty response',
          statusCode: res.statusCode,
        );
      }
      if (res.body.trim().startsWith('<')) {
        return ApiResult.fail(
          'Server Error (${res.statusCode}): HTML received',
          statusCode: res.statusCode,
        );
      }

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200 && data['ok'] == true) {
        return ApiResult(ok: true, data: data, statusCode: res.statusCode);
      }
      return ApiResult.fail(
        (data['details'] ?? data['error'] ?? 'request_failed').toString(),
        statusCode: res.statusCode,
      );
    } catch (e) {
      debugPrint("❌ AI_PLANNER($method) Error ($action): $e");
      return ApiResult.fail('network_error: $e');
    }
  }

  // ============================================================
  //  USER / AUTH ACTIONS (api.php)
  // ============================================================
  static Future<ApiResult<AppUser>> syncUser({
    String? fullName,
    String? phoneNumber,
    String? countryCode,
    String? profileImage,
    String? preferredLanguage,
    String? preferredCurrency,
  }) async {
    final res = await _send('POST', ApiEndpoints.actionSync, {
      if (fullName != null) 'full_name': fullName,
      if (phoneNumber != null) 'phone_number': phoneNumber,
      if (countryCode != null) 'country_code': countryCode,
      if (profileImage != null) 'profile_image': profileImage,
      if (preferredLanguage != null) 'preferred_language': preferredLanguage,
      if (preferredCurrency != null) 'preferred_currency': preferredCurrency,
    });

    if (!res.ok) return ApiResult.fail(res.error!);
    final userJson = res.data!['user'];
    if (userJson == null) {
      return ApiResult.fail('user_null_in_response', statusCode: res.statusCode);
    }
    return ApiResult(
      ok: true,
      data: AppUser.fromJson(Map<String, dynamic>.from(userJson)),
      statusCode: res.statusCode,
    );
  }

  static Future<ApiResult<AppUser>> getMyProfile() async {
    final res = await _get(ApiEndpoints.actionMe, {});
    if (!res.ok) return ApiResult.fail(res.error!);
    return ApiResult(
      ok: true,
      data: AppUser.fromJson(Map<String, dynamic>.from(res.data!['user'])),
      statusCode: res.statusCode,
    );
  }

  static Future<ApiResult<AppUser>> updateProfile({
    String? fullName,
    String? phoneNumber,
    String? countryCode,
    String? profileImage,
    String? preferredLanguage,
    String? preferredCurrency,
  }) async {
    final res = await _send('PUT', ApiEndpoints.actionUpdate, {
      if (fullName != null) 'full_name': fullName,
      if (phoneNumber != null) 'phone_number': phoneNumber,
      if (countryCode != null) 'country_code': countryCode,
      if (profileImage != null) 'profile_image': profileImage,
      if (preferredLanguage != null) 'preferred_language': preferredLanguage,
      if (preferredCurrency != null) 'preferred_currency': preferredCurrency,
    });

    if (!res.ok) return ApiResult.fail(res.error!);
    if (res.data!.containsKey('user') && res.data!['user'] != null) {
      return ApiResult(
        ok: true,
        data: AppUser.fromJson(Map<String, dynamic>.from(res.data!['user'])),
        statusCode: res.statusCode,
      );
    }
    return getMyProfile();
  }

  static Future<ApiResult<void>> deleteAccount() async {
    final res = await _send('DELETE', ApiEndpoints.actionDelete);
    return res.ok ? ApiResult(ok: true) : ApiResult.fail(res.error!);
  }

  static Future<ApiResult<Map<String, dynamic>>> listUsers({
    int page = 1,
    int perPage = 20,
    String search = '',
  }) {
    return _get(ApiEndpoints.actionList, {
      'page': '$page',
      'per_page': '$perPage',
      if (search.isNotEmpty) 'q': search,
    });
  }

  // ============================================================
  //  EXPLORE / CATEGORIES (explore.php — guest allowed)
  // ============================================================
  static Future<ApiResult<List<DestinationCategory>>> getCategories() async {
    final res = await _getExplore(ApiEndpoints.actionCategories, {});
    if (!res.ok) return ApiResult.fail(res.error!);

    final raw = (res.data!['categories'] as List?) ?? const [];
    final list = <DestinationCategory>[
      DestinationCategory(
        categoryId: 0,
        name: 'All',
        slug: 'all',
        iconName: 'grid_view',
      ),
      ...raw.map(
            (e) => DestinationCategory.fromJson(Map<String, dynamic>.from(e)),
      ),
    ];
    return ApiResult(ok: true, data: list, statusCode: res.statusCode);
  }

  // ---------- AI SEARCH (Gemini via explore.php) ----------
  static Future<ApiResult<List<AIPlace>>> aiSearchPlaces(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      return ApiResult.fail('empty_query', statusCode: 400);
    }
    final res = await _getExplore(
      'ai_search',
      {'q': q},
      timeout: ApiEndpoints.chatTimeout,
    );
    if (!res.ok) return ApiResult.fail(res.error!);
    final raw = (res.data!['places'] as List?) ?? const [];
    final list = raw
        .map((e) => AIPlace.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return ApiResult(ok: true, data: list, statusCode: res.statusCode);
  }

  static Future<ApiResult<List<AIPlace>>> getPopularPlaces({
    String category = 'all',
    bool refresh = false,
  }) async {
    final query = <String, String>{};
    if (category != 'all') query['category'] = category;
    if (refresh) query['refresh'] = '1';

    final res = await _getExplore(
      'popular_places',
      query,
      timeout: ApiEndpoints.chatTimeout,
    );
    if (!res.ok) return ApiResult.fail(res.error!);
    final raw = (res.data!['places'] as List?) ?? const [];
    final list = raw
        .map((e) => AIPlace.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return ApiResult(ok: true, data: list, statusCode: res.statusCode);
  }

  static Future<ApiResult<List<Destination>>> exploreDestinations({
    String category = 'all',
    int page = 1,
    int perPage = 20,
    String search = '',
  }) async {
    final res = await _getExplore(ApiEndpoints.actionExplore, {
      'category': category,
      'page': '$page',
      'per_page': '$perPage',
      if (search.isNotEmpty) 'q': search,
    });
    if (!res.ok) return ApiResult.fail(res.error!);

    final raw = (res.data!['destinations'] as List?) ?? const [];
    final list = raw
        .map((e) => Destination.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return ApiResult(ok: true, data: list, statusCode: res.statusCode);
  }

  // ============================================================
  //  DESTINATION DETAIL (api.php — auth required)
  // ============================================================
  static Future<ApiResult<Destination>> getDestination({
    int? id,
    String? slug,
  }) async {
    final res = await _get(ApiEndpoints.actionDestination, {
      if (id != null) 'id': '$id',
      if (slug != null) 'slug': slug,
    });
    if (!res.ok) return ApiResult.fail(res.error!);
    return ApiResult(
      ok: true,
      data: Destination.fromJson(
        Map<String, dynamic>.from(res.data!['destination']),
      ),
      statusCode: res.statusCode,
    );
  }

  // ============================================================
  //  AI PLANNER (ai_planner.php)
  // ============================================================
  static Future<ApiResult<AIPlannerItinerary>> generateItinerary({
    required String destination,
    required int days,
    String? startingCity,
    String budgetType = 'comfort',
    double? budgetAmount,
    String travelStyle = 'balanced',
    List<String> interests = const [],
  }) async {
    final res = await _sendAiPlanner('POST', 'generate_itinerary', {
      'destination': destination,
      'days': days,
      if (startingCity != null && startingCity.isNotEmpty)
        'starting_city': startingCity,
      'budget_type': budgetType,
      if (budgetAmount != null) 'budget_amount': budgetAmount,
      'travel_style': travelStyle,
      'interests': interests,
    });
    if (!res.ok) return ApiResult.fail(res.error!);

    final plan = res.data!['plan'];
    if (plan == null) {
      return ApiResult.fail('plan_missing', statusCode: res.statusCode);
    }
    return ApiResult(
      ok: true,
      data: AIPlannerItinerary.fromApi(
        {
          'itinerary_id': res.data!['itinerary_id'],
          'is_saved': res.data!['is_saved'] ?? false,
          'title': plan['title'],
        },
        plan: Map<String, dynamic>.from(plan),
      ),
      statusCode: res.statusCode,
    );
  }

  static Future<ApiResult<bool>> saveItinerary(int itineraryId) async {
    final res = await _sendAiPlanner('POST', 'save_itinerary', {
      'itinerary_id': itineraryId,
    });
    if (!res.ok) return ApiResult.fail(res.error!);
    return ApiResult(ok: true, data: res.data!['is_saved'] == true);
  }

  static Future<ApiResult<List<Map<String, dynamic>>>> getMyItineraries({
    int page = 1,
    int perPage = 20,
  }) async {
    final res = await _getAiPlanner(
      'list_my_itineraries',
      {'page': '$page', 'per_page': '$perPage'},
    );
    if (!res.ok) return ApiResult.fail(res.error!);
    final raw = (res.data!['itineraries'] as List?) ?? const [];
    final list = raw.map((e) => Map<String, dynamic>.from(e)).toList();
    return ApiResult(ok: true, data: list);
  }

  static Future<ApiResult<AIPlannerItinerary>> getItinerary(int id) async {
    final res = await _getAiPlanner('get_itinerary', {'id': '$id'});
    if (!res.ok) return ApiResult.fail(res.error!);
    return ApiResult(
      ok: true,
      data: AIPlannerItinerary.fromApi(
        Map<String, dynamic>.from(res.data!['itinerary']),
      ),
    );
  }

  static Future<ApiResult<bool>> deleteItinerary(int id) async {
    final res = await _sendAiPlanner('DELETE', 'delete_itinerary', {
      'itinerary_id': id,
    });
    if (!res.ok) return ApiResult.fail(res.error!);
    return ApiResult(ok: true, data: true);
  }

  // ============================================================
  //  SAVE / UNSAVE / SAVED LIST (api.php — auth required)
  // ============================================================
  static Future<ApiResult<List<Destination>>> getSavedDestinations({
    int page = 1,
    int perPage = 20,
  }) async {
    final res = await _get(ApiEndpoints.actionSavedList, {
      'page': '$page',
      'per_page': '$perPage',
    });
    if (!res.ok) return ApiResult.fail(res.error!);
    final raw = (res.data!['destinations'] as List?) ?? const [];
    final list = raw
        .map((e) => Destination.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return ApiResult(ok: true, data: list, statusCode: res.statusCode);
  }

  static Future<ApiResult<bool>> saveDestination(int destinationId) async {
    final res = await _send('POST', ApiEndpoints.actionSaveDest, {
      'destination_id': destinationId,
    });
    if (!res.ok) return ApiResult.fail(res.error!);
    return ApiResult(
      ok: true,
      data: res.data!['is_saved'] == true,
      statusCode: res.statusCode,
    );
  }

  static Future<ApiResult<bool>> unsaveDestination(int destinationId) async {
    final res = await _send('POST', ApiEndpoints.actionUnsaveDest, {
      'destination_id': destinationId,
    });
    if (!res.ok) return ApiResult.fail(res.error!);
    return ApiResult(
      ok: true,
      data: res.data!['is_saved'] == true,
      statusCode: res.statusCode,
    );
  }

  // ============================================================
  //  AI CHAT (api.php — auth required)
  // ============================================================
  static Future<ApiResult<String>> chatWithAI(String prompt) async {
    final res =
    await _send('POST', ApiEndpoints.actionChat, {'prompt': prompt});
    if (!res.ok) return ApiResult.fail(res.error!);
    return ApiResult(
      ok: true,
      data: res.data!['response'] as String? ?? '',
      statusCode: res.statusCode,
    );
  }
}

// ============================================================
//  AI PLACE MODEL
// ============================================================
class AIPlace {
  final String name;
  final String state;
  final String type;
  final String famousFor;
  final String description;
  final List<String> highlights;
  final List<String> specialties;
  final String bestTime;
  final String timings;
  final String entryFee;
  final String howToReach;
  final double rating;
  final String? imageUrl;
  final List<String> images;
  final int? destinationId;
  final String? slug;

  AIPlace({
    required this.name,
    required this.state,
    required this.type,
    required this.famousFor,
    required this.description,
    required this.highlights,
    required this.specialties,
    required this.bestTime,
    required this.timings,
    required this.entryFee,
    required this.howToReach,
    required this.rating,
    this.imageUrl,
    this.images = const [],
    this.destinationId,
    this.slug,
  });

  factory AIPlace.fromJson(Map<String, dynamic> j) => AIPlace(
    name: j['name'] as String? ?? '',
    state: j['state'] as String? ?? '',
    type: (j['type'] as String? ?? 'city').toLowerCase(),
    famousFor: j['famous_for'] as String? ?? '',
    description: j['description'] as String? ?? '',
    highlights: ((j['highlights'] as List?) ?? const [])
        .map((e) => e.toString())
        .toList(),
    specialties: ((j['specialties'] as List?) ?? const [])
        .map((e) => e.toString())
        .toList(),
    bestTime: j['best_time'] as String? ?? '',
    timings: j['timings'] as String? ?? '',
    entryFee: j['entry_fee'] as String? ?? '',
    howToReach: j['how_to_reach'] as String? ?? '',
    rating: (j['rating'] is num)
        ? (j['rating'] as num).toDouble()
        : double.tryParse(j['rating']?.toString() ?? '') ?? 0.0,
    imageUrl: j['image_url'] as String?,
    images: (j['images'] is List)
        ? (j['images'] as List).map((e) => e.toString()).toList()
        : const [],
    destinationId: j['destination_id'] != null
        ? int.tryParse(j['destination_id'].toString())
        : null,
    slug: j['slug'] as String?,
  );
}

// ============================================================
//  AI ITINERARY MODELS
// ============================================================
class AIPlannerActivity {
  final String time;
  final String title;
  final String description;
  final double durationHours;
  final double cost;
  final String location;
  final String tips;

  AIPlannerActivity({
    required this.time,
    required this.title,
    required this.description,
    required this.durationHours,
    required this.cost,
    required this.location,
    required this.tips,
  });

  factory AIPlannerActivity.fromJson(Map<String, dynamic> j) =>
      AIPlannerActivity(
        time: j['time'] ?? '',
        title: j['title'] ?? '',
        description: j['description'] ?? '',
        durationHours: (j['duration_hours'] is num)
            ? (j['duration_hours'] as num).toDouble()
            : double.tryParse(j['duration_hours']?.toString() ?? '') ?? 0,
        cost: (j['cost'] is num)
            ? (j['cost'] as num).toDouble()
            : double.tryParse(j['cost']?.toString() ?? '') ?? 0,
        location: j['location'] ?? '',
        tips: j['tips'] ?? '',
      );
}

class AIPlannerDay {
  final int day;
  final String theme;
  final List<AIPlannerActivity> activities;
  final Map<String, String> meals;
  final String accommodation;
  final double dailyCost;

  AIPlannerDay({
    required this.day,
    required this.theme,
    required this.activities,
    required this.meals,
    required this.accommodation,
    required this.dailyCost,
  });

  factory AIPlannerDay.fromJson(Map<String, dynamic> j) => AIPlannerDay(
    day: (j['day'] is num)
        ? (j['day'] as num).toInt()
        : int.tryParse(j['day']?.toString() ?? '') ?? 0,
    theme: j['theme'] ?? '',
    activities: ((j['activities'] as List?) ?? const [])
        .map((e) => AIPlannerActivity.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    meals: (j['meals'] is Map)
        ? Map<String, String>.from(j['meals'])
        : const {},
    accommodation: j['accommodation'] ?? '',
    dailyCost: (j['daily_cost'] is num)
        ? (j['daily_cost'] as num).toDouble()
        : double.tryParse(j['daily_cost']?.toString() ?? '') ?? 0,
  );
}

class AIPlannerItinerary {
  final int itineraryId;
  final String title;
  final String summary;
  final double totalEstimatedCost;
  final String currency;
  final String bestTimeToVisit;
  final List<AIPlannerDay> days;
  final List<String> packingTips;
  final List<String> travelTips;
  final List<String> safetyNotes;
  final bool isSaved;

  AIPlannerItinerary({
    required this.itineraryId,
    required this.title,
    required this.summary,
    required this.totalEstimatedCost,
    required this.currency,
    required this.bestTimeToVisit,
    required this.days,
    required this.packingTips,
    required this.travelTips,
    required this.safetyNotes,
    required this.isSaved,
  });

  factory AIPlannerItinerary.fromApi(
      Map<String, dynamic> itinerary, {
        Map<String, dynamic>? plan,
      }) {
    final p = plan ?? (itinerary['plan'] as Map<String, dynamic>? ?? const {});
    return AIPlannerItinerary(
      itineraryId: int.tryParse(itinerary['itinerary_id'].toString()) ?? 0,
      title: p['title'] ?? itinerary['title'] ?? '',
      summary: p['summary'] ?? '',
      totalEstimatedCost: (p['total_estimated_cost'] is num)
          ? (p['total_estimated_cost'] as num).toDouble()
          : double.tryParse(p['total_estimated_cost']?.toString() ?? '') ?? 0,
      currency: p['currency'] ?? 'INR',
      bestTimeToVisit: p['best_time_to_visit'] ?? '',
      days: ((p['days'] as List?) ?? const [])
          .map((e) => AIPlannerDay.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      packingTips: ((p['packing_tips'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      travelTips: ((p['travel_tips'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      safetyNotes: ((p['safety_notes'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      isSaved: itinerary['is_saved'] == true || itinerary['is_saved'] == 1,
    );
  }
}