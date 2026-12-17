import 'dart:convert';
import '../../../core/utils/service_option_text.dart';
import 'package:lifekit_frontend/core/widgets/chunky.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/widgets/motion.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;

import '../../../core/constants/app_colors.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/services/api_service.dart';
import '../../../l10n/app_localizations.dart';
import 'cart_screen.dart';

// PREMIUM POLISHED VERSION
// Features: Enhanced styling, better spacing, professional touches

class BookServiceScreen extends StatefulWidget {
  final dynamic service;
  final String providerName;

  const BookServiceScreen({
    super.key,
    required this.service,
    required this.providerName,
  });

  @override
  State<BookServiceScreen> createState() => _BookServiceScreenState();
}

class _BookServiceScreenState extends State<BookServiceScreen> {
  final ApiService _apiService = ApiService();

  // --- UI STATE ---
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  TimeOfDay _selectedTime = const TimeOfDay(hour: 9, minute: 0);
  String _serviceType = "Default";
  final TextEditingController _commentController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  // Home and outdoor services happen somewhere specific; ask where.
  bool get _needsAddress => _serviceType == 'Home' || _serviceType == 'Outdoor';
  int _durationHours = 1;

  // --- NEW: STANDALONE OPTIONS STATE ---
  final List<dynamic> _selectedOptions = [];

  // --- DATA / LOGIC STATE ---
  List<dynamic> _relatedServices = [];
  bool _isLoadingRelated = true;

  // Availability Data
  List<dynamic> _weeklySchedule = [];
  List<Map<String, dynamic>> _existingBookings = [];

  bool _isLoadingAvailability = true;

  // How far ahead bookings are allowed, from platform settings. The server
  // enforces the same number, so this only keeps the calendar honest.
  int? _bookingHorizonDays;

  @override
  void initState() {
    super.initState();
    _selectedDay = DateTime.now();
    _fetchRelatedServices();
    _fetchAvailability();
    _fetchBookingRules();
  }

  Future<void> _fetchBookingRules() async {
    try {
      final settings = await _apiService.getPlatformSettings();
      final days = int.tryParse('${settings['booking_horizon_days']}');
      if (mounted && days != null && days > 0) {
        setState(() => _bookingHorizonDays = days);
      }
    } catch (_) {
      // Fall back to the calendar's permissive range; the backend still rejects
      // a date beyond the horizon with a readable message.
    }
  }

  /// Last selectable day in the calendar. Until settings arrive the calendar
  /// stays open — the server is the source of truth either way.
  DateTime get _lastBookableDay {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = _bookingHorizonDays;
    return today.add(Duration(days: days ?? 365));
  }

  @override
  void dispose() {
    _commentController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  // 1. Fetch Related Services
  Future<void> _fetchRelatedServices() async {
    try {
      final providerId = widget.service['provider_id'];
      final data = await _apiService.getProviderServices(providerId);

      if (mounted) {
        setState(() {
          List<dynamic> allServices = data['services'] ?? [];
          _relatedServices = allServices
              .where((s) => s['id'] != widget.service['id'])
              .toList();
          _isLoadingRelated = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingRelated = false);
    }
  }

  // 2. Fetch Availability
  Future<void> _fetchAvailability() async {
    try {
      final providerId = widget.service['provider_id'];
      final token = await _apiService.storage.read(key: 'jwt_token');

      final results = await Future.wait([
        http.get(
          Uri.parse('${_apiService.baseUrl}/users/schedule/$providerId'),
          headers: {'Authorization': 'Bearer $token'},
        ),
        http.get(
          Uri.parse(
            '${_apiService.baseUrl}/bookings/provider-schedule/$providerId',
          ),
          headers: {'Authorization': 'Bearer $token'},
        ),
      ]);

      if (mounted) {
        setState(() {
          _weeklySchedule = jsonDecode(results[0].body)['schedule'] ?? [];
          List rawBookings = jsonDecode(results[1].body)['schedule'] ?? [];
          _existingBookings = List<Map<String, dynamic>>.from(rawBookings);

          // Today is preselected; if the provider is off today, start on
          // their next working day instead of a highlighted dead date.
          if (_selectedDay != null && !_isDayAvailable(_selectedDay!)) {
            final next = _findNextAvailableDate(_selectedDay!);
            if (next != null) {
              _selectedDay = next;
              _focusedDay = next;
            }
          }

          _isLoadingAvailability = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingAvailability = false);
    }
  }

  // --- VALIDATION ---
  bool _isDayAvailable(DateTime day) {
    if (_weeklySchedule.isEmpty) return false;
    final String dayName = DateFormat('EEEE').format(day);
    final scheduleDay = _weeklySchedule.firstWhere(
      (d) => d is Map && d['day_of_week'] == dayName,
      orElse: () => null,
    );
    if (scheduleDay == null) return false;
    return scheduleDay['is_active'] == true;
  }

  DateTime? _findNextAvailableDate(DateTime fromDate) {
    if (_weeklySchedule.isEmpty) return null;
    // Always search forward from today so we never suggest a past date
    final DateTime searchStart = (() {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final from = DateTime(fromDate.year, fromDate.month, fromDate.day);
      return from.isAfter(today) ? from : today;
    })();

    for (int i = 1; i <= 30; i++) {
      final candidate = searchStart.add(Duration(days: i));
      final dayName = DateFormat('EEEE').format(candidate);
      final scheduleDay = _weeklySchedule.firstWhere(
        (d) => d is Map && d['day_of_week'] == dayName,
        orElse: () => null,
      );
      if (scheduleDay != null && scheduleDay['is_active'] == true) {
        return candidate;
      }
    }
    return null;
  }

  void _showNextAvailableToast(DateTime fromDate) {
    final l10n = AppLocalizations.of(context)!;
    final nextAvailable = _findNextAvailableDate(fromDate);
    final message = nextAvailable == null
        ? l10n.bookNoUpcomingAvailability
        : l10n.bookProviderOffDay(
            DateFormat('EEE, MMM d').format(nextAvailable),
          );

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
        ),
        backgroundColor: Colors.black87,
        duration: const Duration(seconds: 3),
        action: nextAvailable == null
            ? null
            : SnackBarAction(
                label: l10n.bookUseNext,
                // Readable on the dark snackbar (burgundy was near-invisible).
                textColor: Colors.white,
                onPressed: () {
                  setState(() {
                    _selectedDay = nextAvailable;
                    _focusedDay = nextAvailable;
                  });
                },
              ),
      ),
    );
  }

  void _selectDay(DateTime selectedDay) {
    setState(() {
      _selectedDay = selectedDay;
      _focusedDay = selectedDay;
    });
  }

  String? _validateSelection() {
    final l10n = AppLocalizations.of(context)!;
    if (_selectedDay == null) return l10n.bookSelectDate;

    String dayName = DateFormat('EEEE').format(_selectedDay!);
    var scheduleDay = _weeklySchedule.firstWhere(
      (d) => d['day_of_week'] == dayName,
      orElse: () => null,
    );

    if (scheduleDay != null) {
      if (scheduleDay['is_active'] == false) {
        return "Provider does not work on $dayName";
      }

      String startStr = scheduleDay['start_time'] ?? "09:00";
      String endStr = scheduleDay['end_time'] ?? "17:00";

      int startH = int.parse(startStr.split(":")[0]);
      int endH = int.parse(endStr.split(":")[0]);

      debugPrint("Validating scheduleDay: $scheduleDay");

      if (_selectedTime.hour < startH || _selectedTime.hour >= endH) {
        return "Available hours: $startStr - $endStr";
      }
    }

    bool isConflict = _existingBookings.any((booking) {
      if (booking['day'] == DateFormat('yyyy-MM-dd').format(_selectedDay!)) {
        if (booking['blocked'] == true) {
          return true;
        } else {
          int startH = int.parse(booking['start_time'].split(":")[0]);
          int endH = int.parse(booking['end_time'].split(":")[0]);
          return _selectedTime.hour >= startH && _selectedTime.hour < endH;
        }
      }
      return false;
    });

    if (isConflict) return l10n.bookTimeConflict;

    return null;
  }

  // --- CALENDAR DAY CELL BUILDER ---
  // Shared builder for all day states: available, today, selected, disabled, outside.
  // The SizedBox(height: 7) on unavailable rows keeps every row the same height
  // so the calendar never jumps when scrolling between months.
  Widget _buildCalendarDay({
    required DateTime day,
    bool isAvailable = false,
    bool isSelected = false,
    bool isToday = false,
    bool isDisabled = false,
    bool isOutside = false,
  }) {
    final Color bgColor = isSelected
        ? AppColors.primary
        : isToday
        ? AppColors.primary.withOpacity(0.15)
        : Colors.transparent;

    final Color textColor = isSelected
        ? Colors.white
        : isToday
        ? AppColors.primary
        : isDisabled || isOutside
        ? (isOutside ? Colors.grey.shade300 : Colors.grey.shade400)
        : Colors.black87;

    final FontWeight fontWeight = (isSelected || isToday)
        ? FontWeight.w700
        : isDisabled || isOutside
        ? FontWeight.w400
        : FontWeight.w600;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: Motion.fast,
            curve: Motion.curve,
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
            child: Center(
              child: Text(
                '${day.day}',
                style: GoogleFonts.poppins(
                  color: textColor,
                  fontWeight: fontWeight,
                  fontSize: 13,
                ),
              ),
            ),
          ),
          // Show green dot for available days; reserve the space for all
          // others so every row stays identical in height.
          if (isAvailable && !isDisabled && !isOutside)
            Container(
              width: 5,
              height: 5,
              margin: const EdgeInsets.only(top: 2),
              decoration: const BoxDecoration(
                color: Color(0xFF10B981),
                shape: BoxShape.circle,
              ),
            )
          else
            const SizedBox(height: 7),
        ],
      ),
    );
  }

  // --- HELPERS ---
  String _getSafeImage(dynamic serviceData) {
    var rawImages = serviceData['image_urls'];
    if (rawImages != null && rawImages is List && rawImages.isNotEmpty) {
      var first = rawImages.first;
      if (first is String && first.startsWith("http")) return first;
    }
    // Return empty string to trigger error widget instead of unreachable placeholder
    return "";
  }

  // --- ACTIONS ---
  void _incrementDuration() => setState(() => _durationHours++);

  void _decrementDuration() {
    if (_durationHours > 1) setState(() => _durationHours--);
  }

  void _saveComment() {
    FocusScope.of(context).unfocus();
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Text(
              l10n.bookCommentSaved,
              style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF43A047),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ADD TO CART
  void _addToCart() {
    String? error = _validateSelection();
    if (error != null) {
      _showModernAlert(error, true);
      return;
    }

    bool hasOptions =
        widget.service['service_options'] != null &&
        (widget.service['service_options'] as List).isNotEmpty;

    if (hasOptions && _selectedOptions.isEmpty) {
      _showModernAlert(
        AppLocalizations.of(context)!.bookSelectAtLeastOneOption,
        true,
      );
      return;
    }

    if (_needsAddress && _addressController.text.trim().isEmpty) {
      _showModernAlert(AppLocalizations.of(context)!.bookAddressRequired, true);
      return;
    }

    final cart = Provider.of<CartProvider>(context, listen: false);

    double finalPrice = 0.0;
    String finalTitle = widget.service['title'];

    String pType = widget.service['pricing_type'] ?? 'fixed';
    double base = double.tryParse(widget.service['price'].toString()) ?? 0.0;

    finalPrice = cart.calculateServiceTotal(
      basePrice: base,
      isHourly: pType == 'hourly',
      durationHours: _durationHours,
      selectedOptions: _selectedOptions,
    );

    if (hasOptions) {
      List<String> names = _selectedOptions
          .map((e) => e['name'].toString())
          .toList();
      finalTitle = "${widget.service['title']} (${names.join(', ')})";
    } else if (pType == 'hourly') {
      finalTitle = "$finalTitle ($_durationHours hrs)";
    }

    cart.addToCart(
      CartItem(
        id: "${widget.service['id']}_${DateTime.now().millisecondsSinceEpoch}",
        serviceId: widget.service['id'],
        title: finalTitle,
        price: finalPrice,
        imageUrl: _getSafeImage(widget.service),
        providerId: widget.service['provider_id'],
        date: _selectedDay!,
        time: _selectedTime,
        serviceType: _serviceType,
        location: _needsAddress ? _addressController.text.trim() : null,
        comments: _commentController.text,
        quantity: 1,
      ),
    );

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CartScreen()),
    );
  }

  // --- MODALS ---
  List<TimeOfDay> _buildTimeSlots() {
    if (_selectedDay == null) return [];

    final dayName = DateFormat('EEEE').format(_selectedDay!);
    final scheduleDay = _weeklySchedule.firstWhere(
      (d) => d['day_of_week'] == dayName,
      orElse: () => null,
    );

    String startStr = scheduleDay?['start_time'] ?? "09:00";
    String endStr = scheduleDay?['end_time'] ?? "17:00";

    final startParts = startStr.split(":");
    final endParts = endStr.split(":");
    final startHour = int.tryParse(startParts[0]) ?? 9;
    final startMinute = int.tryParse(startParts[1]) ?? 0;
    final endHour = int.tryParse(endParts[0]) ?? 17;
    final endMinute = int.tryParse(endParts[1]) ?? 0;

    final DateTime baseDay = DateTime(
      _selectedDay!.year,
      _selectedDay!.month,
      _selectedDay!.day,
    );
    DateTime cursor = DateTime(
      baseDay.year,
      baseDay.month,
      baseDay.day,
      startHour,
      startMinute,
    );
    final DateTime endTime = DateTime(
      baseDay.year,
      baseDay.month,
      baseDay.day,
      endHour,
      endMinute,
    );

    final slots = <TimeOfDay>[];
    while (cursor.isBefore(endTime)) {
      slots.add(TimeOfDay(hour: cursor.hour, minute: cursor.minute));
      cursor = cursor.add(const Duration(minutes: 30));
    }
    return slots;
  }

  void _showTimePickerSheet() {
    final platform = Theme.of(context).platform;
    if (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS) {
      _showCupertinoTimePicker();
    } else {
      _showMaterialTimePicker();
    }
  }

  void _showMaterialTimePicker() {
    final slots = _buildTimeSlots();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: 360,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        AppLocalizations.of(context)!.bookCancel,
                        style: GoogleFonts.poppins(
                          color: Colors.black54,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    Text(
                      AppLocalizations.of(context)!.bookSelectTime,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(width: 64),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: slots.isEmpty
                    ? Center(
                        child: Text(
                          AppLocalizations.of(context)!.bookNoTimeSlots,
                          style: GoogleFonts.poppins(color: Colors.grey[600]),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        itemBuilder: (context, index) {
                          final time = slots[index];
                          final formatted = DateFormat.jm().format(
                            DateTime(0, 0, 0, time.hour, time.minute),
                          );
                          final isSelected =
                              time.hour == _selectedTime.hour &&
                              time.minute == _selectedTime.minute;
                          return ListTile(
                            onTap: () {
                              setState(() => _selectedTime = time);
                              Navigator.pop(context);
                            },
                            title: Text(
                              formatted,
                              style: GoogleFonts.poppins(
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: isSelected
                                    ? AppColors.primary
                                    : Colors.black87,
                              ),
                            ),
                            trailing: isSelected
                                ? const Icon(
                                    Icons.check_circle,
                                    color: AppColors.primary,
                                  )
                                : null,
                          );
                        },
                        separatorBuilder: (_, __) =>
                            Divider(height: 1, color: Colors.grey.shade200),
                        itemCount: slots.length,
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showCupertinoTimePicker() {
    int tempHour = _selectedTime.hour;
    int tempMinute = _selectedTime.minute;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: 320,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        AppLocalizations.of(context)!.bookCancel,
                        style: GoogleFonts.poppins(
                          color: Colors.black54,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    Text(
                      AppLocalizations.of(context)!.bookSelectTime,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: Colors.black87,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        // Validate time
                        String dayName = DateFormat(
                          'EEEE',
                        ).format(_selectedDay!);
                        var scheduleDay = _weeklySchedule.firstWhere(
                          (d) => d['day_of_week'] == dayName,
                          orElse: () => null,
                        );

                        if (scheduleDay != null) {
                          int startH = int.parse(
                            scheduleDay['start_time'].split(":")[0],
                          );
                          int endH = int.parse(
                            scheduleDay['end_time'].split(":")[0],
                          );

                          if (tempHour < startH || tempHour >= endH) {
                            Navigator.pop(context);
                            _showModernAlert(
                              "Available hours: ${scheduleDay['start_time']} - ${scheduleDay['end_time']}",
                              true,
                            );
                            return;
                          }
                        }

                        setState(() {
                          _selectedTime = TimeOfDay(
                            hour: tempHour,
                            minute: tempMinute,
                          );
                        });
                        Navigator.pop(context);
                      },
                      child: Text(
                        AppLocalizations.of(context)!.bookDone,
                        style: GoogleFonts.poppins(
                          color: AppColors.primary,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // iOS-style Time Picker
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Hours
                    Expanded(
                      child: CupertinoPicker(
                        scrollController: FixedExtentScrollController(
                          initialItem: tempHour,
                        ),
                        itemExtent: 40,
                        onSelectedItemChanged: (index) {
                          tempHour = index;
                        },
                        children: List.generate(24, (index) {
                          return Center(
                            child: Text(
                              index.toString().padLeft(2, '0'),
                              style: GoogleFonts.poppins(
                                fontSize: 24,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    // Separator
                    Text(
                      ":",
                      style: GoogleFonts.poppins(
                        fontSize: 24,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    // Minutes
                    Expanded(
                      child: CupertinoPicker(
                        scrollController: FixedExtentScrollController(
                          initialItem: tempMinute,
                        ),
                        itemExtent: 40,
                        onSelectedItemChanged: (index) {
                          tempMinute = index;
                        },
                        children: List.generate(60, (index) {
                          return Center(
                            child: Text(
                              index.toString().padLeft(2, '0'),
                              style: GoogleFonts.poppins(
                                fontSize: 24,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showModernAlert(String message, bool isError) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: (isError ? Colors.red : Colors.green).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isError
                    ? Icons.warning_amber_rounded
                    : Icons.check_circle_rounded,
                color: isError ? Colors.red : Colors.green,
                size: 48,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isError
                  ? AppLocalizations.of(context)!.bookHoldOn
                  : AppLocalizations.of(context)!.bookSuccess,
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                color: Colors.grey[600],
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: chunky(ElevatedButton.styleFrom(
                  backgroundColor: isError ? Colors.black87 : AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                )),
                child: Text(
                  AppLocalizations.of(context)!.bookGotIt,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showServiceTypeModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              AppLocalizations.of(context)!.bookServiceType,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildTypeOption(
                  "Default",
                  AppLocalizations.of(context)!.bookTypeDefault,
                  Icons.storefront_rounded,
                ),
                _buildTypeOption(
                  "Home",
                  AppLocalizations.of(context)!.bookTypeHome,
                  Icons.home_rounded,
                ),
                _buildTypeOption(
                  "Outdoor",
                  AppLocalizations.of(context)!.bookTypeOutdoor,
                  Icons.wb_sunny_rounded,
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  String _serviceTypeLabel(AppLocalizations l10n) {
    switch (_serviceType) {
      case 'Home':
        return l10n.bookTypeHome;
      case 'Outdoor':
        return l10n.bookTypeOutdoor;
      case 'Default':
      default:
        return l10n.bookTypeDefault;
    }
  }

  Widget _buildTypeOption(String value, String label, IconData icon) {
    bool isSelected = _serviceType == value;
    return Pressable(
      onTap: () {
        setState(() => _serviceType = value);
        Navigator.pop(context);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 95,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : const Color(0xFFF8F9FA),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : Colors.black54,
              size: 28,
            ),
            const SizedBox(height: 10),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                color: isSelected ? Colors.white : Colors.black87,
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  DateTime _getThisWeekendDate() {
    final now = DateTime.now();
    final weekday = now.weekday;
    if (weekday == DateTime.saturday || weekday == DateTime.sunday) {
      return DateTime(now.year, now.month, now.day);
    }
    final daysUntilSaturday = DateTime.saturday - weekday;
    final weekend = now.add(Duration(days: daysUntilSaturday));
    return DateTime(weekend.year, weekend.month, weekend.day);
  }

  Widget _buildQuickSelectRow() {
    final l10n = AppLocalizations.of(context)!;
    final today = DateTime.now();
    final tomorrow = today.add(const Duration(days: 1));
    final weekend = _getThisWeekendDate();

    return Row(
      children: [
        Expanded(child: _buildQuickSelectChip(l10n.bookToday, today)),
        const SizedBox(width: 10),
        Expanded(child: _buildQuickSelectChip(l10n.bookTomorrow, tomorrow)),
        const SizedBox(width: 10),
        Expanded(child: _buildQuickSelectChip(l10n.bookThisWeekend, weekend)),
      ],
    );
  }

  Widget _buildQuickSelectChip(String label, DateTime date) {
    final isSelected = _selectedDay != null && isSameDay(_selectedDay, date);
    final isAvailable = _isDayAvailable(date);

    return Pressable(
      onTap: () {
        if (!isAvailable) {
          _showNextAvailableToast(date);
          return;
        }
        _selectDay(date);
      },
      child: AnimatedContainer(
        duration: Motion.fast,
        curve: Motion.curve,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary
              : AppColors.primary.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.transparent,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : AppColors.primary,
            ),
          ),
        ),
      ),
    );
  }

  // --- UI BUILD ---
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    String imgUrl = _getSafeImage(widget.service);
    String pricingType = widget.service['pricing_type'] ?? 'fixed';
    bool isHourly = pricingType == 'hourly';
    double basePrice =
        double.tryParse(widget.service['price'].toString()) ?? 0.0;
    final cart = Provider.of<CartProvider>(context);
    const String currency = '₾';

    bool hasOptions =
        widget.service['service_options'] != null &&
        (widget.service['service_options'] as List).isNotEmpty;

    double standardDisplayTotal = cart.calculateServiceTotal(
      basePrice: basePrice,
      isHourly: isHourly,
      durationHours: _durationHours,
      selectedOptions: _selectedOptions,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        shadowColor: Colors.black.withOpacity(0.05),
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Colors.black87,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: Text(
          l10n.bookTitle,
          style: GoogleFonts.poppins(
            color: Colors.black87,
            fontWeight: FontWeight.w600,
            fontSize: 17,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.shopping_cart_outlined,
                  color: Colors.black87,
                  size: 24,
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CartScreen()),
                ),
              ),
              Positioned(
                right: 8,
                top: 8,
                child: Consumer<CartProvider>(
                  builder: (context, cart, child) => cart.items.isNotEmpty
                      ? Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withOpacity(0.3),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            "${cart.items.length}",
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      : const SizedBox(),
                ),
              ),
            ],
          ),
        ],
      ),
      body: _isLoadingAvailability
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(
                    color: AppColors.primary,
                    strokeWidth: 3,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.bookLoadingAvailability,
                    style: GoogleFonts.poppins(
                      color: Colors.black54,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.bookQuickSelect,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildQuickSelectRow(),
                  const SizedBox(height: 12),
                  // 1. CALENDAR
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(16),
                    child: TableCalendar(
                      firstDay: DateTime.now(),
                      lastDay: _lastBookableDay,
                      focusedDay: _focusedDay,
                      // currentDay must be today — not _selectedDay.
                      // _selectedDay is tracked via selectedDayPredicate below.
                      currentDay: DateTime.now(),
                      selectedDayPredicate: (day) =>
                          isSameDay(_selectedDay, day),
                      calendarFormat: CalendarFormat.month,
                      startingDayOfWeek: StartingDayOfWeek.sunday,
                      enabledDayPredicate: _isDayAvailable,
                      availableGestures: AvailableGestures.horizontalSwipe,
                      headerStyle: HeaderStyle(
                        titleCentered: true,
                        formatButtonVisible: false,
                        titleTextStyle: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: Colors.black87,
                        ),
                        leftChevronIcon: const Icon(
                          Icons.chevron_left_rounded,
                          color: Colors.black87,
                          size: 28,
                        ),
                        rightChevronIcon: const Icon(
                          Icons.chevron_right_rounded,
                          color: Colors.black87,
                          size: 28,
                        ),
                      ),
                      daysOfWeekStyle: DaysOfWeekStyle(
                        weekdayStyle: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Colors.black54,
                        ),
                        weekendStyle: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Colors.black54,
                        ),
                      ),
                      // calendarStyle acts as a safety-net fallback; the
                      // calendarBuilders below fully own every cell type.
                      calendarStyle: CalendarStyle(
                        todayDecoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        todayTextStyle: GoogleFonts.poppins(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                        selectedDecoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        selectedTextStyle: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                        defaultTextStyle: GoogleFonts.poppins(
                          color: Colors.black87,
                          fontWeight: FontWeight.w500,
                        ),
                        weekendTextStyle: GoogleFonts.poppins(
                          color: Colors.black87,
                          fontWeight: FontWeight.w500,
                        ),
                        disabledTextStyle: GoogleFonts.poppins(
                          color: Colors.grey.shade400,
                        ),
                        outsideTextStyle: GoogleFonts.poppins(
                          color: Colors.grey.shade300,
                        ),
                      ),
                      calendarBuilders: CalendarBuilders(
                        // Enabled day in the visible month that is neither
                        // today nor selected — always available because
                        // enabledDayPredicate gates entry.
                        defaultBuilder: (context, day, focusedDay) =>
                            _buildCalendarDay(day: day, isAvailable: true),

                        // Today's cell — show availability dot if the
                        // provider works today.
                        todayBuilder: (context, day, focusedDay) =>
                            _buildCalendarDay(
                              day: day,
                              isAvailable: _isDayAvailable(day),
                              isToday: true,
                            ),

                        // Selected day — show selection ring AND the green dot
                        // so the user can still see it's an available day.
                        selectedBuilder: (context, day, focusedDay) =>
                            _buildCalendarDay(
                              day: day,
                              isAvailable: _isDayAvailable(day),
                              isSelected: true,
                            ),

                        // Disabled (provider off) days in the visible month.
                        disabledBuilder: (context, day, focusedDay) =>
                            _buildCalendarDay(day: day, isDisabled: true),

                        // Days from adjacent months — greyed out, no dot.
                        outsideBuilder: (context, day, focusedDay) =>
                            _buildCalendarDay(day: day, isOutside: true),
                      ),
                      onDaySelected: (selectedDay, focusedDay) {
                        _selectDay(selectedDay);
                      },
                      onDisabledDayTapped: (disabledDay) {
                        _showNextAvailableToast(disabledDay);
                      },
                      onPageChanged: (focusedDay) {
                        setState(() => _focusedDay = focusedDay);
                      },
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 2. SELECTED SERVICE CARD
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: imgUrl.isEmpty
                                  ? Container(
                                      height: 70,
                                      width: 70,
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withOpacity(
                                          0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Icon(
                                        Icons.image_outlined,
                                        size: 32,
                                        color: AppColors.primary.withOpacity(
                                          0.5,
                                        ),
                                      ),
                                    )
                                  : CachedNetworkImage(
                                      imageUrl: imgUrl,
                                      height: 70,
                                      width: 70,
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) => Container(
                                        color: Colors.grey.shade200,
                                        child: const Center(
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                      errorWidget: (c, u, e) => Container(
                                        color: AppColors.primary.withOpacity(
                                          0.1,
                                        ),
                                        child: Icon(
                                          Icons.image_outlined,
                                          size: 32,
                                          color: AppColors.primary.withOpacity(
                                            0.5,
                                          ),
                                        ),
                                      ),
                                    ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.service['title'],
                                    style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  if (!hasOptions)
                                    Text(
                                      isHourly
                                          ? "$basePrice ₾ ${l10n.serviceHourlyRate}  •  ${l10n.bookTotal}: $standardDisplayTotal ₾"
                                          : "${l10n.bookFixed}  •  $standardDisplayTotal ₾",
                                      style: GoogleFonts.poppins(
                                        color: AppColors.primary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (!hasOptions) ...[
                              if (isHourly)
                                Row(
                                  children: [
                                    GestureDetector(
                                      onTap: _decrementDuration,
                                      child: _buildQtyBtn(Icons.remove),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                      ),
                                      child: Text(
                                        "$_durationHours",
                                        style: GoogleFonts.poppins(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: _incrementDuration,
                                      child: _buildQtyBtn(
                                        Icons.add,
                                        isRed: true,
                                      ),
                                    ),
                                  ],
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    l10n.bookFixed,
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                            ],
                          ],
                        ),

                        if (hasOptions) ...[
                          const SizedBox(height: 16),
                          Divider(height: 1, color: Colors.grey.shade200),
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              l10n.bookSelectServiceOptions,
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...(widget.service['service_options'] as List).map((
                            opt,
                          ) {
                            bool isSelected = _selectedOptions.any(
                              (e) => e['name'] == opt['name'],
                            );
                            return AnimatedContainer(
                              duration: Motion.fast,
                              curve: Motion.curve,
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primary.withOpacity(0.05)
                                    : const Color(0xFFF8F9FA),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primary.withOpacity(0.3)
                                      : Colors.grey.shade300,
                                ),
                              ),
                              child: CheckboxListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                visualDensity: VisualDensity.compact,
                                title: Text(
                                  opt['name'],
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.black87,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      optionPriceText(l10n, opt as Map),
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    if (optionNote(opt) != null)
                                      Text(
                                        optionNote(opt)!,
                                        style: GoogleFonts.poppins(
                                          fontSize: 11.5,
                                          height: 1.35,
                                          color: Colors.black54,
                                        ),
                                      ),
                                  ],
                                ),
                                activeColor: AppColors.primary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                value: isSelected,
                                onChanged: (val) {
                                  setState(() {
                                    if (val == true) {
                                      _selectedOptions.add(opt);
                                    } else {
                                      _selectedOptions.removeWhere(
                                        (e) => e['name'] == opt['name'],
                                      );
                                    }
                                  });
                                },
                              ),
                            );
                          }),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 4. SERVICE TYPE
                  GestureDetector(
                    onTap: _showServiceTypeModal,
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.place_outlined,
                                color: AppColors.primary,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                l10n.bookServiceType,
                                style: GoogleFonts.poppins(
                                  color: Colors.black87,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Text(
                                _serviceTypeLabel(l10n),
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 20,
                                color: Colors.grey.shade400,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 5. SERVICE TIME
                  GestureDetector(
                    onTap: _showTimePickerSheet,
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.access_time_rounded,
                                color: AppColors.primary,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                l10n.bookServiceTime,
                                style: GoogleFonts.poppins(
                                  color: Colors.black87,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Text(
                                _selectedTime.format(context),
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 20,
                                color: Colors.grey.shade400,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  if (_needsAddress) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.location_on_outlined, color: AppColors.primary, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _addressController,
                              textInputAction: TextInputAction.done,
                              style: GoogleFonts.poppins(fontSize: 14, color: Colors.black87),
                              decoration: InputDecoration(
                                hintText: l10n.bookAddressHint,
                                hintStyle: GoogleFonts.poppins(color: Colors.grey[400], fontSize: 14),
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  // 6. COMMENT
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.comment_outlined,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _commentController,
                            maxLines: 2,
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: Colors.black87,
                            ),
                            decoration: InputDecoration(
                              hintText: l10n.bookAddInstructions,
                              hintStyle: GoogleFonts.poppins(
                                color: Colors.grey[400],
                                fontSize: 14,
                              ),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.primary,
                            size: 24,
                          ),
                          onPressed: _saveComment,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  // RELATED SERVICES (after the form, so it doesn't split the booking fields)
                  if (!_isLoadingRelated && _relatedServices.isNotEmpty) ...[
                    Text(
                      l10n.bookMoreServices,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _relatedServices.map((service) {
                          return _buildRelatedCard(service);
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  const SizedBox(height: 100),
                ],
              ),
            ),
      bottomSheet: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.bookTotal,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 2),
                    AnimatedCount(
                      value: standardDisplayTotal,
                      format: (v) => "${v.toStringAsFixed(2)} $currency",
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _addToCart,
                    style: chunky(ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                      shadowColor: AppColors.primary.withOpacity(0.3),
                      // Fix 3: remove internal padding so Row has room
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    )),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.shopping_cart_outlined,
                          size: 18,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            l10n.bookNow,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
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

  Widget _buildQtyBtn(IconData icon, {bool isRed = false}) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: isRed ? AppColors.primary : const Color(0xFFF8F9FA),
        shape: BoxShape.circle,
        border: Border.all(
          color: isRed ? AppColors.primary : Colors.grey.shade300,
        ),
      ),
      child: Icon(icon, size: 14, color: isRed ? Colors.white : Colors.black87),
    );
  }

  Widget _buildRelatedCard(dynamic service) {
    String imgUrl = _getSafeImage(service);
    String title = service['title'];
    String price = "${service['price']} ₾";

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BookServiceScreen(
              service: service,
              providerName: widget.providerName,
            ),
          ),
        );
      },
      child: Container(
        width: 150,
        margin: const EdgeInsets.only(right: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: imgUrl.isEmpty
                  ? Container(
                      height: 90,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.image_outlined,
                        size: 36,
                        color: AppColors.primary.withOpacity(0.5),
                      ),
                    )
                  : CachedNetworkImage(
                      imageUrl: imgUrl,
                      height: 90,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      placeholder: (context, url) =>
                          Container(color: Colors.grey.shade200),
                      errorWidget: (c, u, e) => Container(
                        color: AppColors.primary.withOpacity(0.1),
                        child: Icon(
                          Icons.image_outlined,
                          size: 36,
                          color: AppColors.primary.withOpacity(0.5),
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: Colors.black87,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              price,
              style: GoogleFonts.poppins(
                color: AppColors.primary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
