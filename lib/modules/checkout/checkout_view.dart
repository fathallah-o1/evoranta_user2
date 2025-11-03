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

              // === إضافة: كرت لاختيار العنوان من عناويني (مثل السلة)
              Obx(() {
                final label =
                    cart.selectedAddress.value?.label ??
                    'اختر العنوان من عناويني';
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
                    onTap: c.pickAddress, // يفتح شاشة العناوين (pickMode)
                  ),
                );
              }),

              // حقل العنوان اليدوي (يبقى كما هو – مطلوب في delivery)
              _Input(
                label: 'العنوان',
                controller: c.addressCtrl,
                validator: (v) => c.statusOrder.value == 'delivery'
                    ? c.req(v, 'العنوان')
                    : null,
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
              const _Section('طريقة الدفع'),
              Obx(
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
    // ignore: unused_element_parameter
    this.keyboardType,
    this.hint,
    this.maxLines = 1,
    // ignore: unused_element_parameter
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
