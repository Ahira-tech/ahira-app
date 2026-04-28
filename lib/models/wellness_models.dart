class WaterLogEntry {
  final String time;
  final int glass;
  final int amountMl;
  final String timestamp;

  const WaterLogEntry({
    required this.time,
    required this.glass,
    required this.amountMl,
    required this.timestamp,
  });

  factory WaterLogEntry.fromJson(Map<String, dynamic> json) => WaterLogEntry(
        time: json['time']?.toString() ?? '',
        glass: json['glass'] is int
            ? json['glass'] as int
            : int.tryParse(json['glass']?.toString() ?? '') ?? 0,
        amountMl: json['amountMl'] is int
            ? json['amountMl'] as int
            : int.tryParse(json['amountMl']?.toString() ?? '') ?? 250,
        timestamp: json['timestamp']?.toString() ?? '',
      );

  Map<String, dynamic> toJson() => {
        'time': time,
        'glass': glass,
        'amountMl': amountMl,
        'timestamp': timestamp,
      };
}

class MedicationEntry {
  final String id;
  final String name;
  final int? dose;
  final int stock;
  final int originalStock;
  final String? time;
  final String frequency;
  final List<String> frequencies;
  final bool combination;
  final String priority;
  final String notes;
  final bool taken;
  final String? lastTakenOn;
  final String? lastSkippedOn;
  final String emoji;
  final String addedDate;

  const MedicationEntry({
    required this.id,
    required this.name,
    this.dose,
    required this.stock,
    required this.originalStock,
    this.time,
    required this.frequency,
    this.frequencies = const [],
    required this.combination,
    required this.priority,
    required this.notes,
    required this.taken,
    this.lastTakenOn,
    this.lastSkippedOn,
    required this.emoji,
    required this.addedDate,
  });

  factory MedicationEntry.fromJson(Map<String, dynamic> json) =>
      MedicationEntry(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        dose: json['dose'] == null
            ? null
            : json['dose'] is int
                ? json['dose'] as int
                : int.tryParse(json['dose']?.toString() ?? ''),
        stock: json['stock'] is int
            ? json['stock'] as int
            : int.tryParse(json['stock']?.toString() ?? '') ?? 0,
        originalStock: json['originalStock'] is int
            ? json['originalStock'] as int
            : int.tryParse(json['originalStock']?.toString() ?? '') ?? 0,
        time: json['time']?.toString(),
        frequency: json['frequency']?.toString() ?? 'morning',
        frequencies: (json['frequencies'] as List<dynamic>?)
                ?.map((item) => item.toString())
                .where((value) => value.trim().isNotEmpty)
                .toList() ??
            const [],
        combination: json['combination'] == true,
        priority: json['priority']?.toString() ?? 'normal',
        notes: json['notes']?.toString() ?? '',
        taken: json['taken'] == true,
        lastTakenOn: json['lastTakenOn']?.toString(),
        lastSkippedOn: json['lastSkippedOn']?.toString(),
        emoji: json['emoji']?.toString() ?? '💊',
        addedDate: json['addedDate']?.toString() ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'dose': dose,
        'stock': stock,
        'originalStock': originalStock,
        'time': time,
        'frequency': frequency,
        'frequencies': frequencies,
        'combination': combination,
        'priority': priority,
        'notes': notes,
        'taken': taken,
        'lastTakenOn': lastTakenOn,
        'lastSkippedOn': lastSkippedOn,
        'emoji': emoji,
        'addedDate': addedDate,
      };

  MedicationEntry copyWith({
    String? id,
    String? name,
    int? dose,
    int? stock,
    int? originalStock,
    String? time,
    String? frequency,
    List<String>? frequencies,
    bool? combination,
    String? priority,
    String? notes,
    bool? taken,
    Object? lastTakenOn = _sentinel,
    Object? lastSkippedOn = _sentinel,
    String? emoji,
    String? addedDate,
  }) {
    return MedicationEntry(
      id: id ?? this.id,
      name: name ?? this.name,
      dose: dose ?? this.dose,
      stock: stock ?? this.stock,
      originalStock: originalStock ?? this.originalStock,
      time: time ?? this.time,
      frequency: frequency ?? this.frequency,
      frequencies: frequencies ?? this.frequencies,
      combination: combination ?? this.combination,
      priority: priority ?? this.priority,
      notes: notes ?? this.notes,
      taken: taken ?? this.taken,
      lastTakenOn: identical(lastTakenOn, _sentinel)
          ? this.lastTakenOn
          : lastTakenOn as String?,
      lastSkippedOn: identical(lastSkippedOn, _sentinel)
          ? this.lastSkippedOn
          : lastSkippedOn as String?,
      emoji: emoji ?? this.emoji,
      addedDate: addedDate ?? this.addedDate,
    );
  }
}

class GroceryEntry {
  final String id;
  final String name;
  final int quantity;
  final String unit;
  final String category;
  final String urgency;
  final String? deadline;
  final String reminderCadence;
  final int? customIntervalHours;
  final String notes;
  final bool checked;
  final String emoji;
  final String addedDate;

  const GroceryEntry({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.category,
    required this.urgency,
    this.deadline,
    this.reminderCadence = 'daily_once',
    this.customIntervalHours,
    required this.notes,
    required this.checked,
    required this.emoji,
    required this.addedDate,
  });

  factory GroceryEntry.fromJson(Map<String, dynamic> json) => GroceryEntry(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        quantity: json['quantity'] is int
            ? json['quantity'] as int
            : int.tryParse(json['quantity']?.toString() ?? '') ?? 1,
        unit: json['unit']?.toString() ?? 'pcs',
        category: json['category']?.toString() ?? 'other',
        urgency: json['urgency']?.toString() ?? 'normal',
        deadline: json['deadline']?.toString(),
        reminderCadence: json['reminderCadence']?.toString() ?? 'daily_once',
        customIntervalHours: json['customIntervalHours'] is int
            ? json['customIntervalHours'] as int
            : int.tryParse(json['customIntervalHours']?.toString() ?? ''),
        notes: json['notes']?.toString() ?? '',
        checked: json['checked'] == true,
        emoji: json['emoji']?.toString() ?? '🛒',
        addedDate: json['addedDate']?.toString() ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'quantity': quantity,
        'unit': unit,
        'category': category,
        'urgency': urgency,
        'deadline': deadline,
        'reminderCadence': reminderCadence,
        'customIntervalHours': customIntervalHours,
        'notes': notes,
        'checked': checked,
        'emoji': emoji,
        'addedDate': addedDate,
      };

  GroceryEntry copyWith({
    String? id,
    String? name,
    int? quantity,
    String? unit,
    String? category,
    String? urgency,
    String? deadline,
    String? reminderCadence,
    Object? customIntervalHours = _sentinel,
    String? notes,
    bool? checked,
    String? emoji,
    String? addedDate,
  }) {
    return GroceryEntry(
      id: id ?? this.id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      category: category ?? this.category,
      urgency: urgency ?? this.urgency,
      deadline: deadline ?? this.deadline,
      reminderCadence: reminderCadence ?? this.reminderCadence,
      customIntervalHours: identical(customIntervalHours, _sentinel)
          ? this.customIntervalHours
          : customIntervalHours as int?,
      notes: notes ?? this.notes,
      checked: checked ?? this.checked,
      emoji: emoji ?? this.emoji,
      addedDate: addedDate ?? this.addedDate,
    );
  }
}

const Object _sentinel = Object();
