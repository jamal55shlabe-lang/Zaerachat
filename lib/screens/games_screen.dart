import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class GamesScreen extends StatefulWidget {
  final String baseUrl;
  final String userId;

  const GamesScreen({
    super.key,
    required this.baseUrl,
    required this.userId,
  });

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  int _balance = 0;
  int _selectedBet = 50;
  bool _loading = false;
  String _lastResult = "اختر قيمة الرهان وجرّب حظك";
  final List<String> _history = [];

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
      setState(() => _lastResult = "تعذر تحديث الرصيد: $e");
    }
  }

  Future<void> _spinLuckGame() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final res = await http.post(
        Uri.parse("${widget.baseUrl}/api/game/luck?user_id=${widget.userId}&bet=$_selectedBet"),
      );
      final data = jsonDecode(res.body);
      if (data["ok"] == true) {
        final msg = data["message"] ?? "تمت الجولة";
        setState(() {
          _balance = data["balance"] ?? _balance;
          _lastResult = msg;
          _history.insert(0, "• $msg");
        });
      } else {
        setState(() {
          _lastResult = data["error"] ?? "الرصيد غير كافٍ";
        });
      }
    } catch (e) {
      setState(() {
        _lastResult = "خطأ في الاتصال بالخادم: $e";
      });
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text("ألعاب الحظ")),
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
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("اختر قيمة الرهان:", style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [50, 100, 250].map((bet) {
                          final selected = _selectedBet == bet;
                          return ChoiceChip(
                            label: Text("$bet عملة"),
                            selected: selected,
                            onSelected: (_) => setState(() => _selectedBet = bet),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton(
                        onPressed: _loading ? null : _spinLuckGame,
                        child: Text(_loading ? "جاري اللعب..." : "العب الآن (رهان $_selectedBet)"),
                      ),
                      const SizedBox(height: 10),
                      Text(_lastResult, style: const TextStyle(fontSize: 15)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text("سجل الجولات:", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Expanded(
                child: Card(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _history.length,
                    itemBuilder: (_, i) => Text(_history[i]),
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
