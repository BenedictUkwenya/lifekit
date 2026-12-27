import 'dart:convert';
import '../../../core/utils/tbilisi_time.dart';
import '../../../core/utils/booked_slots.dart';
import '../../../core/utils/service_option_text.dart';
import 'package:lifekit_frontend/core/widgets/chunky.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/widgets/skeleton.dart';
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

/// A provider who hasn't set working hours can still be asked for a time (the
/// listing says "send a request and they will confirm"), so every day is open
/// 09:00-18:00. Hours the provider did set are used as they are.
List<dynamic> weekOrDefault(List<dynamic> schedule) {
  if (schedule.isNotEmpty) return schedule;
  return [
    for (final day in const [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
    ])
      {'day_of_week': day, 'start_time': '09:00', 'end_time': '18:00', 'is_active': true},
  ];
}

class BookServiceScreen extends StatefulWidget {
  final dynamic service;
  final String providerName;
  final String? providerPic;

  /// Names of options already ticked on the service page.
  final Set<String> initialOptions;

  const BookServiceScreen({
    super.key,
    required this.service,
    required this.providerName,
    this.providerPic,
    this.initialOptions = const {},
  });

  @override
  State<BookServiceScreen> createState() => _BookServiceScreenState();
}

class _BookServiceScreenState extends State<BookServiceScreen> {
  final ApiService _apiService = ApiService();

  // --- UI STATE ---
  DateTime _focusedDay = tbilisiNow();
  DateTime? _selectedDay;
  TimeOfDay _selectedTime = const TimeOfDay(hour: 9, minute: 0);
  String _serviceType = "Default";
  final TextEditingController _commentController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  // Home and outdoor services happen somewhere specific; ask where.
  bool get _needsAddress => _serviceType == 'Home' || _serviceType == 'Outdoor';
  int _durationHours = 1;

  // True once the customer picks a time themselves (drives the step bar).
  bool _timePicked = false;

  // Customer service fee, from platform settings, for the summary note.
  double? _feePercent;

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
    _selectedDay = tbilisiNow();
    final options = widget.service['service_options'];
    if (options is List) {
      _selectedOptions.addAll(options
          .whereType<Map>()
          .where((o) => widget.initialOptions.contains('${o['name']}')));
    }
    _fetchRelatedServices();
    _fetchAvailability();
    _fetchBookingRules();
  }

  Future<void> _fetchBookingRules() async {
    try {
      final settings = await _apiService.getPlatformSettings();
      final days = int.tryParse('${settings['booking_horizon_days']}');
      final fee = double.tryParse('${settings['service_fee_percent']}');
      if (!mounted) return;
      setState(() {
        if (days != null && days > 0) _bookingHorizonDays = days;
        _feePercent = fee;
      });
    } catch (_) {
      // Fall back to the calendar's permissive range; the backend still rejects
      // a date beyond the horizon with a readable message.
    }
  }

  /// Last selectable day in the calendar. Until settings arrive the calendar
  /// stays open — the server is the source of truth either way.
  DateTime get _lastBookableDay {
    final now = tbilisiNow();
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
          final hours = jsonDecode(results[0].body)['schedule'] as List? ?? [];
          _weeklySchedule =
              results[0].statusCode == 200 ? weekOrDefault(hours) : hours;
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
          _settleTime();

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
      final now = tbilisiNow();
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
            _localeFmt('EEE, d MMM', nextAvailable),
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
                  _selectDay(nextAvailable);
                },
              ),
      ),
    );
  }

  void _selectDay(DateTime selectedDay) {
    setState(() {
      _selectedDay = selectedDay;
      _focusedDay = selectedDay;
      _settleTime();
    });
  }

  String? _validateSelection() {
    final l10n = AppLocalizations.of(context)!;
    if (_selectedDay == null) return l10n.bookSelectDate;
    // Never book the suggested 09:00 slot without the customer choosing it.
    if (!_timePicked) return l10n.bookPickTimeFirst;

    String dayName = DateFormat('EEEE').format(_selectedDay!);
    var scheduleDay = _weeklySchedule.firstWhere(
      (d) => d['day_of_week'] == dayName,
      orElse: () => null,
    );

    if (scheduleDay != null) {
      if (scheduleDay['is_active'] == false) {
        return AppLocalizations.of(context).hcOffDay;
      }

      String startStr = scheduleDay['start_time'] ?? "09:00";
      String endStr = scheduleDay['end_time'] ?? "17:00";

      int startH = int.parse(startStr.split(":")[0]);
      int endH = int.parse(endStr.split(":")[0]);

      debugPrint("Validating scheduleDay: $scheduleDay");

      if (_selectedTime.hour < startH || _selectedTime.hour >= endH) {
        return AppLocalizations.of(context).hcHours(startStr, endStr);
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
  void _incrementDuration() => setState(() {
        _durationHours++;
        // More hours may run into another booking: pick a time that still fits.
        _settleTime();
      });

  void _decrementDuration() {
    if (_durationHours > 1) {
      setState(() {
        _durationHours--;
        _settleTime();
      });
    }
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
      finalTitle = "$finalTitle (${AppLocalizations.of(context).bkHours(_durationHours)})";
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
                              setState(() {
                                _selectedTime = time;
                                _timePicked = true;
                              });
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
                              AppLocalizations.of(context).hcHours('${scheduleDay['start_time']}', '${scheduleDay['end_time']}'),
                              true,
                            );
                            return;
                          }
                        }

                        setState(() {
                          _timePicked = true;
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
    final now = tbilisiNow();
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
    final today = tbilisiNow();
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

  /// Whether a slot on the selected day is unbookable: already taken,
  /// blocked, or in the past (for today).
  bool _slotTaken(TimeOfDay t) {
    if (_selectedDay == null) return true;
    final now = tbilisiNow();
    final at = DateTime(_selectedDay!.year, _selectedDay!.month, _selectedDay!.day, t.hour, t.minute);
    if (at.isBefore(now.add(const Duration(minutes: 30)))) return true;
    final day = DateFormat('yyyy-MM-dd').format(_selectedDay!);
    final hourly = widget.service['pricing_type'] == 'hourly' && !_hasOptions;
    final start = t.hour * 60 + t.minute;
    // A 2-hour lesson can't start 30 minutes before closing. Only when the
    // provider set hours for this day; otherwise any time may be asked for.
    final closing = _workingHours()?.split('–').last;
    if (hourly && closing != null &&
        runsPastClosing(startMinutes: start, hours: _durationHours, endTime: closing)) {
      return true;
    }
    return overlapsBooked(
      _existingBookings,
      day: day,
      startMinutes: start,
      hours: hourly ? _durationHours : 1,
    );
  }

  /// After the day changes, keep the chosen time if it still works there,
  /// otherwise move to that day's first free slot.
  void _settleTime() {
    final slots = _buildTimeSlots();
    final keep = slots.any((s) =>
        s.hour == _selectedTime.hour && s.minute == _selectedTime.minute && !_slotTaken(s));
    if (keep) return;
    _timePicked = false;
    for (final s in slots) {
      if (!_slotTaken(s)) {
        _selectedTime = s;
        return;
      }
    }
  }

  String _localeFmt(String pattern, DateTime d) {
    final locale = AppLocalizations.of(context).localeName;
    try {
      return DateFormat(pattern, locale).format(d);
    } catch (_) {
      return DateFormat(pattern).format(d);
    }
  }

  String _timeText(TimeOfDay t) =>
      MaterialLocalizations.of(context).formatTimeOfDay(t, alwaysUse24HourFormat: true);

  String? _workingHours() {
    if (_selectedDay == null) return null;
    final name = DateFormat('EEEE').format(_selectedDay!);
    final row = _weeklySchedule.firstWhere(
      (d) => d is Map && d['day_of_week'] == name,
      orElse: () => null,
    );
    if (row == null || row['is_active'] != true) return null;
    String hm(dynamic v) {
      final s = '${v ?? ''}';
      return s.length >= 5 ? s.substring(0, 5) : s;
    }
    return '${hm(row['start_time'] ?? '09:00')}–${hm(row['end_time'] ?? '17:00')}';
  }

  bool get _hasOptions =>
      widget.service['service_options'] is List &&
      (widget.service['service_options'] as List).isNotEmpty;

  bool get _detailsDone =>
      (!_hasOptions || _selectedOptions.isNotEmpty) &&
      (!_needsAddress || _addressController.text.trim().isNotEmpty);

  BoxDecoration get _cardDeco => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.045),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final String pricingType = widget.service['pricing_type'] ?? 'fixed';
    final bool isHourly = pricingType == 'hourly';
    final double basePrice = double.tryParse('${widget.service['price']}') ?? 0.0;
    final cart = Provider.of<CartProvider>(context);
    const String currency = '₾';

    final double total = cart.calculateServiceTotal(
      basePrice: basePrice,
      isHourly: isHourly,
      durationHours: _durationHours,
      selectedOptions: _selectedOptions,
    );

    var i = 0;
    return Scaffold(
      backgroundColor: const Color(0xFFF7F5F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F5F6),
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87, size: 20),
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
          Consumer<CartProvider>(
            builder: (context, cart, _) => IconButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CartScreen()),
              ),
              icon: Badge(
                isLabelVisible: cart.items.isNotEmpty,
                backgroundColor: AppColors.primary,
                label: Text('${cart.items.length}'),
                child: const Icon(Icons.shopping_cart_outlined, color: Colors.black87),
              ),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: _isLoadingAvailability
          ? Shimmer(
              child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(children: const [
                  SkeletonBox(height: 96, radius: 20),
                  SizedBox(height: 18),
                  SkeletonBox(height: 44, radius: 22),
                  SizedBox(height: 18),
                  SkeletonBox(height: 320, radius: 20),
                  SizedBox(height: 18),
                  SkeletonBox(height: 60, radius: 20),
                ]),
              ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _serviceHeader(l10n, isHourly, basePrice).fadeSlideIn(index: i++),
                  const SizedBox(height: 16),
                  _progress(l10n).fadeSlideIn(index: i++),
                  const SizedBox(height: 22),

                  // 1. DATE
                  _stepTitle(1, l10n.bkStepDate,
                      sub: _selectedDay == null ? null : _localeFmt('EEEE, d MMMM', _selectedDay!)),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _buildQuickSelectRow(),
                    const SizedBox(height: 12),
                    Container(
                      decoration: _cardDeco,
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                      child: _calendar(),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 10, left: 4),
                      child: Row(children: [
                        _legendDot(const Color(0xFF10B981)),
                        Text(l10n.bkLegendOpen,
                            style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey[600])),
                        const SizedBox(width: 14),
                        _legendDot(Colors.grey.shade300),
                        Text(l10n.bkLegendClosed,
                            style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey[600])),
                      ]),
                    ),
                  ]).fadeSlideIn(index: i++),
                  const SizedBox(height: 26),

                  // 2. TIME
                  _stepTitle(2, l10n.bkPickTime,
                      sub: _workingHours() == null ? null : l10n.bkWorkingHours(_workingHours()!)),
                  _timeSlots(l10n).fadeSlideIn(index: i++),
                  const SizedBox(height: 26),

                  // 3. DETAILS
                  _stepTitle(3, l10n.bkStepDetails),
                  Column(children: [
                    _whatCard(l10n, isHourly, basePrice, currency),
                    const SizedBox(height: 12),
                    _rowCard(
                      icon: Icons.place_outlined,
                      label: l10n.bookServiceType,
                      value: _serviceTypeLabel(l10n),
                      onTap: _showServiceTypeModal,
                    ),
                    AnimatedSize(
                      duration: Motion.medium,
                      curve: Motion.curve,
                      child: _needsAddress
                          ? Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: _inputCard(
                                icon: Icons.location_on_outlined,
                                controller: _addressController,
                                hint: l10n.bookAddressHint,
                                onChanged: (_) => setState(() {}),
                              ),
                            )
                          : const SizedBox(width: double.infinity),
                    ),
                    const SizedBox(height: 12),
                    _inputCard(
                      icon: Icons.edit_note_rounded,
                      controller: _commentController,
                      hint: l10n.bookAddInstructions,
                      maxLines: 3,
                    ),
                  ]).fadeSlideIn(index: i++),
                  const SizedBox(height: 26),

                  // SUMMARY + WHAT NEXT
                  _summary(l10n, total, isHourly, currency).fadeSlideIn(index: i++),
                  const SizedBox(height: 16),
                  _whatNext(l10n).fadeSlideIn(index: i++),

                  if (!_isLoadingRelated && _relatedServices.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    Text(
                      l10n.bookMoreServices,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      child: Row(
                        children: [
                          for (var k = 0; k < _relatedServices.length; k++)
                            _buildRelatedCard(_relatedServices[k]).cascadeIn(k),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 120),
                ],
              ),
            ),
      bottomSheet: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedSwitcher(
                      duration: Motion.fast,
                      child: Text(
                        _selectedDay == null
                            ? l10n.bookTotal
                            : '${_localeFmt('EEE d MMM', _selectedDay!)} · ${_timePicked ? _timeText(_selectedTime) : l10n.bookSelectTime}',
                        key: ValueKey('$_selectedDay$_selectedTime$_timePicked'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ),
                    AnimatedCount(
                      value: total,
                      format: (v) => '${v.toStringAsFixed(2)} $currency',
                      style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: _addToCart,
                  style: chunky(ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                  )),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.bookNow,
                        style: GoogleFonts.poppins(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded, size: 19, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _legendDot(Color c) => Container(
        width: 8,
        height: 8,
        margin: const EdgeInsets.only(right: 6),
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      );

  Widget _serviceHeader(AppLocalizations l10n, bool isHourly, double basePrice) {
    final img = _getSafeImage(widget.service);
    final pic = widget.providerPic ?? '';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _cardDeco,
      child: Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            width: 76,
            height: 76,
            child: img.isEmpty
                ? Container(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    child: Icon(Icons.auto_awesome_rounded,
                        color: AppColors.primary.withValues(alpha: 0.5)),
                  )
                : CachedNetworkImage(
                    imageUrl: img,
                    fit: BoxFit.cover,
                    errorWidget: (_, _, _) => Container(color: Colors.grey.shade200),
                  ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              '${widget.service['title'] ?? ''}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700, height: 1.3),
            ),
            const SizedBox(height: 6),
            Row(children: [
              CircleAvatar(
                radius: 10,
                backgroundColor: const Color(0xFFEDEDF0),
                backgroundImage: pic.isNotEmpty ? CachedNetworkImageProvider(pic) : null,
                child: pic.isEmpty
                    ? const Icon(Icons.person, size: 12, color: Colors.grey)
                    : null,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.bkWithProvider(widget.providerName),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.grey[700]),
                ),
              ),
            ]),
            if (!_hasOptions && basePrice > 0) ...[
              const SizedBox(height: 6),
              Text(
                isHourly
                    ? '${basePrice.toStringAsFixed(basePrice % 1 == 0 ? 0 : 2)} ₾ ${l10n.serviceHourlyRate}'
                    : '${basePrice.toStringAsFixed(basePrice % 1 == 0 ? 0 : 2)} ₾ · ${l10n.bookFixed}',
                style: GoogleFonts.poppins(
                    fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary),
              ),
            ],
          ]),
        ),
      ]),
    );
  }

  Widget _progress(AppLocalizations l10n) {
    final done = [_selectedDay != null, _timePicked, _detailsDone];
    final labels = [l10n.bkStepDate, l10n.bkStepTime, l10n.bkStepDetails];
    return Row(
      children: [
        for (var k = 0; k < 3; k++) ...[
          Expanded(
            child: Row(children: [
              AnimatedContainer(
                duration: Motion.medium,
                curve: Motion.curve,
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: done[k] ? AppColors.primary : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: done[k] ? AppColors.primary : Colors.grey.shade300,
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: AnimatedSwitcher(
                    duration: Motion.fast,
                    transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                    child: done[k]
                        ? const Icon(Icons.check_rounded,
                            key: ValueKey('y'), size: 15, color: Colors.white)
                        : Text('${k + 1}',
                            key: const ValueKey('n'),
                            style: GoogleFonts.poppins(
                                fontSize: 12, fontWeight: FontWeight.w700, color: Colors.grey[600])),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  labels[k],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: done[k] ? FontWeight.w700 : FontWeight.w500,
                    color: done[k] ? AppColors.textDark : Colors.grey[600],
                  ),
                ),
              ),
              if (k < 2)
                Expanded(
                  child: Container(
                    height: 2,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(1),
                      color: Colors.grey.shade300,
                    ),
                    alignment: Alignment.centerLeft,
                    child: AnimatedFractionallySizedBox(
                      duration: Motion.slow,
                      curve: Motion.curve,
                      widthFactor: done[k] ? 1 : 0,
                      child: Container(color: AppColors.primary),
                    ),
                  ),
                ),
            ]),
          ),
        ],
      ],
    );
  }

  Widget _stepTitle(int n, String title, {String? sub}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Center(
              child: Text('$n',
                  style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.primary)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: GoogleFonts.poppins(
                      fontSize: 16.5, fontWeight: FontWeight.w700, color: AppColors.textDark)),
              if (sub != null)
                AnimatedSwitcher(
                  duration: Motion.fast,
                  child: Text(sub,
                      key: ValueKey(sub),
                      style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600])),
                ),
            ]),
          ),
        ]),
      );

  Widget _calendar() {
    return TableCalendar(
      firstDay: tbilisiNow(),
      lastDay: _lastBookableDay,
      focusedDay: _focusedDay,
      // currentDay must be today — not _selectedDay.
      currentDay: tbilisiNow(),
      locale: AppLocalizations.of(context).localeName,
      selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
      calendarFormat: CalendarFormat.month,
      startingDayOfWeek: StartingDayOfWeek.monday,
      enabledDayPredicate: _isDayAvailable,
      availableGestures: AvailableGestures.horizontalSwipe,
      rowHeight: 48,
      headerStyle: HeaderStyle(
        titleCentered: true,
        formatButtonVisible: false,
        titleTextStyle: GoogleFonts.poppins(
          fontWeight: FontWeight.w700,
          fontSize: 15,
          color: Colors.black87,
        ),
        leftChevronIcon: const Icon(Icons.chevron_left_rounded, color: Colors.black87, size: 26),
        rightChevronIcon: const Icon(Icons.chevron_right_rounded, color: Colors.black87, size: 26),
      ),
      daysOfWeekStyle: DaysOfWeekStyle(
        weekdayStyle: GoogleFonts.poppins(
            fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.black45),
        weekendStyle: GoogleFonts.poppins(
            fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.black45),
      ),
      calendarBuilders: CalendarBuilders(
        defaultBuilder: (context, day, focusedDay) =>
            _buildCalendarDay(day: day, isAvailable: true),
        todayBuilder: (context, day, focusedDay) => _buildCalendarDay(
          day: day,
          isAvailable: _isDayAvailable(day),
          isToday: true,
        ),
        selectedBuilder: (context, day, focusedDay) => _buildCalendarDay(
          day: day,
          isAvailable: _isDayAvailable(day),
          isSelected: true,
        ),
        disabledBuilder: (context, day, focusedDay) =>
            _buildCalendarDay(day: day, isDisabled: true),
        outsideBuilder: (context, day, focusedDay) =>
            _buildCalendarDay(day: day, isOutside: true),
      ),
      onDaySelected: (selectedDay, focusedDay) {
        HapticFeedback.selectionClick();
        _selectDay(selectedDay);
      },
      onDisabledDayTapped: _showNextAvailableToast,
      onPageChanged: (focusedDay) => setState(() => _focusedDay = focusedDay),
    );
  }

  Widget _timeSlots(AppLocalizations l10n) {
    final slots = _buildTimeSlots();
    final free = slots.where((s) => !_slotTaken(s)).length;
    if (_selectedDay == null || slots.isEmpty || _workingHours() == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: _cardDeco,
        child: Row(children: [
          Icon(Icons.schedule_rounded, color: Colors.grey[400]),
          const SizedBox(width: 12),
          Expanded(
            child: Text(l10n.bookNoTimeSlots,
                style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[700])),
          ),
          TextButton(
            onPressed: _showTimePickerSheet,
            child: Text(l10n.bkOtherTime,
                style: GoogleFonts.poppins(color: AppColors.primary, fontWeight: FontWeight.w600)),
          ),
        ]),
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: _cardDeco,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.bolt_rounded, size: 16, color: free > 0 ? const Color(0xFF10B981) : Colors.grey),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              free > 0 ? l10n.bkSlotsFree(free) : l10n.bkDayFull,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: free > 0 ? const Color(0xFF047857) : Colors.grey[700],
              ),
            ),
          ),
          GestureDetector(
            onTap: _showTimePickerSheet,
            child: Text(l10n.bkOtherTime,
                style: GoogleFonts.poppins(
                    fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
          ),
        ]),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var k = 0; k < slots.length; k++) _slotChip(slots[k], k),
          ],
        ),
      ]),
    );
  }

  Widget _slotChip(TimeOfDay t, int k) {
    final taken = _slotTaken(t);
    final on = _timePicked && t.hour == _selectedTime.hour && t.minute == _selectedTime.minute;
    return Pressable(
      onTap: taken
          ? null
          : () => setState(() {
                _selectedTime = t;
                _timePicked = true;
              }),
      child: AnimatedContainer(
        duration: Motion.fast,
        curve: Motion.curve,
        width: 74,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: on
              ? AppColors.primary
              : taken
                  ? const Color(0xFFF3F3F5)
                  : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: on
                ? AppColors.primary
                : taken
                    ? Colors.transparent
                    : Colors.grey.shade300,
          ),
          boxShadow: on
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: Text(
            _timeText(t),
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: on ? FontWeight.w700 : FontWeight.w600,
              color: on
                  ? Colors.white
                  : taken
                      ? Colors.grey[400]
                      : Colors.black87,
              decoration: taken ? TextDecoration.lineThrough : null,
            ),
          ),
        ),
      ),
    ).animate(delay: Duration(milliseconds: 18 * k.clamp(0, 20)))
        .fadeIn(duration: 220.ms)
        .scaleXY(begin: 0.9, end: 1, duration: 260.ms, curve: Curves.easeOut);
  }

  Widget _whatCard(AppLocalizations l10n, bool isHourly, double basePrice, String currency) {
    if (_hasOptions) {
      final opts = (widget.service['service_options'] as List).whereType<Map>().toList();
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: _cardDeco,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(l10n.bookSelectServiceOptions,
                  style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700)),
            ),
            AnimatedSwitcher(
              duration: Motion.fast,
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: _selectedOptions.isEmpty
                  ? const SizedBox.shrink()
                  : Container(
                      key: ValueKey(_selectedOptions.length),
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(l10n.bkSelectedCount(_selectedOptions.length),
                          style: GoogleFonts.poppins(
                              fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
                    ),
            ),
          ]),
          const SizedBox(height: 10),
          for (final opt in opts) _optionTile(l10n, opt),
        ]),
      );
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDeco,
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(isHourly ? Icons.timer_outlined : Icons.sell_outlined,
              color: AppColors.primary, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(isHourly ? l10n.bkDuration : l10n.bookFixed,
                style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700)),
            Text(
              isHourly
                  ? '${basePrice.toStringAsFixed(basePrice % 1 == 0 ? 0 : 2)} $currency ${l10n.serviceHourlyRate}'
                  : '${basePrice.toStringAsFixed(basePrice % 1 == 0 ? 0 : 2)} $currency',
              style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.grey[600]),
            ),
          ]),
        ),
        if (isHourly)
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F5F6),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(children: [
              Pressable(onTap: _decrementDuration, child: _buildQtyBtn(Icons.remove)),
              SizedBox(
                width: 64,
                child: AnimatedSwitcher(
                  duration: Motion.fast,
                  transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                  child: Text(
                    l10n.bkHours(_durationHours),
                    key: ValueKey(_durationHours),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
              ),
              Pressable(onTap: _incrementDuration, child: _buildQtyBtn(Icons.add, isRed: true)),
            ]),
          ),
      ]),
    );
  }

  Widget _optionTile(AppLocalizations l10n, Map opt) {
    final on = _selectedOptions.any((e) => e['name'] == opt['name']);
    final note = optionNote(opt);
    return Pressable(
      pressedScale: 0.98,
      onTap: () => setState(() {
        if (on) {
          _selectedOptions.removeWhere((e) => e['name'] == opt['name']);
        } else {
          _selectedOptions.add(opt);
        }
      }),
      child: AnimatedContainer(
        duration: Motion.fast,
        curve: Motion.curve,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: on ? AppColors.primary.withValues(alpha: 0.06) : const Color(0xFFF9F8F9),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: on ? AppColors.primary : Colors.grey.shade200,
            width: on ? 1.5 : 1,
          ),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AnimatedContainer(
            duration: Motion.fast,
            width: 22,
            height: 22,
            margin: const EdgeInsets.only(top: 1),
            decoration: BoxDecoration(
              color: on ? AppColors.primary : Colors.white,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: on ? AppColors.primary : Colors.grey.shade400, width: 1.5),
            ),
            child: on
                ? const Icon(Icons.check_rounded, size: 15, color: Colors.white).popIn()
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${opt['name'] ?? ''}',
                  style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600)),
              if (note != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(note,
                      style: GoogleFonts.poppins(
                          fontSize: 11.5, height: 1.35, color: Colors.black54)),
                ),
            ]),
          ),
          const SizedBox(width: 8),
          Text(
            optionPriceText(l10n, opt),
            style: GoogleFonts.poppins(
                fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.primary),
          ),
        ]),
      ),
    );
  }

  Widget _rowCard({
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return Pressable(
      onTap: onTap,
      pressedScale: 0.98,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: _cardDeco,
        child: Row(children: [
          Icon(icon, color: AppColors.primary, size: 21),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label,
                style: GoogleFonts.poppins(
                    fontSize: 14, fontWeight: FontWeight.w500, color: Colors.black87)),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(value,
                textAlign: TextAlign.end,
                style: GoogleFonts.poppins(
                    fontSize: 14, fontWeight: FontWeight.w700, color: Colors.black87)),
          ),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400),
        ]),
      ),
    );
  }

  Widget _inputCard({
    required IconData icon,
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
    ValueChanged<String>? onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: _cardDeco,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Icon(icon, color: AppColors.primary, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TextField(
            controller: controller,
            minLines: 1,
            maxLines: maxLines,
            onChanged: onChanged,
            textInputAction: maxLines == 1 ? TextInputAction.done : TextInputAction.newline,
            style: GoogleFonts.poppins(fontSize: 14, color: Colors.black87),
            decoration: InputDecoration(
              isDense: true,
              hintText: hint,
              hintStyle: GoogleFonts.poppins(color: Colors.grey[400], fontSize: 14),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 4),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _summary(AppLocalizations l10n, double total, bool isHourly, String currency) {
    final rows = <(IconData, String, String)>[
      (
        Icons.event_rounded,
        l10n.bkSummaryWhen,
        _selectedDay == null
            ? '—'
            : '${_localeFmt('EEE, d MMM', _selectedDay!)} · ${_timePicked ? _timeText(_selectedTime) : l10n.bookSelectTime}',
      ),
      (
        Icons.design_services_outlined,
        l10n.bkSummaryWhat,
        _hasOptions
            ? (_selectedOptions.isEmpty
                ? l10n.bookSelectAtLeastOneOption
                : _selectedOptions.map((o) => '${o['name']}').join(', '))
            : isHourly
                ? '${widget.service['title']} · ${l10n.bkHours(_durationHours)}'
                : '${widget.service['title']}',
      ),
      (
        Icons.place_outlined,
        l10n.bkSummaryWhere,
        _needsAddress && _addressController.text.trim().isNotEmpty
            ? '${_serviceTypeLabel(l10n)} · ${_addressController.text.trim()}'
            : _serviceTypeLabel(l10n),
      ),
    ];
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primaryBright],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.28),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.receipt_long_rounded, color: Colors.white, size: 20),
          const SizedBox(width: 8),
          Text(l10n.bkSummaryTitle,
              style: GoogleFonts.poppins(
                  color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 12),
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(r.$1, size: 16, color: Colors.white70),
              const SizedBox(width: 10),
              SizedBox(
                width: 64,
                child: Text(r.$2,
                    style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.white70)),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: Motion.fast,
                  child: Text(
                    r.$3,
                    key: ValueKey(r.$3),
                    style: GoogleFonts.poppins(
                        fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                ),
              ),
            ]),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Divider(height: 1, color: Colors.white.withValues(alpha: 0.25)),
        ),
        Row(children: [
          Text(l10n.bookTotal,
              style: GoogleFonts.poppins(
                  fontSize: 14, color: Colors.white, fontWeight: FontWeight.w600)),
          const Spacer(),
          AnimatedCount(
            value: total,
            format: (v) => '${v.toStringAsFixed(2)} $currency',
            style: GoogleFonts.poppins(
                fontSize: 20, color: Colors.white, fontWeight: FontWeight.w800),
          ),
        ]),
        const SizedBox(height: 4),
        Text(
          _feePercent != null && _feePercent! > 0
              ? l10n.bkFeeNote(_feePercent!.toStringAsFixed(_feePercent! % 1 == 0 ? 0 : 1))
              : l10n.cartFeeAtCheckout,
          style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.white70, height: 1.4),
        ),
      ]),
    );
  }

  Widget _whatNext(AppLocalizations l10n) {
    final steps = <(IconData, String)>[
      (Icons.shopping_cart_checkout_rounded, l10n.bkNext1),
      (Icons.verified_outlined, l10n.bkNext2(widget.providerName)),
      (Icons.handshake_outlined, l10n.bkNext3(widget.providerName)),
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDeco,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l10n.bkNextTitle,
            style: GoogleFonts.poppins(fontSize: 14.5, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        for (var k = 0; k < steps.length; k++)
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Column(children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.09),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(steps[k].$1, size: 16, color: AppColors.primary),
                ).popIn(delay: Duration(milliseconds: 120 * k)),
                if (k < steps.length - 1)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      color: AppColors.primary.withValues(alpha: 0.15),
                    ),
                  ),
              ]),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: 5, bottom: k < steps.length - 1 ? 14 : 0),
                  child: Text(steps[k].$2,
                      style: GoogleFonts.poppins(
                          fontSize: 13, height: 1.4, color: Colors.grey[800])),
                ),
              ),
            ]),
          ),
      ]),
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
              providerPic: widget.providerPic,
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
