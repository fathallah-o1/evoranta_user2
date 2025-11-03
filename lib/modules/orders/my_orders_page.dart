import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iforenta_app_2/modules/orders/my_orders_controller.dart';

class MyOrdersPage extends StatelessWidget {
  const MyOrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    // استخدم الموجود لو كان متسجل، وإلا سجّل جديد
    final c = Get.isRegistered<MyOrdersController>()
        ? Get.find<MyOrdersController>()
        : Get.put(MyOrdersController());

    Widget tabItem(String label, bool active, int count, VoidCallback onTap) {
      return Expanded(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: active ? Colors.brown[800] : Colors.black38,
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (count > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: (active ? Colors.brown[700] : Colors.black26)
                              ?.withOpacity(.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$count',
                          style: TextStyle(
                            color: active ? Colors.brown[800] : Colors.black45,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 2,
                  width: active ? 60 : 0,
                  color: active ? Colors.brown[700] : Colors.transparent,
                ),
              ],
            ),
          ),
        ),
      );
    }

    Widget emptyState(String text) {
      return ListView(
        children: [
          const SizedBox(height: 120),
          Icon(Icons.receipt_long_outlined, size: 56, color: Colors.brown[200]),
          const SizedBox(height: 10),
          Center(
            child: Text(text, style: const TextStyle(color: Colors.black45)),
          ),
        ],
      );
    }

    Widget orderTile(UserOrder o, {required bool isHistory}) {
      final (title, color) = c.statusLabel(o);

      return Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: const EdgeInsets.symmetric(vertical: 8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // السطر العلوي: رقم الطلب + شارة الحالة
              Row(
                children: [
                  Text(
                    '#${o.id}',
                    style: const TextStyle(
                      color: Colors.black54,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: color.withOpacity(.12),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: color.withOpacity(.35)),
                    ),
                    child: Text(
                      title,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // السطر الثاني: التاريخ + عدد الأصناف + الإجمالي
              Row(
                children: [
                  Text(
                    c.formatDate(o.createdAt),
                    style: const TextStyle(color: Colors.black45),
                  ),
                  const SizedBox(width: 6),
                  const Text('•', style: TextStyle(color: Colors.black26)),
                  const SizedBox(width: 6),
                  Text(
                    '${o.itemsCount.toString().padLeft(2, '0')} أصناف',
                    style: const TextStyle(color: Colors.black45),
                  ),
                  const Spacer(),
                  Text(
                    'د.ل ${o.total.toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // الأزرار
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.brown[700],
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: isHistory
                          ? () {
                              Get.snackbar(
                                'تنبيه',
                                'قريبًا: تقييم الطلب #${o.id}',
                              );
                            }
                          : () {
                              Get.toNamed(
                                '/order-tracking',
                                arguments: {'orderId': o.id},
                              );
                            },
                      child: Text(
                        style: TextStyle(color: Colors.white),
                        isHistory ? 'التقييم' : 'تتبع الطلب',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.brown[700]!),
                        foregroundColor: Colors.brown[800],
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () {
                        Get.toNamed(
                          '/order-details',
                          arguments: {'orderId': o.id},
                        );
                      },
                      child: const Text('تفاصيل'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'طلباتي',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          centerTitle: true,
          elevation: 0,
        ),
        body: Obx(() {
          final tab = c.tabIndex.value;
          final curCount = c.current.length;
          final hisCount = c.history.length;

          return Column(
            children: [
              // التبويبات
              Row(
                children: [
                  tabItem('حاليًا', tab == 0, curCount, () {
                    c.tabIndex.value = 0;
                  }),
                  tabItem('السجل', tab == 1, hisCount, () {
                    c.tabIndex.value = 1;
                  }),
                ],
              ),
              const Divider(height: 1),

              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => c.fetch(),
                  child: c.loading.value
                      ? const Center(child: CircularProgressIndicator())
                      : (tab == 0 && curCount == 0)
                      ? emptyState('لا توجد طلبات جارية')
                      : (tab == 1 && hisCount == 0)
                      ? emptyState('لا يوجد سجل طلبات بعد')
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 18),
                          itemCount: tab == 0 ? curCount : hisCount,
                          itemBuilder: (_, i) {
                            final o = tab == 0 ? c.current[i] : c.history[i];
                            return orderTile(o, isHistory: tab == 1);
                          },
                        ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
