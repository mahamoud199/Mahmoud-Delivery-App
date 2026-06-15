// ============================================================
// شاشة الدردشة (Chat Screen)
// تُتيح التواصل النصي المباشر بين العميل والسائق
// الرسائل تُحفظ في قاعدة البيانات المحلية مرتبطة بالطلب
// ============================================================

import 'package:flutter/material.dart';                         // مكتبة Flutter الأساسية لبناء الواجهات
import 'package:mahmoud_delivery/theme/app_theme.dart';         // ألوان وثيم التطبيق
import 'package:mahmoud_delivery/models/app_models.dart';       // نموذج ChatMessage
import 'package:mahmoud_delivery/models/database_helper.dart';  // قاعدة البيانات المحلية للرسائل

/// شاشة المحادثة النصية
/// [orderId] - معرف الطلب الذي تنتمي إليه المحادثة
/// [currentUserId] - معرف المستخدم الحالي (للتمييز بين رسائله ورسائل الطرف الآخر)
class ChatScreen extends StatefulWidget {
  final String orderId;        // معرف الطلب
  final String currentUserId;  // معرف المستخدم الحالي
  const ChatScreen({super.key, required this.orderId, required this.currentUserId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();                    // مساعد قاعدة البيانات
  final TextEditingController _messageController = TextEditingController(); // حقل كتابة الرسالة
  List<ChatMessage> _messages = []; // قائمة رسائل المحادثة

  @override
  void initState() {
    super.initState();
    _loadMessages(); // تحميل رسائل المحادثة عند فتح الشاشة
  }

  /// تحميل رسائل المحادثة من قاعدة البيانات بناءً على معرف الطلب
  Future<void> _loadMessages() async {
    final messages = await _dbHelper.getChatMessages(widget.orderId);
    setState(() {
      _messages = messages;
    });
  }

  /// إرسال رسالة جديدة وحفظها في قاعدة البيانات
  Future<void> _sendMessage() async {
    if (_messageController.text.isEmpty) return; // لا ترسل رسائل فارغة

    // إنشاء كائن الرسالة الجديدة
    final newMessage = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(), // معرف فريد بالوقت
      orderId: widget.orderId,
      senderId: widget.currentUserId,
      text: _messageController.text,
      timestamp: DateTime.now(),
    );

    await _dbHelper.sendMessage(newMessage); // حفظ الرسالة في قاعدة البيانات
    _messageController.clear();             // مسح حقل الكتابة
    _loadMessages();                        // تحديث قائمة الرسائل
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('المحادثة مع المندوب'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // قائمة الرسائل قابلة للتمرير
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                // هل هذه الرسالة من المستخدم الحالي؟
                final isMe = msg.senderId == widget.currentUserId;
                return Align(
                  // رسائلي على اليمين، رسائل الطرف الآخر على اليسار
                  alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      // فقاعة ملونة للمرسل، رمادية للمستقبِل
                      color: isMe ? AppTheme.primaryColor : Colors.grey[200],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      msg.text,
                      style: TextStyle(color: isMe ? Colors.white : Colors.black),
                    ),
                  ),
                );
              },
            ),
          ),
          // شريط إدخال الرسالة في أسفل الشاشة
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
            ),
            child: Row(
              children: [
                // حقل كتابة الرسالة
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: const InputDecoration(
                      hintText: 'اكتب رسالتك هنا...',
                      border: InputBorder.none,
                    ),
                  ),
                ),
                // زر إرسال الرسالة
                IconButton(
                  icon: const Icon(Icons.send, color: AppTheme.primaryColor),
                  onPressed: _sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
