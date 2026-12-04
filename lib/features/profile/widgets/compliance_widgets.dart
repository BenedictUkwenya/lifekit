// Small shared pieces for the provider compliance screens (brief tasks 6–8, 11).
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/chunky.dart';
import '../../../l10n/app_localizations.dart';

const kPageBg = Color(0xFFFAF7F8);
const kOk = Color(0xFF16A34A);
const kWait = Color(0xFFD97706);

enum _DocSource { camera, gallery, pdf }

/// Camera, gallery or a PDF; photos stay sharp enough to read (no heavy
/// compression). The backend accepts JPG/PNG/HEIC/WebP and PDF up to 10 MB.
Future<File?> pickDocumentPhoto(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final source = await showModalBottomSheet<_DocSource>(
    context: context,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (ctx) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: 8),
        ListTile(
          leading: const Icon(Icons.photo_camera_outlined, color: AppColors.primary),
          title: Text(l10n.pcCamera, style: GoogleFonts.poppins()),
          onTap: () => Navigator.pop(ctx, _DocSource.camera),
        ),
        ListTile(
          leading: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
          title: Text(l10n.pcGallery, style: GoogleFonts.poppins()),
          onTap: () => Navigator.pop(ctx, _DocSource.gallery),
        ),
        ListTile(
          leading: const Icon(Icons.picture_as_pdf_outlined, color: AppColors.primary),
          title: Text(l10n.pcPdfFile, style: GoogleFonts.poppins()),
          onTap: () => Navigator.pop(ctx, _DocSource.pdf),
        ),
        const SizedBox(height: 8),
      ]),
    ),
  );
  if (source == null) return null;
  if (source == _DocSource.pdf) {
    final res = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: const ['pdf']);
    final path = res?.files.single.path;
    if (path == null) return null;
    final file = File(path);
    if (await file.length() > 10 * 1024 * 1024) {
      if (context.mounted) AppToast.error(context, l10n.pcFileTooBig);
      return null;
    }
    return file;
  }
  final x = await ImagePicker().pickImage(
    source: source == _DocSource.camera ? ImageSource.camera : ImageSource.gallery,
    imageQuality: 90,
    maxWidth: 2400,
  );
  return x == null ? null : File(x.path);
}

Future<void> openSecureLink(String? url) async {
  if (url == null) return;
  await launchUrl(Uri.parse(url), mode: LaunchMode.inAppBrowserView);
}

class PrimaryAction extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  const PrimaryAction({super.key, required this.label, this.onPressed, this.busy = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: ElevatedButton(
        onPressed: busy ? null : onPressed,
        style: chunky(ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.35),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        )),
        child: busy
            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
            : Text(label, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 15.5, color: Colors.white)),
      ),
    );
  }
}

class SectionCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const SectionCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.10)),
        ),
        child: child,
      );
}

/// Coloured note with an icon (approved / waiting / problem).
class StatusNote extends StatelessWidget {
  final String text;
  final Color color;
  final IconData icon;
  const StatusNote(this.text, {super.key, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: GoogleFonts.poppins(fontSize: 12.5, color: color, height: 1.4))),
        ]),
      );
}

/// Pill for a document status: pending | approved | rejected.
class DocStatusPill extends StatelessWidget {
  final String status;
  const DocStatusPill(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (label, color) = switch (status) {
      'approved' => (l10n.pcDocApproved, kOk),
      'rejected' => (l10n.pcDocRejected, Colors.red.shade600),
      _ => (l10n.pcDocPending, kWait),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
    );
  }
}

String formatDay(BuildContext context, String? isoDay) {
  if (isoDay == null || isoDay.length < 10) return '';
  final d = DateTime.tryParse(isoDay.substring(0, 10));
  if (d == null) return isoDay;
  return MaterialLocalizations.of(context).formatMediumDate(d);
}
