import 'package:lifekit_frontend/core/widgets/skeleton.dart';
import 'package:lifekit_frontend/core/widgets/motion.dart';
import 'package:flutter/material.dart';
import 'package:lifekit_frontend/core/widgets/chunky.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/utils/error_handler.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import 'my_services_list_screen.dart';
import 'edit_service_screen.dart';

class SelectSubCategoryScreen extends StatefulWidget {
  final String parentId;
  final String parentName;
  final Map<String, dynamic>? prefillData;

  const SelectSubCategoryScreen({
    super.key,
    required this.parentId,
    required this.parentName,
    this.prefillData,
  });

  @override
  State<SelectSubCategoryScreen> createState() =>
      _SelectSubCategoryScreenState();
}

class _SelectSubCategoryScreenState extends State<SelectSubCategoryScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();

  List<dynamic> subCategories = [];
  List<dynamic> filteredCategories = [];
  final Set<String> _selectedIds = {};
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchSubCategories();
  }

  Future<void> _fetchSubCategories() async {
    try {
      final data = await _apiService.getSubCategories(widget.parentId);
      if (mounted) {
        setState(() {
          subCategories = data;
          subCategories.sort(
            (a, b) => (a['name'] as String).compareTo(b['name'] as String),
          );
          filteredCategories = subCategories; // Init filtered list
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _onSearch(String query) {
    setState(() {
      filteredCategories = subCategories
          .where(
            (c) => c['name'].toString().toLowerCase().contains(
              query.toLowerCase(),
            ),
          )
          .toList();
    });
  }

  Future<void> _createServices() async {
    if (_selectedIds.isEmpty) return;

    setState(() => isLoading = true);
    try {
      final response = await _apiService.createDraftServices(
        _selectedIds.toList(),
      );

      if (!mounted) return;

      final List createdServices = response['services'] ?? [];

      if (createdServices.length == 1) {
        // Merge any AI prefill data into the service before opening editor
        final service = Map<String, dynamic>.from(createdServices[0]);
        if (widget.prefillData != null) {
          widget.prefillData!.forEach((k, v) {
            if (v != null) service[k] = v;
          });
        }
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => EditServiceScreen(service: service),
          ),
        );
      } else {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const MyServicesListScreen()),
          (route) => route.isFirst,
        );
      }
    } catch (e) {
      if (e is ApiException && e.statusCode == 403) {
        Navigator.pop(context, {"plan_limit": true, "message": e.message});
        return;
      }
      AppToast.error(context, appErrorMessage(context, e));
      setState(() => isLoading = false);
    }
  }

  // --- ICONS ---
  // Built-in icons, first keyword match wins (more specific first). Replaces
  // hot-linked flaticon PNGs whose fallback put a calculator on unrelated rows.
  static const List<MapEntry<List<String>, IconData>> _iconRules = [
    MapEntry(['gym', 'fitness', 'trainer'], Icons.fitness_center_rounded),
    MapEntry(['running', 'run '], Icons.directions_run_rounded),
    MapEntry(['tennis', 'sport'], Icons.sports_tennis_rounded),
    MapEntry(['hike', 'nature'], Icons.hiking_rounded),
    MapEntry(['dance'], Icons.music_note_rounded),
    MapEntry(['dj', 'music'], Icons.headphones_rounded),
    MapEntry(['photo'], Icons.photo_camera_rounded),
    MapEntry(['party', 'event', 'plus one', 'companion'], Icons.celebration_rounded),
    MapEntry(['dinner', 'chef', 'catering', 'meal'], Icons.restaurant_rounded),
    MapEntry(['grocery', 'errand', 'pickup', 'drop off'], Icons.shopping_bag_outlined),
    MapEntry(['baby', 'nanny', 'child', 'hourly care', 'overnight'], Icons.child_care_rounded),
    MapEntry(['dog', 'pet'], Icons.pets_rounded),
    MapEntry(['grooming'], Icons.content_cut_rounded),
    MapEntry(['tour', 'museum'], Icons.tour_rounded),
    MapEntry(['sink', 'faucet', 'leak', 'drain', 'toilet', 'shower', 'plumb'], Icons.plumbing_rounded),
    MapEntry(['electric', 'wiring', 'wire', 'socket', 'light'], Icons.electrical_services_rounded),
    MapEntry(['tv ', 'tv mount', 'drill', 'furniture', 'handyman', 'accessories', 'install'], Icons.handyman_rounded),
    MapEntry(['paint'], Icons.format_paint_rounded),
    MapEntry(['laundry', 'ironing', 'wash and fold'], Icons.local_laundry_service_rounded),
    MapEntry(['clean'], Icons.cleaning_services_rounded),
    MapEntry(['moving', 'movers', 'packing', 'unpacking'], Icons.local_shipping_outlined),
    MapEntry(['apartment', 'roommate', 'relocation', 'matching'], Icons.home_work_outlined),
    MapEntry(['visa', 'residency', 'business registration', 'insurance', 'legaliz'], Icons.assignment_ind_outlined),
    MapEntry(['translat', 'interpret', 'language', 'communication'], Icons.translate_rounded),
    MapEntry(['laptop', 'phone repair'], Icons.devices_rounded),
    MapEntry(['tech', 'digital', 'profile setup'], Icons.computer_rounded),
    MapEntry(['resume', 'thesis', 'research'], Icons.description_outlined),
    MapEntry(['tutor', 'assignment', 'exam', 'university'], Icons.school_rounded),
    MapEntry(['braid', 'cornrow', 'locs', 'crotchet', 'crochet', 'wig', 'hair', 'blow', 'colouring', 'styling'], Icons.face_retouching_natural_rounded),
    MapEntry(['nail', 'manicure', 'pedicure', 'gel', 'french', 'acrylic', 'chrome', 'ombre', '3d art'], Icons.back_hand_outlined),
    MapEntry(['makeup', 'glam', 'henna'], Icons.brush_rounded),
    MapEntry(['fashion'], Icons.checkroom_rounded),
    MapEntry(['physio', 'chiropract'], Icons.accessibility_new_rounded),
    MapEntry(['mental', 'counsel'], Icons.psychology_rounded),
    MapEntry(['nutrition'], Icons.eco_rounded),
    MapEntry(['activity', 'partner'], Icons.groups_rounded),
  ];

  IconData _getSubCategoryIcon(String name) {
    final n = '${name.toLowerCase()} ';
    for (final rule in _iconRules) {
      if (rule.key.any(n.contains)) return rule.value;
    }
    return Icons.auto_awesome_rounded;
  }


  // Helper: Group list by first letter
  Map<String, List<dynamic>> _groupCategories() {
    Map<String, List<dynamic>> groups = {};
    for (var cat in filteredCategories) {
      String name = cat['name'] ?? '';
      if (name.isEmpty) continue;
      String firstLetter = name[0].toUpperCase();
      if (!groups.containsKey(firstLetter)) {
        groups[firstLetter] = [];
      }
      groups[firstLetter]!.add(cat);
    }
    return groups;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final groupedData = _groupCategories();
    final sortedKeys = groupedData.keys.toList()..sort();

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FB),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF9F9FB),
        elevation: 0,
        leading: const BackButton(color: Colors.black),
        centerTitle: true,
        title: Column(
          children: [
            Text(
              AppLocalizations.of(context).txServiceCategories,
              style: GoogleFonts.poppins(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            Text(
              widget.parentName,
              style: GoogleFonts.poppins(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
      ),
      body: isLoading
          ? const SkeletonList()
          : Column(
              children: [
                // 1. Search Bar
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: _onSearch,
                      decoration: InputDecoration(
                        hintText: "Search services..",
                        hintStyle: GoogleFonts.poppins(
                          color: Colors.grey[400],
                          fontSize: 14,
                        ),
                        prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 14,
                        ),
                        suffixIcon: _selectedIds.isNotEmpty
                            ? TextButton(
                                onPressed: () =>
                                    setState(() => _selectedIds.clear()),
                                child: Text(
                                  AppLocalizations.of(context).txDeselectAll,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: Colors.black,
                                  ),
                                ),
                              )
                            : null,
                      ),
                    ),
                  ),
                ),

                // 2. Grouped List
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: sortedKeys.length,
                    itemBuilder: (context, index) => Builder(builder: (context) {
                      String letter = sortedKeys[index];
                      List<dynamic> items = groupedData[letter]!;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // A–Z headings only help in long lists; with a
                          // handful of options each letter held one row.
                          if (groupedData.values.fold<int>(0, (n, l) => n + l.length) > 12)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: 8,
                              left: 4,
                              top: 10,
                            ),
                            child: Text(
                              letter,
                              style: GoogleFonts.poppins(
                                color: Colors.grey[600],
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.02),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                            child: Column(
                              children: items.asMap().entries.map((entry) {
                                int i = entry.key;
                                dynamic item = entry.value;
                                bool isLast = i == items.length - 1;
                                return _buildCheckItem(item, isLast);
                              }).toList(),
                            ),
                          ),
                        ],
                      );
                    }).cascadeIn(index),
                  ),
                ),

                // 3. Bottom Action Button
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 10,
                        offset: Offset(0, -4),
                      ),
                    ],
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _selectedIds.isEmpty ? null : _createServices,
                      style: chunky(ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF89273B),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      )),
                      child: Text(
                        "Next (${_selectedIds.length})",
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildCheckItem(dynamic item, bool isLast) {
    bool isSelected = _selectedIds.contains(item['id']);
    // Use smart icon helper here
    final IconData icon = _getSubCategoryIcon(item['name']);

    return InkWell(
      onTap: () {
        setState(() {
          if (isSelected) {
            _selectedIds.remove(item['id']);
          } else {
            _selectedIds.add(item['id']);
          }
        });
      },
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              children: [
                // Icon Container
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: isSelected ? 0.14 : 0.07),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 21, color: AppColors.primary),
                ),
                const SizedBox(width: 16),

                Expanded(
                  child: Text(
                    item['name'],
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                ),

                // Custom Checkbox
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF89273B)
                        : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF89273B)
                          : Colors.grey[300]!,
                      width: 2,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(Icons.check, size: 14, color: Colors.white)
                      : null,
                ),
              ],
            ),
          ),
          if (!isLast)
            const Divider(
              height: 1,
              indent: 70,
              endIndent: 20,
              color: Color(0xFFF5F7FA),
            ),
        ],
      ),
    );
  }
}
