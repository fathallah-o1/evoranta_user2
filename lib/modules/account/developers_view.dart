import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class DevelopersViewPage extends StatelessWidget {
  const DevelopersViewPage({super.key});

  static const Color _brown = Color(0xFF6F3F17);
  static const Color _bg = Color(0xFFF7F7FA);
  static const Color _tile = Colors.white;
  static const Color _textMute = Color(0xFF7A7A7F);
  static const Radius _r = Radius.circular(18);

  void _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    Get.snackbar('تم النسخ', text, snackPosition: SnackPosition.BOTTOM);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: _bg,
          centerTitle: true,
          title: const Text(
            'مطوّرو البرنامج',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: Colors.black87,
            ),
          ),
          iconTheme: const IconThemeData(color: Colors.black87),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            // نبذة الشركة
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: _brown.withOpacity(.10),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.auto_awesome_rounded, color: _brown),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Brainware',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          // نص احترافي مختصر وجذاب
                          'نحن Brainware — فريق هندسة برمجيات يبتكر حلولاً عملية وأنيقة للأعمال. '
                          'قمنا بتصميم وتطوير تطبيق EVORANTA من الصفر: واجهات سلسة، تجربة مستخدم مدروسة، وربط متكامل مع الخادم وقواعد البيانات. '
                          'نؤمن بالجودة، والسرعة، والدعم المستمر لضمان نجاح مشروعك على أرض الواقع.',
                          style: TextStyle(color: _textMute, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // من خدم التطبيق
            const _SectionHeader('من خدم التطبيق'),
            _DevCard(
              name: 'فتح الله خالد',
              role: 'مهندس برمجيات',
              phone: '0945198888',
              onCopy: _copy,
            ),
            const SizedBox(height: 10),
            _DevCard(
              name: 'عبدالرحيم خالد',
              role: 'مهندس برمجيات',
              phone: '0945098888',
              onCopy: _copy,
            ),
            const SizedBox(height: 10),
            _DevCard(
              name: 'عبدالله الصالحين',
              role: 'مهندس برمجيات',
              phone: '0942398149',
              onCopy: _copy,
            ),

            const SizedBox(height: 18),

            // رسالة قصيرة عن أسلوب العمل
            Container(
              padding: const EdgeInsets.all(16),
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
              child: const Text(
                'أسلوبنا: نهتم بالتفاصيل الصغيرة التي تصنع الفرق — من الأداء والاستقرار إلى سهولة الاستخدام ودقة الهوية البصرية. '
                'هدفنا تقديم منتج يعبّر عن علامتك ويكبر مع نموّ أعمالك.',
                style: TextStyle(color: _textMute, height: 1.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 10),
      child: Text(
        text,
        style: const TextStyle(
          color: _textMute,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  static const Color _textMute = Color(0xFF7A7A7F);
}

class _DevCard extends StatelessWidget {
  const _DevCard({
    required this.name,
    required this.role,
    required this.phone,
    required this.onCopy,
  });

  final String name;
  final String role;
  final String phone;
  final void Function(String) onCopy;

  static const Color _tile = Colors.white;
  static const Color _textMute = Color(0xFF7A7A7F);
  static const Radius _r = Radius.circular(18);
  static const Color _brown = Color(0xFF6F3F17);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onLongPress: () => onCopy(phone), // نسخ الرقم بالضغط المطوّل
      borderRadius: const BorderRadius.all(_r),
      child: Ink(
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
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _brown.withOpacity(.10),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.engineering_rounded, color: _brown),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w900, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(role, style: const TextStyle(color: _textMute)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.phone_rounded,
                          size: 18, color: Colors.black54),
                      const SizedBox(width: 6),
                      Text(
                        phone,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_left_rounded, color: Colors.black38),
          ],
        ),
      ),
    );
  }
}
