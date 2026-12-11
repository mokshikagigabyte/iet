import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../network/api_service.dart';
import '../../network/place_image_service.dart';
import '../../network/app_preload_service.dart';           // ✅ NEW
import '../../network/app_routes.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_strings.dart';
import '../../utils/app_icons.dart';
import '../../widgets/common_navigation.dart';
import '../../widgets/common_sidebar.dart';
import '../../widgets/common_refresh_button.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  int _currentIndex = 1;

  List<DestinationCategory> _categories = [];
  String _selectedSlug = 'all';

  List<AIPlace> _places = [];
  bool _placesLoading = true;
  String? _placesError;

  List<AIPlace> _searchResults = [];
  bool _searching = false;
  String? _searchError;
  String _activeSearch = '';

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  // ============================================================
  //  BOOTSTRAP — cache-first (instant), then API
  // ============================================================
  Future<void> _bootstrap() async {
    // 1. Categories — cache से instant (अगर preload हो चुका है)
    final cachedCats = AppPreloadService.categories;
    if (cachedCats != null && cachedCats.isNotEmpty) {
      setState(() => _categories = _dedupeCategories(cachedCats));
    } else {
      setState(() {
        _categories = [
          DestinationCategory(categoryId: 0, name: 'All', slug: 'all'),
          ..._fallbackCategories(),
        ];
      });
    }

    // 2. Fresh categories fetch (background)
    final catRes = await ApiService.getCategories();
    if (mounted && catRes.ok && catRes.data != null && catRes.data!.isNotEmpty) {
      setState(() => _categories = _dedupeCategories(catRes.data!));
    }

    // 3. Places load (cache-first internally)
    await _loadPlaces(_selectedSlug);
  }

  List<DestinationCategory> _dedupeCategories(List<DestinationCategory> raw) {
    final seen = <String>{};
    final cleaned = <DestinationCategory>[];
    for (final c in raw) {
      final s = c.slug.trim().toLowerCase();
      if (s.isEmpty) continue;
      if (seen.add(s)) cleaned.add(c);
    }
    if (!seen.contains('all')) {
      cleaned.insert(
        0,
        DestinationCategory(categoryId: 0, name: 'All', slug: 'all'),
      );
    }
    return cleaned;
  }

  List<DestinationCategory> _fallbackCategories() => [
    DestinationCategory(categoryId: 1,  name: 'City',      slug: 'city'),
    DestinationCategory(categoryId: 2,  name: 'Beach',     slug: 'beach'),
    DestinationCategory(categoryId: 3,  name: 'Mountain',  slug: 'mountain'),
    DestinationCategory(categoryId: 4,  name: 'Lake',      slug: 'lake'),
    DestinationCategory(categoryId: 5,  name: 'Temple',    slug: 'temple'),
    DestinationCategory(categoryId: 6,  name: 'Fort',      slug: 'fort'),
    DestinationCategory(categoryId: 7,  name: 'Wildlife',  slug: 'wildlife'),
    DestinationCategory(categoryId: 8,  name: 'Nature',    slug: 'nature'),
    DestinationCategory(categoryId: 9,  name: 'Heritage',  slug: 'heritage'),
    DestinationCategory(categoryId: 10, name: 'Waterfall', slug: 'waterfall'),
    DestinationCategory(categoryId: 11, name: 'Adventure', slug: 'adventure'),
  ];

  // ============================================================
  //  LOAD PLACES — 3-layer: cache → API → fallback
  // ============================================================
  Future<void> _loadPlaces(String slug, {bool refresh = false}) async {
    // ── Layer 1: Preload cache (instant) ──
    final cached = AppPreloadService.cachedPlaces(slug);
    if (cached != null && cached.isNotEmpty && !refresh) {
      setState(() {
        _places = cached;
        _placesLoading = false;
        _placesError = null;
      });
      _resolveAllImages(cached);
      _fetchFresh(slug);
      return;
    }

    // ── Layer 2: Fresh API call ──
    // ✅ FIX: stale data clear karo — loading spinner turant dikhe
    setState(() {
      _placesLoading = true;
      _placesError = null;
      _places = [];
    });

    var res = await ApiService.getPopularPlaces(category: slug);

    // ✅ FIX: agar API ne empty diya (backend ne generate nahi kiya),
    //         to refresh:true ke saath retry karo
    if (res.ok && (res.data == null || res.data!.isEmpty)) {
      res = await ApiService.getPopularPlaces(category: slug, refresh: true);
    }

    if (!mounted) return;

    // ✅ FIX: race-condition guard — user ne beech mein dusri category tap ki?
    if (_selectedSlug != slug) return;

    if (res.ok) {
      final places = res.data ?? [];
      if (places.isNotEmpty) {
        AppPreloadService.cachePlaces(slug, places);
      }
      setState(() {
        _places = places;
        _placesLoading = false;
      });
      _resolveAllImages(places);
    } else {
      // ── Layer 3: Error fallback ──
      setState(() {
        _placesError = res.error ?? AppStrings.failedToLoad;
        _placesLoading = false;
      });
    }
  }


  /// Background silent fetch — cache से भी ताज़ा data
  Future<void> _fetchFresh(String slug) async {
    final res = await ApiService.getPopularPlaces(category: slug);
    if (!mounted || !res.ok) return;
    final places = res.data ?? [];
    if (places.isEmpty) return;
    AppPreloadService.cachePlaces(slug, places);

    // User अभी भी उसी category पर है?
    if (_selectedSlug == slug && _activeSearch.isEmpty) {
      setState(() => _places = places);
      _resolveAllImages(places);
    }
  }

  /// Manual refresh (button / pull-to-refresh)
  Future<void> _forceRefresh() async {
    final slug = _selectedSlug;
    setState(() {
      _placesLoading = true;
      _placesError = null;
    });

    final res = await ApiService.getPopularPlaces(
      category: slug,
      refresh: true,
    );
    if (!mounted) return;
    if (_selectedSlug != slug) return;   // ✅ race guard

    if (res.ok) {
      final places = res.data ?? [];
      if (places.isNotEmpty) {
        AppPreloadService.cachePlaces(slug, places);
      }
      setState(() {
        _places = places;
        _placesLoading = false;
      });
      _resolveAllImages(places);
    } else {
      setState(() => _placesLoading = false);
      _snack('Refresh नहीं हो पाया — पुराना data दिखा रहे हैं', isError: true);
    }
  }

  void _onCategoryTap(String slug) {
    if (slug == _selectedSlug) return;
    setState(() => _selectedSlug = slug);
    _loadPlaces(slug);
  }

  // ============================================================
  //  IMAGE RESOLVE
  // ============================================================
  Future<void> _resolveAllImages(List<AIPlace> places) async {
    if (places.isEmpty) return;
    await PlaceImageService.resolveAll(places.map((p) => p.name));
    if (mounted) setState(() {});
  }

  // ============================================================
  //  AI SEARCH
  // ============================================================
  Future<void> _runAISearch(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    setState(() {
      _searching = true;
      _searchError = null;
      _activeSearch = q;
      _searchResults = [];
    });

    final res = await ApiService.aiSearchPlaces(q);
    if (!mounted) return;

    setState(() {
      if (res.ok) {
        _searchResults = res.data ?? [];
      } else {
        _searchError = res.error ?? AppStrings.searchFailed;
      }
      _searching = false;
    });

    if (res.ok) _resolveAllImages(_searchResults);
  }

  void _clearSearch() {
    setState(() {
      _activeSearch = '';
      _searchResults = [];
      _searchError = null;
      _searching = false;
    });
  }

  Future<void> _openSearchSheet() async {
    final ctrl = TextEditingController(text: _activeSearch);
    final query = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          left: 16, right: 16, top: 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              AppStrings.askAiForPlaces,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryGreen,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              autofocus: true,
              textInputAction: TextInputAction.search,
              maxLength: 120,
              decoration: InputDecoration(
                hintText: AppStrings.aiSearchHint,
                prefixIcon: const Icon(AppIcons.autoAwesome),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                counterText: '',
              ),
              onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (_activeSearch.isNotEmpty)
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, ''),
                    child: const Text(AppStrings.clear),
                  ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
                  icon: const Icon(AppIcons.search, size: 18),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: AppColors.white,
                  ),
                  label: const Text(AppStrings.search),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (query == null) return;
    if (query.isEmpty) {
      _clearSearch();
      return;
    }
    _runAISearch(query);
  }

  Future<void> _openGoogleMaps(String place, String state) async {
    final query = Uri.encodeComponent('$place $state India');
    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$query');
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) _snack(AppStrings.googleMapsFailed, isError: true);
    } catch (_) {
      if (mounted) _snack(AppStrings.googleMapsFailed, isError: true);
    }
  }

  Future<void> _openGoogleSearch(String place, String state) async {
    final query = Uri.encodeComponent('$place $state tourist place');
    final uri = Uri.parse('https://www.google.com/search?q=$query');
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) _snack(AppStrings.googleSearchFailed, isError: true);
    } catch (_) {
      if (mounted) _snack(AppStrings.googleSearchFailed, isError: true);
    }
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: isError ? AppColors.red : AppColors.primaryGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // ============================================================
  //  BUILD
  // ============================================================
  @override
  Widget build(BuildContext context) {
    // ✅ Refresh FAB — सिर्फ तब दिखे जब loading खत्म + error नहीं + search नहीं
    final showRefreshFab =
        !_placesLoading && _placesError == null && _activeSearch.isEmpty;

    return Scaffold(
      backgroundColor: AppColors.bgCream,
      drawer: const CommonSidebar(
        userName: 'Mahak',
        userEmail: 'mahak@example.com',
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Builder(
                    builder: (context) => _circularIconButton(
                      AppIcons.menu,
                      onTap: () => Scaffold.of(context).openDrawer(),
                    ),
                  ),
                  const Column(
                    children: [
                      Text(
                        AppStrings.exploreDestinations,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryGreen,
                          height: 1.1,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        AppStrings.exploreSubtitle,
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                    ],
                  ),
                  _circularIconButton(AppIcons.search, onTap: _openSearchSheet),
                ],
              ),
              const SizedBox(height: 16),
              if (_activeSearch.isNotEmpty) _buildSearchBanner(),

              SizedBox(
                height: 72,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final c = _categories[i];
                    return _categoryChip(
                      icon: _iconForSlug(c.slug),
                      label: c.name,
                      isSelected: c.slug == _selectedSlug,
                      onTap: () => _onCategoryTap(c.slug),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              Expanded(
                child: _activeSearch.isNotEmpty
                    ? _buildSearchResults()
                    : _buildPlacesGrid(),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: CommonBottomNav(
        currentIndex: _currentIndex,
        onTap: (i) {
          if (i == 0) {
            Navigator.pushReplacementNamed(context, AppRoutes.home);
            return;
          }
          if (i == _currentIndex) return;
          setState(() => _currentIndex = i);
        },
      ),

      // ✅ Refresh FAB — loading के दौरान HIDE
      floatingActionButton: showRefreshFab
          ? CommonRefreshButton(
        useFab: true,
        onPressed: _forceRefresh,
        isLoading: false,
        label: AppStrings.refresh,
      )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  // ============================================================
  //  PLACES GRID
  // ============================================================
  Widget _buildPlacesGrid() {
    if (_placesLoading && _places.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppColors.primaryGreen),
            SizedBox(height: 12),
            Text(
              AppStrings.loadingPlaces,
              style: TextStyle(color: AppColors.primaryGreen, fontSize: 12),
            ),
          ],
        ),
      );
    }
    if (_placesError != null && _places.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(AppIcons.cloudOff, color: AppColors.red, size: 40),
            const SizedBox(height: 12),
            Text(
              '${AppStrings.placesLoadFailed}\n$_placesError',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.primaryGreen),
            ),
            const SizedBox(height: 12),
            CommonRefreshButton(
              onPressed: _forceRefresh,
              label: AppStrings.retry,
              icon: AppIcons.refresh,
            ),
          ],
        ),
      );
    }
    if (_places.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(AppIcons.destinations,
                color: AppColors.primaryGreen, size: 40),
            const SizedBox(height: 12),
            const Text(AppStrings.noPlacesFound,
                style: TextStyle(color: AppColors.primaryGreen)),
            const SizedBox(height: 8),
            CommonRefreshButton(
              onPressed: _forceRefresh,
              label: AppStrings.refresh,
              icon: AppIcons.refresh,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primaryGreen,
      onRefresh: _forceRefresh,
      child: GridView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 90),
        itemCount: _places.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.78,
        ),
        itemBuilder: (context, i) => _aiPlaceCard(_places[i]),
      ),
    );
  }

  Widget _buildSearchBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.primaryGold.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primaryGold.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const Icon(AppIcons.autoAwesome,
              color: AppColors.primaryGold, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '“$_activeSearch”',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryGreen,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(AppIcons.close, size: 18),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onPressed: _clearSearch,
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_searching) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppColors.primaryGreen),
            SizedBox(height: 16),
            Text(AppStrings.askingAi,
                style: TextStyle(color: AppColors.primaryGreen, fontSize: 12)),
          ],
        ),
      );
    }
    if (_searchError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(AppIcons.cloudOff, color: AppColors.red, size: 40),
              const SizedBox(height: 12),
              Text(
                '${AppStrings.aiSearchFailed}: $_searchError',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.primaryGreen),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => _runAISearch(_activeSearch),
                child: const Text(AppStrings.retry),
              ),
            ],
          ),
        ),
      );
    }
    if (_searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(AppIcons.searchOff,
                color: AppColors.primaryGreen, size: 40),
            const SizedBox(height: 12),
            Text(
              '${AppStrings.noResultsFor} “$_activeSearch”',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.primaryGreen),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _openSearchSheet,
              child: const Text(AppStrings.tryAnotherSearch),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: _searchResults.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.78,
      ),
      itemBuilder: (context, i) => _aiPlaceCard(_searchResults[i]),
    );
  }

  // ============================================================
  //  PLACE CARD — thumbnail (faster) + cacheWidth
  // ============================================================
  Widget _aiPlaceCard(AIPlace p) {
    final isResolved = PlaceImageService.isResolved(p.name);
    final wikiImg = PlaceImageService.cached(p.name);

    String? imageToShow;
    if (isResolved) {
      imageToShow = (wikiImg != null && wikiImg.isNotEmpty)
          ? wikiImg
          : (p.imageUrl?.isNotEmpty == true ? p.imageUrl : null);
    }

    return GestureDetector(
      onTap: () => _openAIPlaceSheet(p),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: AppColors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.07),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 6,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (imageToShow != null)
                    Image.network(
                      imageToShow,
                      key: ValueKey(imageToShow),
                      fit: BoxFit.cover,
                      cacheWidth: 400,       // ✅ memory + speed
                      filterQuality: FilterQuality.medium,
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return _imgFallback(
                          name: p.name,
                          type: p.type,
                          showSpinner: true,
                        );
                      },
                      errorBuilder: (_, __, ___) =>
                          _imgFallback(name: p.name, type: p.type),
                    )
                  else
                    _imgFallback(
                      name: p.name,
                      type: p.type,
                      showSpinner: !isResolved,
                    ),

                  // Gradient overlay
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.4),
                        ],
                        stops: const [0.6, 1.0],
                      ),
                    ),
                  ),

                  Positioned(
                    top: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: _typeColor(p.type),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_typeIcon(p.type),
                              size: 10, color: Colors.white),
                          const SizedBox(width: 3),
                          Text(
                            _typeLabel(p.type),
                            style: const TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.55),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(AppIcons.starFilled,
                              color: AppColors.primaryGold, size: 10),
                          const SizedBox(width: 2),
                          Text(
                            p.rating.toStringAsFixed(1),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                    if (p.state.isNotEmpty)
                      Text(
                        p.state,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.primaryGold,
                        ),
                      ),
                    if (p.famousFor.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        p.famousFor,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9,
                          color: AppColors.primaryGreen.withOpacity(0.7),
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                    const Spacer(),
                    const Row(
                      children: [
                        Icon(AppIcons.tapForDetails,
                            size: 11, color: AppColors.primaryGreen),
                        SizedBox(width: 3),
                        Text(
                          AppStrings.tapForDetails,
                          style: TextStyle(
                            fontSize: 9,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imgFallback({
    String? name,
    String type = 'city',
    bool showSpinner = false,
  }) {
    final color = _typeColor(type);
    return Container(
      color: color.withOpacity(0.12),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showSpinner)
              SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  valueColor: AlwaysStoppedAnimation(color),
                ),
              )
            else
              Icon(_typeIcon(type), color: color, size: 34),
            if (name != null && name.isNotEmpty) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ============================================================
  //  DETAIL SHEET (unchanged structure, same as before)
  // ============================================================
  Future<void> _openAIPlaceSheet(AIPlace p) async {
    final isResolved = PlaceImageService.isResolved(p.name);
    final wikiImg = PlaceImageService.cached(p.name);

    List<String> galleryImages;
    if (isResolved && wikiImg != null && wikiImg.isNotEmpty) {
      galleryImages = [wikiImg];
    } else if (isResolved) {
      galleryImages = p.images.isNotEmpty
          ? p.images
          : (p.imageUrl != null && p.imageUrl!.isNotEmpty
          ? [p.imageUrl!]
          : <String>[]);
    } else {
      galleryImages = p.images.isNotEmpty
          ? p.images
          : (p.imageUrl != null && p.imageUrl!.isNotEmpty
          ? [p.imageUrl!]
          : <String>[]);
      PlaceImageService.resolve(p.name).then((_) {
        if (mounted) setState(() {});
      });
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
          minChildSize: 0.4,
          maxChildSize: 0.97,
          builder: (ctx, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: EdgeInsets.zero,
            children: [
              Stack(
                children: [
                  SizedBox(
                    height: 220,
                    child: _ImageCarousel(
                      images: galleryImages,
                      placeName: p.name,
                      placeType: p.type,
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withOpacity(0.6),
                            ],
                            stops: const [0.5, 1.0],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 40, left: 16, right: 16,
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.pop(ctx),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.4),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(AppIcons.close,
                                color: Colors.white, size: 18),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _typeColor(p.type),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(_typeIcon(p.type),
                                  size: 12, color: Colors.white),
                              const SizedBox(width: 4),
                              Text(
                                _typeLabel(p.type),
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    bottom: 16, left: 16, right: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.name,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        if (p.state.isNotEmpty)
                          Text(
                            p.state,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.white.withOpacity(0.9),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.primaryGold.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Icon(AppIcons.starFilled,
                                  color: AppColors.primaryGold, size: 16),
                              const SizedBox(width: 4),
                              Text(
                                p.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryGold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (p.famousFor.isNotEmpty) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              p.famousFor,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.primaryGreen.withOpacity(0.75),
                                fontStyle: FontStyle.italic,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (p.description.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _sectionTitle(AppStrings.about),
                      const SizedBox(height: 6),
                      Text(
                        p.description,
                        style: const TextStyle(fontSize: 13, height: 1.5),
                      ),
                    ],
                    if (p.bestTime.isNotEmpty ||
                        p.timings.isNotEmpty ||
                        p.entryFee.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.bgCream,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            if (p.bestTime.isNotEmpty)
                              _infoRow(AppIcons.bestTime,
                                  AppStrings.bestTimeLabel, p.bestTime),
                            if (p.timings.isNotEmpty) ...[
                              if (p.bestTime.isNotEmpty)
                                const SizedBox(height: 8),
                              _infoRow(AppIcons.timings,
                                  AppStrings.timingsLabel, p.timings),
                            ],
                            if (p.entryFee.isNotEmpty) ...[
                              if (p.bestTime.isNotEmpty || p.timings.isNotEmpty)
                                const SizedBox(height: 8),
                              _infoRow(AppIcons.entryFee,
                                  AppStrings.entryFeeLabel, p.entryFee),
                            ],
                          ],
                        ),
                      ),
                    ],
                    if (p.howToReach.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _sectionTitle(AppStrings.howToReachLabel),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(AppIcons.howToReach,
                              size: 16, color: AppColors.primaryGold),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              p.howToReach,
                              style: const TextStyle(
                                  fontSize: 12, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (p.highlights.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _sectionTitle(AppStrings.topPlacesToVisit),
                      const SizedBox(height: 8),
                      ...p.highlights.map(
                            (h) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(AppIcons.highlight,
                                  size: 14, color: AppColors.primaryGold),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  h,
                                  style: const TextStyle(
                                      fontSize: 12, height: 1.35),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (p.specialties.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _sectionTitle(AppStrings.famousForLabel),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: p.specialties.map((s) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.primaryGold.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppColors.primaryGold.withOpacity(0.3),
                              ),
                            ),
                            child: Text(
                              s,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openGoogleMaps(p.name, p.state);
                      },
                      icon: const Icon(AppIcons.mapFilled, size: 18),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      label: const Text(
                        AppStrings.openInGoogleMaps,
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openGoogleSearch(p.name, p.state);
                      },
                      icon: const Icon(AppIcons.search, size: 18),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryGreen,
                        side: BorderSide(
                            color: AppColors.primaryGreen.withOpacity(0.5)),
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      label: const Text(
                        AppStrings.searchOnGoogle,
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _sectionTitle(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.bold,
      color: AppColors.primaryGreen,
    ),
  );

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.primaryGreen),
        const SizedBox(width: 8),
        SizedBox(
          width: 90,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryGreen.withOpacity(0.7),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 12, height: 1.4),
          ),
        ),
      ],
    );
  }

  // ============================================================
  //  TYPE HELPERS
  // ============================================================
  String _typeLabel(String type) {
    switch (type) {
      case 'city':       return 'City';
      case 'beach':      return 'Beach';
      case 'mountain':   return 'Mountain';
      case 'lake':       return 'Lake';
      case 'temple':     return 'Temple';
      case 'fort':       return 'Fort';
      case 'wildlife':   return 'Wildlife';
      case 'nature':     return 'Nature';
      case 'heritage':   return 'Heritage';
      case 'waterfall':  return 'Waterfall';
      case 'adventure':  return 'Adventure';
      default:           return type;
    }
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'city':       return AppIcons.city;
      case 'beach':      return AppIcons.beachFilled;
      case 'mountain':   return AppIcons.mountain;
      case 'lake':       return AppIcons.lakeFilled;
      case 'temple':     return AppIcons.templeFilled;
      case 'fort':       return AppIcons.fortFilled;
      case 'wildlife':   return AppIcons.wildlifeFilled;
      case 'nature':     return AppIcons.natureFilled;
      case 'heritage':   return AppIcons.heritageFilled;
      case 'waterfall':  return AppIcons.waterfallFilled;
      case 'adventure':  return AppIcons.adventureFilled;
      default:           return AppIcons.placeFilled;
    }
  }

  Color _typeColor(String type) {
    switch (type) {
      case 'city':       return const Color(0xFF7B68EE);
      case 'beach':      return const Color(0xFF00BCD4);
      case 'mountain':   return const Color(0xFF795548);
      case 'lake':       return const Color(0xFF2196F3);
      case 'temple':     return const Color(0xFFE91E63);
      case 'fort':       return const Color(0xFFFF9800);
      case 'wildlife':   return const Color(0xFF4CAF50);
      case 'nature':     return const Color(0xFF388E3C);
      case 'heritage':   return const Color(0xFF9C27B0);
      case 'waterfall':  return const Color(0xFF03A9F4);
      case 'adventure':  return const Color(0xFFFF5722);
      default:           return AppColors.primaryGreen;
    }
  }

  // ============================================================
  //  SHARED WIDGETS
  // ============================================================
  Widget _circularIconButton(IconData icon, {required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.primaryGold.withOpacity(0.5),
            width: 1,
          ),
          color: AppColors.white,
        ),
        padding: const EdgeInsets.all(8),
        child: Icon(icon, color: AppColors.primaryGreen, size: 20),
      ),
    );
  }

  Widget _categoryChip({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryGreen : AppColors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            if (!isSelected)
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? AppColors.white : AppColors.primaryGold,
              size: 20,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? AppColors.white : AppColors.primaryGreen,
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconForSlug(String slug) {
    switch (slug) {
      case 'all':       return AppIcons.allCategories;
      case 'city':      return AppIcons.city;
      case 'beach':     return AppIcons.beach;
      case 'mountain':  return AppIcons.mountain;
      case 'lake':      return AppIcons.lake;
      case 'temple':    return AppIcons.temple;
      case 'fort':      return AppIcons.fort;
      case 'wildlife':  return AppIcons.wildlife;
      case 'nature':    return AppIcons.nature;
      case 'heritage':  return AppIcons.heritage;
      case 'waterfall': return AppIcons.waterfall;
      case 'adventure': return AppIcons.adventure;
      case 'cultural':  return AppIcons.cultural;
      default:          return AppIcons.place;
    }
  }
}

// ============================================================
//  IMAGE CAROUSEL (unchanged)
// ============================================================
class _ImageCarousel extends StatefulWidget {
  final List<String> images;
  final String placeName;
  final String placeType;

  const _ImageCarousel({
    required this.images,
    this.placeName = '',
    this.placeType = 'city',
  });

  @override
  State<_ImageCarousel> createState() => _ImageCarouselState();
}

class _ImageCarouselState extends State<_ImageCarousel> {
  int _current = 0;

  Color _typeColor(String type) {
    switch (type) {
      case 'city':       return const Color(0xFF7B68EE);
      case 'beach':      return const Color(0xFF00BCD4);
      case 'mountain':   return const Color(0xFF795548);
      case 'lake':       return const Color(0xFF2196F3);
      case 'temple':     return const Color(0xFFE91E63);
      case 'fort':       return const Color(0xFFFF9800);
      case 'wildlife':   return const Color(0xFF4CAF50);
      case 'nature':     return const Color(0xFF388E3C);
      case 'heritage':   return const Color(0xFF9C27B0);
      case 'waterfall':  return const Color(0xFF03A9F4);
      case 'adventure':  return const Color(0xFFFF5722);
      default:           return AppColors.primaryGreen;
    }
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'city':       return AppIcons.city;
      case 'beach':      return AppIcons.beachFilled;
      case 'mountain':   return AppIcons.mountain;
      case 'lake':       return AppIcons.lakeFilled;
      case 'temple':     return AppIcons.templeFilled;
      case 'fort':       return AppIcons.fortFilled;
      case 'wildlife':   return AppIcons.wildlifeFilled;
      case 'nature':     return AppIcons.natureFilled;
      case 'heritage':   return AppIcons.heritageFilled;
      case 'waterfall':  return AppIcons.waterfallFilled;
      case 'adventure':  return AppIcons.adventureFilled;
      default:           return AppIcons.placeFilled;
    }
  }

  Widget _richPlaceholder() {
    final color = _typeColor(widget.placeType);
    return Container(
      color: color.withOpacity(0.15),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_typeIcon(widget.placeType), color: color, size: 60),
            if (widget.placeName.isNotEmpty) ...[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  widget.placeName,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.images.isEmpty) {
      return _richPlaceholder();
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          itemCount: widget.images.length,
          onPageChanged: (i) => setState(() => _current = i),
          itemBuilder: (_, i) => Image.network(
            widget.images[i],
            key: ValueKey(widget.images[i]),
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return Container(
                color: AppColors.greyLight,
                child: const Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                      AlwaysStoppedAnimation(AppColors.primaryGreen),
                    ),
                  ),
                ),
              );
            },
            errorBuilder: (_, __, ___) => _richPlaceholder(),
          ),
        ),

        if (widget.images.length > 1)
          Positioned(
            top: 48,
            right: 16,
            child: Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${_current + 1}/${widget.images.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

        if (widget.images.length > 1)
          Positioned(
            bottom: 60, left: 0, right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                widget.images.length,
                    (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: _current == i ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: _current == i
                        ? Colors.white
                        : Colors.white.withOpacity(0.55),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}