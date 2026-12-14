import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class ChestsScreen extends StatefulWidget {
  final String baseUrl;
  final String userId;

  const ChestsScreen({
    super.key,
    required this.baseUrl,
    required this.userId,
  });

  @override
  State<ChestsScreen> createState() => _ChestsScreenState();
}

class _ChestsScreenState extends State<ChestsScreen> {
  int _balance = 0;
  bool _opening = false;
  String _chestStatus = "افتح صندوق الكنز للحصول على مكافأة فورية";
  final List<String> _lootLog = [];

  final List> _chests = [
    {"id": "bronze", "name": "صندوق الكنز البرونزي", "cost": 50, "icon": "📦"},
    {"id": "silver", "name": "صندوق الكنز الفضي", "cost": 150, "icon": "🧰"},
    {"id": "gold", "name": "صندوق الكنز الذهبي", "cost": 400, "icon": "👑"},
  ];

  @override
  void initState() {
    super.initState();
    _loadBalance();
  }

  Future<void> _loadBalance() async {
    try {
      final res = await http.get(Uri.parse("${widget.baseUrl}/api/wallet/${widget.userId}"));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        setState(() => _balance = data["balance"] ?? 0);
      }
    } catch (e) {
      setState(() => _chestStatus = "تعذر جلب الرصيد: $e");
    }
  }

  Future<void> _openChest(Map<String, dynamic> chest) async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      final chestId = chest["id"];
      final res = await http.post(
        Uri.parse("${widget.baseUrl}/api/chest/open?user_id=${widget.userId}&chest_type=$chestId"),
      );
      final data = jsonDecode(res.body);
      if (data["ok"] == true) {
        final msg = data["message"] ?? "تم فتح الصندوق بنجاح";
        setState(() {
          _balance = data["balance"] ?? _balance;
          _chestStatus = msg;
          _lootLog.insert(0, "• ${chest["icon"]} $msg");
        });
      } else {
        setState(() {
          _chestStatus = data["error"] ?? "لا يمكن فتح الصندوق حالياً";
        });
      }
    } catch (e) {
      setState(() {
        _chestStatus = "خطأ في الاتصال بالخادم: $e";
      });
    } finally {
      setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text("الكنوز")),
        body: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("المستخدم: ${widget.userId}"),
                      Text(
                        "الرصيد: $_balance عملة",
                        style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(_chestStatus, style: const TextStyle(fontSize: 14)),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: _chests.length,
                  itemBuilder: (_, i) {
                    final chest = _chests[i];
                    return Card(
                      child: ListTile(
                        leading: Text(chest["icon"], style: const TextStyle(fontSize: 26)),
                        title: Text(chest["name"]),
                        subtitle: Text("تكلفة الفتح: ${chest["cost"]} عملة"),
                        trailing: ElevatedButton(
                          onPressed: _opening ? null : () => _openChest(chest),
                          child: const Text("فتح"),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const Text("سجل الغنائم:", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              SizedBox(
                height: 90,
                child: Card(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(10),
                    itemCount: _lootLog.length,
                    itemBuilder: (_, i) => Text(_lootLog[i]),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
