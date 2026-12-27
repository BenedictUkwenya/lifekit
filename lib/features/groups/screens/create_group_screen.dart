import 'dart:io';
import 'package:lifekit_frontend/core/widgets/chunky.dart';
import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/widgets/app_toast.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/widgets/lifekit_loader.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/utils/store_rules.dart';
import '../../provider/screens/subscription_plans_screen.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final ApiService _apiService = ApiService();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();

  File? _imageFile;
  bool _anyoneCanPost = true;
  bool _isLoading = false;

  // --- CONTENT SAFETY FILTER (REUSABLE) ---
  bool _isSafe(String text) {
    final clean = text.toLowerCase().replaceAll(' ', '');
    // Regex for phone/email
    final hasEmail = clean.contains('@') || clean.contains('.com');
    final hasPhone = RegExp(r'\d{10,}').hasMatch(clean);
    final blacklist = [
      'whatsapp',
      'callme',
      'telegram',
      'zelle',
      'cashapp',
      'payme',
    ];
    final hasBlacklisted = blacklist.any((word) => clean.contains(word));

    return !hasEmail && !hasPhone && !hasBlacklisted;
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280,
      imageQuality: 75,
    );
    if (image != null) setState(() => _imageFile = File(image.path));
  }

  void _handleCreate() async {
    final name = _nameController.text.trim();
    final desc = _descController.text.trim();

    if (name.isEmpty || desc.isEmpty) {
      _showSnack(AppLocalizations.of(context).cgFillAll, isError: true);
      return;
    }

    if (!_isSafe(name) || !_isSafe(desc)) {
      _showSnack(AppLocalizations.of(context).cgSafety, isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      String? uploadedUrl;
      if (_imageFile != null) {
        // Reuse your existing service image upload logic
        uploadedUrl = await _apiService.uploadServiceImage(_imageFile!);
      }

      await _apiService.createGroup(
        name: name,
        description: desc,
        imageUrl: uploadedUrl,
        anyoneCanPost: _anyoneCanPost,
      );

      if (mounted) {
        _showSnack(AppLocalizations.of(context).cgCreated, isSuccess: true);
        Navigator.pop(context, true); // Return true to refresh list
      }
    } catch (e) {
      if (e is ApiException && e.code == 'PLAN_LIMIT_REACHED') {
        await _showGroupLimitSheet();
      } else if (mounted) {
        _showSnack(appErrorMessage(context, e), isError: true);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
        title: Text(
          AppLocalizations.of(context).txStartACommunity,
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: LifeKitLoader())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. IMAGE PICKER
                  GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      height: 180,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(20),
                        image: _imageFile != null
                            ? DecorationImage(
                                image: FileImage(_imageFile!),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: _imageFile == null
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.add_a_photo_outlined,
                                  size: 40,
                                  color: Colors.grey,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  AppLocalizations.of(context).txAddGroupCover,
                                  style: GoogleFonts.poppins(
                                    color: Colors.grey,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 30),

                  // 2. INPUTS
                  _buildLabel(AppLocalizations.of(context).gsFieldName),
                  _buildTextField(
                    _nameController,
                    AppLocalizations.of(context).cgNameHint,
                    1,
                  ),

                  const SizedBox(height: 20),

                  _buildLabel(AppLocalizations.of(context).gsFieldDesc),
                  _buildTextField(
                    _descController,
                    AppLocalizations.of(context).cgDescHint,
                    4,
                  ),

                  const SizedBox(height: 30),

                  // 3. PERMISSIONS TOGGLE
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAFAFA),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.lock_open_outlined,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppLocalizations.of(context).txOpenPosting,
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                AppLocalizations.of(context).txAllowAllMembersToPostIn,
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _anyoneCanPost,
                          activeThumbColor: AppColors.primary,
                          onChanged: (val) =>
                              setState(() => _anyoneCanPost = val),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),

                  // 4. SUBMIT
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      style: chunky(ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      )),
                      onPressed: _handleCreate,
                      child: Text(
                        AppLocalizations.of(context).txCreateGroup,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: Text(
                      AppLocalizations.of(context).txByCreatingAGroupYouAgree,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 4),
      child: Text(
        text,
        style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String hint,
    int maxLines,
  ) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.poppins(color: Colors.grey[400], fontSize: 14),
        filled: true,
        fillColor: const Color(0xFFFAFAFA),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.all(16),
      ),
    );
  }

  /// Friendly stop at the group-creation limit (joining is never limited).
  Future<void> _showGroupLimitSheet() async {
    final catalog = await ApiService().getPlanCatalog();
    if (!mounted) return;
    final free = catalog.newcomer.where((p) => p.id == 'free');
    final limit = free.isEmpty ? 2 : (free.first.groupsCreated ?? 2);
    final l10n = AppLocalizations.of(context);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryBright],
                  ),
                ),
                child: const Icon(Icons.groups_rounded, color: Colors.white, size: 34),
              ).popIn(),
              const SizedBox(height: 16),
              Text(
                l10n.cgLimitTitle,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.cgLimitBody(limit),
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(fontSize: 13, height: 1.5, color: Colors.grey[700]),
              ),
              const SizedBox(height: 20),
              if (StoreRules.showPlans) ...[
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SubscriptionPlansScreen(initialSide: PlanSide.newcomer),
                        ),
                      );
                    },
                    style: chunky(ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    )),
                    child: Text(
                      l10n.proSwitchSeePlans,
                      style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
              ],
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  l10n.cgLimitOk,
                  style: GoogleFonts.poppins(color: Colors.grey[700], fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSnack(String msg, {bool isError = false, bool isSuccess = false}) {
    if (!mounted) return;
    if (isError) {
      AppToast.error(context, msg);
    } else if (isSuccess) {
      AppToast.success(context, msg);
    } else {
      AppToast.info(context, msg);
    }
  }
}
