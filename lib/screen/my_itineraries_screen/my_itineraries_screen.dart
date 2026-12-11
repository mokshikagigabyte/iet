import 'package:flutter/material.dart';
import '../../network/api_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_strings.dart';
import '../../utils/app_icons.dart';

class MyItinerariesScreen extends StatefulWidget {
  const MyItinerariesScreen({super.key});
  @override
  State<MyItinerariesScreen> createState() => _MyItinerariesScreenState();
}

class _MyItinerariesScreenState extends State<MyItinerariesScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    final res = await ApiService.getMyItineraries();
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res.ok) _items = res.data ?? [];
      else _error = res.error;
    });
  }

  Future<void> _delete(int id) async {
    final res = await ApiService.deleteItinerary(id);
    if (!mounted) return;
    if (res.ok) {
      _load();
      _snack(AppStrings.itineraryDeleted);
    } else {
      _snack(res.error ?? 'Delete failed', isError: true);
    }
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? AppColors.red : AppColors.primaryGreen,
      behavior: SnackBarBehavior.floating,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCream,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(AppIcons.arrowBack, color: AppColors.primaryGreen),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(AppStrings.myItineraries,
            style: TextStyle(color: AppColors.primaryGreen,
                fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(
          color: AppColors.primaryGreen))
          : _error != null
          ? Center(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(AppIcons.cloudOff,
              color: AppColors.red, size: 40),
          const SizedBox(height: 8),
          Text(_error!, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          TextButton(onPressed: _load,
              child: const Text(AppStrings.retry)),
        ],
      ))
          : _items.isEmpty
          ? Center(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(AppIcons.destinations,
              size: 48, color: AppColors.primaryGreen),
          const SizedBox(height: 8),
          const Text(AppStrings.noSavedItineraries,
              style: TextStyle(color: AppColors.primaryGreen)),
        ],
      ))
          : RefreshIndicator(
        color: AppColors.primaryGreen,
        onRefresh: _load,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _items.length,
          itemBuilder: (_, i) {
            final it = _items[i];
            final id = int.tryParse(
                it['itinerary_id'].toString()) ?? 0;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                onTap: () async {
                  final res = await ApiService.getItinerary(id);
                  if (!mounted) return;
                  if (res.ok) {
                    // Navigate to planner screen pre-loaded
                    // (simplified: just show summary)
                  }
                },
                title: Text(it['title'] ?? '',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryGreen)),
                subtitle: Text(
                  '${it['destination']} • ${it['days']} days • '
                      '₹${it['total_estimated_cost']}',
                ),
                trailing: IconButton(
                  icon: const Icon(AppIcons.delete,
                      color: AppColors.red),
                  onPressed: () => _delete(id),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}