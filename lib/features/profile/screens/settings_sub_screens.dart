import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lifekit_frontend/core/widgets/chunky.dart';
import '../../../core/widgets/lifekit_loader.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/utils/error_handler.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/providers/locale_provider.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/push_service.dart';
import 'blocked_users_screen.dart';
import '../../auth/screens/forgot_password_screen.dart';
import '../../auth/screens/login_screen.dart';
import '../../../l10n/app_localizations.dart';

// =============================================================================
// 1. MODERN SECURITY SCREEN
// =============================================================================
class SecurityScreen extends StatefulWidget {
  const SecurityScreen({super.key});

  @override
  State<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends State<SecurityScreen> {
  final ApiService _apiService = ApiService();

  // Controllers
  final _currentPassController = TextEditingController();
  final _newPassController = TextEditingController();
  final _confirmPassController = TextEditingController();

  // Visibility State
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  // Biometrics State (Mock)
  bool isLoading = false;

  Future<void> _updatePassword() async {
    final l10n = AppLocalizations.of(context);
    if (_currentPassController.text.isEmpty) {
      _showSnackBar(l10n.securityEnterCurrent, isError: true);
      return;
    }
    if (_newPassController.text.length < 6) {
      _showSnackBar(l10n.securityPasswordTooShort, isError: true);
      return;
    }
    if (_newPassController.text != _confirmPassController.text) {
      _showSnackBar(l10n.securityPasswordMismatch, isError: true);
      return;
    }

    setState(() => isLoading = true);
    try {
      await _apiService.changePassword(
        _currentPassController.text,
        _newPassController.text,
      );

      if (mounted) {
        _showSnackBar(l10n.securityPasswordUpdated, isError: false);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(appErrorMessage(context, e), isError: true);
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          l10n.securityDeleteAccount,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        content: Text(
          l10n.securityDeleteWarning,
          style: GoogleFonts.poppins(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.securityCancel, style: GoogleFonts.poppins()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              l10n.securityDelete,
              style: GoogleFonts.poppins(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _apiService.deleteAccount();
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(
          appErrorMessage(context, e),
          isError: true,
        );
      }
    }
  }

  // Helper for consistent SnackBar styling
  void _showSnackBar(String msg, {bool isError = false}) {
    if (!mounted) return;
    isError ? AppToast.error(context, msg) : AppToast.success(context, msg);
  }

  @override
  void dispose() {
    _currentPassController.dispose();
    _newPassController.dispose();
    _confirmPassController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        title: Text(
          l10n.settingsSecurity,
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        backgroundColor: const Color(0xFFFAFAFA),
        elevation: 0,
        leading: const BackButton(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle(l10n.securityLoginDetails),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.05),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Column(
                children: [
                  _buildPasswordField(
                    l10n.securityCurrentPassword,
                    _currentPassController,
                    _obscureCurrent,
                    () => setState(() => _obscureCurrent = !_obscureCurrent),
                  ),
                  const SizedBox(height: 16),
                  _buildPasswordField(
                    l10n.securityNewPassword,
                    _newPassController,
                    _obscureNew,
                    () => setState(() => _obscureNew = !_obscureNew),
                  ),
                  const SizedBox(height: 16),
                  _buildPasswordField(
                    l10n.securityConfirmPassword,
                    _confirmPassController,
                    _obscureConfirm,
                    () => setState(() => _obscureConfirm = !_obscureConfirm),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: isLoading ? null : _updatePassword,
                      style: chunky(ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      )),
                      child: isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(
                              l10n.securityChangePassword,
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ForgotPasswordScreen(),
                        ),
                      ),
                      child: Text(
                        l10n.securityForgotPassword,
                        style: GoogleFonts.poppins(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),
            _buildSectionTitle(l10n.securityAdvanced),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.05),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Column(
                children: [
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.block_rounded, color: AppColors.primary, size: 20),
                    ),
                    title: Text(
                      l10n.blockedUsersTitle,
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                    ),
                    subtitle: Text(
                      l10n.blockedUsersSubtitle,
                      style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: Colors.grey,
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const BlockedUsersScreen()),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 50,
              // Outlined, not a solid red slab: still clearly a danger action,
              // but no longer the loudest thing on the page.
              child: OutlinedButton.icon(
                onPressed: _confirmDeleteAccount,
                icon: Icon(Icons.delete_outline_rounded, color: Colors.red.shade600, size: 20),
                label: Text(
                  l10n.securityDeleteAccount,
                  style: GoogleFonts.poppins(
                    color: Colors.red.shade600,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.red.shade200),
                  backgroundColor: Colors.red.withValues(alpha: 0.04),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.poppins(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: Colors.grey[700],
      ),
    );
  }

  Widget _buildPasswordField(
    String label,
    TextEditingController controller,
    bool obscure,
    VoidCallback toggle,
  ) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.poppins(color: Colors.grey, fontSize: 14),
        filled: true,
        fillColor: const Color(0xFFFAFAFA),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        suffixIcon: IconButton(
          icon: Icon(
            obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            color: Colors.grey,
          ),
          onPressed: toggle,
        ),
      ),
    );
  }
}

// =============================================================================
// 2. MODERN NOTIFICATIONS SCREEN
// =============================================================================
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});
  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  final ApiService _apiService = ApiService();
  bool push = true;
  bool email = true;
  bool _pushAvailable = true;
  bool _loading = true;
  List<Map<String, dynamic>> _categories = [];

  static const _icons = {
    'messages': Icons.chat_bubble_outline_rounded,
    'bookings': Icons.event_available_outlined,
    'swaps': Icons.swap_horiz_rounded,
    'reminders': Icons.alarm_rounded,
    'community': Icons.forum_outlined,
    'account': Icons.person_outline_rounded,
    'tips': Icons.lightbulb_outline_rounded,
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _apply(Map<String, dynamic> d) {
    email = d['email_master'] != false;
    _categories = ((d['categories'] as List?) ?? const [])
        .map((c) => Map<String, dynamic>.from(c as Map))
        .toList();
  }

  Future<void> _load() async {
    final results = await Future.wait([
      PushService.instance.isUserEnabled(),
      _apiService.isPushAvailable(),
      _apiService.getNotificationPrefs().then<Map<String, dynamic>?>((v) => v).catchError((_) => null),
    ]);
    if (!mounted) return;
    setState(() {
      push = results[0] as bool;
      _pushAvailable = results[1] as bool;
      final prefs = results[2] as Map<String, dynamic>?;
      if (prefs != null) {
        _apply(prefs);
        push = push && prefs['push_master'] != false;
      }
      _loading = false;
    });
  }

  Future<void> _setPush(bool value) async {
    setState(() => push = value);
    await PushService.instance.setEnabled(value);
    try {
      await _apiService.saveNotificationPrefs(pushMaster: value);
    } catch (_) {}
  }

  Future<void> _setEmail(bool value) async {
    setState(() => email = value);
    try {
      final d = await _apiService.saveNotificationPrefs(emailMaster: value);
      if (mounted) setState(() => _apply(d));
    } catch (e) {
      if (!mounted) return;
      setState(() => email = !value);
      AppToast.error(context, appErrorMessage(context, e));
    }
  }

  Future<void> _setCategory(String key, String channel, bool value) async {
    final cat = _categories.firstWhere((c) => c['key'] == key);
    final prev = Map<String, dynamic>.from(cat[channel] as Map);
    setState(() => cat[channel] = {...prev, 'enabled': value});
    try {
      await _apiService.saveNotificationPrefs(
        push: channel == 'push' ? {key: value} : null,
        email: channel == 'email' ? {key: value} : null,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => cat[channel] = prev);
      AppToast.error(context, appErrorMessage(context, e));
    }
  }

  String _title(AppLocalizations l10n, String key) => switch (key) {
        'messages' => l10n.notifCatMessages,
        'bookings' => l10n.notifCatBookings,
        'swaps' => l10n.notifCatSwaps,
        'reminders' => l10n.notifCatReminders,
        'community' => l10n.notifCatCommunity,
        'account' => l10n.notifCatAccount,
        _ => l10n.notifCatTips,
      };

  String _subtitle(AppLocalizations l10n, String key) => switch (key) {
        'messages' => l10n.notifCatMessagesSub,
        'bookings' => l10n.notifCatBookingsSub,
        'swaps' => l10n.notifCatSwapsSub,
        'reminders' => l10n.notifCatRemindersSub,
        'community' => l10n.notifCatCommunitySub,
        'account' => l10n.notifCatAccountSub,
        _ => l10n.notifCatTipsSub,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        title: Text(
          l10n.settingsNotifications,
          style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        backgroundColor: const Color(0xFFFAFAFA),
        elevation: 0,
        leading: const BackButton(color: Colors.black),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2))
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                if (!_pushAvailable)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.notifications_paused_outlined, color: AppColors.primary, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(l10n.notifPushComingSoon,
                            style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.grey[800], height: 1.45)),
                      ),
                    ]),
                  ),
                Container(
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    _buildSwitch(l10n.notifPush, l10n.notifPushSubtitle, push, _setPush),
                    const Divider(height: 1),
                    _buildSwitch(l10n.notifEmail, l10n.notifEmailSubtitle, email, _setEmail),
                  ]),
                ),
                if (_categories.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 22, 4, 4),
                    child: Text(l10n.notifWhatYouGet,
                        style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700)),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
                    child: Text(l10n.notifInAppAlways,
                        style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600])),
                  ),
                  Container(
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                    child: Column(children: [
                      for (var i = 0; i < _categories.length; i++) ...[
                        if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
                        _categoryRow(l10n, _categories[i]),
                      ],
                    ]),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _categoryRow(AppLocalizations l10n, Map<String, dynamic> c) {
    final key = '${c['key']}';
    final p = Map<String, dynamic>.from(c['push'] as Map);
    final e = Map<String, dynamic>.from(c['email'] as Map);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(_icons[key] ?? Icons.notifications_none_rounded, size: 18, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_title(l10n, key), style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600)),
            Text(_subtitle(l10n, key), style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey[600])),
          ]),
        ),
        const SizedBox(width: 6),
        _pill(Icons.notifications_rounded, l10n.notifPushShort, p, master: push,
            onTap: () => _setCategory(key, 'push', !(p['enabled'] == true))),
        const SizedBox(width: 6),
        _pill(Icons.mail_outline_rounded, l10n.notifEmailShort, e, master: email,
            onTap: () => _setCategory(key, 'email', !(e['enabled'] == true))),
      ]),
    );
  }

  /// A small on/off pill for one channel of one category.
  Widget _pill(IconData icon, String label, Map<String, dynamic> ch,
      {required bool master, required VoidCallback onTap}) {
    final allowed = ch['allowed'] == true;
    final on = allowed && ch['enabled'] == true && master;
    return Opacity(
      opacity: allowed ? (master ? 1 : 0.45) : 0.25,
      child: GestureDetector(
        onTap: allowed && master ? () { HapticFeedback.selectionClick(); onTap(); } : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            color: on ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: on ? AppColors.primary : Colors.grey.shade300),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 13, color: on ? Colors.white : Colors.grey[600]),
            const SizedBox(width: 3),
            Text(label,
                style: GoogleFonts.poppins(
                    fontSize: 10.5, fontWeight: FontWeight.w600, color: on ? Colors.white : Colors.grey[700])),
          ]),
        ),
      ),
    );
  }

  Widget _buildSwitch(
    String title,
    String subtitle,
    bool val,
    Function(bool) onChanged,
  ) {
    return SwitchListTile(
      title: Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14)),
      subtitle: Text(subtitle, style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
      value: val,
      onChanged: onChanged,
      activeThumbColor: AppColors.primary,
    );
  }
}

// =============================================================================
// 3. MODERN LANGUAGE SCREEN
// =============================================================================
class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final localeProvider = context.watch<LocaleProvider>();
    final current = localeProvider.locale.languageCode;

    final options = [
      _LangOption(locale: const Locale('en'), label: l10n.langEnglish, nativeLabel: 'English'),
      _LangOption(locale: const Locale('ka'), label: l10n.langGeorgian, nativeLabel: 'ქართული'),
      _LangOption(locale: const Locale('ru'), label: l10n.langRussian, nativeLabel: 'Русский'),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        title: Text(
          l10n.settingsLanguage,
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        backgroundColor: const Color(0xFFFAFAFA),
        elevation: 0,
        leading: const BackButton(color: Colors.black),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: options.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final opt = options[index];
          final isSelected = current == opt.locale.languageCode;
          return GestureDetector(
            onTap: () => context.read<LocaleProvider>().setLocale(opt.locale),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: isSelected
                    ? Border.all(color: AppColors.primary, width: 2)
                    : Border.all(color: Colors.grey.shade100),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        opt.nativeLabel,
                        style: GoogleFonts.poppins(
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                          fontSize: 15,
                        ),
                      ),
                      if (opt.nativeLabel != opt.label)
                        Text(
                          opt.label,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                    ],
                  ),
                  if (isSelected)
                    const Icon(
                      Icons.check_circle,
                      color: AppColors.primary,
                      size: 20,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LangOption {
  _LangOption({
    required this.locale,
    required this.label,
    required this.nativeLabel,
  });
  final Locale locale;
  final String label;
  final String nativeLabel;
}

// =============================================================================
// 4. HELP CENTER (Modern Placeholder)
// =============================================================================
class HelpCenterScreen extends StatefulWidget {
  const HelpCenterScreen({super.key});
  @override
  State<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends State<HelpCenterScreen> {
  final ApiService _apiService = ApiService();
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();

  List<dynamic> _tickets = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchTickets();
  }

  Future<void> _fetchTickets() async {
    try {
      final data = await _apiService.getMyTickets();
      if (mounted) {
        setState(() {
          _tickets = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showSnackBar(
          appErrorMessage(context, e),
          isError: true,
        );
      }
    }
  }

  // Guards against double taps (a second tap used to send a second ticket).
  bool _sendingTicket = false;

  Future<void> _submitTicket([StateSetter? setSheet]) async {
    final l10n = AppLocalizations.of(context);
    if (_sendingTicket) return;
    if (_subjectController.text.trim().isEmpty ||
        _messageController.text.trim().isEmpty) {
      _showSnackBar(l10n.helpFillBoth, isError: true);
      return;
    }
    _sendingTicket = true;
    setSheet?.call(() {});
    try {
      await _apiService.createTicket(
        _subjectController.text.trim(),
        _messageController.text.trim(),
      );
      if (mounted) {
        Navigator.pop(context);
        _subjectController.clear();
        _messageController.clear();
        _fetchTickets();
        _showSnackBar(l10n.helpTicketSubmitted, isError: false);
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(
          appErrorMessage(context, e),
          isError: true,
        );
      }
    } finally {
      _sendingTicket = false;
      try {
        setSheet?.call(() {});
      } catch (_) {} // sheet already closed
    }
  }

  void _openCreateTicketSheet() {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => StatefulBuilder(builder: (context, setSheet) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 0,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.helpContactSupport,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.helpSheetSubtitle,
                style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.grey.shade600, height: 1.4),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _subjectController,
                decoration: InputDecoration(
                  labelText: l10n.helpSubject,
                  labelStyle: GoogleFonts.poppins(fontSize: 12),
                  filled: true,
                  fillColor: const Color(0xFFFAFAFA),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _messageController,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: l10n.helpMessage,
                  labelStyle: GoogleFonts.poppins(fontSize: 12),
                  filled: true,
                  fillColor: const Color(0xFFFAFAFA),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  key: const Key('submit_ticket'),
                  onPressed: _sendingTicket ? null : () => _submitTicket(setSheet),
                  style: chunky(ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  )),
                  child: _sendingTicket
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                        )
                      : Text(
                          l10n.helpSubmitTicket,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  String _formatDate(String? raw) {
    if (raw == null) return '';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return '';
    final local = parsed.toLocal();
    return "${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}";
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    if (!mounted) return;
    isError ? AppToast.error(context, msg) : AppToast.success(context, msg);
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        title: Text(
          l10n.settingsHelp,
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        backgroundColor: const Color(0xFFFAFAFA),
        elevation: 0,
        leading: const BackButton(color: Colors.black),
      ),
      body: _isLoading
          ? const Center(child: LifeKitLoader())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                _buildHelpHero(l10n),
                const SizedBox(height: 26),
                _buildHelpSectionTitle(l10n.helpFaqTitle),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      _buildFaqItem(Icons.event_busy_rounded, l10n.helpFaqCancelQuestion, l10n.helpFaqCancelAnswer),
                      _faqDivider(),
                      _buildFaqItem(Icons.payments_outlined, l10n.helpFaqPayQuestion, l10n.helpFaqPayAnswer),
                      _faqDivider(),
                      _buildFaqItem(Icons.replay_rounded, l10n.helpFaqRefundQuestion, l10n.helpFaqRefundAnswer),
                      _faqDivider(),
                      _buildFaqItem(Icons.storefront_outlined, l10n.helpFaqProviderQuestion, l10n.helpFaqProviderAnswer),
                      _faqDivider(),
                      _buildFaqItem(Icons.verified_user_outlined, l10n.helpFaqVerifyQuestion, l10n.helpFaqVerifyAnswer),
                      _faqDivider(),
                      _buildFaqItem(Icons.shield_outlined, l10n.helpFaqSafetyQuestion, l10n.helpFaqSafetyAnswer),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                _buildHelpSectionTitle(l10n.helpMyTickets),
                const SizedBox(height: 12),
                if (_tickets.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.inbox_outlined, color: Colors.grey.shade400, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            l10n.helpNoTickets,
                            style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey.shade600),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ..._tickets.map(_buildTicketCard),
              ],
            ),
    );
  }

  Widget _buildHelpHero(AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryBright],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.support_agent_rounded, color: Colors.white, size: 26),
          ),
          const SizedBox(height: 14),
          Text(
            l10n.helpHeroTitle,
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.helpHeroSubtitle,
            style: GoogleFonts.poppins(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          Pressable(
            onTap: _openCreateTicketSheet,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.chat_bubble_outline_rounded, color: AppColors.primary, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    l10n.helpContactSupport,
                    style: GoogleFonts.poppins(
                      color: AppColors.primary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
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

  Widget _buildHelpSectionTitle(String t) => Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Text(
          t,
          style: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
      );

  Widget _faqDivider() => Divider(height: 1, indent: 64, endIndent: 16, color: Colors.grey.shade100);

  Widget _buildTicketCard(dynamic ticket) {
    final l10n = AppLocalizations.of(context);
    final closed = ticket['status'] == 'closed';
    final tone = closed ? Colors.green : Colors.orange;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ticket['subject'] ?? l10n.helpSupportTicketDefault,
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: tone.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  (ticket['status'] ?? 'open').toString().toUpperCase(),
                  style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.w600, color: tone),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            ticket['message'] ?? '',
            style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[700]),
          ),
          if (ticket['admin_reply'] != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(ticket['admin_reply'], style: GoogleFonts.poppins(fontSize: 12)),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            _formatDate(ticket['created_at']),
            style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildFaqItem(IconData icon, String q, String a) {
    return Theme(
      // No default ExpansionTile border lines inside the card.
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        iconColor: AppColors.primary,
        collapsedIconColor: Colors.grey.shade400,
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: AppColors.primary, size: 19),
        ),
        title: Text(
          q,
          style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textDark),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(68, 0, 16, 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                a,
                style: GoogleFonts.poppins(fontSize: 13, height: 1.5, color: Colors.grey[700]),
              ),
            ),
          ),
        ],
      ),
    );
  }

}
