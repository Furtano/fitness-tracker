import 'package:flutter/material.dart';

class Exercise {
  final int? id;
  final String name;
  final int iconCode;
  final String? defaultNameKey;

  Exercise({this.id, required this.name, int? iconCode, this.defaultNameKey})
      : iconCode = iconCode ?? _guessIcon(name);

  IconData get icon => _iconByCodePoint[iconCode] ?? Icons.fitness_center;

  static final Map<int, IconData> _iconByCodePoint = {
    Icons.directions_walk.codePoint: Icons.directions_walk,
    Icons.expand.codePoint: Icons.expand,
    Icons.airline_seat_recline_normal.codePoint: Icons.airline_seat_recline_normal,
    Icons.accessibility_new.codePoint: Icons.accessibility_new,
    Icons.front_hand.codePoint: Icons.front_hand,
    Icons.back_hand.codePoint: Icons.back_hand,
    Icons.self_improvement.codePoint: Icons.self_improvement,
    Icons.directions_run.codePoint: Icons.directions_run,
    Icons.pedal_bike.codePoint: Icons.pedal_bike,
    Icons.fitness_center.codePoint: Icons.fitness_center,
  };

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'name': name,
      'iconCode': iconCode,
    };
    if (id != null) map['id'] = id;
    if (defaultNameKey != null) map['defaultNameKey'] = defaultNameKey;
    return map;
  }

  factory Exercise.fromMap(Map<String, dynamic> map) {
    final rawId = map['id'];
    final rawIconCode = map['iconCode'];

    return Exercise(
      id: rawId is num
          ? rawId.toInt()
          : (rawId is String ? int.tryParse(rawId) : null),
      name: map['name'] as String,
      iconCode: rawIconCode is num
          ? rawIconCode.toInt()
          : (rawIconCode is String ? int.tryParse(rawIconCode) : null),
      defaultNameKey: map['defaultNameKey'] as String?,
    );
  }

  static int _guessIcon(String name) {
    final n = name.toLowerCase();
    if (n.contains('bein') || n.contains('leg')) return Icons.directions_walk.codePoint;
    if (n.contains('brust') || n.contains('chest') || n.contains('bench')) return Icons.expand.codePoint;
    if (n.contains('lat') || n.contains('rücken') || n.contains('rudern') || n.contains('back') || n.contains('row')) return Icons.airline_seat_recline_normal.codePoint;
    if (n.contains('schulter') || n.contains('shoulder') || n.contains('press')) return Icons.accessibility_new.codePoint;
    if (n.contains('bizeps') || n.contains('bicep') || n.contains('curl')) return Icons.front_hand.codePoint;
    if (n.contains('trizeps') || n.contains('tricep')) return Icons.back_hand.codePoint;
    if (n.contains('bauch') || n.contains('ab') || n.contains('crunch')) return Icons.self_improvement.codePoint;
    if (n.contains('laufband') || n.contains('treadmill') || n.contains('cardio')) return Icons.directions_run.codePoint;
    if (n.contains('fahrrad') || n.contains('bike') || n.contains('ergometer')) return Icons.pedal_bike.codePoint;
    if (n.contains('hantel') || n.contains('dumbbell') || n.contains('kurzhantel') || n.contains('langhantel')) return Icons.fitness_center.codePoint;
    return Icons.fitness_center.codePoint;
  }
}
