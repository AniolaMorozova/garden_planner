import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// тип ділянки (FR-06)
enum PlotType {
  garden('Город', Icons.grass),
  orchard('Сад', Icons.park_outlined),
  greenhouse('Теплиця', Icons.house_siding),
  flowerbed('Квітник', Icons.local_florist_outlined),
  lawn('Газон', Icons.yard_outlined);

  const PlotType(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// освітлення ділянки
enum Lighting {
  sun('Сонячна'),
  partialShade('Півтінь'),
  shade('Тінь');

  const Lighting(this.label);

  final String label;
}

/// ділянка: город, сад, теплиця тощо
class Plot {
  const Plot({
    required this.id,
    required this.name,
    required this.area,
    required this.type,
    required this.lighting,
    this.notes = '',
    this.photoUrl,
  });

  final String id;
  final String name; // «Теплиця біля будинку»
  final double area; // площа в м²
  final PlotType type;
  final Lighting lighting;
  final String notes;
  final String? photoUrl; // посилання на фото у хмарному сховищі (FR-11)

  /// обʼєкт незмінний, тому для редагування створюємо копію
  Plot copyWith({
    String? name,
    double? area,
    PlotType? type,
    Lighting? lighting,
    String? notes,
    String? photoUrl,
    bool clearPhoto = false,
  }) =>
      Plot(
        id: id,
        name: name ?? this.name,
        area: area ?? this.area,
        type: type ?? this.type,
        lighting: lighting ?? this.lighting,
        notes: notes ?? this.notes,
        photoUrl: clearPhoto ? null : (photoUrl ?? this.photoUrl),
      );

  /// перетворення в документ Firestore (id зберігається як id документа)
  Map<String, dynamic> toFirestore() => {
        'name': name,
        'area': area,
        'type': type.name, // enum зберігаємо рядком: 'garden', 'orchard'…
        'lighting': lighting.name,
        'notes': notes,
        'photoUrl': photoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  /// створення моделі з документа Firestore
  factory Plot.fromFirestore(String id, Map<String, dynamic> data) => Plot(
        id: id,
        name: data['name'] as String? ?? '',
        area: (data['area'] as num?)?.toDouble() ?? 0,
        type: PlotType.values.asNameMap()[data['type']] ?? PlotType.garden,
        lighting:
            Lighting.values.asNameMap()[data['lighting']] ?? Lighting.sun,
        notes: data['notes'] as String? ?? '',
        photoUrl: data['photoUrl'] as String?,
      );

  /// площа без зайвого нуля: 12 м², 2.5 м²
  String get areaLabel =>
      '${area == area.roundToDouble() ? area.toInt() : area} м²';
}
