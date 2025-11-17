// lib/modules/checkout/checkout_view.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'checkout_controller.dart';
import 'package:iforenta_app_2/modules/cart/cart_controller.dart';

class CheckoutView extends StatelessWidget {
  const CheckoutView({super.key});

  static const _brown = Color(0xFF6F3F17);
  static const _light = Color(0xFFF6F5F3);
  static const _border = Color(0xFFE8E5E0);

  @override
  Widget build(BuildContext context) {
    final c = Get.put(CheckoutController());
    final cart = Get.find<CartController>();

    // تسمية واجهة لطريقة الدفع المختارة (عرض فقط)
    final RxString paymentLabel = ''.obs;
    paymentLabel.value = _paymentName(c.payment.value);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: const Text('إتمام الطلب'),
          backgroundColor: Colors.white,
          elevation: 0,
          foregroundColor: Colors.black87,
        ),
        body: Form(
          key: c.formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            children: [
              const _Section('معلومات التوصيل'),

              Obx(() {
                final label =
                    cart.selectedAddress.value?.label ?? 'اختر العنوان من عناويني';
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _border),
                  ),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.location_on_outlined),
                    title: Text(label),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: c.pickAddress,
                  ),
                );
              }),

              _Input(
                label: 'العنوان',
                controller: c.addressCtrl,
                validator: (v) =>
                    c.statusOrder.value == 'delivery' ? c.req(v, 'العنوان') : null,
                hint: 'المدينة / الشارع / أقرب معلم...',
                maxLines: 2,
              ),
              const SizedBox(height: 10),

              const _Section('طريقة الاستلام'),
              Obx(
                () => Row(
                  children: [
                    ChoiceChip(
                      label: const Text('توصيل'),
                      selected: c.statusOrder.value == 'delivery',
                      onSelected: (_) => c.statusOrder.value = 'delivery',
                      selectedColor: _brown.withOpacity(.15),
                    ),
                    const SizedBox(width: 10),
                    ChoiceChip(
                      label: const Text('استلام'),
                      selected: c.statusOrder.value == 'pickup',
                      onSelected: (_) => c.statusOrder.value = 'pickup',
                      selectedColor: _brown.withOpacity(.15),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // ======================= طريقة الدفع (مربّع + BottomSheet) =======================
              const _Section('طريقة الدفع'),
              Obx(() {
                final title = paymentLabel.value.isEmpty
                    ? _paymentName(c.payment.value)
                    : paymentLabel.value;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: _border),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.account_balance_wallet_outlined),
                    title: Text(title),
                    subtitle: const Text('حدد طريقة الدفع'),
                    trailing: const Icon(Icons.keyboard_arrow_down),
                    onTap: () => _showPaymentSheet(
                      context: context,
                      c: c,
                      setLabel: (txt) => paymentLabel.value = txt,
                    ),
                    onLongPress: () => _showPaymentSheet(
                      context: context,
                      c: c,
                      setLabel: (txt) => paymentLabel.value = txt,
                    ),
                  ),
                );
              }),

              // نبقي الراديو القديم بدون حذف (مخفي بصريًا — المنطق كما هو)
              Visibility(
                visible: false,
                child: Obx(
                  () => Row(
                    children: [
                      Radio<int>(
                        value: 0,
                        groupValue: c.payment.value,
                        onChanged: (v) => c.payment.value = v ?? 0,
                        activeColor: _brown,
                      ),
                      const Text('نقدًا عند التسليم'),
                      const SizedBox(width: 18),
                      Radio<int>(
                        value: 1,
                        groupValue: c.payment.value,
                        onChanged: (v) => c.payment.value = v ?? 0,
                        activeColor: _brown,
                      ),
                      const Text('بطاقة/أخرى'),
                    ],
                  ),
                ),
              ),
              // ==================== نهاية تعديل واجهة الدفع ====================

              const SizedBox(height: 20),
              const _Section('مراجعة المبلغ'),
              _Card(
                child: Obx(
                  () => Column(
                    children: [
                      _row('سعر الأصناف', cart.subtotal.value),
                      _row('التوصيل', cart.delivery.value),
                      _row('الخدمات', cart.services.value),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'الإجمالي',
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                          Text(
                            'د.ل ${cart.total.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),
              Obx(
                () => SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: c.isPlacing.value ? null : c.placeOrder,
                    icon: c.isPlacing.value
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_circle_outline),
                    label: Text(
                      c.isPlacing.value ? 'جارٍ الإرسال...' : 'تأكيد الطلب',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _brown,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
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

  static Widget _row(String label, num v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            Text(
              'د.ل ${v.toStringAsFixed(0)}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );

  static String _paymentName(int v) => (v == 0) ? 'نقدًا عند التسليم' : 'بطاقة/أخرى';

  // =============== BottomSheet ===============
  static Future<void> _showPaymentSheet({
    required BuildContext context,
    required CheckoutController c,
    required void Function(String label) setLabel,
  }) async {
    // تعريف الخيارات (لوغوهات عبر assets مع fallback إلى Icon)
    final options = <_PayOpt>[
      _PayOpt(
        key: 'cash',
        label: 'نقدًا',
        groupValue: 0,
        asset: 'assets/pay/cash.png',
        fallback: Icons.attach_money_rounded,
      ),
      _PayOpt(
        key: 'wallet',
        label: 'محفظة',
        groupValue: 1,
        asset: 'assets/pay/wallet.png',
        fallback: Icons.account_balance_wallet_rounded,
        trailing: _WalletTrailing(),
      ),
      _PayOpt(
        key: 'sdad',
        label: 'سداد',
        groupValue: 1,
        asset: 'assets/pay/sdad.png',
        fallback: Icons.bolt_rounded,
      ),
      _PayOpt(
        key: 'masrafy',
        label: 'مصرفي باي (الجمهورية)',
        groupValue: 1,
        asset: 'assets/pay/masrafy_pay.png',
        fallback: Icons.account_balance_rounded,
      ),
      _PayOpt(
        key: 'yesser',
        label: 'يسر أونلاين (التجاري)',
        groupValue: 1,
        asset: 'assets/pay/yesser.png',
        fallback: Icons.cloud_done_rounded,
      ),
      _PayOpt(
        key: 'sahari',
        label: 'صحاري باي (الصحاري)',
        groupValue: 1,
        asset: 'assets/pay/installments.png',
        fallback: Icons.account_balance_rounded,
      ),
      _PayOpt(
        key: 'bank',
        label: 'البطاقة المصرفية (أخرى)',
        groupValue: 1,
        asset: 'assets/pay/bank_card.png',
        fallback: Icons.credit_card_rounded,
      ),
      _PayOpt(
        key: 'edf3ali',
        label: 'ادفعلي',
        groupValue: 1,
        asset: 'assets/pay/edf3ali.png',
        fallback: Icons.payments_rounded,
      ),
      _PayOpt(
        key: 'mobicash',
        label: 'موبي كاش',
        groupValue: 1,
        asset: 'assets/pay/mobicash.png',
        fallback: Icons.qr_code_scanner_rounded,
      ),
    ];

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.black12,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 12),
              const Text('حدد طريقة الدفع',
                  style: TextStyle(fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),

              Flexible(
                child: Obx(() {
                  final selectedKey = c.gatewayKey.value;
                  return ListView.builder(
                    shrinkWrap: true,
                    itemCount: options.length,
                    padding: const EdgeInsets.only(bottom: 8),
                    itemBuilder: (_, i) => _PaymentTile(
                      opt: options[i],
                      selectedKey: selectedKey,
                      onPick: (opt) {
                        // ضبط البوابة المختارة
                        c.setGateway(opt.key);
                        // ضبط طريقة الدفع 0/1 للحفاظ على منطقك الأصلي
                        c.payment.value = opt.groupValue;
                        // تحديث التسمية الظاهرة
                        setLabel(opt.label);
                      },
                    ),
                  );
                }),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _brown,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('تأكيد'),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/* ---------------- Widgets صغيرة ---------------- */

class _Section extends StatelessWidget {
  const _Section(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w900)),
    );
  }
}

class _Input extends StatelessWidget {
  const _Input({
    required this.label,
    this.controller,
    this.validator,
    this.keyboardType,
    this.hint,
    this.maxLines = 1,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final String? hint;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: CheckoutView._light,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: CheckoutView._border),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CheckoutView._light,
        borderRadius: BorderRadius.circular(14),
        border: const Border.fromBorderSide(
          BorderSide(color: CheckoutView._border),
        ),
      ),
      child: child,
    );
  }
}

/* ---------------- مكوّنات الدفع ---------------- */

class _PayOpt {
  final String key;
  final String label;
  final int groupValue; // 0: نقد | 1: غير ذلك (يحافظ على منطقك)
  final String asset;
  final IconData fallback;
  final Widget? trailing;
  _PayOpt({
    required this.key,
    required this.label,
    required this.groupValue,
    required this.asset,
    required this.fallback,
    this.trailing,
  });
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({
    required this.opt,
    required this.selectedKey,
    required this.onPick,
  });

  final _PayOpt opt;
  final String selectedKey;
  final void Function(_PayOpt) onPick;

  @override
  Widget build(BuildContext context) {
    final selected = selectedKey == opt.key;
    return InkWell(
      onTap: () => onPick(opt),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? CheckoutView._light : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: CheckoutView._border),
        ),
        child: Row(
          children: [
            _Logo(asset: opt.asset, fallback: opt.fallback),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                opt.label,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              ),
            ),
            if (opt.trailing != null) opt.trailing!,
            Radio<String>(
              value: opt.key,
              groupValue: selectedKey,
              onChanged: (_) => onPick(opt),
              activeColor: CheckoutView._brown,
            ),
          ],
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo({required this.asset, required this.fallback});
  final String asset;
  final IconData fallback;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: 28,
      child: Image.asset(
        asset,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Icon(fallback, color: CheckoutView._brown),
      ),
    );
  }
}

class _WalletTrailing extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: CheckoutView._border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text('شحن  +', style: TextStyle(color: Colors.red)),
        ),
        const SizedBox(width: 10),
        const Text('0'),
        const SizedBox(width: 6),
      ],
    );
  }
}
