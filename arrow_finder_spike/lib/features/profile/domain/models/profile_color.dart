import 'package:flutter/material.dart';

/// Cor extraída de um perfil com metadados HSV
///
/// Representa uma cor individual que será usada para detecção de flechas.
/// Inclui informações sobre compensação de luz e tipo de cor.
class ProfileColor {
  final String id;
  final int r, g, b;
  final double h, s, v; // HSV (H: 0-360, S/V: 0-1)
  final double tolerance;
  final bool isAchromatic;
  final bool wasCompensated;
  final DateTime createdAt;

  const ProfileColor({
    required this.id,
    required this.r,
    required this.g,
    required this.b,
    required this.h,
    required this.s,
    required this.v,
    this.tolerance = 0.15,
    this.isAchromatic = false,
    this.wasCompensated = false,
    required this.createdAt,
  });

  /// Verifica se esta cor é similar a outra (para evitar duplicatas)
  ///
  /// Para cores acromáticas (preto/branco/cinza), compara apenas Value.
  /// Para cores cromáticas, compara H, S e V.
  bool isSimilarTo(ProfileColor other) {
    if (isAchromatic && other.isAchromatic) {
      return (v - other.v).abs() < 0.15;
    }

    final deltaH = _circularDistance(h, other.h, 360);
    final deltaS = (s - other.s).abs();
    final deltaV = (v - other.v).abs();

    return deltaH < 10 && deltaS < 0.15 && deltaV < 0.15;
  }

  static double _circularDistance(double a, double b, double max) {
    final diff = (a - b).abs();
    return diff > max / 2 ? max - diff : diff;
  }

  /// Converte para Color do Flutter
  Color toColor() => Color.fromRGBO(r, g, b, 1.0);

  /// Retorna nome aproximado da cor baseado no Hue
  String get colorName {
    if (isAchromatic) {
      if (v < 0.20) return 'Preto';
      if (v > 0.85) return 'Branco';
      return 'Cinza';
    }

    if (h < 15 || h >= 345) return 'Vermelho';
    if (h < 45) return 'Laranja';
    if (h < 75) return 'Amarelo';
    if (h < 150) return 'Verde';
    if (h < 210) return 'Ciano';
    if (h < 270) return 'Azul';
    if (h < 330) return 'Roxo';
    return 'Magenta';
  }

  /// Cria uma cópia com campos modificados
  ProfileColor copyWith({
    String? id,
    int? r,
    int? g,
    int? b,
    double? h,
    double? s,
    double? v,
    double? tolerance,
    bool? isAchromatic,
    bool? wasCompensated,
    DateTime? createdAt,
  }) {
    return ProfileColor(
      id: id ?? this.id,
      r: r ?? this.r,
      g: g ?? this.g,
      b: b ?? this.b,
      h: h ?? this.h,
      s: s ?? this.s,
      v: v ?? this.v,
      tolerance: tolerance ?? this.tolerance,
      isAchromatic: isAchromatic ?? this.isAchromatic,
      wasCompensated: wasCompensated ?? this.wasCompensated,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Serialização JSON
  Map<String, dynamic> toJson() => {
        'id': id,
        'r': r,
        'g': g,
        'b': b,
        'h': h,
        's': s,
        'v': v,
        'tolerance': tolerance,
        'isAchromatic': isAchromatic,
        'wasCompensated': wasCompensated,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ProfileColor.fromJson(Map<String, dynamic> json) => ProfileColor(
        id: json['id'] as String,
        r: json['r'] as int,
        g: json['g'] as int,
        b: json['b'] as int,
        h: (json['h'] as num).toDouble(),
        s: (json['s'] as num).toDouble(),
        v: (json['v'] as num).toDouble(),
        tolerance: (json['tolerance'] as num?)?.toDouble() ?? 0.15,
        isAchromatic: json['isAchromatic'] as bool? ?? false,
        wasCompensated: json['wasCompensated'] as bool? ?? false,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProfileColor &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'ProfileColor(id: $id, colorName: $colorName, h: ${h.toStringAsFixed(0)}°, '
      's: ${(s * 100).toStringAsFixed(0)}%, v: ${(v * 100).toStringAsFixed(0)}%)';
}

/// Perfil completo de cores para detecção de flechas
///
/// Contém até 5 cores que serão usadas para identificar
/// as penas das flechas do usuário.
class ColorProfile {
  final String id;
  final String name;
  final List<ProfileColor> colors;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool isDefault;

  static const int maxColors = 5;

  const ColorProfile({
    required this.id,
    required this.name,
    required this.colors,
    required this.createdAt,
    this.updatedAt,
    this.isDefault = false,
  });

  /// Verifica se pode adicionar mais cores
  bool get canAddMore => colors.length < maxColors;

  /// Número de cores no perfil
  int get colorCount => colors.length;

  /// Cria uma cópia com campos modificados
  ColorProfile copyWith({
    String? id,
    String? name,
    List<ProfileColor>? colors,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDefault,
  }) =>
      ColorProfile(
        id: id ?? this.id,
        name: name ?? this.name,
        colors: colors ?? this.colors,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        isDefault: isDefault ?? this.isDefault,
      );

  /// Adiciona uma cor ao perfil (retorna novo perfil)
  ColorProfile addColor(ProfileColor color) {
    if (!canAddMore) {
      throw StateError('Perfil já possui o máximo de $maxColors cores');
    }
    return copyWith(
      colors: [...colors, color],
      updatedAt: DateTime.now(),
    );
  }

  /// Remove uma cor do perfil (retorna novo perfil)
  ColorProfile removeColor(String colorId) {
    return copyWith(
      colors: colors.where((c) => c.id != colorId).toList(),
      updatedAt: DateTime.now(),
    );
  }

  /// Serialização JSON
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'colors': colors.map((c) => c.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt?.toIso8601String(),
        'isDefault': isDefault,
      };

  factory ColorProfile.fromJson(Map<String, dynamic> json) => ColorProfile(
        id: json['id'] as String,
        name: json['name'] as String,
        colors: (json['colors'] as List)
            .map((c) => ProfileColor.fromJson(c as Map<String, dynamic>))
            .toList(),
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: json['updatedAt'] != null
            ? DateTime.parse(json['updatedAt'] as String)
            : null,
        isDefault: json['isDefault'] as bool? ?? false,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ColorProfile &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'ColorProfile(id: $id, name: $name, colors: ${colors.length})';
}

/// Valor HSV para cálculos internos de cor
class HSVValue {
  final double h; // 0-360
  final double s; // 0-1
  final double v; // 0-1

  const HSVValue({required this.h, required this.s, required this.v});

  @override
  bool operator ==(Object other) =>
      other is HSVValue && h == other.h && s == other.s && v == other.v;

  @override
  int get hashCode => Object.hash(h, s, v);

  @override
  String toString() =>
      'HSV(${h.toStringAsFixed(0)}°, ${(s * 100).toStringAsFixed(0)}%, ${(v * 100).toStringAsFixed(0)}%)';
}
