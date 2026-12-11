import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// статус рослини (FR-07)
enum PlantStatus {
  planned('Планується', Color(0xFF8A8F7E)),
  planted('Посаджено', Color(0xFF4E7A2C)),
  blooming('Цвіте', Color(0xFFC2185B)),
  fruiting('Плодоносить', Color(0xFFE67E22)),
  finished('Завершено', Color(0xFF6B6F63));

  const PlantStatus(this.label, this.color);

  final String label;
  final Color color; // колір мітки статусу
}

/// рослина, що росте на одній з ділянок
class Plant {
  const Plant({
    required this.id,
    required this.plotId,
    required this.name,
    required this.status,
    this.plantedAt,
    this.notes = '',
    this.photoUrl,
  });

  final String id;
  final String plotId; // на якій ділянці росте
  final String name; // «Томат Бичаче серце»
  final PlantStatus status;
  final DateTime? plantedAt; // дата посадки (може бути ще не відома)
  final String notes;
  final String? photoUrl; // посилання на фото у хмарному сховищі (FR-11)

  Plant copyWith({
    String? plotId,
    String? name,
    PlantStatus? status,
    DateTime? plantedAt,
    String? notes,
    String? photoUrl,
    bool clearPhoto = false,
  }) =>
      Plant(
        id: id,
        plotId: plotId ?? this.plotId,
        name: name ?? this.name,
        status: status ?? this.status,
        plantedAt: plantedAt ?? this.plantedAt,
        notes: notes ?? this.notes,
        photoUrl: clearPhoto ? null : (photoUrl ?? this.photoUrl),
      );

  /// перетворення в документ Firestore
  Map<String, dynamic> toFirestore() => {
        'plotId': plotId,
        'name': name,
        'status': status.name,
        // DateTime -> Timestamp (тип дати у Firestore)
        'plantedAt': plantedAt == null ? null : Timestamp.fromDate(plantedAt!),
        'notes': notes,
        'photoUrl': photoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  /// створення моделі з документа Firestore
  factory Plant.fromFirestore(String id, Map<String, dynamic> data) => Plant(
        id: id,
        plotId: data['plotId'] as String? ?? '',
        name: data['name'] as String? ?? '',
        status: PlantStatus.values.asNameMap()[data['status']] ??
            PlantStatus.planned,
        plantedAt: (data['plantedAt'] as Timestamp?)?.toDate(),
        notes: data['notes'] as String? ?? '',
        photoUrl: data['photoUrl'] as String?,
      );
}
