import 'package:flutter/material.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/motion.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/utils/error_handler.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import 'my_services_list_screen.dart';

/// "Become a provider": explains what changes, then turns the account into a
/// provider account and opens the services list to create the first one.
class ProviderOnboardingIntroScreen extends StatefulWidget {
  const ProviderOnboardingIntroScreen({super.key});

  @override
  State<ProviderOnboardingIntroScreen> createState() =>
      _ProviderOnboardingIntroScreenState();
}

class _ProviderOnboardingIntroScreenState
    extends State<ProviderOnboardingIntroScreen> {
  final ApiService _apiService = ApiService();
  bool isLoading = false;

  Future<void> _upgradeAccount() async {
    setState(() => isLoading = true);
    try {
      await _apiService.onboardAsProvider();
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const MyServicesListScreen()),
        );
      }
    } catch (e) {
      if (!mounted) return;
      AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Widget _point(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 7),
                child: Text(
                  text,
                  style: GoogleFonts.poppins(fontSize: 13.5, height: 1.45, color: Colors.black87),
                ),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        leading: const BackButton(color: Colors.black),
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, AppColors.primaryBright],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 38),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        l10n.providerIntroTitle,
                        style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.w700, height: 1.25),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.providerIntroSubtitle,
                        style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[600], height: 1.5),
                      ),
                      const SizedBox(height: 24),
                      _point(Icons.add_business_rounded, l10n.providerIntroPoint1),
                      _point(Icons.event_available_rounded, l10n.providerIntroPoint2),
                      _point(Icons.person_rounded, l10n.providerIntroPoint3),
                    ],
                  ),
                ),
              ),
              Pressable(
                key: const Key('provider_intro_continue'),
                onTap: isLoading ? null : _upgradeAccount,
                child: Container(
                  width: double.infinity,
                  height: 54,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                        )
                      : Text(
                          l10n.providerIntroContinue,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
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
}
