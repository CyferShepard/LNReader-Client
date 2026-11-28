import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:light_novel_reader_client/globals.dart';
import 'package:light_novel_reader_client/ui/layout.dart';
import 'package:url_launcher/url_launcher.dart';

/// Muted cover colours used when a novel has no cover image.
const _coverTints = [
  Color(0xFF3B4F6B),
  Color(0xFF6B3B4F),
  Color(0xFF3F5E4A),
  Color(0xFF6A5638),
  Color(0xFF4A3F6B),
  Color(0xFF2F5D62),
  Color(0xFF7A4B3A),
  Color(0xFF50586B),
];

Color coverTint(String seed) => _coverTints[seed.hashCode.abs() % _coverTints.length];

/// Book cover loaded through the server's image proxy, with a typographic fallback.
class CoverImage extends StatelessWidget {
  const CoverImage({
    super.key,
    required this.cover,
    required this.title,
    this.width,
    this.height,
    this.radius = 10,
    this.showTitle = true,
    this.progress,
    this.badge,
    this.topLeft,
  });

  final String? cover;
  final String title;
  final double? width;
  final double? height;
  final double radius;
  final bool showTitle;

  /// 0..1 read progress drawn along the bottom edge.
  final double? progress;
  final Widget? badge;
  final Widget? topLeft;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: coverTint(title),
      alignment: Alignment.bottomLeft,
      padding: const EdgeInsets.all(8),
      child: showTitle
          ? Text(
              title,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.literata(
                fontSize: (width ?? 120) < 80 ? 9 : 13,
                fontWeight: FontWeight.w600,
                height: 1.2,
                color: const Color(0xFFF4EEE6),
              ),
            )
          : null,
    );
    final url = cover ?? '';
    Widget image = url.isEmpty
        ? fallback
        : Image.network(
            '${client.baseUrl}/proxy/imageProxy?imageUrl=${Uri.encodeComponent(url)}&cacheImage=true',
            fit: BoxFit.cover,
            width: width,
            height: height,
            errorBuilder: (_, __, ___) => fallback,
            // Show the tinted placeholder until the first frame; on web loading progress is often never reported.
            frameBuilder: (context, child, frame, _) => frame == null ? fallback : child,
          );
    return SizedBox(
      width: width,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            image,
            if (progress != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: ThinProgress(value: progress!, height: 4, background: Colors.black.withValues(alpha: 0.35)),
              ),
            if (badge != null) Positioned(top: 6, right: 6, child: badge!),
            if (topLeft != null) Positioned(top: 6, left: 6, child: topLeft!),
          ],
        ),
      ),
    );
  }
}

class ThinProgress extends StatelessWidget {
  const ThinProgress({super.key, required this.value, this.height = 4, this.background});
  final double value;
  final double height;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: background ?? context.colors.outline),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: v,
              child: ColoredBox(color: context.colors.primary),
            ),
          ],
        ),
      ),
    );
  }
}

class CountBadge extends StatelessWidget {
  const CountBadge(this.count, {super.key, this.label});
  final int count;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: context.colors.primary, borderRadius: BorderRadius.circular(99)),
      child: Text(
        label ?? (count > 999 ? '999+' : '$count'),
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.colors.onPrimary),
      ),
    );
  }
}

/// Small uppercase label above a group of rows.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.label, {super.key, this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 6), this.trailing});
  final String label;
  final EdgeInsets padding;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label.toUpperCase(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.9,
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Page title row used at the top of each destination.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.subtitle, this.actions = const []});
  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompact;
    return Padding(
      padding: EdgeInsets.fromLTRB(compact ? 16 : 32, compact ? 8 : 28, compact ? 8 : 32, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title,
                    style: context.text.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: compact ? 22 : 26,
                    )),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(subtitle!, style: TextStyle(fontSize: 13, color: context.colors.onSurfaceVariant)),
                ],
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// Dismissible banner shown when a newer client is available (replaces the
/// full-screen update overlay).
class UpdateBanner extends StatefulWidget {
  const UpdateBanner({super.key, this.margin = const EdgeInsets.fromLTRB(16, 8, 16, 8)});
  final EdgeInsets margin;

  @override
  State<UpdateBanner> createState() => _UpdateBannerState();
}

class _UpdateBannerState extends State<UpdateBanner> {
  static bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    if (_dismissed || !uiController.hasUpdates) return const SizedBox.shrink();
    return Container(
      margin: widget.margin,
      padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
      decoration: BoxDecoration(
        color: context.colors.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: context.colors.primary, shape: BoxShape.circle)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Version ${latestVersion ?? ''} is available. Your library and progress stay on the server.',
              style: const TextStyle(fontSize: 13),
            ),
          ),
          if (latestVersionUrl != null)
            TextButton(onPressed: () => openUpdateUrl(), child: const Text('Update')),
          TextButton(
            onPressed: () => setState(() => _dismissed = true),
            child: Text('Later', style: TextStyle(color: context.colors.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
}

/// Opens the platform update URL in the browser.
Future<void> openUpdateUrl() async {
  final url = latestVersionUrl;
  if (url == null || url.isEmpty) return;
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
}

Future<void> openExternal(String? url) async {
  if (url == null || url.isEmpty) return;
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
}

/// Confirm-and-sign-out dialog shared by Settings screens.
Future<void> confirmSignOut(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Sign out?'),
      content: const Text('Your library and reading progress stay on the server.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sign out')),
      ],
    ),
  );
  if (ok == true) {
    uiController.resetInitialDataLoaded();
    authController.logout();
  }
}

String relativeTime(DateTime? time) {
  if (time == null) return '';
  final diff = DateTime.now().difference(time.toLocal());
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} h ago';
  if (diff.inDays == 1) return 'yesterday';
  if (diff.inDays < 7) return '${diff.inDays} days ago';
  if (diff.inDays < 30) return '${(diff.inDays / 7).floor()} weeks ago';
  return '${(diff.inDays / 30).floor()} months ago';
}

/// "Today", "Yesterday", or a short date, for grouping lists by day.
String dayLabel(DateTime time) {
  final t = time.toLocal();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(t.year, t.month, t.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  if (diff < 7) return 'This week';
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${t.day} ${months[t.month - 1]}${t.year == now.year ? '' : ' ${t.year}'}';
}

String hhmm(DateTime time) {
  final t = time.toLocal();
  return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}
