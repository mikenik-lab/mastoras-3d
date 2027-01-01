import 'package:material_ui/material_ui.dart';

enum SafetyLevel {
  low,      // Usually safe DIY (e.g., doors, simple plumbing)
  medium,   // Needs shutoff/caution (e.g., valves, car jack)
  high,     // Strict caution / pro often required (e.g., electrical, gas)
}

enum SceneType {
  cistern,
  faucet,
  siphon,
  breakerPanel,
  carBattery,
  carWheel,
  appliance,
  dynamic,
}

enum DynamicPartShape {
  box,
  cylinder,
  pipe,
  ring,
  sphere,
}

enum DynamicPartAxis {
  x,
  y,
  z,
}

class DynamicPartSpec {
  final String id;
  final String name;
  final String role;
  final DynamicPartShape shape;
  final List<double> position; // [x, y, z]
  final List<double> size; // box: [w,h,d], cyl/pipe: [r,len,r], ring: [outerR,thick,innerR], sphere: [r,r,r]
  final DynamicPartAxis axis;
  final Color color;
  final double alpha;
  final bool isShell;
  final List<double> explodeOffset; // [dx, dy, dz]
  final String animation; // none, pulse, water, air, electric, heat, gas, drip, rotate

  const DynamicPartSpec({
    required this.id,
    required this.name,
    required this.role,
    required this.shape,
    required this.position,
    required this.size,
    this.axis = DynamicPartAxis.y,
    required this.color,
    this.alpha = 1.0,
    this.isShell = false,
    this.explodeOffset = const [0, 0, 0],
    this.animation = 'none',
  });

  factory DynamicPartSpec.fromJson(Map<String, dynamic> json) {
    final shapeStr = (json['shape'] ?? 'box').toString().toLowerCase();
    final shape = DynamicPartShape.values.firstWhere(
      (s) => s.name.toLowerCase() == shapeStr,
      orElse: () => DynamicPartShape.box,
    );
    final axisStr = (json['axis'] ?? 'y').toString().toLowerCase();
    final axis = DynamicPartAxis.values.firstWhere(
      (a) => a.name.toLowerCase() == axisStr,
      orElse: () => DynamicPartAxis.y,
    );

    List<double> vec(dynamic raw, List<double> fallback) {
      if (raw is List && raw.length >= 3) {
        return [
          (raw[0] as num).toDouble(),
          (raw[1] as num).toDouble(),
          (raw[2] as num).toDouble(),
        ];
      }
      return fallback;
    }

    Color parseColor(dynamic raw) {
      if (raw is int) return Color(raw);
      if (raw is String) {
        final cleaned = raw.replaceAll('#', '').trim();
        final hex = cleaned.length == 6 ? 'FF$cleaned' : cleaned;
        final val = int.tryParse(hex, radix: 16);
        if (val != null) return Color(val);
      }
      return const Color(0xFF94A3B8);
    }

    return DynamicPartSpec(
      id: (json['id'] ?? 'part').toString(),
      name: (json['name'] ?? json['label'] ?? 'Εξάρτημα').toString(),
      role: (json['role'] ?? 'Εξάρτημα προς έλεγχο').toString(),
      shape: shape,
      position: vec(json['position'], const [0, 0, 0]),
      size: vec(json['size'], const [30, 30, 30]),
      axis: axis,
      color: parseColor(json['color']),
      alpha: (json['alpha'] is num) ? (json['alpha'] as num).toDouble().clamp(0.1, 1.0) : 1.0,
      isShell: json['isShell'] == true,
      explodeOffset: vec(json['explodeOffset'], const [0, 0, 0]),
      animation: (json['animation'] ?? 'none').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    final colorHex = '#${color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}';
    return {
      'id': id,
      'name': name,
      'role': role,
      'shape': shape.name,
      'position': position,
      'size': size,
      'axis': axis.name,
      'color': colorHex,
      'alpha': alpha,
      'isShell': isShell,
      'explodeOffset': explodeOffset,
      'animation': animation,
    };
  }
}

enum EffectMode {
  none,
  overflow,
  gasketLeak,
  hoseDrip,
  slowTrickle,
  electricTrip,
  batteryPulse,
  tireLeak,
  airFlow,
}

class PartInfo {
  final String id;
  final String name;
  final String role;
  final List<double> anchor;

  const PartInfo({
    required this.id,
    required this.name,
    required this.role,
    required this.anchor,
  });
}

class DiagnosisOption {
  final String label;
  final String? nextNodeId;
  final String? faultId;

  const DiagnosisOption({
    required this.label,
    this.nextNodeId,
    this.faultId,
  }) : assert(nextNodeId != null || faultId != null);
}

class DiagnosisNode {
  final String id;
  final String stepTitle;
  final String question;
  final List<DiagnosisOption> options;

  const DiagnosisNode({
    required this.id,
    required this.stepTitle,
    required this.question,
    required this.options,
  });
}

class DiagnosisFault {
  final String id;
  final String title;
  final String shortTitle;
  final int certainty; // 0..100
  final bool isUncertain;
  final bool isHighRisk;
  final String description;
  final List<String> possibleCauses;
  final String difficulty;
  final String timeEstimate;
  final String costEstimate;
  final List<String> tools;
  final List<String> steps;
  final String safetyNote;
  final List<String> focusParts;
  final List<String> lookParts;
  final EffectMode effectMode;
  final double waterLevel; // for cistern/siphon
  final String proType;

  const DiagnosisFault({
    required this.id,
    required this.title,
    required this.shortTitle,
    required this.certainty,
    this.isUncertain = false,
    this.isHighRisk = false,
    required this.description,
    this.possibleCauses = const [],
    required this.difficulty,
    required this.timeEstimate,
    required this.costEstimate,
    required this.tools,
    required this.steps,
    required this.safetyNote,
    required this.focusParts,
    this.lookParts = const [],
    this.effectMode = EffectMode.none,
    this.waterLevel = 18,
    required this.proType,
  });

  bool get isSafetyOnly => isUncertain || isHighRisk;
}

class RepairIssue {
  final String id;
  final String categoryId;
  final String title;
  final String summary;
  final SceneType sceneType;
  final String defaultNodeId;
  final String defaultFaultId;
  final List<String> keywords;
  final Map<String, PartInfo> parts;
  final Map<String, DiagnosisNode> nodes;
  final Map<String, DiagnosisFault> faults;
  final List<DynamicPartSpec> dynamicParts;
  final List<double>? effectOrigin;
  final bool isDynamic;

  const RepairIssue({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.summary,
    required this.sceneType,
    required this.defaultNodeId,
    required this.defaultFaultId,
    required this.keywords,
    required this.parts,
    required this.nodes,
    required this.faults,
    this.dynamicParts = const [],
    this.effectOrigin,
    this.isDynamic = false,
  });
}

class RepairCategory {
  final String id;
  final String name;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final SafetyLevel safetyLevel;
  final String defaultProType;
  final List<RepairIssue> issues;

  const RepairCategory({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.safetyLevel,
    required this.defaultProType,
    required this.issues,
  });
}

class Technician {
  final String id;
  final String name;
  final String proType;
  final String specialty;
  final double rating;
  final int reviews;
  final double distanceKm;
  final String eta;
  final String phone;
  final String priceHint;
  final String address;
  final bool isSampleData;

  const Technician({
    required this.id,
    required this.name,
    required this.proType,
    required this.specialty,
    required this.rating,
    required this.reviews,
    required this.distanceKm,
    required this.eta,
    required this.phone,
    required this.priceHint,
    required this.address,
    this.isSampleData = true,
  });
}

class ChatEntry {
  final bool isUser;
  final String text;
  final List<DiagnosisOption>? options;
  final String? nodeId;
  final String? faultId;
  final DateTime timestamp;

  ChatEntry({
    required this.isUser,
    required this.text,
    this.options,
    this.nodeId,
    this.faultId,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

class DiagnosisRecord {
  final String categoryName;
  final String issueTitle;
  final String faultTitle;
  final String issueId;
  final String faultId;
  final int certainty;
  final bool isSafetyOnly;
  final DateTime createdAt;

  const DiagnosisRecord({
    required this.categoryName,
    required this.issueTitle,
    required this.faultTitle,
    required this.issueId,
    required this.faultId,
    required this.certainty,
    required this.isSafetyOnly,
    required this.createdAt,
  });
}
