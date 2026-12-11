import 'package:flutter/foundation.dart';
import 'api_service.dart';
import 'place_image_service.dart';

/// App open होते ही explore data + images prefetch करता है,
/// ताकि Explore screen open करते ही instant data मिले।
class AppPreloadService {
  static bool _started = false;
  static bool _done    = false;

  // Preloaded data
  static List<DestinationCategory>? categories;
  static final Map<String, List<AIPlace>> _placesByCategory = {};

  static bool get isDone    => _done;
  static bool get isStarted => _started;

  /// Splash screen के initState() से call करें
  static Future<void> warmUp() async {
    if (_started) return;
    _started = true;

    try {
      // Categories + "all" places parallel fetch
      final results = await Future.wait([
        ApiService.getCategories(),
        ApiService.getPopularPlaces(category: 'all'),
      ]);

      final catRes    = results[0] as ApiResult<List<DestinationCategory>>;
      final placesRes = results[1] as ApiResult<List<AIPlace>>;

      if (catRes.ok && catRes.data != null) {
        categories = catRes.data;
      }
      if (placesRes.ok && placesRes.data != null) {
        final places = placesRes.data!;
        _placesByCategory['all'] = places;

        // Background में Wiki images भी prefetch कर दो
        // (fail हो तो कोई बात नहीं — UI अपने आप resolve करेगी)
        unawaited(PlaceImageService.resolveAll(places.map((p) => p.name)));
      }

      _done = true;
      debugPrint('✅ Preload done: '
          '${categories?.length ?? 0} cats, '
          '${_placesByCategory['all']?.length ?? 0} places');
    } catch (e) {
      debugPrint('❌ Preload error: $e');
    }
  }

  static List<AIPlace>? cachedPlaces(String category) {
    return _placesByCategory[category];
  }

  static void cachePlaces(String category, List<AIPlace> places) {
    if (places.isNotEmpty) _placesByCategory[category] = places;
  }

  /// Logout पर call करें
  static void reset() {
    _started = false;
    _done    = false;
    categories = null;
    _placesByCategory.clear();
    PlaceImageService.clearCache();
  }
}

// lightweight fire-and-forget helper (dart:async का unawaited)
void unawaited(Future<void> f) {}