import '../../profile/screens/verification_center_screen.dart';
import 'dart:io';
import 'package:lifekit_frontend/core/widgets/chunky.dart';
import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/utils/error_handler.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/store_rules.dart';
import 'subscription_plans_screen.dart';

class EditServiceScreen extends StatefulWidget {
  final dynamic service;
  const EditServiceScreen({super.key, required this.service});

  @override
  State<EditServiceScreen> createState() => _EditServiceScreenState();
}

class _EditServiceScreenState extends State<EditServiceScreen> {
  final ApiService _apiService = ApiService();

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _basePriceController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();

  final List<File> _newImages = [];
  final List<String> _existingImages = [];
  int _currentImageIndex = 0;

  String _serviceLocation = 'Home Service (HS)';
  String _pricingType = 'fixed';
  bool _isVisible = true;
  bool _isSkillSwapAvailable = true;
  bool _isLoading = false;

  // Edit limit enforcement
  // Edits allowed on a live listing, from the admin setting
  // service_edit_limit (0 = no limit). Edits still wait for review.
  int _maxEdits = 0;
  int get _editCount => (widget.service['edit_count'] as num?)?.toInt() ?? 0;
  bool get _isLocked => _maxEdits > 0 && _editCount >= _maxEdits;

  List<String> _locationOptions = [];
  bool _isStandalone = false;
  List<Map<String, dynamic>> _serviceOptions = [];
  List<dynamic> _availableSubTasks = [];

  final List<Map<String, dynamic>> _weeklySchedule = [
    {'day': 'Monday', 'active': false, 'start': '09:00', 'end': '17:00'},
    {'day': 'Tuesday', 'active': false, 'start': '09:00', 'end': '17:00'},
    {'day': 'Wednesday', 'active': false, 'start': '09:00', 'end': '17:00'},
    {'day': 'Thursday', 'active': false, 'start': '09:00', 'end': '17:00'},
    {'day': 'Friday', 'active': false, 'start': '09:00', 'end': '17:00'},
    {'day': 'Saturday', 'active': false, 'start': '10:00', 'end': '15:00'},
    {'day': 'Sunday', 'active': false, 'start': '10:00', 'end': '15:00'},
  ];

  @override
  void initState() {
    super.initState();
    _initializeData();
    _apiService.getPlatformSettings().then((s) {
      final limit = (s['service_edit_limit'] as num?)?.toInt() ?? 0;
      if (mounted && limit != _maxEdits) setState(() => _maxEdits = limit);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _titleController.dispose();
    _basePriceController.dispose();
    _descController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _initializeData() async {
    setState(() => _isLoading = true);
    _titleController.text = widget.service['title'] ?? '';
    _descController.text = widget.service['description'] ?? '';
    _locationController.text = widget.service['location_text'] ?? '';
    _serviceLocation = widget.service['service_type'] ?? 'Home Service (HS)';
    _pricingType = widget.service['pricing_type'] ?? 'fixed';
    _isSkillSwapAvailable = widget.service['is_skill_swap_available'] ?? true;
    if (widget.service['price'] != null) {
      _basePriceController.text = widget.service['price'].toString();
    }
    if (widget.service['image_urls'] != null) {
      for (var img in widget.service['image_urls']) {
        if (img is String) _existingImages.add(img);
      }
    }
    if (widget.service['service_options'] != null &&
        (widget.service['service_options'] as List).isNotEmpty) {
      _serviceOptions = List<Map<String, dynamic>>.from(
        (widget.service['service_options'] as List).map(
          (x) => Map<String, dynamic>.from(x),
        ),
      );
    }
    if (widget.service['category_id'] != null) {
      await _fetchCategoryConfig(widget.service['category_id']);
    }
    await _fetchLiveSchedule();
    setState(() => _isLoading = false);
  }

  Future<void> _fetchCategoryConfig(String catId) async {
    try {
      final cats = await _apiService.getCategories();
      var category = cats.firstWhere(
        (c) => c['id'] == catId,
        orElse: () => null,
      );
      if (category != null) {
        if (category['location_options'] != null) {
          setState(() {
            _locationOptions = List<String>.from(category['location_options']);
            if (!_locationOptions.contains(_serviceLocation) &&
                _locationOptions.isNotEmpty) {
              _serviceLocation = _locationOptions[0];
            }
          });
        }
        // Every main category is one listing with priced services
        // (brief, Dec 2026); its sub-categories are the suggestions.
        final subs = await _apiService.getSubCategories(catId);
        if (!mounted) return;
        setState(() {
          _isStandalone = true;
          _availableSubTasks = subs;
          _prepareOptions();
          // An older single-price listing becomes its first service.
          final oldPrice = double.tryParse('${widget.service['price'] ?? ''}') ?? 0;
          if (_serviceOptions.isEmpty && oldPrice > 0) {
            _serviceOptions.add(_newOption(
              name: _titleController.text.trim(),
              price: oldPrice,
              unit: _pricingType == 'hourly' ? 'hour' : 'service',
            ));
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _fetchLiveSchedule() async {
    try {
      String? token = await _apiService.storage.read(key: 'jwt_token');
      String providerId = widget.service['provider_id'];
      final response = await http.get(
        Uri.parse('${_apiService.baseUrl}/users/schedule/$providerId'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        List<dynamic> savedSchedule = data['schedule'] ?? [];
        if (savedSchedule.isNotEmpty) {
          for (var dbDay in savedSchedule) {
            var localDay = _weeklySchedule.firstWhere(
              (d) => d['day'] == dbDay['day_of_week'],
              orElse: () => {},
            );
            if (localDay.isNotEmpty) {
              // The database stores "09:00:00"; the picker and rows use "09:00".
              String hm(dynamic t, String fallback) {
                final s = '${t ?? ''}';
                return RegExp(r'^\d{1,2}:\d{2}').hasMatch(s) ? s.substring(0, s.indexOf(':') + 3).padLeft(5, '0') : fallback;
              }
              localDay['active'] = dbDay['is_active'] == true;
              localDay['start'] = hm(dbDay['start_time'], localDay['start']);
              localDay['end'] = hm(dbDay['end_time'], localDay['end']);
            }
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _pickImage() async {
    final XFile? image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280,
      imageQuality: 75,
    );
    if (image != null) setState(() => _newImages.add(File(image.path)));
  }

  void _removeExistingImage(int index) => setState(() {
    _existingImages.removeAt(index);
    _currentImageIndex = 0;
  });

  void _removeNewImage(int index) => setState(() {
    _newImages.removeAt(index);
    _currentImageIndex = 0;
  });

  Future<void> _selectTime(int index, bool isStart) async {
    if (!_weeklySchedule[index]['active']) return;
    final parts =
        (isStart
                ? _weeklySchedule[index]['start']
                : _weeklySchedule[index]['end'])
            .split(':');
    _showIOSTimePicker(
      initialHour: int.parse(parts[0]),
      initialMinute: int.parse(parts[1]),
      onTimeSelected: (h, m) => setState(() {
        final t =
            '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
        if (isStart) {
          _weeklySchedule[index]['start'] = t;
        } else {
          _weeklySchedule[index]['end'] = t;
        }
      }),
    );
  }

  void _showIOSTimePicker({
    required int initialHour,
    required int initialMinute,
    required Function(int, int) onTimeSelected,
  }) {
    int tempH = initialHour, tempM = initialMinute;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        height: 320,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // drag handle
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 12),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      AppLocalizations.of(context).cancel,
                      style: GoogleFonts.poppins(
                        color: Colors.black54,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  Text(
                    AppLocalizations.of(context).bookSelectTime,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      onTimeSelected(tempH, tempM);
                      Navigator.pop(context);
                    },
                    child: Text(
                      AppLocalizations.of(context).done,
                      style: GoogleFonts.poppins(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: CupertinoPicker(
                      scrollController: FixedExtentScrollController(
                        initialItem: tempH,
                      ),
                      itemExtent: 40,
                      onSelectedItemChanged: (i) => tempH = i,
                      children: List.generate(
                        24,
                        (i) => Center(
                          child: Text(
                            i.toString().padLeft(2, '0'),
                            style: GoogleFonts.poppins(
                              fontSize: 22,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Text(
                    ':',
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Expanded(
                    child: CupertinoPicker(
                      scrollController: FixedExtentScrollController(
                        initialItem: tempM,
                      ),
                      itemExtent: 40,
                      onSelectedItemChanged: (i) => tempM = i,
                      children: List.generate(
                        60,
                        (i) => Center(
                          child: Text(
                            i.toString().padLeft(2, '0'),
                            style: GoogleFonts.poppins(
                              fontSize: 22,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveService() async {
    if (_titleController.text.trim().isEmpty) {
      _showSnackBar(AppLocalizations.of(context).esTitleRequired, isError: true);
      return;
    }
    if (_isStandalone) {
      final problem = _servicesError(publishing: _isVisible);
      if (problem != null) {
        _showSnackBar(problem, isError: true);
        return;
      }
    }
    if (!_isSkillSwapAvailable) {
      final keepOff = await _confirmSkillSwapOff();
      if (keepOff == null) return;
      if (!keepOff) {
        setState(() => _isSkillSwapAvailable = true);
        return;
      }
    }
    setState(() => _isLoading = true);
    try {
      List<String> finalImageUrls = [..._existingImages];
      for (var file in _newImages) {
        finalImageUrls.add(await _apiService.uploadServiceImage(file));
      }
      double finalPrice = 0.0;
      final options = _isStandalone ? _optionsForSave : <Map<String, dynamic>>[];
      if (options.isNotEmpty) {
        // The card shows "from" the cheapest service (the server agrees).
        final priced = options.map((e) => e['price'] as double).where((p) => p > 0);
        finalPrice = priced.isEmpty ? 0.0 : priced.reduce((a, b) => a < b ? a : b);
      } else {
        finalPrice = double.tryParse(_basePriceController.text) ?? 0.0;
      }
      final pricingType = options.isNotEmpty
          ? (options.every((o) => o['unit'] == 'hour') ? 'hourly' : 'fixed')
          : _pricingType;
      final result = await _apiService.updateService(widget.service['id'], {
        'title': _titleController.text,
        'description': _descController.text,
        'price': finalPrice,
        'service_type': _serviceLocation,
        'location_text': _locationController.text,
        'pricing_type': pricingType,
        'image_urls': finalImageUrls,
        'status': _isVisible ? 'active' : 'draft',
        'availability': _weeklySchedule,
        'service_options': options,
        'is_skill_swap_available': _isSkillSwapAvailable,
      });
      if (!mounted) return;
      if (result['publish_blocked'] == true) {
        final l10n = AppLocalizations.of(context);
        final go = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(l10n.checksPublishBlockedTitle),
            content: Text(l10n.checksPublishBlockedBody),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.checksLater)),
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.checksVerifyNow)),
            ],
          ),
        );
        if (!mounted) return;
        Navigator.pop(context, true);
        if (go == true) VerificationCenterScreen.open(context, provider: true);
        return;
      }
      Navigator.pop(context, true);
      _showSnackBar(
        result['pending_review'] == true
            ? AppLocalizations.of(context).listingSentForReview
            : AppLocalizations.of(context).esUpdated,
        isError: false,
      );
    } catch (e) {
      if (mounted) _showSnackBar(appErrorMessage(context, e), isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String msg, {required bool isError}) {
    if (!mounted) return;
    isError ? AppToast.error(context, msg) : AppToast.success(context, msg);
  }

  // ═══════════════════════════════════════════
  // AI AUTOFILL
  // ═══════════════════════════════════════════

  void _showAiDialog() {
    final promptController = TextEditingController();
    bool isGenerating = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          Future<void> generate() async {
            final prompt = promptController.text.trim();
            if (prompt.isEmpty) return;
            setSheetState(() => isGenerating = true);
            try {
              final response = await _apiService.generateServiceWithAI(prompt);
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              setState(() {
                _titleController.text = (response['title'] ?? '').toString();
                _descController.text = (response['description'] ?? '')
                    .toString();
                _basePriceController.text = (response['price'] ?? '')
                    .toString();
                final aiPrice = double.tryParse('${response['price'] ?? ''}') ?? 0;
                if (_isStandalone && _serviceOptions.isEmpty && aiPrice > 0) {
                  _serviceOptions.add(_newOption(name: _titleController.text.trim(), price: aiPrice));
                }
              });
              _showSnackBar(
                AppLocalizations.of(context).aiAutofillDone,
                isError: false,
              );
            } catch (e) {
              if (e is UpgradeRequiredException) {
                if (!ctx.mounted || !mounted) return;
                Navigator.pop(ctx); // close bottom sheet
                if (!StoreRules.showUpgrades) {
                  AppToast.info(context, AppLocalizations.of(context).featureNotAvailable);
                  return;
                }
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SubscriptionPlansScreen(),
                  ),
                );
                return;
              }
              setSheetState(() => isGenerating = false);
              _showSnackBar(
                appErrorMessage(context, e),
                isError: true,
              );
            }
          }

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Drag handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      const Text('✨', style: TextStyle(fontSize: 22)),
                      const SizedBox(width: 8),
                      Text(
                        AppLocalizations.of(context).txAutofillWithAi,
                        style: GoogleFonts.poppins(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppLocalizations.of(context).txDescribeTheServiceYouWantTo,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.black54,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: promptController,
                    autofocus: true,
                    maxLines: 3,
                    maxLength: 500,
                    decoration: InputDecoration(
                      hintText: AppLocalizations.of(context).hcDescribeHint,
                      hintStyle: GoogleFonts.poppins(
                        color: Colors.black38,
                        fontSize: 14,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF2F2F7),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.all(14),
                    ),
                    style: GoogleFonts.poppins(fontSize: 14),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isGenerating ? null : generate,
                      style: chunky(ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppColors.primary.withOpacity(
                          0.6,
                        ),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      )),
                      child: isGenerating
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              AppLocalizations.of(context).txGenerate,
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAiAutofillButton() {
    return GestureDetector(
      onTap: _isLocked ? null : _showAiDialog,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.primary, AppColors.primaryBright],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.30),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('✨', style: TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Text(
              AppLocalizations.of(context).txAutofillWithAi,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
      appBar: _buildAppBar(),
      body: _isLoading ? _buildLoader() : _buildBody(),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      title: Text(
        _isNewDraft
            ? AppLocalizations.of(context).serviceNewTitle
            : AppLocalizations.of(context).txEditService,
        style: GoogleFonts.poppins(
          color: Colors.black87,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
      ),
      centerTitle: true,
      backgroundColor: Colors.white,
      elevation: 0,
      surfaceTintColor: Colors.white,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_new,
          color: Colors.black87,
          size: 18,
        ),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        if (!_isLocked)
          Padding(
            padding: const EdgeInsets.only(right: 16, top: 10, bottom: 10),
            child: ElevatedButton(
              onPressed: _isLoading ? null : _saveService,
              style: chunky(ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              )),
              child: Text(
                AppLocalizations.of(context).save,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildLoader() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(
            color: AppColors.primary,
            strokeWidth: 2.5,
          ),
          const SizedBox(height: 20),
          Text(
            AppLocalizations.of(context).txUpdatingService,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: Colors.black54,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  /// A service created moments ago from the category picker.
  bool get _isNewDraft => '${widget.service['status'] ?? ''}' == 'draft';

  Widget _buildEditLimitBadge() {
    final remaining = (_maxEdits - _editCount).clamp(0, _maxEdits);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _isLocked
            ? const Color(0xFFEF4444).withOpacity(0.08)
            : AppColors.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isLocked
              ? const Color(0xFFEF4444).withOpacity(0.3)
              : AppColors.primary.withOpacity(0.25),
        ),
      ),
      child: Row(
        children: [
          Icon(
            _isLocked ? Icons.lock_rounded : Icons.edit_note_rounded,
            size: 18,
            color: _isLocked ? const Color(0xFFEF4444) : AppColors.primary,
          ),
          const SizedBox(width: 8),
          Text(
            AppLocalizations.of(context).serviceEditsRemaining(remaining, _maxEdits),
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _isLocked ? const Color(0xFFEF4444) : AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLockedBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEF4444).withOpacity(0.09),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('⚠️', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context).txEditLimitReached,
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: const Color(0xFFB91C1C),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  AppLocalizations.of(context).txThisServiceIsNowLockedPlease,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: const Color(0xFFB91C1C),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    return SingleChildScrollView(
      child: Column(
        children: [
          // ── Edit limit indicators (not on a brand-new draft) ──
          if (!_isNewDraft && _maxEdits > 0) _buildEditLimitBadge(),
          if (_isLocked) _buildLockedBanner(),

          // ── Image gallery ─────────────────────
          _buildImageSection(),

          // ── Form ──────────────────────────────
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── AI Autofill button ────────────────
                if (!_isLocked) _buildAiAutofillButton(),
                if (!_isLocked) const SizedBox(height: 14),

                _buildCard(
                  children: [
                    _buildSectionHeader(AppLocalizations.of(context).esTitle, Icons.title_rounded),
                    const SizedBox(height: 12),
                    _buildTextField(
                      controller: _titleController,
                      hint: AppLocalizations.of(context).esTitleHint,
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                _buildCard(
                  children: [
                    _buildSectionHeader(
                      _isStandalone ? AppLocalizations.of(context).lsServicesTitle : AppLocalizations.of(context).esPricing,
                      Icons.payments_outlined,
                    ),
                    const SizedBox(height: 12),
                    if (_isStandalone) ...[
                      _buildServicesEditor(),
                    ] else ...[
                      _buildPricingTypeToggle(),
                      const SizedBox(height: 12),
                      _buildTextField(
                        controller: _basePriceController,
                        hint: _pricingType == 'fixed'
                            ? AppLocalizations.of(context).esFlatHint
                            : AppLocalizations.of(context).esHourHint,
                        keyboardType: TextInputType.number,
                        prefixWidget: Padding(
                          padding: const EdgeInsets.only(left: 14, right: 6),
                          child: Text(
                            '₾',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        suffixText: _pricingType == 'hourly' ? AppLocalizations.of(context).serviceHourlyRate : null,
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 14),

                _buildCard(
                  children: [
                    _buildSectionHeader(
                      AppLocalizations.of(context).gsFieldDesc,
                      Icons.description_outlined,
                    ),
                    const SizedBox(height: 12),
                    _buildTextField(
                      controller: _descController,
                      hint:
                          AppLocalizations.of(context).esDescHint,
                      maxLines: 5,
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                _buildCard(
                  children: [
                    _buildSectionHeader(AppLocalizations.of(context).esDetails, Icons.tune_rounded),
                    const SizedBox(height: 16),
                    // Service type
                    _buildFieldLabel(AppLocalizations.of(context).bookServiceType),
                    const SizedBox(height: 8),
                    _buildServiceTypeSelector(),
                    const SizedBox(height: 16),
                    // Location
                    _buildFieldLabel(AppLocalizations.of(context).esLocation),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: _locationController,
                      hint: AppLocalizations.of(context).esLocationHint,
                      prefixWidget: const Padding(
                        padding: EdgeInsets.only(left: 14, right: 6),
                        child: Icon(
                          Icons.place_outlined,
                          color: AppColors.primary,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                _buildCard(
                  children: [
                    _buildSectionHeader(
                      AppLocalizations.of(context).editAvailabilityTitle,
                      Icons.calendar_month_outlined,
                    ),
                    const SizedBox(height: 4),
                    _buildAvailabilitySection(),
                  ],
                ),

                const SizedBox(height: 14),

                _buildSkillSwapToggleCard(),
                const SizedBox(height: 14),

                _buildVisibilityCard(),

                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────
  // IMAGE SECTION
  // ─────────────────────────────────────────
  Widget _buildImageSection() {
    final total = _existingImages.length + _newImages.length;

    return Container(
      color: Colors.white,
      child: Column(
        children: [
          // Main preview
          SizedBox(
            height: 260,
            width: double.infinity,
            child: total == 0
                ? _buildEmptyImageState()
                : _buildImageCarousel(total),
          ),
          // Thumbnail strip
          if (total > 0) _buildThumbnailStrip(total),
        ],
      ),
    );
  }

  Widget _buildEmptyImageState() {
    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        color: const Color(0xFFF7F7F9),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.add_photo_alternate_outlined,
                size: 34,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              AppLocalizations.of(context).txAddServicePhotos,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              AppLocalizations.of(context).txTapToUploadUpTo5,
              style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[500]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageCarousel(int total) {
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          itemCount: total,
          onPageChanged: (i) => setState(() => _currentImageIndex = i),
          itemBuilder: (_, i) {
            if (i < _existingImages.length) {
              return CachedNetworkImage(
                imageUrl: _existingImages[i],
                fit: BoxFit.cover,
                placeholder: (_, _) => const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                          strokeWidth: 2,
                        ),
                      ),
              );
            }
            return Image.file(
              _newImages[i - _existingImages.length],
              fit: BoxFit.cover,
            );
          },
        ),
        // Gradient
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          height: 80,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.black.withOpacity(0.35)],
              ),
            ),
          ),
        ),
        // Photo count badge
        Positioned(
          top: 14,
          right: 14,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.55),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.photo_library_outlined,
                  color: Colors.white,
                  size: 13,
                ),
                const SizedBox(width: 5),
                Text(
                  '$total/5',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        // Delete current photo
        Positioned(
          top: 14,
          left: 14,
          child: GestureDetector(
            onTap: () {
              if (_currentImageIndex < _existingImages.length) {
                _removeExistingImage(_currentImageIndex);
              } else {
                _removeNewImage(_currentImageIndex - _existingImages.length);
              }
            },
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.55),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.delete_outline,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
        ),
        // Dot indicators
        if (total > 1)
          Positioned(
            bottom: 14,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                total,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: _currentImageIndex == i ? 20 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: _currentImageIndex == i
                        ? Colors.white
                        : Colors.white.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          ),
        // Add photo button
        if (total < 5)
          Positioned(
            bottom: 14,
            right: 14,
            child: GestureDetector(
              onTap: _pickImage,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.add_a_photo_outlined,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      AppLocalizations.of(context).txAddPhoto,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildThumbnailStrip(int total) {
    return Container(
      height: 72,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: total < 5 ? total + 1 : total, // +1 for add button
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          // Add new button at end
          if (i == total && total < 5) {
            return GestureDetector(
              onTap: _pickImage,
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.primary.withOpacity(0.4),
                    width: 1.5,
                    style: BorderStyle.solid,
                  ),
                  color: AppColors.primary.withOpacity(0.05),
                ),
                child: const Icon(
                  Icons.add,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
            );
          }
          // Thumbnail
          final isSelected = i == _currentImageIndex;
          return GestureDetector(
            onTap: () => setState(() => _currentImageIndex = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected ? AppColors.primary : Colors.transparent,
                  width: 2,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: i < _existingImages.length
                    ? CachedNetworkImage(imageUrl: _existingImages[i], fit: BoxFit.cover)
                    : Image.file(
                        _newImages[i - _existingImages.length],
                        fit: BoxFit.cover,
                      ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ─────────────────────────────────────────
  // CARD WRAPPER
  // ─────────────────────────────────────────
  Widget _buildCard({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.primary, size: 18),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildFieldLabel(String label) {
    return Text(
      label,
      style: GoogleFonts.poppins(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: Colors.grey[600],
        letterSpacing: 0.3,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    Widget? prefixWidget,
    String? suffixText,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        crossAxisAlignment: maxLines > 1
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          if (prefixWidget != null)
            Padding(
              padding: EdgeInsets.only(top: maxLines > 1 ? 14 : 0),
              child: prefixWidget,
            ),
          Expanded(
            child: TextField(
              controller: controller,
              maxLines: maxLines,
              keyboardType: keyboardType,
              enabled: !_isLocked,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: _isLocked ? Colors.grey.shade500 : Colors.black87,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: hint,
                hintStyle: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.grey[400],
                ),
                suffixText: suffixText,
                suffixStyle: suffixText != null
                    ? GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      )
                    : null,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: prefixWidget != null ? 4 : 14,
                  vertical: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────
  // PRICING TYPE TOGGLE
  // ─────────────────────────────────────────
  Widget _buildPricingTypeToggle() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: ['fixed', 'hourly'].map((type) {
          final isSelected = _pricingType == type;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _pricingType = type),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      type == 'fixed' ? Icons.price_check : Icons.access_time,
                      size: 15,
                      color: isSelected ? Colors.white : Colors.grey[500],
                    ),
                    const SizedBox(width: 6),
                    Text(
                      type == 'fixed' ? AppLocalizations.of(context).sdFactFixed : AppLocalizations.of(context).esHourly,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? Colors.white : Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─────────────────────────────────────────
  // SERVICES & PRICES (categories brief, Dec 2026)
  // One listing per category; each service has its own price, a pricing
  // unit and an optional note ("Size 5 · removal included").
  // ─────────────────────────────────────────
  static const int _maxServices = 20;
  // Fixed price or per hour (an older "per session" becomes fixed on edit).
  static const List<String> _units = ['service', 'hour'];
  int _optionSeq = 0;

  Map<String, dynamic> _newOption({String name = '', double price = 0, String unit = 'service', String? id}) => {
        '_k': _optionSeq++,
        'name': name,
        'price': price,
        'unit': unit,
        'note': '',
        if (id != null) 'id': id,
      };

  /// Gives every loaded option a stable widget key and the new fields.
  void _prepareOptions() {
    for (final o in _serviceOptions) {
      o['_k'] ??= _optionSeq++;
      o['unit'] = _units.contains(o['unit']) ? o['unit'] : (_pricingType == 'hourly' ? 'hour' : 'service');
      o['note'] ??= '';
    }
  }

  /// What is sent to the server (without the local widget key).
  List<Map<String, dynamic>> get _optionsForSave => _serviceOptions
      .map((o) => {
            if (o['id'] != null) 'id': o['id'],
            'name': o['name'].toString().trim(),
            'price': double.tryParse(o['price'].toString()) ?? 0.0,
            'unit': o['unit'] ?? 'service',
            if ((o['note'] ?? '').toString().trim().isNotEmpty) 'note': o['note'].toString().trim(),
          })
      .toList();

  /// A message when the list can't be saved (or published) as it is.
  String? _servicesError({required bool publishing}) {
    final l10n = AppLocalizations.of(context);
    for (final o in _serviceOptions) {
      final name = o['name'].toString().trim();
      if (name.isEmpty) return l10n.lsServiceNeedsName;
      final price = double.tryParse(o['price'].toString()) ?? 0;
      if (publishing && price <= 0) return l10n.lsServiceNeedsPrice(name);
    }
    if (publishing && _serviceOptions.isEmpty) return l10n.lsNeedOneService;
    if (_serviceOptions.length > _maxServices) return l10n.lsTooManyServices(_maxServices);
    return null;
  }

  List<dynamic> get _unusedSuggestions => _availableSubTasks.where((t) {
        final n = t['name'].toString().toLowerCase();
        return !_serviceOptions.any((o) =>
            (o['id'] != null && o['id'] == t['id']) || o['name'].toString().trim().toLowerCase() == n);
      }).toList();

  String _unitLabel(String unit) {
    final l10n = AppLocalizations.of(context);
    return switch (unit) {
      'hour' => l10n.lsUnitHour,
      _ => l10n.lsUnitFixed,
    };
  }

  Widget _buildServicesEditor() {
    final l10n = AppLocalizations.of(context);
    final suggestions = _unusedSuggestions;
    final room = _serviceOptions.length < _maxServices;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.lsServicesHint,
          style: GoogleFonts.poppins(fontSize: 12.5, height: 1.4, color: Colors.grey[600]),
        ),
        const SizedBox(height: 14),
        if (_serviceOptions.isEmpty) _buildEmptyOptions(),
        ..._serviceOptions.asMap().entries.map((e) => _buildServiceRow(e.key, e.value)),
        if (room && suggestions.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            l10n.lsSuggestedTitle.toUpperCase(),
            style: GoogleFonts.poppins(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: Colors.grey[500],
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: suggestions.map(_buildSuggestionChip).toList(),
          ),
          const SizedBox(height: 14),
        ],
        if (room) _buildAddCustomBtn(),
      ],
    );
  }

  Widget _buildEmptyOptions() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F9),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(Icons.sell_outlined, size: 30, color: AppColors.primary.withValues(alpha: 0.35)),
          const SizedBox(height: 8),
          Text(
            AppLocalizations.of(context).lsEmptyServices,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(color: Colors.grey[600], fontSize: 12.5),
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration(String hint, {String? suffix}) => InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[400]),
        suffixText: suffix,
        suffixStyle: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary),
        counterText: '',
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
      );

  Widget _buildServiceRow(int index, Map<String, dynamic> option) {
    final l10n = AppLocalizations.of(context);
    final k = option['_k'];
    final price = double.tryParse(option['price'].toString()) ?? 0;
    return Container(
      key: ValueKey('svc-$k'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: option['name'].toString(),
                  enabled: !_isLocked,
                  maxLength: 80,
                  textCapitalization: TextCapitalization.sentences,
                  style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600),
                  decoration: _fieldDecoration(l10n.lsServiceNameHint),
                  onChanged: (v) {
                    option['name'] = v;
                    option.remove('id'); // renamed: no longer the catalogue suggestion
                  },
                ),
              ),
              IconButton(
                tooltip: l10n.lsRemoveService,
                icon: Icon(Icons.close_rounded, color: Colors.grey[500], size: 20),
                onPressed: _isLocked ? null : () => setState(() => _serviceOptions.removeAt(index)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 112,
                  child: TextFormField(
                    initialValue: price > 0 ? _trimPrice(price) : '',
                    enabled: !_isLocked,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700),
                    decoration: _fieldDecoration(l10n.lsPriceHint, suffix: '₾'),
                    onChanged: (v) => option['price'] = double.tryParse(v.replaceAll(',', '.')) ?? 0.0,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _units.map((u) {
                        final on = (option['unit'] ?? 'service') == u;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: GestureDetector(
                            onTap: _isLocked ? null : () => setState(() => option['unit'] = u),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: on ? AppColors.primary : Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: on ? AppColors.primary : Colors.grey.shade300),
                              ),
                              child: Text(
                                _unitLabel(u),
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: on ? Colors.white : Colors.grey[700],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: TextFormField(
              initialValue: (option['note'] ?? '').toString(),
              enabled: !_isLocked,
              maxLength: 160,
              textCapitalization: TextCapitalization.sentences,
              style: GoogleFonts.poppins(fontSize: 12.5),
              decoration: _fieldDecoration(l10n.lsNoteHint).copyWith(
                prefixIcon: Icon(Icons.notes_rounded, size: 18, color: Colors.grey[400]),
                prefixIconConstraints: const BoxConstraints(minWidth: 36),
              ),
              onChanged: (v) => option['note'] = v,
            ),
          ),
        ],
      ),
    );
  }

  String _trimPrice(double p) => p == p.roundToDouble() ? p.toInt().toString() : p.toStringAsFixed(2);

  Widget _buildSuggestionChip(dynamic t) {
    return GestureDetector(
      onTap: _isLocked
          ? null
          : () => setState(() => _serviceOptions.add(
                _newOption(name: t['name'].toString(), id: t['id']?.toString()),
              )),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.18)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.add_rounded, size: 16, color: AppColors.primary),
            const SizedBox(width: 4),
            Text(
              t['name'].toString(),
              style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.primary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddCustomBtn() {
    return GestureDetector(
      onTap: _isLocked ? null : () => setState(() => _serviceOptions.add(_newOption())),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 1.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.edit_note_rounded, size: 20, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(
              AppLocalizations.of(context).lsAddCustomService,
              style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.primary),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────
  // SERVICE TYPE SELECTOR
  // ─────────────────────────────────────────
  Widget _buildServiceTypeSelector() {
    return GestureDetector(
      onTap: _showServiceLocationModal,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F7F9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.location_on_outlined,
              color: AppColors.primary,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _serviceLocation,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.black87,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              color: Colors.grey[400],
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  void _showServiceLocationModal() {
    final options = _locationOptions.isNotEmpty
        ? _locationOptions
        : ['Home Service (HS)', 'Outdoor Service (OS)', 'Both (HS & OS)'];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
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
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  AppLocalizations.of(context).bookServiceType,
                  style: GoogleFonts.poppins(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.black54),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...options.map(
              (opt) => GestureDetector(
                onTap: () {
                  setState(() => _serviceLocation = opt);
                  Navigator.pop(context);
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: _serviceLocation == opt
                        ? AppColors.primary.withOpacity(0.08)
                        : const Color(0xFFF7F7F9),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _serviceLocation == opt
                          ? AppColors.primary.withOpacity(0.5)
                          : Colors.transparent,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          opt,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: _serviceLocation == opt
                                ? AppColors.primary
                                : Colors.black87,
                          ),
                        ),
                      ),
                      if (_serviceLocation == opt)
                        const Icon(
                          Icons.check_circle,
                          color: AppColors.primary,
                          size: 20,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────
  // AVAILABILITY
  // ─────────────────────────────────────────
  Widget _buildAvailabilitySection() {
    final noDays = !_weeklySchedule.any((d) => d['active'] == true);
    return Column(
      children: [
        // Nobody can book a listing with no available days: say so plainly.
        if (noDays)
          Container(
            margin: const EdgeInsets.only(top: 6, bottom: 6),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7E6),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded, size: 18, color: Color(0xFFB7791F)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    AppLocalizations.of(context).editAvailabilityEmpty,
                    style: GoogleFonts.poppins(fontSize: 12.5, height: 1.45, color: const Color(0xFF7A5200)),
                  ),
                ),
              ],
            ),
          ),
        ..._weeklySchedule.asMap().entries.map((e) => _buildDayRow(e.key)),
      ],
    );
  }

  Widget _buildDayRow(int index) {
    final day = _weeklySchedule[index];
    final active = day['active'] as bool;
    final isLast = index == _weeklySchedule.length - 1;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              // Day toggle as a pill
              GestureDetector(
                onTap: () =>
                    setState(() => _weeklySchedule[index]['active'] = !active),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: active ? AppColors.primary : const Color(0xFFF0F0F5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    day['day'].toString().substring(0, 3),
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: active ? Colors.white : Colors.grey[400],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              if (!active)
                Expanded(
                  child: Text(
                    AppLocalizations.of(context).txClosed,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.grey[400],
                    ),
                  ),
                ),
              if (active) ...[
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _buildTimeChip(
                        day['start'],
                        () => _selectTime(index, true),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          '–',
                          style: GoogleFonts.poppins(
                            color: Colors.grey[400],
                            fontSize: 14,
                          ),
                        ),
                      ),
                      _buildTimeChip(
                        day['end'],
                        () => _selectTime(index, false),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        if (!isLast) Divider(height: 1, color: Colors.grey.shade100),
      ],
    );
  }

  Widget _buildTimeChip(String time, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.schedule, size: 13, color: AppColors.primary),
            const SizedBox(width: 5),
            Text(
              time,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────
  // SKILL SWAP TOGGLE CARD
  // ─────────────────────────────────────────
  Widget _buildSkillSwapToggleCard() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: _isSkillSwapAvailable
            ? const LinearGradient(
                colors: [Color(0xFF0A0A14), Color(0xFF1A1A2E)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: _isSkillSwapAvailable ? null : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: _isSkillSwapAvailable
                ? const Color(0xFFE8A020).withOpacity(0.3)
                : Colors.black.withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _isSkillSwapAvailable
                  ? const Color(0xFFE8A020).withOpacity(0.18)
                  : Colors.grey.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.swap_horiz_rounded,
              color: _isSkillSwapAvailable
                  ? const Color(0xFFE8A020)
                  : Colors.grey,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        AppLocalizations.of(context).txAvailableForSkillSwap,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _isSkillSwapAvailable
                              ? Colors.white
                              : Colors.black87,
                        ),
                      ),
                    ),
                    if (_isSkillSwapAvailable) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8A020).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '⚡ ON',
                          style: GoogleFonts.poppins(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFFE8A020),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  _isSkillSwapAvailable
                      ? AppLocalizations.of(context).esSwapOn
                      : AppLocalizations.of(context).esSwapOff,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: _isSkillSwapAvailable
                        ? Colors.white54
                        : Colors.grey[500],
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _isSkillSwapAvailable,
            activeColor: const Color(0xFFE8A020),
            activeTrackColor: const Color(0xFFE8A020).withOpacity(0.3),
            inactiveThumbColor: Colors.grey[400],
            inactiveTrackColor: Colors.grey.withOpacity(0.25),
            onChanged: (v) => setState(() => _isSkillSwapAvailable = v),
          ),
        ],
      ),
    );
  }

  Future<bool?> _confirmSkillSwapOff() {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: EdgeInsets.zero,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0A0A14), Color(0xFF1A1A2E)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8A020).withOpacity(0.18),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.swap_horiz_rounded,
                      color: Color(0xFFE8A020),
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AppLocalizations.of(context).txDisableSkillSwap,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              child: Column(
                children: [
                  Text(
                    AppLocalizations.of(context).hcNoSwapSure,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppLocalizations.of(context).txTradingSkillsIsTheFastestWay,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.grey[600],
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          style: chunky(OutlinedButton.styleFrom(
                            side: BorderSide(color: Colors.grey.shade300),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          )),
                          child: Text(
                            AppLocalizations.of(context).txKeepOff,
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[700],
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          style: chunky(ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFE8A020),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          )),
                          child: Text(
                            AppLocalizations.of(context).txTurnOn,
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────
  // VISIBILITY CARD
  // ─────────────────────────────────────────
  Widget _buildVisibilityCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: (_isVisible ? Colors.green : Colors.grey).withOpacity(
                    0.12,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _isVisible
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: _isVisible ? Colors.green[600] : Colors.grey,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context).txServiceVisibility,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      _isVisible
                          ? AppLocalizations.of(context).esVisible
                          : AppLocalizations.of(context).esHidden,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _isVisible,
                activeThumbColor: AppColors.primary,
                onChanged: (v) => setState(() => _isVisible = v),
              ),
            ],
          ),
          if (!_isVisible) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 16, color: Colors.orange[700]),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      AppLocalizations.of(context).hcNotInCatalog,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.orange[700],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
