import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../data/models/user.dart';

class ProfileViewPage extends StatelessWidget {
  const ProfileViewPage({super.key});

  static const Color _brown = Color(0xFF6F3F17);
  static const Color _bg = Color(0xFFF7F7FA);
  static const Color _tile = Colors.white;
  static const Color _textMute = Color(0xFF7A7A85);
  static const Radius _r = Radius.circular(18);

  @override
  Widget build(BuildContext context) {
    final UserModel u = Get.arguments as UserModel;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: _bg,
          centerTitle: true,
          title: const Text(
            'عرض البيانات',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: Colors.black87,
            ),
          ),
          iconTheme: const IconThemeData(color: Colors.black87),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          children: [
            // هيدر
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _tile,
                borderRadius: const BorderRadius.all(_r),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(.05),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: _brown.withOpacity(.08),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.person_outline, size: 40, color: _brown),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          u.username,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 20,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          u.phone,
                          style: const TextStyle(
                            color: _textMute,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // تفاصيل
            _FieldCard(
              title: 'الاسم',
              value: u.username,
              icon: Icons.badge_outlined,
            ),
            const SizedBox(height: 10),
            _FieldCard(
              title: 'رقم الهاتف',
              value: u.phone,
              icon: Icons.phone_outlined,
            ),
            const SizedBox(height: 10),
            _FieldCard(
              title: 'تاريخ الإنشاء',
              value: (u.createdAt != null) ? u.createdAt!.toString() : 'غير محدد',
              icon: Icons.calendar_month_outlined,
            ),

            const SizedBox(height: 18),
            TextButton.icon(
              onPressed: () => Get.back(),
              icon: const Icon(Icons.check_circle_outline, color: _brown),
              label: const Text(
                'تم',
                style: TextStyle(color: _brown, fontWeight: FontWeight.w800),
              ),
              style: TextButton.styleFrom(
                backgroundColor: _tile,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldCard extends StatelessWidget {
  const _FieldCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  final String title;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: _tile,
        borderRadius: const BorderRadius.all(_r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.04),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.black87),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: _textMute, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  value.isEmpty ? '— —' : value,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const Color _tile = Colors.white;
  static const Color _textMute = Color(0xFF7A7A85);
  static const Radius _r = Radius.circular(18);
}
