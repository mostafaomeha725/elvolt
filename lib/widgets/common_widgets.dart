import 'package:flutter/material.dart';
import '../utils/app_theme.dart';
import '../models/models.dart';

// ==================== Avatar Widget ====================
class StudentAvatar extends StatelessWidget {
  final Student student;
  final double size;
  const StudentAvatar({super.key, required this.student, this.size = 44});

  static const _colors = [
    [Color(0xFFEEEDFE), Color(0xFF5340C9)],
    [Color(0xFFE6F1FB), Color(0xFF185FA5)],
    [Color(0xFFEAF3DE), Color(0xFF3B6D11)],
    [Color(0xFFFAEEDA), Color(0xFF854F0B)],
    [Color(0xFFFBEAF0), Color(0xFF993556)],
  ];

  @override
  Widget build(BuildContext context) {
    final idx = student.name.codeUnitAt(0) % _colors.length;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _colors[idx][0],
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          student.initials,
          style: TextStyle(
            color: _colors[idx][1],
            fontWeight: FontWeight.bold,
            fontSize: size * 0.35,
            fontFamily: 'Cairo',
          ),
        ),
      ),
    );
  }
}

// ==================== Payment Badge ====================
class PaymentBadge extends StatelessWidget {
  final bool paid;
  const PaymentBadge({super.key, required this.paid});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: paid ? AppTheme.greenLight : AppTheme.redLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        paid ? 'دفع' : 'لم يدفع',
        style: TextStyle(
          color: paid ? AppTheme.green : AppTheme.red,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          fontFamily: 'Cairo',
        ),
      ),
    );
  }
}

// ==================== Stat Card ====================
class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;
  final IconData icon;
  final VoidCallback? onTap;
  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 8),
            Text(value,
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: color,
                    fontFamily: 'Cairo')),
            Text(title,
                style: const TextStyle(
                    fontSize: 12, color: Colors.grey, fontFamily: 'Cairo')),
          ],
        ),
      ),
    );
  }
}

// ==================== Section Header ====================
class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const SectionHeader({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Cairo')),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

// ==================== Loading Overlay ====================
class LoadingOverlay extends StatelessWidget {
  final bool isLoading;
  final Widget child;
  const LoadingOverlay(
      {super.key, required this.isLoading, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        if (isLoading)
          const ColoredBox(
            color: Colors.black26,
            child: Center(child: CircularProgressIndicator()),
          ),
      ],
    );
  }
}

// ==================== Empty State ====================
class EmptyState extends StatelessWidget {
  final String message;
  final IconData icon;
  const EmptyState(
      {super.key, required this.message, this.icon = Icons.inbox_outlined});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(message,
              style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 16,
                  fontFamily: 'Cairo'),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

// ==================== WhatsApp Button ====================
class WhatsAppButton extends StatelessWidget {
  final String phone;
  final String message;
  const WhatsAppButton({super.key, required this.phone, required this.message});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () => _openWhatsApp(phone, message),
      icon: const Icon(Icons.chat, color: Color(0xFF25D366)),
      tooltip: 'واتساب',
    );
  }

  void _openWhatsApp(String phone, String message) {
    // تم التنفيذ في url_launcher_util.dart
  }
}

// ==================== Confirm Delete Dialog ====================
Future<bool?> showDeleteConfirmDialog(BuildContext context, String name) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('تأكيد الحذف', style: TextStyle(fontFamily: 'Cairo')),
      content: Text('هل تريد حذف "$name" ؟\nلا يمكن التراجع عن هذا الإجراء.',
          style: const TextStyle(fontFamily: 'Cairo')),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء', style: TextStyle(fontFamily: 'Cairo'))),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.red),
          child: const Text('حذف', style: TextStyle(fontFamily: 'Cairo')),
        ),
      ],
    ),
  );
}
