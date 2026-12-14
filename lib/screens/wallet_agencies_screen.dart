import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../filters/app_filters.dart';

class WalletAgenciesScreen extends StatefulWidget {
  final String baseUrl;
  final String userId;

  const WalletAgenciesScreen({
    super.key,
    required this.baseUrl,
    required this.userId,
  });

  @override
  State<WalletAgenciesScreen> createState() => _WalletAgenciesScreenState();
}

class _WalletAgenciesScreenState extends State<WalletAgenciesScreen> {
  final TextEditingController _amountController = TextEditingController(text: "200");
  final TextEditingController _agencyNameController = TextEditingController(text: "وكالة درعا");

  int _balance = 0;
  bool _busy = false;
  String _filterType = "all"; // all, topup, purchase, agency
  String _status = "اختر عملية الشحن أو الشراء أو الوكالات";
  final List> _logs = [];

  @override
  void initState() {
    super.initState();
    _refreshWallet();
  }

  Future<void> _refreshWallet() async {
    try {
      final res = await http.get(Uri.parse("${widget.baseUrl}/api/wallet/${widget.userId}"));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        setState(() => _balance = data["balance"] ?? 0);
      }
    } catch (e) {
      setState(() => _status = "تعذر تحديث المحفظة: $e");
    }
  }

  Future<void> _topUp() async {
    final amount = int.tryParse(_amountController.text.trim()) ?? 0;
    if (amount <= 0 || _busy) return;
    setState(() => _busy = true);
    try {
      final res = await http.post(
        Uri.parse("${widget.baseUrl}/api/wallet/topup?user_id=${widget.userId}&amount=$amount"),
      );
      final data = jsonDecode(res.body);
      if (data["ok"] == true) {
        final line = "شحن رصيد +$amount عملة للمستخدم ${widget.userId}";
        setState(() {
          _balance = data["balance"] ?? (_balance + amount);
          _status = line;
          _logs.insert(0, {"type": "topup", "text": "• $line"});
        });
      } else {
        setState(() => _status = data["error"] ?? "فشلت عملية الشحن");
      }
    } catch (e) {
      setState(() => _status = "خطأ أثناء الشحن: $e");
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<void> _purchaseItem(String itemName, int cost) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final res = await http.post(
        Uri.parse("${widget.baseUrl}/api/wallet/spend?user_id=${widget.userId}&amount=$cost"),
      );
      final data = jsonDecode(res.body);
      if (data["ok"] == true) {
        final line = "شراء ($itemName) مقابل $cost عملة";
        setState(() {
          _balance = data["balance"] ?? (_balance - cost);
          _status = line;
          _logs.insert(0, {"type": "purchase", "text": "• $line"});
        });
      } else {
        setState(() => _status = data["error"] ?? "الرصيد غير كافٍ للشراء");
      }
    } catch (e) {
      setState(() => _status = "خطأ أثناء الشراء: $e");
    } finally {
      setState(() => _busy = false);
    }
  }

  void _registerOrClaimAgency() {
    final agencyName = AppFilters.cleanText(_agencyNameController.text);
    if (agencyName.isEmpty) {
      setState(() => _status = "أدخل اسم الوكالة أولاً");
      return;
    }
    final line = "ربط/تفعيل الوكالة ($agencyName) للحساب ${widget.userId}";
    setState(() {
      _status = line;
      _logs.insert(0, {"type": "agency", "text": "• $line"});
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _agencyNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredLogs = AppFilters.filterTransactions(
      logs: _logs,
      type: _filterType,
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text("المحفظة والوكالات والشحن والشراء")),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("الحساب: ${widget.userId}"),
                    Text(
                      "الرصيد الحالي: $_balance عملة",
                      style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("شحن الرصيد", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: "قيمة الشحن", border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: _busy ? null : _topUp,
                      child: const Text("تأكيد الشحن"),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("الشراء داخل التطبيق", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton(
                          onPressed: _busy ? null : () => _purchaseItem("شارة VIP أسبوعية", 150),
                          child: const Text("شارة VIP (150)"),
                        ),
                        ElevatedButton(
                          onPressed: _busy ? null : () => _purchaseItem("بطاقة تمييز غرفة", 300),
                          child: const Text("تمييز غرفة (300)"),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("نظام الوكالات", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _agencyNameController,
                      decoration: const InputDecoration(labelText: "اسم الوكالة", border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: _registerOrClaimAgency,
                      child: const Text("حفظ / ربط الوكالة"),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(_status, style: const TextStyle(color: Colors.amber)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                ChoiceChip(
                  label: const Text("الكل"),
                  selected: _filterType == "all",
                  onSelected: (_) => setState(() => _filterType = "all"),
                ),
                ChoiceChip(
                  label: const Text("شحن"),
                  selected: _filterType == "topup",
                  onSelected: (_) => setState(() => _filterType = "topup"),
                ),
                ChoiceChip(
                  label: const Text("شراء"),
                  selected: _filterType == "purchase",
                  onSelected: (_) => setState(() => _filterType = "purchase"),
                ),
                ChoiceChip(
                  label: const Text("وكالات"),
                  selected: _filterType == "agency",
                  onSelected: (_) => setState(() => _filterType = "agency"),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...filteredLogs.map((entry) => ListTile(dense: true, title: Text(entry["text"] ?? ""))),
          ],
        ),
      ),
    );
  }
}
