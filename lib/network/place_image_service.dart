import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// 🔧 Place image resolver — Wikipedia se place ki असली photo लाता है
/// क्योंकि backend image API (Unsplash/Pexels) कई बार random/galat
/// image return कर देती है (e.g. "Jaipur" → dog image 😅).
class PlaceImageService {
  // name(lowercase) → resolved image URL (या null अगर wiki पर भी नहीं मिली)
  static final Map<String, String?> _cache = {};

  // in-flight requests (duplicate call रोकने के लिए)
  static final Map<String, Future<String?>> _pending = {};

  /// Optional overrides — अगर किसी place के लिए wiki image खराब हो
  /// तो यहाँ manually सही URL डाल सकते हैं।
  static const Map<String, String> _curated = {
    // 'taj mahal': 'https://upload.wikimedia.org/wikipedia/commons/1/1d/Taj_Mahal_%28Edited%29.jpeg',
  };

  static String _key(String name) => name.trim().toLowerCase();

  static bool isResolved(String placeName) {
    final k = _key(placeName);
    return _curated.containsKey(k) || _cache.containsKey(k);
  }

  static String? cached(String placeName) {
    final k = _key(placeName);
    if (_curated.containsKey(k)) return _curated[k];
    return _cache[k];
  }

  /// Place ki verified image resolve करता है।
  /// अगर wiki पर image मिली → URL return, वरना null।
  static Future<String?> resolve(String placeName) async {
    final k = _key(placeName);
    if (k.isEmpty) return null;

    if (_curated.containsKey(k)) return _curated[k];
    if (_cache.containsKey(k)) return _cache[k];
    if (_pending.containsKey(k)) return _pending[k];

    final fut = _fetchWikiImage(placeName);
    _pending[k] = fut;

    try {
      final result = await fut;
      _cache[k] = result;
      debugPrint('🖼️  Wiki image for "$placeName" → $result');
      return result;
    } finally {
      _pending.remove(k);
    }
  }

  static Future<String?> _fetchWikiImage(String name) async {
    try {
      // Try 1: exact name
      var img = await _wikiSummary(name);
      if (img != null) return img;

      // Try 2: replace spaces with underscores (कुछ titles ऐसे ही होते हैं)
      final alt = name.trim().replaceAll(' ', '_');
      if (alt != name) {
        img = await _wikiSummary(alt);
        if (img != null) return img;
      }
    } catch (e) {
      debugPrint('❌ Wiki image error ($name): $e');
    }
    return null;
  }

  static Future<String?> _wikiSummary(String title) async {
    try {
      final uri = Uri.parse(
        'https://en.wikipedia.org/api/rest_v1/page/summary/'
            '${Uri.encodeComponent(title)}',
      );
      final res = await http.get(uri, headers: {
        'Accept': 'application/json',
        'User-Agent': 'IETTourism/1.0 (Flutter; contact@iet.app)',
      }).timeout(const Duration(seconds: 8));

      if (res.statusCode != 200) return null;

      final data = jsonDecode(res.body) as Map<String, dynamic>;

      // Disambiguation pages skip
      if (data['type'] == 'disambiguation') return null;

      final original =
      (data['originalimage'] as Map?)?['source'] as String?;
      final thumb =
      (data['thumbnail'] as Map?)?['source'] as String?;

      // original image prefer (carousel ke liye better quality),
      // वरना thumbnail
      return (thumb != null && thumb.isNotEmpty) ? thumb : original;
    } catch (_) {
      return null;
    }
  }

  static void clearCache() {
    _cache.clear();
    _pending.clear();
  }

  /// Bulk pre-resolve — grid load hone ke baad background me चलाओ।
  static Future<void> resolveAll(Iterable<String> names) async {
    final unique = names
        .map((n) => n.trim())
        .where((n) => n.isNotEmpty)
        .toSet();
    if (unique.isEmpty) return;
    await Future.wait(unique.map(resolve));
  }
}