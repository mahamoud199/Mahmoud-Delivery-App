// ============================================================
// شاشة اختيار العناوين المحفوظة (Address Selection Screen)
// تُتيح للمستخدم إدارة عناوين التوصيل المحفوظة
// إضافة عناوين جديدة وتحديد العنوان الافتراضي
// ============================================================

import 'package:flutter/material.dart';                          // مكتبة Flutter الأساسية لبناء الواجهات
import 'package:mahmoud_delivery/theme/app_theme.dart';          // ألوان وثيم التطبيق الموحد
import 'package:mahmoud_delivery/models/database_helper.dart';  // مساعد قاعدة البيانات المحلية SQLite

/// شاشة إدارة العناوين المحفوظة للمستخدم
/// تعرض قائمة العناوين المحفوظة وتسمح بإضافة عناوين جديدة
class AddressSelectionScreen extends StatefulWidget {
  const AddressSelectionScreen({super.key});

  @override
  State<AddressSelectionScreen> createState() => _AddressSelectionScreenState();
}

class _AddressSelectionScreenState extends State<AddressSelectionScreen> {
  List<Map<String, dynamic>> _savedAddresses = []; // قائمة العناوين المحفوظة
  final DatabaseHelper _dbHelper = DatabaseHelper(); // مساعد قاعدة البيانات

  // حقول التحكم بنصوص حوار إضافة العنوان
  final _titleController = TextEditingController();   // اسم العنوان (منزل/عمل)
  final _addressController = TextEditingController(); // تفاصيل العنوان

  @override
  void initState() {
    super.initState();
    _loadSavedAddresses(); // تحميل العناوين عند بدء الشاشة
  }

  @override
  void dispose() {
    // تحرير الموارد عند إغلاق الشاشة لتجنب تسرب الذاكرة
    _titleController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  /// تحميل العناوين المحفوظة من قاعدة البيانات المحلية
  Future<void> _loadSavedAddresses() async {
    final addresses = await _dbHelper.getAddresses();
    setState(() {
      _savedAddresses = addresses;
    });
  }

  /// عرض حوار إضافة عنوان جديد
  Future<void> _showAddAddressDialog() async {
    _titleController.clear();   // مسح حقل الاسم
    _addressController.clear(); // مسح حقل التفاصيل

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إضافة عنوان جديد', textAlign: TextAlign.center),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min, // تصغير الحوار بحسب المحتوى
          children: [
            // حقل اسم العنوان
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: 'اسم العنوان (منزل، عمل...)',
                prefixIcon: const Icon(Icons.label_outline),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(height: 12),
            // حقل تفاصيل العنوان (متعدد الأسطر)
            TextField(
              controller: _addressController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'تفاصيل العنوان',
                prefixIcon: const Icon(Icons.location_on_outlined),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), // إلغاء الحوار
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              // التحقق من عدم فراغ الحقول
              if (_titleController.text.isEmpty || _addressController.text.isEmpty) return;

              // حفظ مرجع الـ messenger قبل await لتجنب تحذير use_build_context_synchronously
              final messenger = ScaffoldMessenger.of(context);

              // حفظ العنوان الجديد في قاعدة البيانات
              await _dbHelper.addAddress({
                'title': _titleController.text.trim(),
                'address_line': _addressController.text.trim(),
                'latitude': 15.5527,   // إحداثيات الخرطوم الافتراضية
                'longitude': 32.5324,
                'is_default': _savedAddresses.isEmpty ? 1 : 0, // أول عنوان = افتراضي
              });
              if (context.mounted) Navigator.pop(context); // إغلاق الحوار
              await _loadSavedAddresses(); // تحديث القائمة
              if (mounted) {
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('تم حفظ العنوان بنجاح ✓'),
                    backgroundColor: AppTheme.successColor,
                  ),
                );
              }
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('العناوين المحفوظة'),
        centerTitle: true,
      ),
      // زر عائم لإضافة عنوان جديد
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddAddressDialog,
        icon: const Icon(Icons.add_location_alt),
        label: const Text('إضافة عنوان'),
        backgroundColor: AppTheme.primaryColor,
      ),
      body: _savedAddresses.isEmpty
          // حالة القائمة الفارغة
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.location_off_outlined, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  const Text(
                    'لا توجد عناوين محفوظة',
                    style: TextStyle(fontSize: 18, color: AppTheme.subTextColor),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'اضغط على + لإضافة عنوان جديد',
                    style: TextStyle(color: AppTheme.subTextColor),
                  ),
                ],
              ),
            )
          // قائمة العناوين المحفوظة
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _savedAddresses.length,
              itemBuilder: (context, index) {
                final addr = _savedAddresses[index];
                final isDefault = addr['is_default'] == 1; // هل هو العنوان الافتراضي؟
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(12),
                    // حدود ملونة للعنوان الافتراضي
                    border: Border.all(
                      color: isDefault ? AppTheme.primaryColor : Colors.grey.withValues(alpha: 0.3),
                      width: isDefault ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      // أيقونة الموقع ملونة للعنوان الافتراضي
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isDefault
                              ? AppTheme.primaryColor.withValues(alpha: 0.1)
                              : Colors.grey.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.location_on,
                          color: isDefault ? AppTheme.primaryColor : Colors.grey,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                // اسم العنوان
                                Text(
                                  addr['title'] ?? 'عنوان',
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                                // شارة "افتراضي" للعنوان الافتراضي
                                if (isDefault) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryColor,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'افتراضي',
                                      style: TextStyle(color: Colors.white, fontSize: 10),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            // تفاصيل العنوان النصية
                            Text(
                              addr['address_line'] ?? '',
                              style: const TextStyle(color: AppTheme.subTextColor, fontSize: 13),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
