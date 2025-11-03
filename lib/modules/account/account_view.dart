import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'account_controller.dart';

class AccountView extends GetView<AccountController> {
  const AccountView({super.key});

  static const Color _brown = Color(0xFF6F3F17);
  static const Color _bg = Color(0xFFF7F7FA);
  static const Color _tile = Colors.white;
  static const Color _textMute = Color(0xFF7A7A85);
  static const Radius _r = Radius.circular(18);

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<AccountController>()) {
      Get.put(AccountController(), permanent: true);
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        body: RefreshIndicator(
          onRefresh: controller.fetchProfile,
          color: _brown,
          child: CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                elevation: 0,
                backgroundColor: _bg,
                centerTitle: true,
                title: const Text(
                  'حسابي',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Colors.black87,
                  ),
                ),
                automaticallyImplyLeading: false,
              ),

              // Header
              SliverToBoxAdapter(
                child: Obx(() {
                  final u = controller.user.value;
                  final busy = controller.loading.value && u == null;

                  return GestureDetector(
                    onTap: controller.openProfileView, // فتح عرض البيانات
                    child: Container(
                      margin: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                      padding: const EdgeInsets.all(16),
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
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: _brown.withOpacity(.08),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const Icon(
                                Icons.person_outline,
                                size: 34,
                                color: _brown,
                              ),
                            ],
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: busy
                                ? const _ShimmerLines()
                                : Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        u?.username ?? '— —',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 18,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        u?.phone ?? '',
                                        style: const TextStyle(
                                          color: _textMute,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                          IconButton(
                            onPressed: controller.openProfileView,
                            icon: Icon(
                              Icons.qr_code_2_rounded,
                              color: Colors.black.withOpacity(.35),
                            ),
                            tooltip: 'عرض البيانات',
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),

              // Quick cards
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: _QuickCard(
                          title: 'السلة',
                          icon: Icons.shopping_cart_outlined,
                          onTap: controller.goToCart,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _QuickCard(
                          title: 'المفضلة',
                          icon: Icons.favorite_border_rounded,
                          onTap: controller.goToFavorites,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 18)),

              // الحساب
              const SliverToBoxAdapter(child: _SectionHeader('الحساب')),
              SliverToBoxAdapter(
                child: _ListGroup(
                  children: [
                    _ListTileItem(
                      title: 'عناويني',
                      leading: Icons.location_on_outlined,
                      onTap: controller.goToAddress,
                    ),
                    _ListTileItem(
                      title: 'المعلومات الشخصية',
                      leading: Icons.person_outline,
                      onTap: controller.goToGeneralInfo,
                    ),
                    _ListTileItem(
                      title: 'عرض البيانات',
                      leading: Icons.badge_outlined,
                      onTap: controller.openProfileView,
                    ),
                  ],
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 16)),

              // الطلبات
              SliverToBoxAdapter(
                child: _ListGroup(
                  children: [
                    _ListTileItem(
                      title: 'الطلبات',
                      leading: Icons.receipt_long_outlined,
                      onTap: controller.goToOrders,
                    ),
                  ],
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 16)),

              // الإعدادات
              const SliverToBoxAdapter(child: _SectionHeader('الإعدادات')),
              SliverToBoxAdapter(
                child: _ListGroup(
                  children: [
                    _ListTileItem(
                      title: 'الأسئلة الشائعة',
                      leading: Icons.help_outline_rounded,
                      onTap: controller.goToFAQ,
                    ),
                    _ListTileItem(
                      title: 'الأحكام والشروط',
                      leading: Icons.description_outlined,
                      onTap: controller.goToTerms,
                    ),
                    _ListTileItem(
                      title: 'من نحن',
                      leading: Icons.info_outline,
                      onTap: controller.goToAbout,
                    ),
                    // === NEW: مطوّرو البرنامج
                    _ListTileItem(
                      title: 'مطوّرو البرنامج',
                      leading: Icons.developer_mode_outlined,
                      onTap: controller.openDevelopers, // جديد
                    ),
                  ],
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 24)),

              // خروج
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextButton.icon(
                    onPressed: controller.logout,
                    icon: const Icon(Icons.logout_rounded, color: Colors.red),
                    label: const Text(
                      'تسجيل الخروج',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 14,
                      ),
                      backgroundColor: _tile,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 26)),
            ],
          ),
        ),
      ),
    );
  }
}

/* ------------------ Widgets مساعدة (بدون تغيير) ------------------ */

class _QuickCard extends StatelessWidget {
  const _QuickCard({
    required this.title,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: const BorderRadius.all(AccountView._r),
      child: Ink(
        height: 86,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.all(AccountView._r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(.05),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AccountView._brown.withOpacity(.10),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: AccountView._brown),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const Icon(Icons.chevron_left_rounded, color: Colors.black38),
            ],
          ),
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
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Text(
        text,
        style: const TextStyle(
          color: AccountView._textMute,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _ListGroup extends StatelessWidget {
  const _ListGroup({required this.children, super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.all(AccountView._r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.04),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }
}

class _ListTileItem extends StatelessWidget {
  const _ListTileItem({
    required this.title,
    required this.leading,
    required this.onTap,
    this.trailingText,
  });

  final String title;
  final IconData leading;
  final VoidCallback onTap;
  final String? trailingText;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: const BorderRadius.all(AccountView._r),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Icon(leading, color: Colors.black87),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.right,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            if (trailingText != null) ...[
              const SizedBox(width: 8),
              Text(
                trailingText!,
                style: const TextStyle(color: AccountView._textMute),
              ),
            ],
            const SizedBox(width: 8),
            const Icon(Icons.chevron_left_rounded, color: Colors.black38),
          ],
        ),
      ),
    );
  }
}

class _ShimmerLines extends StatelessWidget {
  const _ShimmerLines();

  @override
  Widget build(BuildContext context) {
    Widget box(double w, double h) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: const Color(0xFFEDEDED),
            borderRadius: BorderRadius.circular(8),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [box(140, 16), const SizedBox(height: 8), box(110, 12)],
    );
  }
}
