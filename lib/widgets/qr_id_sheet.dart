import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'glass_surface.dart';

/// Shows a frosted Liquid Glass modal displaying the signed-in user's scannable
/// QuickChat QR ID card, username, email, and phone number.
Future<void> showQrIdSheet(
  BuildContext context, {
  required String uid,
  required String name,
  required String email,
  String username = '',
  String phoneNumber = '',
}) {
  final cleanUser = username.trim().replaceFirst(RegExp(r'^@+'), '');
  final payload = Uri(
    scheme: 'quickchat',
    host: 'user',
    pathSegments: [uid],
    queryParameters: {
      if (cleanUser.isNotEmpty) 'username': cleanUser,
      if (phoneNumber.trim().isNotEmpty) 'phone': phoneNumber.trim(),
    },
  ).toString();

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) {
      final isDark = Theme.of(sheetContext).brightness == Brightness.dark;
      final titleCol = isDark ? Colors.white : const Color(0xFF1E1B4B);
      final subCol = isDark ? Colors.white70 : const Color(0xFF475569);

      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: GlassContainer(
          borderRadius: 30,
          blurSigma: 26,
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    const Color(0xFF111827).withValues(alpha: 0.90),
                    const Color(0xFF1E1B4B).withValues(alpha: 0.84),
                  ]
                : [
                    Colors.white.withValues(alpha: 0.90),
                    const Color(0xFFE0E7FF).withValues(alpha: 0.78),
                  ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFF94A3B8).withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'My QuickChat ID',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: titleCol,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                cleanUser.isNotEmpty ? '@$cleanUser • $name' : name,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: subCol,
                ),
              ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF4F46E5).withValues(alpha: 0.16),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: QrImageView(
                    data: payload,
                    version: QrVersions.auto,
                    size: 196,
                    eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.circle,
                      color: Color(0xFF312E81),
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.circle,
                      color: Color(0xFF4338CA),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                if (phoneNumber.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.phone_outlined,
                          size: 15,
                          color: Color(0xFF475569),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          phoneNumber.trim(),
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ],
                    ),
                  ),
                Text(
                  email,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: payload));
                          if (sheetContext.mounted) {
                            ScaffoldMessenger.of(sheetContext).showSnackBar(
                              const SnackBar(
                                content: Text('QuickChat ID copied!'),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy_rounded, size: 17),
                        label: const Text('Copy ID'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF312E81),
                          side: const BorderSide(color: Color(0xFFA5B4FC)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF4F46E5),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text('Done'),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}
