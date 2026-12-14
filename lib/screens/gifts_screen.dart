import 'package:flutter/material.dart';
import '../filters/app_filters.dart';

class GiftsScreen extends StatefulWidget {
  final String userId;

  const GiftsScreen({
    super.key,
    required this.userId,
  });

  @override
  State<GiftsScreen> createState() => _GiftsScreenState();
}

class _GiftsScreenState extends State<GiftsScreen> {
  final TextEditingController _recipientController = TextEditingController(text: "user_2");

  String _selectedCategory = "all";
  int? _maxPrice;
  String _statusMessage = "اختر هدية وحدد المستلم لإرسالها";
  final List<String> _sentLog = [];

  final List> _gifts = [
    {"name": "وردة الشام", "category": "classic", "price": 20, "emoji": "🌹"},
    {"name": "فنجان قهوة عربية", "category": "classic", "price": 50, "emoji": "☕"},
    {"name": "تاج ملكي", "category": "vip", "price": 250, "emoji": "👑"},
    {"name": "سيارة فاخرة", "category": "vip", "price": 500, "emoji": "🏎️"},
    {"name": "صندوق ذهب حوراني", "category": "luxury", "price": 1000, "emoji": "🏆"},
  ];

  void _sendGift(Map<String, dynamic> gift) {
    final recipient = AppFilters.cleanText(_recipientController.text);
    if (recipient.isEmpty) {
      setState(() => _statusMessage = "يرجى إدخال اسم المستلم أولاً");
      return;
    }
    final price = (gift["price"] ?? 0) as int;
    final line = "أرسل ${widget.userId} هدية (${gift["emoji"]} ${gift["name"]}) بقيمة $price عملة إلى $recipient";

    setState(() {
      _statusMessage = line;
      _sentLog.insert(0, "• $line");
    });
  }

  @override
  void dispose() {
    _recipientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visibleGifts = AppFilters.filterItemsByPrice(
      items: _gifts,
      category: _selectedCategory,
      maxPrice: _maxPrice,
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text("الهدايا")),
        body: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _recipientController,
                        decoration: const InputDecoration(
                          labelText: "اسم المستلم داخل الغرفة",
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text("الكل"),
                            selected: _selectedCategory == "all",
                            onSelected: (_) => setState(() => _selectedCategory = "all"),
                          ),
                          ChoiceChip(
                            label: const Text("كلاسيك"),
                            selected: _selectedCategory == "classic",
                            onSelected: (_) => setState(() => _selectedCategory = "classic"),
                          ),
                          ChoiceChip(
                            label: const Text("VIP"),
                            selected: _selectedCategory == "vip",
                            onSelected: (_) => setState(() => _selectedCategory = "vip"),
                          ),
                          ChoiceChip(
                            label: const Text("ملكي"),
                            selected: _selectedCategory == "luxury",
                            onSelected: (_) => setState(() => _selectedCategory = "luxury"),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text("كل الأسعار"),
                            selected: _maxPrice == null,
                            onSelected: (_) => setState(() => _maxPrice = null),
                          ),
                          ChoiceChip(
                            label: const Text("حتى 100"),
                            selected: _maxPrice == 100,
                            onSelected: (_) => setState(() => _maxPrice = 100),
                          ),
                          ChoiceChip(
                            label: const Text("حتى 500"),
                            selected: _maxPrice == 500,
                            onSelected: (_) => setState(() => _maxPrice = 500),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(_statusMessage, style: const TextStyle(color: Colors.amber)),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: visibleGifts.length,
                  itemBuilder: (_, i) {
                    final g = visibleGifts[i];
                    return Card(
                      child: ListTile(
                        leading: Text(g["emoji"], style: const TextStyle(fontSize: 24)),
                        title: Text(g["name"]),
                        subtitle: Text("السعر: ${g["price"]} عملة | الفئة: ${g["category"]}"),
                        trailing: ElevatedButton(
                          onPressed: () => _sendGift(g),
                          child: const Text("إرسال"),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (_sentLog.isNotEmpty) ...[
                const Divider(),
                const Text("سجل الإرسال:", style: TextStyle(fontWeight: FontWeight.bold)),
                SizedBox(
                  height: 70,
                  child: ListView.builder(
                    itemCount: _sentLog.length,
                    itemBuilder: (_, i) => Text(_sentLog[i]),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
