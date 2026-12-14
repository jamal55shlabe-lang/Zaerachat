class AppFilters {
  // 1. فلترة الغرف أو العناصر حسب البحث والحد الأدنى للرصيد/الدخول
  static List> filterRooms({
    required List> rooms,
    String query = "",
    int minCoins = 0,
    bool onlyActive = false,
  }) {
    final q = query.trim().toLowerCase();
    return rooms.where((room) {
      final title = (room["title"] ?? "").toString().toLowerCase();
      final minEntry = (room["min_coins"] ?? 0) as int;
      final isActive = (room["is_active"] ?? true) as bool;

      final matchesQuery = q.isEmpty || title.contains(q);
      final matchesCoins = minEntry >= minCoins;
      final matchesActive = !onlyActive || isActive;

      return matchesQuery && matchesCoins && matchesActive;
    }).toList();
  }

  // 2. فلترة الهدايا أو الكنوز حسب الفئة أو السعر
  static List> filterItemsByPrice({
    required List> items,
    String category = "all",
    int? maxPrice,
  }) {
    return items.where((item) {
      final itemCat = (item["category"] ?? "all").toString();
      final price = (item["price"] ?? 0) as int;

      final matchesCat = category == "all" || itemCat == category;
      final matchesPrice = maxPrice == null || price <= maxPrice;

      return matchesCat && matchesPrice;
    }).toList();
  }

  // 3. فلترة سجل المحفظة والوكالات (شحن، شراء، جوائز، عمولات وكالة)
  static List> filterTransactions({
    required List> logs,
    String type = "all", // all, topup, purchase, game, agency
  }) {
    if (type == "all") return logs;
    return logs.where((entry) => (entry["type"] ?? "") == type).toList();
  }

  // 4. فلتر النصوص لتنظيف الكلمات المسيئة أو الروابط غير المسموحة
  static String cleanText(String input, {List<String> bannedWords = const []}) {
    var result = input.trim();
    for (final word in bannedWords) {
      if (word.isNotEmpty) {
        result = result.replaceAll(RegExp(RegExp.escape(word), caseSensitive: false), "***");
      }
    }
    return result;
  }
}
