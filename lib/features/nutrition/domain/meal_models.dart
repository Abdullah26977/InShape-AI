class MealFoodItem {
  const MealFoodItem({
    required this.name,
    required this.estimatedGrams,
    required this.calories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatsGrams,
  });

  final String name;
  final double estimatedGrams;
  final int calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatsGrams;

  factory MealFoodItem.fromMap(Map<String, dynamic> map) {
    return MealFoodItem(
      name: (map['name'] as String?) ?? 'Meal Item',
      estimatedGrams: (map['estimatedGrams'] as num?)?.toDouble() ?? 100,
      calories: (map['calories'] as num?)?.toInt() ?? 150,
      proteinGrams: (map['proteinGrams'] as num?)?.toDouble() ?? 10,
      carbsGrams: (map['carbsGrams'] as num?)?.toDouble() ?? 15,
      fatsGrams: (map['fatsGrams'] as num?)?.toDouble() ?? 5,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'estimatedGrams': estimatedGrams,
      'calories': calories,
      'proteinGrams': proteinGrams,
      'carbsGrams': carbsGrams,
      'fatsGrams': fatsGrams,
    };
  }
}

class MealAnalysisDraft {
  const MealAnalysisDraft({
    required this.mealName,
    required this.items,
    required this.baseCalories,
    required this.baseProteinGrams,
    required this.baseCarbsGrams,
    required this.baseFatsGrams,
    required this.healthScore,
    required this.coachTip,
    this.portionMultiplier = 1.0,
    this.isFromOfflineFallback = false,
  });

  final String mealName;
  final List<MealFoodItem> items;
  final int baseCalories;
  final double baseProteinGrams;
  final double baseCarbsGrams;
  final double baseFatsGrams;
  final int healthScore;
  final String coachTip;
  final double portionMultiplier;
  final bool isFromOfflineFallback;

  int get scaledCalories => (baseCalories * portionMultiplier).round();
  double get scaledProtein => baseProteinGrams * portionMultiplier;
  double get scaledCarbs => baseCarbsGrams * portionMultiplier;
  double get scaledFats => baseFatsGrams * portionMultiplier;
  double get scaledTotalGrams =>
      items.fold<double>(0, (sum, i) => sum + i.estimatedGrams) *
      portionMultiplier;

  MealAnalysisDraft copyWith({
    String? mealName,
    List<MealFoodItem>? items,
    int? baseCalories,
    double? baseProteinGrams,
    double? baseCarbsGrams,
    double? baseFatsGrams,
    int? healthScore,
    String? coachTip,
    double? portionMultiplier,
  }) {
    return MealAnalysisDraft(
      mealName: mealName ?? this.mealName,
      items: items ?? this.items,
      baseCalories: baseCalories ?? this.baseCalories,
      baseProteinGrams: baseProteinGrams ?? this.baseProteinGrams,
      baseCarbsGrams: baseCarbsGrams ?? this.baseCarbsGrams,
      baseFatsGrams: baseFatsGrams ?? this.baseFatsGrams,
      healthScore: healthScore ?? this.healthScore,
      coachTip: coachTip ?? this.coachTip,
      portionMultiplier: portionMultiplier ?? this.portionMultiplier,
      isFromOfflineFallback: isFromOfflineFallback,
    );
  }

  factory MealAnalysisDraft.fromJsonMap(Map<String, dynamic> map) {
    final rawItems = map['items'] as List<dynamic>? ?? const [];
    final items = rawItems
        .whereType<Map<dynamic, dynamic>>()
        .map((e) => MealFoodItem.fromMap(Map<String, dynamic>.from(e)))
        .toList();

    final sumCalories = items.fold<int>(0, (sum, i) => sum + i.calories);
    final sumProtein = items.fold<double>(0, (sum, i) => sum + i.proteinGrams);
    final sumCarbs = items.fold<double>(0, (sum, i) => sum + i.carbsGrams);
    final sumFats = items.fold<double>(0, (sum, i) => sum + i.fatsGrams);

    return MealAnalysisDraft(
      mealName: (map['mealName'] as String?) ?? 'Scanned Meal',
      items: items,
      baseCalories: (map['totalCalories'] as num?)?.toInt() ??
          (sumCalories > 0 ? sumCalories : 420),
      baseProteinGrams: (map['totalProteinGrams'] as num?)?.toDouble() ??
          (sumProtein > 0 ? sumProtein : 28),
      baseCarbsGrams: (map['totalCarbsGrams'] as num?)?.toDouble() ??
          (sumCarbs > 0 ? sumCarbs : 44),
      baseFatsGrams: (map['totalFatsGrams'] as num?)?.toDouble() ??
          (sumFats > 0 ? sumFats : 14),
      healthScore: ((map['healthScore'] as num?)?.toInt() ?? 78).clamp(1, 100),
      coachTip: (map['coachTip'] as String?) ??
          'Solid meal balance. Pair with water and fiber-rich greens.',
    );
  }
}

enum MealType {
  breakfast('breakfast', 'Breakfast'),
  lunch('lunch', 'Lunch'),
  dinner('dinner', 'Dinner'),
  snack('snack', 'Snack');

  const MealType(this.id, this.label);
  final String id;
  final String label;

  static MealType fromId(String? value) {
    return MealType.values.firstWhere(
      (t) => t.id == value,
      orElse: () => MealType.lunch,
    );
  }
}

class MealEntry {
  const MealEntry({
    required this.id,
    required this.mealName,
    required this.mealType,
    required this.items,
    required this.portionMultiplier,
    required this.calories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatsGrams,
    required this.healthScore,
    required this.coachTip,
    required this.loggedAt,
  });

  final String id;
  final String mealName;
  final MealType mealType;
  final List<MealFoodItem> items;
  final double portionMultiplier;
  final int calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatsGrams;
  final int healthScore;
  final String coachTip;
  final DateTime loggedAt;

  factory MealEntry.fromMap(Map<String, dynamic> map, {String? id}) {
    final rawItems = map['items'] as List<dynamic>? ?? const [];
    return MealEntry(
      id: id ?? (map['id'] as String? ?? ''),
      mealName: (map['name'] as String?) ?? 'Meal',
      mealType: MealType.fromId(map['mealType'] as String?),
      items: rawItems
          .whereType<Map<dynamic, dynamic>>()
          .map((e) => MealFoodItem.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      portionMultiplier:
          (map['portionMultiplier'] as num?)?.toDouble() ?? 1.0,
      calories: (map['calories'] as num?)?.toInt() ?? 0,
      proteinGrams: (map['proteinGrams'] as num?)?.toDouble() ?? 0,
      carbsGrams: (map['carbsGrams'] as num?)?.toDouble() ?? 0,
      fatsGrams: (map['fatsGrams'] as num?)?.toDouble() ?? 0,
      healthScore: ((map['healthScore'] as num?)?.toInt() ?? 80).clamp(1, 100),
      coachTip: (map['coachTip'] as String?) ?? '',
      loggedAt: DateTime.tryParse((map['loggedAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': mealName,
      'mealType': mealType.id,
      'items': items.map((e) => e.toMap()).toList(),
      'portionMultiplier': portionMultiplier,
      'calories': calories,
      'proteinGrams': proteinGrams,
      'carbsGrams': carbsGrams,
      'fatsGrams': fatsGrams,
      'healthScore': healthScore,
      'coachTip': coachTip,
      'loggedAt': loggedAt.toIso8601String(),
    };
  }
}
