import 'package:flutter/material.dart';
import 'package:mahmoud_delivery/theme/app_theme.dart';
import 'package:mahmoud_delivery/services/ai_service.dart';

class AIChatbotScreen extends StatefulWidget {
  final String userId;
  const AIChatbotScreen({super.key, required this.userId});
  @override
  State<AIChatbotScreen> createState() => _AIChatbotScreenState();
}

class _AIChatbotScreenState extends State<AIChatbotScreen> with SingleTickerProviderStateMixin {
  final AIService _ai = AIService();
  final TextEditingController _ctrl = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final List<_ChatMsg> _msgs = [];
  bool _isTyping = false;
  late AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..repeat(reverse: true);
    // Welcome message
    _msgs.add(_ChatMsg(text: 'مرحباً بك! 👋\n\nأنا المساعد الذكي لتطبيق محمود 🤖\n\nكيف أقدر أساعدك اليوم؟', isBot: true, type: ResponseType.greeting));
  }

  @override
  void dispose() { _pulseCtrl.dispose(); _ctrl.dispose(); _scroll.dispose(); super.dispose(); }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    setState(() { _msgs.add(_ChatMsg(text: text, isBot: false)); _isTyping = true; });
    _ctrl.clear();
    _scrollDown();
    // Simulate thinking delay
    await Future.delayed(const Duration(milliseconds: 800));
    final response = await _ai.processMessage(text, widget.userId);
    if (mounted) {
      setState(() { _msgs.add(_ChatMsg(text: response.text, isBot: true, type: response.type, canEscalate: response.canEscalate)); _isTyping = false; });
      _scrollDown();
    }
  }

  void _scrollDown() { Future.delayed(const Duration(milliseconds: 100), () { if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent + 100, duration: const Duration(milliseconds: 300), curve: Curves.easeOut); }); }

  void _sendQuick(String text) { _ctrl.text = text; _send(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).cardColor,
        elevation: 0,
        title: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.smart_toy_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('المساعد الذكي', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color!, fontWeight: FontWeight.bold, fontSize: 16)),
            Row(children: [
              Container(width: 6, height: 6, decoration: const BoxDecoration(color: AppTheme.successColor, shape: BoxShape.circle)),
              const SizedBox(width: 4),
              Text('متصل الآن', style: TextStyle(color: Colors.grey[500], fontSize: 11)),
            ]),
          ]),
        ]),
      ),
      body: Column(children: [
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.all(16),
            itemCount: _msgs.length + (_isTyping ? 1 : 0),
            itemBuilder: (ctx, i) {
              if (i == _msgs.length && _isTyping) return _typingIndicator();
              return _buildMsg(_msgs[i]);
            },
          ),
        ),
        // Quick actions
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(children: [
            _quickBtn('📦 أين طلبي', 'أين طلبي'),
            _quickBtn('❌ إلغاء طلب', 'إلغاء الطلب'),
            _quickBtn('⏱️ وقت التوصيل', 'كم يوصل الطلب'),
            _quickBtn('💳 طرق الدفع', 'طرق الدفع'),
            _quickBtn('📝 شكوى', 'عندي مشكلة'),
          ]),
        ),
        // Input
        Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -2))],
          ),
          child: Row(children: [
            Expanded(child: TextField(
              controller: _ctrl,
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                hintText: 'اكتب رسالتك...',
                hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
                filled: true,
                fillColor: Theme.of(context).scaffoldBackgroundColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
            )),
            const SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(24)),
              child: IconButton(icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20), onPressed: _send),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _buildMsg(_ChatMsg msg) {
    final isBot = msg.isBot;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: isBot ? MainAxisAlignment.start : MainAxisAlignment.end,
        children: [
          if (isBot) ...[
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.smart_toy_rounded, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isBot ? Theme.of(context).cardColor : AppTheme.primaryColor,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16), topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isBot ? 4 : 16), bottomRight: Radius.circular(isBot ? 16 : 4),
                ),
                border: isBot ? Border.all(color: Theme.of(context).dividerColor) : null,
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 6, offset: const Offset(0, 2))],
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(msg.text, style: TextStyle(color: isBot ? Theme.of(context).textTheme.bodyLarge!.color! : Colors.white, fontSize: 13, height: 1.5)),
                if (msg.canEscalate) ...[
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () => _sendQuick('عندي مشكلة'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: AppTheme.warningColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.support_agent_rounded, size: 14, color: AppTheme.warningColor),
                        SizedBox(width: 4),
                        Text('تصعيد للإدارة', style: TextStyle(color: AppTheme.warningColor, fontSize: 11, fontWeight: FontWeight.bold)),
                      ]),
                    ),
                  ),
                ],
                if (msg.type == ResponseType.escalated) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: AppTheme.successColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                    child: const Text('✅ تم التصعيد بنجاح', style: TextStyle(color: AppTheme.successColor, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ],
              ]),
            ),
          ),
          if (!isBot) const SizedBox(width: 8),
          if (!isBot) CircleAvatar(radius: 16, backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15), child: const Icon(Icons.person, size: 16, color: AppTheme.primaryColor)),
        ],
      ),
    );
  }

  Widget _typingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        Container(width: 32, height: 32, decoration: BoxDecoration(gradient: AppTheme.primaryGradient(), borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.smart_toy_rounded, color: Colors.white, size: 16)),
        const SizedBox(width: 8),
        AnimatedBuilder(
          animation: _pulseCtrl,
          builder: (_, __) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16), border: Border.all(color: Theme.of(context).dividerColor)),
            child: Row(mainAxisSize: MainAxisSize.min, children: List.generate(3, (i) => AnimatedContainer(
              duration: Duration(milliseconds: 300 + i * 150),
              margin: const EdgeInsets.symmetric(horizontal: 2),
              width: 8, height: 8,
              decoration: BoxDecoration(color: AppTheme.primaryColor.withValues(alpha: 0.3 + _pulseCtrl.value * 0.5), shape: BoxShape.circle),
            ))),
          ),
        ),
      ]),
    );
  }

  Widget _quickBtn(String label, String cmd) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ActionChip(
        label: Text(label, style: const TextStyle(fontSize: 11)),
        onPressed: () => _sendQuick(cmd),
        backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.08),
        side: BorderSide(color: AppTheme.primaryColor.withValues(alpha: 0.2)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}

class _ChatMsg {
  final String text;
  final bool isBot;
  final ResponseType type;
  final bool canEscalate;
  _ChatMsg({required this.text, required this.isBot, this.type = ResponseType.info, this.canEscalate = false});
}
