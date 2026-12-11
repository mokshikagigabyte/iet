import 'dart:async';
import 'package:flutter/material.dart';
import '../../network/api_service.dart';
import '../../network/app_routes.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_strings.dart';
import '../../utils/app_icons.dart';
import '../../widgets/common_navigation.dart';
import '../../widgets/common_sidebar.dart';

/// Luxury theme tokens aligned with AppColors
class _PlannerPalette {
  static const Color bgIvory = Color(0xFFFBF8F2);
  static const Color forestTeal = Color(0xFF13463D);
  static const Color forestTealLight = Color(0xFF1E5E52);
  static const Color antiqueGold = Color(0xFFC59B27);
  static const Color goldSoft = Color(0xFFF6EFE0);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color textMuted = Color(0xFF5A6B66);
  static const Color borderSubtle = Color(0xFFE6DEC8);
}

enum _PlannerPhase {
  welcome, // Screen 1
  questions, // Screens 2–9
  review, // Screen 10
  generating, // Screen 11
  result, // Screen 12
}

class _ChatExchange {
  final int stepIndex;
  final String question;
  final String answer;

  const _ChatExchange({
    required this.stepIndex,
    required this.question,
    required this.answer,
  });
}

class AIPlannerScreen extends StatefulWidget {
  const AIPlannerScreen({super.key});

  @override
  State<AIPlannerScreen> createState() => _AIPlannerScreenState();
}

class _AIPlannerScreenState extends State<AIPlannerScreen> {
  int _currentIndex = 1;
  _PlannerPhase _phase = _PlannerPhase.welcome;

  /// Question steps 0..7 correspond to Questions 1..8 (Screens 2..9)
  int _questionStep = 0;

  // ---- Collected Trip State ----
  // Q1: Destination
  final Set<String> _selectedDestinations = {};
  bool _multiDestMode = false;
  bool _customDestMode = false;
  final TextEditingController _customDestCtrl = TextEditingController();

  // Q2: Duration
  String _durationLabel = '6–8 Days';
  int _days = 7;
  bool _customDurationMode = false;
  final TextEditingController _customDaysCtrl = TextEditingController();

  // Q3: Travel Dates
  DateTimeRange? _dateRange;
  bool _flexibleDates = true;

  // Q4: Travellers
  String _groupType = 'Couple';
  int _adults = 2;
  int _children = 0;
  int _infants = 0;

  // Q5: Budget
  String _budgetLabel = '₹10,000–₹20,000';
  String _budgetType = 'comfort'; // maps to backend: budget | comfort | luxury
  double? _budgetAmount = 15000;
  bool _customBudgetMode = false;
  final TextEditingController _customBudgetCtrl = TextEditingController();

  // Q6: Interests
  final Set<String> _interests = {'Heritage & History', 'Food & Local Cuisine'};

  // Q7: Travel Style
  String _travelStyleLabel = 'Balanced';
  String _travelStyleApi = 'balanced';

  // Q8: Additional Preferences
  final TextEditingController _notesCtrl = TextEditingController();

  // Follow-up modification input on Screen 12
  final TextEditingController _followUpCtrl = TextEditingController();
  bool _modifyingPlan = false;

  // ---- Loading & Result State ----
  AIPlannerItinerary? _plan;
  String? _error;
  Timer? _loadingTicker;
  int _loadingMessageIndex = 0;

  final ScrollController _chatScrollCtrl = ScrollController();

  static const List<String> _loadingMessages = [
    'Understanding your preferences...',
    'Finding suitable destinations...',
    'Organizing your daily itinerary...',
    'Preparing your travel recommendations...',
  ];

  static const List<String> _questionTitles = [
    'Where would you like to travel?',
    'How many days are you planning to travel?',
    'When would you like to start your journey?',
    'Who is joining your journey?',
    'What is your approximate budget per person?',
    'What do you love exploring?',
    'How would you like to travel?',
    'Anything else I should know?',
  ];

  static const List<Map<String, dynamic>> _destinationPresets = [
    {'label': 'Rajasthan', 'tag': 'Royal Palaces & Desert'},
    {'label': 'Kerala', 'tag': 'Backwaters & Ayurveda'},
    {'label': 'Goa', 'tag': 'Coastal Heritage & Beaches'},
    {'label': 'Himachal Pradesh', 'tag': 'Himalayan Retreats'},
    {'label': 'Explore All India', 'tag': 'Curated Pan-India Circuit'},
  ];

  static const List<Map<String, dynamic>> _durationOptions = [
    {'label': '1–2 Days', 'days': 2, 'sub': 'Weekend Escape'},
    {'label': '3–5 Days', 'days': 4, 'sub': 'Short Getaway'},
    {'label': '6–8 Days', 'days': 7, 'sub': 'Classic Discovery'},
    {'label': '9–14 Days', 'days': 11, 'sub': 'Deep Immersion'},
    {'label': 'More than 14 Days', 'days': 16, 'sub': 'Grand Expedition'},
    {'label': 'Custom Duration', 'days': 0, 'sub': 'Exact Days'},
  ];

  static const List<Map<String, dynamic>> _budgetOptions = [
    {
      'label': 'Budget Friendly',
      'sub': 'Under ₹5,000 / person',
      'type': 'budget',
      'amount': 4500.0,
    },
    {
      'label': '₹5,000–₹10,000',
      'sub': 'Smart Comfort Stays',
      'type': 'budget',
      'amount': 8000.0,
    },
    {
      'label': '₹10,000–₹20,000',
      'sub': 'Boutique & Heritage',
      'type': 'comfort',
      'amount': 15000.0,
    },
    {
      'label': '₹20,000–₹40,000',
      'sub': 'Upscale Experiences',
      'type': 'comfort',
      'amount': 30000.0,
    },
    {
      'label': 'Premium Travel',
      'sub': '₹40,000+ Luxury Palaces',
      'type': 'luxury',
      'amount': 55000.0,
    },
  ];

  static const List<Map<String, dynamic>> _interestCards = [
    {'label': 'Heritage & History', 'icon': Icons.account_balance_outlined},
    {'label': 'Nature & Wildlife', 'icon': Icons.forest_outlined},
    {'label': 'Food & Local Cuisine', 'icon': Icons.restaurant_outlined},
    {'label': 'Adventure', 'icon': Icons.terrain_outlined},
    {'label': 'Culture & Festivals', 'icon': Icons.celebration_outlined},
    {'label': 'Spiritual Places', 'icon': Icons.temple_hindu_outlined},
    {'label': 'Shopping', 'icon': Icons.local_mall_outlined},
    {'label': 'Beaches', 'icon': Icons.beach_access_outlined},
  ];

  static const List<Map<String, dynamic>> _styleOptions = [
    {
      'label': 'Relaxed',
      'api': 'relaxed',
      'desc': 'Slow mornings, unhurried sightseeing & leisure',
    },
    {
      'label': 'Balanced',
      'api': 'balanced',
      'desc': 'Curated landmarks paired with downtime',
    },
    {
      'label': 'Fast-paced',
      'api': 'packed',
      'desc': 'Maximize every hour with iconic highlights',
    },
    {
      'label': 'Luxury',
      'api': 'luxury',
      'desc': 'Private transfers, heritage suites & fine dining',
    },
    {
      'label': 'Adventure',
      'api': 'adventure',
      'desc': 'Trails, safaris & offbeat local experiences',
    },
  ];

  @override
  void dispose() {
    _loadingTicker?.cancel();
    _customDestCtrl.dispose();
    _customDaysCtrl.dispose();
    _customBudgetCtrl.dispose();
    _notesCtrl.dispose();
    _followUpCtrl.dispose();
    _chatScrollCtrl.dispose();
    super.dispose();
  }

  // ---- Computed Display Summaries ----
  String get _resolvedDestination {
    final list = <String>[..._selectedDestinations];
    final typed = _customDestCtrl.text.trim();
    if (typed.isNotEmpty && !list.contains(typed)) {
      list.add(typed);
    }
    return list.isEmpty ? 'Rajasthan' : list.join(', ');
  }

  String get _resolvedDatesText {
    if (_flexibleDates || _dateRange == null) {
      return 'My dates are flexible';
    }
    String fmt(DateTime d) {
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      return '${d.day} ${months[d.month - 1]} ${d.year}';
    }

    return '${fmt(_dateRange!.start)} – ${fmt(_dateRange!.end)}';
  }

  String get _resolvedTravellersText {
    final parts = <String>[
      '$_adults Adult${_adults == 1 ? '' : 's'}',
      if (_children > 0) '$_children Child${_children == 1 ? '' : 'ren'}',
      if (_infants > 0) '$_infants Infant${_infants == 1 ? '' : 's'}',
    ];
    return '$_groupType • ${parts.join(', ')}';
  }

  String get _resolvedBudgetText {
    if (_customBudgetMode && _customBudgetCtrl.text.trim().isNotEmpty) {
      return '₹${_customBudgetCtrl.text.trim()} / person (Custom)';
    }
    return '$_budgetLabel / person';
  }

  List<_ChatExchange> get _completedExchanges {
    final items = <_ChatExchange>[];
    for (int i = 0; i < _questionStep; i++) {
      items.add(_ChatExchange(
        stepIndex: i,
        question: _questionTitles[i],
        answer: _answerForStep(i),
      ));
    }
    return items;
  }

  String _answerForStep(int step) {
    switch (step) {
      case 0:
        return _resolvedDestination;
      case 1:
        return _customDurationMode ? '$_days Days (Custom)' : _durationLabel;
      case 2:
        return _resolvedDatesText;
      case 3:
        return _resolvedTravellersText;
      case 4:
        return _resolvedBudgetText;
      case 5:
        return _interests.isEmpty
            ? 'General Sightseeing'
            : _interests.join(', ');
      case 6:
        return _travelStyleLabel;
      case 7:
        final notes = _notesCtrl.text.trim();
        return notes.isEmpty ? 'No special preferences' : notes;
      default:
        return '';
    }
  }

  // ---- Navigation & Flow Helpers ----
  void _goToStep(int step) {
    setState(() {
      _phase = _PlannerPhase.questions;
      _questionStep = step.clamp(0, 7).toInt();
    });
    _scrollChatToBottom();
  }

  void _advanceQuestion() {
    if (_questionStep < 7) {
      setState(() => _questionStep++);
      _scrollChatToBottom();
    } else {
      setState(() => _phase = _PlannerPhase.review);
    }
  }

  void _handleBack() {
    if (_phase == _PlannerPhase.result) {
      setState(() => _phase = _PlannerPhase.review);
    } else if (_phase == _PlannerPhase.review) {
      setState(() {
        _phase = _PlannerPhase.questions;
        _questionStep = 7;
      });
    } else if (_phase == _PlannerPhase.questions) {
      if (_questionStep > 0) {
        setState(() => _questionStep--);
      } else {
        setState(() => _phase = _PlannerPhase.welcome);
      }
    }
  }

  void _scrollChatToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScrollCtrl.hasClients) {
        _chatScrollCtrl.animateTo(
          _chatScrollCtrl.position.maxScrollExtent + 180,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: now,
      lastDate: DateTime(now.year + 2, 12, 31),
      initialDateRange: _dateRange ??
          DateTimeRange(
            start: now.add(const Duration(days: 14)),
            end: now.add(Duration(days: 14 + _days)),
          ),
      helpText: 'SELECT JOURNEY DATES',
      saveText: 'CONFIRM DATES',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _PlannerPalette.forestTeal,
              onPrimary: Colors.white,
              secondary: _PlannerPalette.antiqueGold,
              surface: _PlannerPalette.bgIvory,
              onSurface: _PlannerPalette.forestTeal,
            ),
            datePickerTheme: DatePickerThemeData(
              backgroundColor: _PlannerPalette.bgIvory,
              headerBackgroundColor: _PlannerPalette.forestTeal,
              headerForegroundColor: Colors.white,
              rangeSelectionBackgroundColor:
              _PlannerPalette.antiqueGold.withValues(alpha: 0.22),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _dateRange = picked;
        _flexibleDates = false;
        final span = picked.end.difference(picked.start).inDays + 1;
        if (span >= 1 && span <= 30) {
          _days = span;
          _durationLabel = '$span Days';
        }
      });
    }
  }

  // ---- API Generation ----
  Future<void> _generatePlan({String? followUpAdjustment}) async {
    final dest = _resolvedDestination;
    final totalTravellers = _adults + _children + _infants;
    final perPersonBudget = _customBudgetMode
        ? (double.tryParse(_customBudgetCtrl.text.trim()) ?? _budgetAmount)
        : _budgetAmount;

    // Enrich destination/context string so ai_planner.php captures dates, group & notes
    final contextBuffer = StringBuffer(dest);
    contextBuffer.write(' | Travellers: $_resolvedTravellersText');
    contextBuffer.write(' | Dates: $_resolvedDatesText');
    if (_notesCtrl.text.trim().isNotEmpty) {
      contextBuffer.write(' | Notes: ${_notesCtrl.text.trim()}');
    }
    if (followUpAdjustment != null && followUpAdjustment.trim().isNotEmpty) {
      contextBuffer.write(' | Modification Request: ${followUpAdjustment.trim()}');
    }

    setState(() {
      _phase = _PlannerPhase.generating;
      _error = null;
      _loadingMessageIndex = 0;
    });

    _loadingTicker?.cancel();
    _loadingTicker = Timer.periodic(const Duration(seconds: 3), (t) {
      if (!mounted) return;
      setState(() {
        _loadingMessageIndex =
            ((_loadingMessageIndex + 1) % _loadingMessages.length).toInt();
      });
    });

    final res = await ApiService.generateItinerary(
      destination: contextBuffer.toString(),
      days: _days,
      budgetType: _budgetType,
      budgetAmount: perPersonBudget != null
          ? perPersonBudget * (totalTravellers > 0 ? totalTravellers : 1)
          : null,
      travelStyle: _travelStyleApi,
      interests: _interests.toList(),
    );

    _loadingTicker?.cancel();
    if (!mounted) return;

    if (res.ok && res.data != null) {
      setState(() {
        _plan = res.data;
        _modifyingPlan = false;
        _followUpCtrl.clear();
        _phase = _PlannerPhase.result;
      });
    } else {
      setState(() {
        _modifyingPlan = false;
        _error = res.error ?? AppStrings.failedToLoad;
        _phase = _PlannerPhase.review;
      });
      _snack(_error!, isError: true);
    }
  }

  Future<void> _savePlan() async {
    if (_plan == null) return;
    final res = await ApiService.saveItinerary(_plan!.itineraryId);
    if (!mounted) return;
    if (res.ok) {
      setState(() {
        _plan = AIPlannerItinerary(
          itineraryId: _plan!.itineraryId,
          title: _plan!.title,
          summary: _plan!.summary,
          totalEstimatedCost: _plan!.totalEstimatedCost,
          currency: _plan!.currency,
          bestTimeToVisit: _plan!.bestTimeToVisit,
          days: _plan!.days,
          packingTips: _plan!.packingTips,
          travelTips: _plan!.travelTips,
          safetyNotes: _plan!.safetyNotes,
          isSaved: true,
        );
      });
      _snack(AppStrings.planSaved);
    } else {
      _snack(AppStrings.planSaveFailed, isError: true);
    }
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor:
          isError ? AppColors.red : _PlannerPalette.forestTeal,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  // =========================================================================
  // MAIN BUILD
  // =========================================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _PlannerPalette.bgIvory,
      drawer: const CommonSidebar(
        userName: 'Mahak',
        userEmail: 'mahak@example.com',
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopHeader(),
            if (_phase == _PlannerPhase.questions) _buildProgressHeader(),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                child: _buildBodyByPhase(),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: CommonBottomNav(
        currentIndex: _currentIndex,
        onTap: (i) {
          if (i == 0) {
            Navigator.pushReplacementNamed(context, AppRoutes.home);
          } else if (i == 1) {
            Navigator.pushReplacementNamed(context, AppRoutes.explore);
          } else {
            setState(() => _currentIndex = i);
          }
        },
      ),
    );
  }

  Widget _buildTopHeader() {
    final canGoBack = _phase != _PlannerPhase.welcome &&
        _phase != _PlannerPhase.generating;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: Row(
        children: [
          if (canGoBack)
            IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 20,
                color: _PlannerPalette.forestTeal,
              ),
              tooltip: 'Previous step',
              onPressed: _handleBack,
            )
          else
            Builder(
              builder: (c) => IconButton(
                icon: const Icon(
                  AppIcons.menu,
                  color: _PlannerPalette.forestTeal,
                ),
                onPressed: () => Scaffold.of(c).openDrawer(),
              ),
            ),
          Expanded(
            child: Column(
              children: [
                const Text(
                  'India Travel Assistant',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                    color: _PlannerPalette.forestTeal,
                  ),
                ),
                Text(
                  'INDIA EXCURSION TOURISM',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.4,
                    color: _PlannerPalette.antiqueGold.withValues(alpha: 0.95),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.bookmark_outline_rounded,
              color: _PlannerPalette.forestTeal,
            ),
            tooltip: 'Saved Itineraries',
            onPressed: () =>
                Navigator.pushNamed(context, AppRoutes.myItineraries),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressHeader() {
    final currentQ = _questionStep + 1;
    final progress = currentQ / 8.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Question $currentQ of 8',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _PlannerPalette.forestTeal,
                ),
              ),
              Text(
                '${(progress * 100).round()}% Complete',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: _PlannerPalette.antiqueGold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: _PlannerPalette.borderSubtle,
              valueColor: const AlwaysStoppedAnimation<Color>(
                _PlannerPalette.antiqueGold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBodyByPhase() {
    switch (_phase) {
      case _PlannerPhase.welcome:
        return _buildScreen1Welcome();
      case _PlannerPhase.questions:
        return _buildConversationalQuestionFlow();
      case _PlannerPhase.review:
        return _buildScreen10Review();
      case _PlannerPhase.generating:
        return _buildScreen11Generating();
      case _PlannerPhase.result:
        return _buildScreen12Result();
    }
  }

  // =========================================================================
  // SCREEN 1: AI TRIP PLANNER WELCOME
  // =========================================================================
  Widget _buildScreen1Welcome() {
    return SingleChildScrollView(
      key: const ValueKey('welcome'),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _PlannerPalette.cardWhite,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _PlannerPalette.borderSubtle),
              boxShadow: [
                BoxShadow(
                  color: _PlannerPalette.forestTeal.withValues(alpha: 0.06),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Minimal luxury emblem (no robot mascots)
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _PlannerPalette.goldSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _PlannerPalette.antiqueGold.withValues(alpha: 0.45),
                    ),
                  ),
                  child: const Icon(
                    Icons.explore_outlined,
                    color: _PlannerPalette.antiqueGold,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Namaste! Let’s plan your perfect journey.',
                  style: TextStyle(
                    fontSize: 25,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                    color: _PlannerPalette.forestTeal,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'I’ll ask you a few questions to create a personalized travel plan.',
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: _PlannerPalette.textMuted,
                  ),
                ),
                const SizedBox(height: 24),
                // Simple 8-step preview indicator
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _PlannerPalette.bgIvory,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _PlannerPalette.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: const [
                          Text(
                            '8 Quick Steps',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: _PlannerPalette.forestTeal,
                            ),
                          ),
                          Text(
                            '~1 Minute',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _PlannerPalette.antiqueGold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: List.generate(
                          8,
                              (idx) => Expanded(
                            child: Container(
                              height: 4,
                              margin: EdgeInsets.only(right: idx == 7 ? 0 : 4),
                              decoration: BoxDecoration(
                                color: idx == 0
                                    ? _PlannerPalette.antiqueGold
                                    : _PlannerPalette.borderSubtle,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                _buildPrimaryButton(
                  label: 'Start Planning',
                  icon: Icons.arrow_forward_rounded,
                  onPressed: () => _goToStep(0),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          // Subtle curated inspiration strip
          Row(
            children: [
              _miniHighlightPill(Icons.verified_outlined, 'Tailored to India'),
              const SizedBox(width: 8),
              _miniHighlightPill(Icons.currency_rupee_rounded, 'INR Estimates'),
              const SizedBox(width: 8),
              _miniHighlightPill(Icons.edit_note_rounded, 'Editable Plan'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniHighlightPill(IconData icon, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: _PlannerPalette.cardWhite,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _PlannerPalette.borderSubtle),
        ),
        child: Column(
          children: [
            Icon(icon, size: 17, color: _PlannerPalette.antiqueGold),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: _PlannerPalette.forestTeal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // SCREENS 2–9: CONVERSATIONAL QUESTION ENGINE
  // =========================================================================
  Widget _buildConversationalQuestionFlow() {
    final history = _completedExchanges;

    return ListView(
      key: ValueKey('q_$_questionStep'),
      controller: _chatScrollCtrl,
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
      children: [
        // Previous AI prompts + User Answer Chat Bubbles
        for (final item in history) ...[
          _buildAiPromptBubble(item.question, compact: true),
          const SizedBox(height: 8),
          _buildUserReplyBubble(
            item.answer,
            onEdit: () => _goToStep(item.stepIndex),
          ),
          const SizedBox(height: 16),
        ],

        // Active AI Question
        _buildAiPromptBubble(_questionTitles[_questionStep]),
        const SizedBox(height: 14),

        // Interactive Input Card for the current step
        _buildActiveQuestionCard(),
      ],
    );
  }

  Widget _buildAiPromptBubble(String text, {bool compact = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: compact ? 28 : 34,
          height: compact ? 28 : 34,
          decoration: BoxDecoration(
            color: _PlannerPalette.forestTeal,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            Icons.auto_awesome_rounded,
            size: compact ? 15 : 18,
            color: _PlannerPalette.antiqueGold,
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 14 : 16,
              vertical: compact ? 10 : 14,
            ),
            decoration: BoxDecoration(
              color: _PlannerPalette.cardWhite,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(18),
                bottomLeft: Radius.circular(18),
                bottomRight: Radius.circular(18),
              ),
              border: Border.all(color: _PlannerPalette.borderSubtle),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Text(
              text,
              style: TextStyle(
                fontSize: compact ? 13 : 16.5,
                fontWeight: compact ? FontWeight.w500 : FontWeight.w700,
                color: _PlannerPalette.forestTeal,
                height: 1.35,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUserReplyBubble(String answer, {required VoidCallback onEdit}) {
    return Align(
      alignment: Alignment.centerRight,
      child: GestureDetector(
        onTap: onEdit,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.78,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: _PlannerPalette.forestTeal,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(4),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(18),
            ),
            boxShadow: [
              BoxShadow(
                color: _PlannerPalette.forestTeal.withValues(alpha: 0.16),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  answer,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.edit_outlined,
                size: 14,
                color: _PlannerPalette.antiqueGold.withValues(alpha: 0.95),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveQuestionCard() {
    switch (_questionStep) {
      case 0:
        return _buildScreen2Destination();
      case 1:
        return _buildScreen3Duration();
      case 2:
        return _buildScreen4Dates();
      case 3:
        return _buildScreen5Travellers();
      case 4:
        return _buildScreen6Budget();
      case 5:
        return _buildScreen7Interests();
      case 6:
        return _buildScreen8Style();
      case 7:
        return _buildScreen9Preferences();
      default:
        return const SizedBox.shrink();
    }
  }

  // ---- SCREEN 2: DESTINATION QUESTION ----
  Widget _buildScreen2Destination() {
    return _sectionCard(
      children: [
        if (_multiDestMode)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: const [
                Icon(Icons.check_circle_outline,
                    size: 15, color: _PlannerPalette.antiqueGold),
                SizedBox(width: 6),
                Text(
                  'Multi-destination mode active — select multiple',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _PlannerPalette.antiqueGold,
                  ),
                ),
              ],
            ),
          ),
        ..._destinationPresets.map((item) {
          final label = item['label'] as String;
          final isSelected = _selectedDestinations.contains(label);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _selectableTile(
              title: label,
              subtitle: item['tag'] as String,
              selected: isSelected,
              trailingIcon: _multiDestMode
                  ? (isSelected
                  ? Icons.check_box_rounded
                  : Icons.check_box_outline_blank_rounded)
                  : Icons.chevron_right_rounded,
              onTap: () {
                if (_multiDestMode) {
                  setState(() {
                    isSelected
                        ? _selectedDestinations.remove(label)
                        : _selectedDestinations.add(label);
                  });
                } else {
                  setState(() {
                    _selectedDestinations
                      ..clear()
                      ..add(label);
                    _customDestCtrl.clear();
                    _customDestMode = false;
                  });
                  _advanceQuestion();
                }
              },
            ),
          );
        }),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: _secondaryPillButton(
                label: _multiDestMode
                    ? 'Done Selecting'
                    : 'Choose Multiple Destinations',
                icon: Icons.alt_route_rounded,
                active: _multiDestMode,
                onTap: () {
                  setState(() => _multiDestMode = !_multiDestMode);
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _secondaryPillButton(
                label: 'Enter your own',
                icon: Icons.edit_location_alt_outlined,
                active: _customDestMode,
                onTap: () {
                  setState(() => _customDestMode = !_customDestMode);
                },
              ),
            ),
          ],
        ),
        if (_customDestMode || _customDestCtrl.text.isNotEmpty) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _customDestCtrl,
            decoration: _luxuryInputDecoration(
              hint: 'e.g., Varanasi, Rishikesh & Haridwar',
              icon: Icons.location_on_outlined,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
        if (_multiDestMode ||
            _customDestMode ||
            _selectedDestinations.isNotEmpty ||
            _customDestCtrl.text.trim().isNotEmpty) ...[
          const SizedBox(height: 14),
          _buildPrimaryButton(
            label: 'Continue',
            onPressed: (_selectedDestinations.isEmpty &&
                _customDestCtrl.text.trim().isEmpty)
                ? null
                : _advanceQuestion,
          ),
        ],
      ],
    );
  }

  // ---- SCREEN 3: TRAVEL DURATION ----
  Widget _buildScreen3Duration() {
    return _sectionCard(
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _durationOptions.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.1,
          ),
          itemBuilder: (_, idx) {
            final opt = _durationOptions[idx];
            final label = opt['label'] as String;
            final isCustom = label == 'Custom Duration';
            final selected = isCustom
                ? _customDurationMode
                : (!_customDurationMode && _durationLabel == label);

            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                if (isCustom) {
                  setState(() => _customDurationMode = true);
                } else {
                  setState(() {
                    _customDurationMode = false;
                    _durationLabel = label;
                    _days = opt['days'] as int;
                  });
                  _advanceQuestion();
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: selected
                      ? _PlannerPalette.forestTeal
                      : _PlannerPalette.bgIvory,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected
                        ? _PlannerPalette.antiqueGold
                        : _PlannerPalette.borderSubtle,
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? Colors.white
                            : _PlannerPalette.forestTeal,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      opt['sub'] as String,
                      style: TextStyle(
                        fontSize: 11,
                        color: selected
                            ? _PlannerPalette.antiqueGold
                            : _PlannerPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        if (_customDurationMode) ...[
          const SizedBox(height: 14),
          TextField(
            controller: _customDaysCtrl,
            keyboardType: TextInputType.number,
            decoration: _luxuryInputDecoration(
              hint: 'Enter number of days (1–30)',
              icon: Icons.timelapse_rounded,
            ),
            onChanged: (v) {
              final parsed = int.tryParse(v.trim());
              if (parsed != null && parsed >= 1 && parsed <= 30) {
                setState(() {
                  _days = parsed;
                  _durationLabel = '$parsed Days';
                });
              }
            },
          ),
          const SizedBox(height: 12),
          _buildPrimaryButton(
            label: 'Confirm $_days Days',
            onPressed: _advanceQuestion,
          ),
        ],
      ],
    );
  }

  // ---- SCREEN 4: TRAVEL DATES ----
  Widget _buildScreen4Dates() {
    return _sectionCard(
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _pickDateRange,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: !_flexibleDates && _dateRange != null
                  ? _PlannerPalette.goldSoft
                  : _PlannerPalette.bgIvory,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: !_flexibleDates && _dateRange != null
                    ? _PlannerPalette.antiqueGold
                    : _PlannerPalette.borderSubtle,
                width: 1.3,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _PlannerPalette.forestTeal,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.calendar_month_rounded,
                    color: _PlannerPalette.antiqueGold,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Select Start & End Dates',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _PlannerPalette.forestTeal,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _dateRange != null
                            ? _resolvedDatesText
                            : 'Tap to open calendar range picker',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: _PlannerPalette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: _PlannerPalette.forestTeal,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _selectableTile(
          title: 'My dates are flexible',
          subtitle: 'Recommend the ideal season & weather window',
          selected: _flexibleDates,
          trailingIcon: _flexibleDates
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          onTap: () {
            setState(() => _flexibleDates = true);
            _advanceQuestion();
          },
        ),
        if (!_flexibleDates && _dateRange != null) ...[
          const SizedBox(height: 14),
          _buildPrimaryButton(
            label: 'Continue with Selected Dates',
            onPressed: _advanceQuestion,
          ),
        ],
      ],
    );
  }

  // ---- SCREEN 5: NUMBER OF TRAVELLERS ----
  Widget _buildScreen5Travellers() {
    const groups = [
      {'label': 'Solo', 'adults': 1, 'children': 0},
      {'label': 'Couple', 'adults': 2, 'children': 0},
      {'label': 'Family', 'adults': 2, 'children': 2},
      {'label': 'Friends', 'adults': 4, 'children': 0},
    ];

    return _sectionCard(
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: groups.map((g) {
            final label = g['label'] as String;
            final selected = _groupType == label;
            return ChoiceChip(
              label: Text(label),
              selected: selected,
              selectedColor: _PlannerPalette.forestTeal,
              backgroundColor: _PlannerPalette.bgIvory,
              side: BorderSide(
                color: selected
                    ? _PlannerPalette.antiqueGold
                    : _PlannerPalette.borderSubtle,
              ),
              labelStyle: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : _PlannerPalette.forestTeal,
              ),
              onSelected: (_) {
                setState(() {
                  _groupType = label;
                  _adults = g['adults'] as int;
                  _children = g['children'] as int;
                  _infants = 0;
                });
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        _counterRow(
          title: 'Adults',
          subtitle: 'Ages 13 or above',
          value: _adults,
          min: 1,
          onChanged: (v) => setState(() => _adults = v),
        ),
        const Divider(height: 20, color: _PlannerPalette.borderSubtle),
        _counterRow(
          title: 'Children',
          subtitle: 'Ages 2–12',
          value: _children,
          min: 0,
          onChanged: (v) => setState(() => _children = v),
        ),
        const Divider(height: 20, color: _PlannerPalette.borderSubtle),
        _counterRow(
          title: 'Infants',
          subtitle: 'Under 2 years',
          value: _infants,
          min: 0,
          onChanged: (v) => setState(() => _infants = v),
        ),
        const SizedBox(height: 18),
        _buildPrimaryButton(
          label: 'Continue ($_resolvedTravellersText)',
          onPressed: _advanceQuestion,
        ),
      ],
    );
  }

  Widget _counterRow({
    required String title,
    required String subtitle,
    required int value,
    required int min,
    required ValueChanged<int> onChanged,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: _PlannerPalette.forestTeal,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: _PlannerPalette.textMuted,
                ),
              ),
            ],
          ),
        ),
        _stepperBtn(
          icon: Icons.remove_rounded,
          enabled: value > min,
          onTap: () => onChanged(value - 1),
        ),
        SizedBox(
          width: 36,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _PlannerPalette.forestTeal,
            ),
          ),
        ),
        _stepperBtn(
          icon: Icons.add_rounded,
          enabled: value < 20,
          onTap: () => onChanged(value + 1),
        ),
      ],
    );
  }

  Widget _stepperBtn({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: enabled ? onTap : null,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: enabled ? _PlannerPalette.goldSoft : _PlannerPalette.bgIvory,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: enabled
                ? _PlannerPalette.antiqueGold
                : _PlannerPalette.borderSubtle,
          ),
        ),
        child: Icon(
          icon,
          size: 18,
          color: enabled
              ? _PlannerPalette.forestTeal
              : _PlannerPalette.textMuted.withValues(alpha: 0.4),
        ),
      ),
    );
  }

  // ---- SCREEN 6: BUDGET ----
  Widget _buildScreen6Budget() {
    return _sectionCard(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _PlannerPalette.goldSoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: const [
              Icon(Icons.info_outline_rounded,
                  size: 16, color: _PlannerPalette.antiqueGold),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Currency: INR (₹) per person • Includes accommodation & local transport',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: _PlannerPalette.forestTeal,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ..._budgetOptions.map((b) {
          final label = b['label'] as String;
          final selected = !_customBudgetMode && _budgetLabel == label;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _selectableTile(
              title: label,
              subtitle: b['sub'] as String,
              selected: selected,
              trailingIcon: selected
                  ? Icons.check_circle_rounded
                  : Icons.chevron_right_rounded,
              onTap: () {
                setState(() {
                  _customBudgetMode = false;
                  _budgetLabel = label;
                  _budgetType = b['type'] as String;
                  _budgetAmount = b['amount'] as double;
                });
                _advanceQuestion();
              },
            ),
          );
        }),
        _secondaryPillButton(
          label: 'Enter Custom Budget (₹)',
          icon: Icons.currency_rupee_rounded,
          active: _customBudgetMode,
          onTap: () => setState(() => _customBudgetMode = !_customBudgetMode),
        ),
        if (_customBudgetMode) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _customBudgetCtrl,
            keyboardType: TextInputType.number,
            decoration: _luxuryInputDecoration(
              hint: 'Enter per-person budget in ₹ (e.g. 25000)',
              icon: Icons.currency_rupee_rounded,
            ),
            onChanged: (v) {
              final amt = double.tryParse(v.trim());
              if (amt != null) {
                setState(() {
                  _budgetAmount = amt;
                  _budgetType = amt < 10000
                      ? 'budget'
                      : (amt > 38000 ? 'luxury' : 'comfort');
                });
              }
            },
          ),
          const SizedBox(height: 12),
          _buildPrimaryButton(
            label: 'Continue with Custom Budget',
            onPressed: _customBudgetCtrl.text.trim().isEmpty
                ? null
                : _advanceQuestion,
          ),
        ],
      ],
    );
  }

  // ---- SCREEN 7: TRAVEL INTERESTS ----
  Widget _buildScreen7Interests() {
    return _sectionCard(
      children: [
        const Text(
          'Select one or more themes to personalize experiences',
          style: TextStyle(fontSize: 12.5, color: _PlannerPalette.textMuted),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _interestCards.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.35,
          ),
          itemBuilder: (_, idx) {
            final card = _interestCards[idx];
            final label = card['label'] as String;
            final icon = card['icon'] as IconData;
            final selected = _interests.contains(label);

            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                setState(() {
                  selected
                      ? _interests.remove(label)
                      : _interests.add(label);
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: selected
                      ? _PlannerPalette.forestTeal
                      : _PlannerPalette.bgIvory,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected
                        ? _PlannerPalette.antiqueGold
                        : _PlannerPalette.borderSubtle,
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      icon,
                      size: 19,
                      color: selected
                          ? _PlannerPalette.antiqueGold
                          : _PlannerPalette.forestTeal,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? Colors.white
                              : _PlannerPalette.forestTeal,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        _buildPrimaryButton(
          label: 'Continue (${_interests.length} Selected)',
          onPressed: _interests.isEmpty ? null : _advanceQuestion,
        ),
      ],
    );
  }

  // ---- SCREEN 8: TRAVEL STYLE ----
  Widget _buildScreen8Style() {
    return _sectionCard(
      children: _styleOptions.map((s) {
        final label = s['label']!;
        final selected = _travelStyleLabel == label;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _selectableTile(
            title: label,
            subtitle: s['desc']!,
            selected: selected,
            trailingIcon: selected
                ? Icons.check_circle_rounded
                : Icons.chevron_right_rounded,
            onTap: () {
              setState(() {
                _travelStyleLabel = label;
                _travelStyleApi = s['api']!;
              });
              _advanceQuestion();
            },
          ),
        );
      }).toList(),
    );
  }

  // ---- SCREEN 9: ADDITIONAL PREFERENCES ----
  Widget _buildScreen9Preferences() {
    const quickTags = [
      'Pure Vegetarian / Jain Food',
      'Wheelchair / Senior Friendly',
      'Avoid Crowded Markets',
      'Boutique Heritage Hotels',
    ];

    return _sectionCard(
      children: [
        TextField(
          controller: _notesCtrl,
          maxLines: 3,
          decoration: _luxuryInputDecoration(
            hint:
            'Dietary needs, accessibility requirements, or places you want to avoid...',
            icon: Icons.notes_rounded,
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: quickTags.map((tag) {
            return ActionChip(
              label: Text(tag, style: const TextStyle(fontSize: 11.5)),
              backgroundColor: _PlannerPalette.bgIvory,
              side: const BorderSide(color: _PlannerPalette.borderSubtle),
              labelStyle: const TextStyle(
                color: _PlannerPalette.forestTeal,
                fontWeight: FontWeight.w600,
              ),
              onPressed: () {
                final existing = _notesCtrl.text.trim();
                _notesCtrl.text =
                existing.isEmpty ? tag : '$existing, $tag';
                setState(() {});
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  _notesCtrl.clear();
                  _advanceQuestion();
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: _PlannerPalette.forestTeal,
                  side: const BorderSide(color: _PlannerPalette.borderSubtle),
                  minimumSize: const Size(0, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Skip',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: _buildPrimaryButton(
                label: 'Review My Trip',
                onPressed: _advanceQuestion,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // =========================================================================
  // SCREEN 10: REVIEW YOUR TRIP
  // =========================================================================
  Widget _buildScreen10Review() {
    final rows = [
      {'label': 'Destination', 'value': _resolvedDestination, 'step': 0},
      {
        'label': 'Duration',
        'value': _customDurationMode ? '$_days Days' : _durationLabel,
        'step': 1,
      },
      {'label': 'Travel Dates', 'value': _resolvedDatesText, 'step': 2},
      {'label': 'Travellers', 'value': _resolvedTravellersText, 'step': 3},
      {'label': 'Budget', 'value': _resolvedBudgetText, 'step': 4},
      {
        'label': 'Interests',
        'value': _interests.isEmpty
            ? 'Culture & Sightseeing'
            : _interests.join(', '),
        'step': 5,
      },
      {'label': 'Travel Style', 'value': _travelStyleLabel, 'step': 6},
      if (_notesCtrl.text.trim().isNotEmpty)
        {
          'label': 'Preferences',
          'value': _notesCtrl.text.trim(),
          'step': 7,
        },
    ];

    return SingleChildScrollView(
      key: const ValueKey('review'),
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _PlannerPalette.cardWhite,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: _PlannerPalette.borderSubtle),
              boxShadow: [
                BoxShadow(
                  color: _PlannerPalette.forestTeal.withValues(alpha: 0.06),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: const [
                    Icon(Icons.fact_check_outlined,
                        color: _PlannerPalette.antiqueGold, size: 22),
                    SizedBox(width: 8),
                    Text(
                      'Review Your Trip',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: _PlannerPalette.forestTeal,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tap any item to refine before your itinerary is crafted.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: _PlannerPalette.textMuted,
                  ),
                ),
                const Divider(height: 24, color: _PlannerPalette.borderSubtle),
                ...rows.map((r) {
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _goToStep(r['step'] as int),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 98,
                            child: Text(
                              r['label'] as String,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: _PlannerPalette.textMuted,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              r['value'] as String,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: _PlannerPalette.forestTeal,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.edit_outlined,
                            size: 16,
                            color: _PlannerPalette.antiqueGold,
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.red.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _error!,
                style: const TextStyle(color: AppColors.red, fontSize: 12.5),
              ),
            ),
          ],
          const SizedBox(height: 20),
          _buildPrimaryButton(
            label: 'Generate My Trip Plan',
            icon: Icons.auto_awesome_rounded,
            onPressed: () => _generatePlan(),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // SCREEN 11: AI GENERATING SCREEN
  // =========================================================================
  Widget _buildScreen11Generating() {
    return Center(
      key: const ValueKey('generating'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
          decoration: BoxDecoration(
            color: _PlannerPalette.cardWhite,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _PlannerPalette.borderSubtle),
            boxShadow: [
              BoxShadow(
                color: _PlannerPalette.forestTeal.withValues(alpha: 0.07),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 76,
                    height: 76,
                    child: CircularProgressIndicator(
                      strokeWidth: 3.5,
                      color: _PlannerPalette.antiqueGold,
                      backgroundColor: _PlannerPalette.goldSoft,
                    ),
                  ),
                  Container(
                    width: 52,
                    height: 52,
                    decoration: const BoxDecoration(
                      color: _PlannerPalette.forestTeal,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.explore_rounded,
                      color: _PlannerPalette.antiqueGold,
                      size: 26,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                child: Text(
                  _loadingMessages[_loadingMessageIndex],
                  key: ValueKey(_loadingMessageIndex),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _PlannerPalette.forestTeal,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Curating $_days days across $_resolvedDestination',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: _PlannerPalette.textMuted,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _loadingMessages.length,
                      (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    height: 6,
                    width: i == _loadingMessageIndex ? 22 : 6,
                    decoration: BoxDecoration(
                      color: i == _loadingMessageIndex
                          ? _PlannerPalette.antiqueGold
                          : _PlannerPalette.borderSubtle,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // SCREEN 12: GENERATED TRIP PLAN
  // =========================================================================
  Widget _buildScreen12Result() {
    final p = _plan!;

    return ListView(
      key: const ValueKey('result'),
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 30),
      children: [
        // Luxury Overview Hero Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _PlannerPalette.forestTeal,
                _PlannerPalette.forestTealLight,
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: _PlannerPalette.forestTeal.withValues(alpha: 0.22),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _PlannerPalette.antiqueGold.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'PERSONALIZED ITINERARY',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                    color: _PlannerPalette.antiqueGold,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                p.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
              if (p.summary.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  p.summary,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 14,
                runSpacing: 8,
                children: [
                  _heroMetaBadge(
                    Icons.account_balance_wallet_outlined,
                    '${p.currency} ${p.totalEstimatedCost.toStringAsFixed(0)} Est.',
                  ),
                  _heroMetaBadge(
                    Icons.calendar_today_rounded,
                    '${p.days.length} Days',
                  ),
                  if (p.bestTimeToVisit.isNotEmpty)
                    _heroMetaBadge(
                      Icons.wb_sunny_outlined,
                      p.bestTimeToVisit,
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Day-wise Schedule Cards
        ...p.days.map(_buildResultDayCard),

        // Travel Tips & Packing Tips
        if (p.travelTips.isNotEmpty)
          _buildTipsCard('Travel Tips', p.travelTips, Icons.lightbulb_outline),
        if (p.packingTips.isNotEmpty)
          _buildTipsCard(
              'Packing Essentials', p.packingTips, Icons.luggage_outlined),
        if (p.safetyNotes.isNotEmpty)
          _buildTipsCard(
              'Local Etiquette & Safety', p.safetyNotes, Icons.shield_outlined),

        const SizedBox(height: 18),

        // Follow-up AI Refinement Input
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _PlannerPalette.cardWhite,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _PlannerPalette.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ask a Follow-up or Modify Plan',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: _PlannerPalette.forestTeal,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _followUpCtrl,
                      decoration: _luxuryInputDecoration(
                        hint: 'e.g., Add a sunset boat ride on Day 2...',
                        icon: Icons.chat_bubble_outline_rounded,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _modifyingPlan
                        ? null
                        : () {
                      final q = _followUpCtrl.text.trim();
                      if (q.isEmpty) return;
                      setState(() => _modifyingPlan = true);
                      _generatePlan(followUpAdjustment: q);
                    },
                    style: IconButton.styleFrom(
                      backgroundColor: _PlannerPalette.forestTeal,
                      foregroundColor: _PlannerPalette.antiqueGold,
                      minimumSize: const Size(48, 48),
                    ),
                    icon: const Icon(Icons.send_rounded, size: 20),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Three Primary Actions: Save to My Trips, Edit My Plan, Regenerate Plan
        _buildPrimaryButton(
          label: p.isSaved ? 'Saved to My Trips' : 'Save to My Trips',
          icon: p.isSaved
              ? Icons.bookmark_added_rounded
              : Icons.bookmark_add_outlined,
          backgroundColor: _PlannerPalette.antiqueGold,
          onPressed: p.isSaved ? null : _savePlan,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => setState(() => _phase = _PlannerPhase.review),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit My Plan'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _PlannerPalette.forestTeal,
                  side: const BorderSide(color: _PlannerPalette.forestTeal),
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _generatePlan(),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Regenerate Plan'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _PlannerPalette.forestTeal,
                  side: const BorderSide(color: _PlannerPalette.borderSubtle),
                  backgroundColor: _PlannerPalette.cardWhite,
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _heroMetaBadge(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: _PlannerPalette.antiqueGold),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildResultDayCard(AIPlannerDay d) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _PlannerPalette.cardWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _PlannerPalette.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _PlannerPalette.goldSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'DAY ${d.day}',
                  style: const TextStyle(
                    color: _PlannerPalette.antiqueGold,
                    fontWeight: FontWeight.w800,
                    fontSize: 11.5,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  d.theme,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: _PlannerPalette.forestTeal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...d.activities.map(_buildActivityItem),
          const Divider(height: 22, color: _PlannerPalette.borderSubtle),
          if (d.accommodation.isNotEmpty)
            _dayMetaLine(
              Icons.hotel_outlined,
              'Stay Area: ${d.accommodation}',
            ),
          if (d.meals.isNotEmpty)
            _dayMetaLine(
              Icons.restaurant_menu_rounded,
              'Meals: ${d.meals['breakfast'] ?? '—'} • ${d.meals['lunch'] ?? '—'} • ${d.meals['dinner'] ?? '—'}',
            ),
          _dayMetaLine(
            Icons.payments_outlined,
            'Daily Estimate: ₹${d.dailyCost.toStringAsFixed(0)}',
          ),
        ],
      ),
    );
  }

  Widget _buildActivityItem(AIPlannerActivity a) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 64,
            child: Text(
              a.time,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: _PlannerPalette.antiqueGold,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        a.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: _PlannerPalette.forestTeal,
                        ),
                      ),
                    ),
                    if (a.cost > 0)
                      Text(
                        '₹${a.cost.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: _PlannerPalette.forestTeal,
                        ),
                      ),
                  ],
                ),
                if (a.description.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    a.description,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: _PlannerPalette.textMuted,
                    ),
                  ),
                ],
                if (a.location.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(Icons.place_outlined,
                          size: 12, color: _PlannerPalette.antiqueGold),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          a.location,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _PlannerPalette.antiqueGold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dayMetaLine(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: _PlannerPalette.forestTeal),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                color: _PlannerPalette.forestTeal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTipsCard(String title, List<String> items, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _PlannerPalette.cardWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _PlannerPalette.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: _PlannerPalette.antiqueGold),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: _PlannerPalette.forestTeal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...items.map(
                (t) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '•  ',
                    style: TextStyle(
                      color: _PlannerPalette.antiqueGold,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      t,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: _PlannerPalette.forestTeal,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // SHARED LUXURY UI COMPONENTS
  // =========================================================================
  Widget _sectionCard({required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _PlannerPalette.cardWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _PlannerPalette.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: _PlannerPalette.forestTeal.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _selectableTile({
    required String title,
    required String subtitle,
    required bool selected,
    required IconData trailingIcon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? _PlannerPalette.forestTeal
              : _PlannerPalette.bgIvory,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? _PlannerPalette.antiqueGold
                : _PlannerPalette.borderSubtle,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color:
                      selected ? Colors.white : _PlannerPalette.forestTeal,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: selected
                          ? _PlannerPalette.antiqueGold
                          : _PlannerPalette.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              trailingIcon,
              size: 20,
              color: selected
                  ? _PlannerPalette.antiqueGold
                  : _PlannerPalette.forestTeal,
            ),
          ],
        ),
      ),
    );
  }

  Widget _secondaryPillButton({
    required String label,
    required IconData icon,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: active ? _PlannerPalette.goldSoft : _PlannerPalette.bgIvory,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active
                ? _PlannerPalette.antiqueGold
                : _PlannerPalette.borderSubtle,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: _PlannerPalette.antiqueGold),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: _PlannerPalette.forestTeal,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrimaryButton({
    required String label,
    IconData? icon,
    Color backgroundColor = _PlannerPalette.forestTeal,
    required VoidCallback? onPressed,
  }) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor,
        disabledBackgroundColor: _PlannerPalette.borderSubtle,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
          if (icon != null) ...[
            const SizedBox(width: 8),
            Icon(icon, size: 19),
          ],
        ],
      ),
    );
  }

  InputDecoration _luxuryInputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontSize: 13,
        color: _PlannerPalette.textMuted,
      ),
      prefixIcon: Icon(icon, size: 19, color: _PlannerPalette.forestTeal),
      filled: true,
      fillColor: _PlannerPalette.bgIvory,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: _PlannerPalette.borderSubtle),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: _PlannerPalette.borderSubtle),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide:
        const BorderSide(color: _PlannerPalette.forestTeal, width: 1.5),
      ),
    );
  }
}
