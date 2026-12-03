import 'dart:io'; // Needed for File
import 'package:lifekit_frontend/core/widgets/chunky.dart';
import '../../../core/utils/error_handler.dart';
import 'package:flutter/material.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../l10n/app_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart'; // Ensure you have this package
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/constants/countries.dart';
import '../../../core/services/country_service.dart';
import '../../../core/widgets/nationality.dart';

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> profile;
  const EditProfileScreen({super.key, required this.profile});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final ApiService _apiService = ApiService();

  // Controllers
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _bioController = TextEditingController();

  bool isLoading = false;
  String? _nationality; // ISO code, e.g. 'GE'
  File? _selectedImage; // To store the locally picked image

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.profile['full_name'] ?? '';
    _usernameController.text = widget.profile['username'] ?? '';
    _phoneController.text = widget.profile['phone_number'] ?? '';
    _bioController.text = widget.profile['bio'] ?? '';
    _nationality = widget.profile['nationality'] as String?;
  }

  // --- 1. PICK IMAGE FUNCTION ---
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );

    if (image != null) {
      setState(() {
        _selectedImage = File(image.path);
      });
    }
  }

  // --- 2. UPDATED SAVE FUNCTION ---
  Future<void> _save() async {
    if (_nameController.text.trim().isEmpty) {
      AppToast.info(context, AppLocalizations.of(context).editProfileNameRequired);
      return;
    }
    setState(() => isLoading = true);
    try {
      // A. If user picked a new image, upload it first
      if (_selectedImage != null) {
        await _apiService.uploadProfilePic(_selectedImage!);
      }

      // B. Update text details
      await _apiService.updateProfile(
        fullName: _nameController.text.trim(),
        username: _usernameController.text.trim(),
        phone: _phoneController.text.trim(),
        bio: _bioController.text.trim(),
        // '' clears it on the server.
        nationality: _nationality ?? '',
      );

      if (mounted) {
        AppToast.success(context, AppLocalizations.of(context).msgProfileUpdated);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
        AppToast.error(context, appErrorMessage(context, e));
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Determine which image to show (Local > Network > Placeholder)
    ImageProvider? imageProvider;
    if (_selectedImage != null) {
      imageProvider = FileImage(_selectedImage!);
    } else if (widget.profile['profile_picture_url'] != null) {
      imageProvider = CachedNetworkImageProvider(
        widget.profile['profile_picture_url'],
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          AppLocalizations.of(context).profileEdit,
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Center(
              child: Stack(
                children: [
                  // Profile Image
                  GestureDetector(
                    onTap: _pickImage, // Allow clicking the image itself too
                    child: CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.grey[200],
                      backgroundImage: imageProvider,
                      child: imageProvider == null
                          ? const Icon(
                              Icons.person,
                              size: 50,
                              color: Colors.grey,
                            )
                          : null,
                    ),
                  ),

                  // Camera Icon
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: _pickImage, // Allow clicking the icon
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(color: Colors.white, spreadRadius: 2),
                          ],
                        ),
                        child: const Icon(
                          Icons.camera_alt,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),

            _buildInput(AppLocalizations.of(context).fullNameLabel, _nameController),
            _buildInput(AppLocalizations.of(context).editProfileUsername, _usernameController),
            _buildInput(AppLocalizations.of(context).phoneLabel, _phoneController,
                keyboardType: TextInputType.phone),
            _buildNationality(),
            _buildInput(AppLocalizations.of(context).editProfileBio, _bioController, maxLines: 3),

            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: isLoading ? null : _save,
                style: chunky(ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                )),
                child: isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(
                        AppLocalizations.of(context).txSaveChanges,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNationality() {
    final l10n = AppLocalizations.of(context);
    final c = countryByCode(_nationality);
    final lang = Localizations.localeOf(context).languageCode;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.nationalityLabel,
              style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 8),
          InkWell(
            key: const Key('edit_nationality'),
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              final code = await showNationalityPicker(context, current: _nationality);
              if (code != null && mounted) {
                setState(() => _nationality = code.isEmpty ? null : code);
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFFAFAFA),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(children: [
                if (c != null) ...[
                  Text(CountryService.flagEmoji(c.code), style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    c?.name(lang) ?? l10n.nationalityChoose,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: c == null ? Colors.grey : Colors.black87,
                    ),
                  ),
                ),
                const Icon(Icons.expand_more_rounded, color: Colors.grey),
              ]),
            ),
          ),
          const SizedBox(height: 6),
          Text(l10n.nationalityHint,
              style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildInput(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: keyboardType,
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFFFAFAFA),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
