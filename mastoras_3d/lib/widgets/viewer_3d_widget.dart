import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import '../models/repair_models.dart';

class Viewer3DWidget extends StatefulWidget {
  final RepairIssue issue;
  final DiagnosisFault fault;
  final String selectedPartId;
  final bool transparent;
  final bool showLabels;
  final bool animateEffects;
  final double explodeFactor; // 0..1
  final double zoom;
  final int resetSignal;
  final ValueChanged<String> onSelectPart;

  const Viewer3DWidget({
    super.key,
    required this.issue,
    required this.fault,
    required this.selectedPartId,
    required this.transparent,
    required this.showLabels,
    required this.animateEffects,
    required this.explodeFactor,
    required this.zoom,
    required this.resetSignal,
    required this.onSelectPart,
  });

  @override
  State<Viewer3DWidget> createState() => _Viewer3DWidgetState();
}

class _Viewer3DWidgetState extends State<Viewer3DWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ticker;
  double _yaw = 0.42;
  double _pitch = 0.28;
  double _localZoom = 1.0;
  double _dragDist = 0.0;
  List<_ProjectedAnchor> _lastAnchors = [];

  @override
  void initState() {
    super.initState();
    _localZoom = widget.zoom;
    _ticker = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant Viewer3DWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resetSignal != widget.resetSignal) {
      setState(() {
        _yaw = 0.42;
        _pitch = 0.28;
        _localZoom = 1.05;
      });
    } else if (oldWidget.zoom != widget.zoom) {
      _localZoom = widget.zoom;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _handleTap(Offset localPos) {
    String? bestId;
    double bestDist = 36;
    for (final a in _lastAnchors) {
      final d = (a.pos - localPos).distance;
      if (d < bestDist) {
        bestDist = d;
        bestId = a.id;
      }
    }
    if (bestId != null) {
      widget.onSelectPart(bestId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Listener(
      onPointerSignal: (event) {
        if (event is PointerScrollEvent) {
          setState(() {
            _localZoom = (_localZoom - event.scrollDelta.dy * 0.001).clamp(0.65, 1.75);
          });
        }
      },
      child: GestureDetector(
        onPanStart: (_) => _dragDist = 0,
        onPanUpdate: (details) {
          setState(() {
            _dragDist += details.delta.distance;
            _yaw += details.delta.dx * 0.009;
            _pitch = (_pitch + details.delta.dy * 0.0075).clamp(-0.28, 1.05);
          });
        },
        onTapUp: (details) {
          if (_dragDist < 10) {
            _handleTap(details.localPosition);
          }
        },
        child: AnimatedBuilder(
          animation: _ticker,
          builder: (context, _) {
            return CustomPaint(
              painter: _Scene3DPainter(
                issue: widget.issue,
                fault: widget.fault,
                selectedPartId: widget.selectedPartId,
                transparent: widget.transparent,
                showLabels: widget.showLabels,
                animateEffects: widget.animateEffects,
                explodeFactor: widget.fault.isSafetyOnly ? 0.0 : widget.explodeFactor,
                yaw: _yaw,
                pitch: _pitch,
                zoom: _localZoom,
                time: _ticker.value * math.pi * 20,
                isDark: isDark,
                onAnchorsComputed: (anchors) => _lastAnchors = anchors,
              ),
              size: Size.infinite,
            );
          },
        ),
      ),
    );
  }
}

class _ProjectedAnchor {
  final String id;
  final String name;
  final Offset pos;
  final double z;
  const _ProjectedAnchor(this.id, this.name, this.pos, this.z);
}

class _Face3D {
  final List<List<double>> pts;
  final Color color;
  final Color? stroke;
  final double strokeWidth;

  const _Face3D({
    required this.pts,
    required this.color,
    this.stroke,
    this.strokeWidth = 0.9,
  });
}

class _ProjPt {
  final double x;
  final double y;
  final double z;
  const _ProjPt(this.x, this.y, this.z);
}

class _Scene3DPainter extends CustomPainter {
  final RepairIssue issue;
  final DiagnosisFault fault;
  final String selectedPartId;
  final bool transparent;
  final bool showLabels;
  final bool animateEffects;
  final double explodeFactor;
  final double yaw;
  final double pitch;
  final double zoom;
  final double time;
  final bool isDark;
  final ValueChanged<List<_ProjectedAnchor>> onAnchorsComputed;

  _Scene3DPainter({
    required this.issue,
    required this.fault,
    required this.selectedPartId,
    required this.transparent,
    required this.showLabels,
    required this.animateEffects,
    required this.explodeFactor,
    required this.yaw,
    required this.pitch,
    required this.zoom,
    required this.time,
    required this.isDark,
    required this.onAnchorsComputed,
  });

  _ProjPt _project(List<double> p, double cx, double cy, double scale) {
    final cosY = math.cos(yaw), sinY = math.sin(yaw);
    final cosP = math.cos(pitch), sinP = math.sin(pitch);

    final x1 = p[0] * cosY + p[2] * sinY;
    final z1 = -p[0] * sinY + p[2] * cosY;
    final y1 = p[1];

    final y2 = y1 * cosP - z1 * sinP;
    final z2 = y1 * sinP + z1 * cosP;

    const camDist = 470.0;
    final persp = camDist / (camDist - z2);
    return _ProjPt(cx + x1 * scale * persp, cy - y2 * scale * persp, z2);
  }

  Color _shade(Color base, double factor, double alpha) {
    int clampCh(double v) => v.clamp(0, 255).round();
    return Color.fromARGB(
      (alpha.clamp(0.0, 1.0) * 255).round(),
      clampCh(base.r * 255 * factor),
      clampCh(base.g * 255 * factor),
      clampCh(base.b * 255 * factor),
    );
  }

  Color _tintPart(String partId, Color base, double pulse) {
    if (fault.focusParts.contains(partId)) {
      final alert = fault.isHighRisk
          ? const Color(0xFFB83227)
          : const Color(0xFFEA580C);
      return Color.lerp(base, alert, 0.45 + pulse * 0.24) ?? base;
    }
    if (fault.lookParts.contains(partId)) {
      return Color.lerp(base, const Color(0xFFF59E0B), 0.30 + pulse * 0.14) ?? base;
    }
    if (selectedPartId == partId) {
      final selColor = isDark ? const Color(0xFFE2E8F0) : const Color(0xFF111111);
      return Color.lerp(base, selColor, 0.34) ?? base;
    }
    return base;
  }

  List<_Face3D> _box(
    double x0,
    double x1,
    double y0,
    double y1,
    double z0,
    double z1,
    Color base,
    Color stroke, {
    double alpha = 1.0,
    List<String> skip = const [],
  }) {
    final v = [
      [x0, y0, z0], [x1, y0, z0], [x1, y1, z0], [x0, y1, z0],
      [x0, y0, z1], [x1, y0, z1], [x1, y1, z1], [x0, y1, z1],
    ];
    final defs = [
      ('front', [4, 5, 6, 7], 1.03),
      ('back', [1, 0, 3, 2], 0.78),
      ('left', [0, 4, 7, 3], 0.88),
      ('right', [5, 1, 2, 6], 0.84),
      ('top', [3, 7, 6, 2], 1.12),
      ('bottom', [0, 1, 5, 4], 0.68),
    ];
    return [
      for (final d in defs)
        if (!skip.contains(d.$1))
          _Face3D(
            pts: d.$2.map((i) => v[i]).toList(),
            color: _shade(base, d.$3, alpha),
            stroke: stroke,
          ),
    ];
  }

  List<_Face3D> _cylY(
    double cx,
    double cz,
    double y0,
    double y1,
    double r,
    int segs,
    Color base,
    Color stroke, {
    double alpha = 1.0,
    bool caps = true,
  }) {
    final out = <_Face3D>[];
    final top = <List<double>>[];
    final bot = <List<double>>[];
    for (int i = 0; i < segs; i++) {
      final a0 = (i / segs) * math.pi * 2;
      final a1 = ((i + 1) / segs) * math.pi * 2;
      final x0 = cx + math.cos(a0) * r, z0 = cz + math.sin(a0) * r;
      final x1 = cx + math.cos(a1) * r, z1 = cz + math.sin(a1) * r;
      final light = 0.78 + 0.30 * math.max(0.0, math.cos(a0 - 0.6));
      out.add(_Face3D(
        pts: [[x0, y0, z0], [x1, y0, z1], [x1, y1, z1], [x0, y1, z0]],
        color: _shade(base, light, alpha),
        stroke: stroke,
        strokeWidth: 0.55,
      ));
      top.add([x0, y1, z0]);
      bot.add([x0, y0, z0]);
    }
    if (caps) {
      out.add(_Face3D(pts: top, color: _shade(base, 1.12, alpha), stroke: stroke, strokeWidth: 0.65));
      out.add(_Face3D(pts: bot.reversed.toList(), color: _shade(base, 0.70, alpha), stroke: stroke, strokeWidth: 0.65));
    }
    return out;
  }

  List<_Face3D> _cylZ(
    double cx,
    double cy,
    double z0,
    double z1,
    double r,
    int segs,
    Color base,
    Color stroke, {
    double alpha = 1.0,
  }) {
    final out = <_Face3D>[];
    final front = <List<double>>[];
    final back = <List<double>>[];
    for (int i = 0; i < segs; i++) {
      final a0 = (i / segs) * math.pi * 2;
      final a1 = ((i + 1) / segs) * math.pi * 2;
      final x0 = cx + math.cos(a0) * r, y0 = cy + math.sin(a0) * r;
      final x1 = cx + math.cos(a1) * r, y1 = cy + math.sin(a1) * r;
      final light = 0.78 + 0.30 * math.max(0.0, math.sin(a0 + 0.5));
      out.add(_Face3D(
        pts: [[x0, y0, z0], [x1, y1, z0], [x1, y1, z1], [x0, y0, z1]],
        color: _shade(base, light, alpha),
        stroke: stroke,
        strokeWidth: 0.55,
      ));
      front.add([x0, y0, z1]);
      back.add([x0, y0, z0]);
    }
    out.add(_Face3D(pts: front, color: _shade(base, 1.10, alpha), stroke: stroke, strokeWidth: 0.7));
    out.add(_Face3D(pts: back.reversed.toList(), color: _shade(base, 0.72, alpha), stroke: stroke, strokeWidth: 0.7));
    return out;
  }

  List<_Face3D> _cylX(
    double x0,
    double x1,
    double cy,
    double cz,
    double r,
    int segs,
    Color base,
    Color stroke, {
    double alpha = 1.0,
    bool caps = true,
  }) {
    final out = <_Face3D>[];
    final right = <List<double>>[];
    final left = <List<double>>[];
    for (int i = 0; i < segs; i++) {
      final a0 = (i / segs) * math.pi * 2;
      final a1 = ((i + 1) / segs) * math.pi * 2;
      final y0 = cy + math.sin(a0) * r, z0 = cz + math.cos(a0) * r;
      final y1 = cy + math.sin(a1) * r, z1 = cz + math.cos(a1) * r;
      final light = 0.78 + 0.30 * math.max(0.0, math.sin(a0 + 0.4));
      out.add(_Face3D(
        pts: [[x0, y0, z0], [x0, y1, z1], [x1, y1, z1], [x1, y0, z0]],
        color: _shade(base, light, alpha),
        stroke: stroke,
        strokeWidth: 0.55,
      ));
      right.add([x1, y0, z0]);
      left.add([x0, y0, z0]);
    }
    if (caps) {
      out.add(_Face3D(pts: right, color: _shade(base, 1.08, alpha), stroke: stroke, strokeWidth: 0.65));
      out.add(_Face3D(pts: left.reversed.toList(), color: _shade(base, 0.74, alpha), stroke: stroke, strokeWidth: 0.65));
    }
    return out;
  }

  List<_Face3D> _ring3D(
    double cx,
    double cy,
    double cz,
    double outerR,
    double innerR,
    double thickness,
    DynamicPartAxis axis,
    int segs,
    Color base,
    Color stroke, {
    double alpha = 1.0,
  }) {
    final out = <_Face3D>[];
    final half = thickness / 2;
    final rIn = math.max(1.5, math.min(innerR, outerR - 2.0));

    List<double> pt(double r, double a, double offset) {
      final c = math.cos(a) * r;
      final s = math.sin(a) * r;
      switch (axis) {
        case DynamicPartAxis.x:
          return [cx + offset, cy + s, cz + c];
        case DynamicPartAxis.y:
          return [cx + c, cy + offset, cz + s];
        case DynamicPartAxis.z:
          return [cx + c, cy + s, cz + offset];
      }
    }

    for (int i = 0; i < segs; i++) {
      final a0 = (i / segs) * math.pi * 2;
      final a1 = ((i + 1) / segs) * math.pi * 2;
      final light = 0.78 + 0.30 * math.max(0.0, math.cos(a0 - 0.5));
      // Outer rim
      out.add(_Face3D(
        pts: [pt(outerR, a0, -half), pt(outerR, a1, -half), pt(outerR, a1, half), pt(outerR, a0, half)],
        color: _shade(base, light, alpha),
        stroke: stroke,
        strokeWidth: 0.5,
      ));
      // Inner rim
      out.add(_Face3D(
        pts: [pt(rIn, a0, half), pt(rIn, a1, half), pt(rIn, a1, -half), pt(rIn, a0, -half)],
        color: _shade(base, 0.68, alpha),
        stroke: stroke,
        strokeWidth: 0.4,
      ));
      // Front/top annulus
      out.add(_Face3D(
        pts: [pt(rIn, a0, half), pt(outerR, a0, half), pt(outerR, a1, half), pt(rIn, a1, half)],
        color: _shade(base, 1.12, alpha),
        stroke: stroke,
        strokeWidth: 0.4,
      ));
      // Back/bottom annulus
      out.add(_Face3D(
        pts: [pt(outerR, a0, -half), pt(rIn, a0, -half), pt(rIn, a1, -half), pt(outerR, a1, -half)],
        color: _shade(base, 0.72, alpha),
        stroke: stroke,
        strokeWidth: 0.4,
      ));
    }
    return out;
  }

  List<_Face3D> _sphere3D(
    double cx,
    double cy,
    double cz,
    double r,
    Color base,
    Color stroke, {
    double alpha = 1.0,
  }) {
    final out = <_Face3D>[];
    const latSegs = 6;
    const lonSegs = 12;
    for (int i = 0; i < latSegs; i++) {
      final t0 = -math.pi / 2 + (i / latSegs) * math.pi;
      final t1 = -math.pi / 2 + ((i + 1) / latSegs) * math.pi;
      final y0 = cy + math.sin(t0) * r;
      final y1 = cy + math.sin(t1) * r;
      final r0 = math.cos(t0) * r;
      final r1 = math.cos(t1) * r;
      for (int j = 0; j < lonSegs; j++) {
        final p0 = (j / lonSegs) * math.pi * 2;
        final p1 = ((j + 1) / lonSegs) * math.pi * 2;
        final light = 0.72 + 0.40 * math.max(0.0, math.sin(t0) * 0.55 + math.cos(p0 - 0.6) * 0.45);
        out.add(_Face3D(
          pts: [
            [cx + math.cos(p0) * r0, y0, cz + math.sin(p0) * r0],
            [cx + math.cos(p1) * r0, y0, cz + math.sin(p1) * r0],
            [cx + math.cos(p1) * r1, y1, cz + math.sin(p1) * r1],
            [cx + math.cos(p0) * r1, y1, cz + math.sin(p0) * r1],
          ],
          color: _shade(base, light, alpha),
          stroke: stroke,
          strokeWidth: 0.35,
        ));
      }
    }
    return out;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2 + 6;
    final cy = h / 2 + 12;
    final scale = math.min(w / 290, h / 250) * zoom;
    final pulse = 0.5 + 0.5 * math.sin(time * 0.75);
    final ex = explodeFactor;

    // Soft studio backdrop blending with #F8FAFC light / #0F172A dark theme
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const [Color(0xFF1E293B), Color(0xFF0F172A)]
              : const [Color(0xFFEEF2F9), Color(0xFFF8FAFC)],
        ).createShader(Offset.zero & size),
    );

    final bgGrad = RadialGradient(
      center: const Alignment(0, -0.1),
      radius: 0.82,
      colors: isDark
          ? [Colors.white.withValues(alpha: 0.08), Colors.transparent]
          : [const Color(0xFF111111).withValues(alpha: 0.05), Colors.transparent],
    );
    canvas.drawRect(
      Offset.zero & size,
      Paint()..shader = bgGrad.createShader(Offset.zero & size),
    );

    // Subtle floor shadow
    final shadowPos = _project([0, -96, 0], cx, cy, scale);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(shadowPos.x, shadowPos.y),
        width: 210 * scale,
        height: 42 * scale,
      ),
      Paint()
        ..color = isDark
            ? Colors.black.withValues(alpha: 0.42)
            : const Color(0xFF111111).withValues(alpha: 0.08),
    );

    final stroke = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : const Color(0xFF0F172A).withValues(alpha: 0.16);
    final faces = <_Face3D>[];
    final customAnchors = <String, List<double>>{};

    switch (issue.sceneType) {
      case SceneType.cistern:
        _buildCisternScene(faces, customAnchors, stroke, ex, pulse);
        break;
      case SceneType.faucet:
        _buildFaucetScene(faces, customAnchors, stroke, ex, pulse);
        break;
      case SceneType.siphon:
        _buildSiphonScene(faces, customAnchors, stroke, ex, pulse);
        break;
      case SceneType.breakerPanel:
        _buildBreakerScene(faces, customAnchors, stroke, ex, pulse);
        break;
      case SceneType.carBattery:
        _buildBatteryScene(faces, customAnchors, stroke, ex, pulse);
        break;
      case SceneType.carWheel:
        _buildWheelScene(faces, customAnchors, stroke, ex, pulse);
        break;
      case SceneType.appliance:
        _buildApplianceScene(faces, customAnchors, stroke, ex, pulse);
        break;
      case SceneType.dynamic:
        _buildDynamicScene(faces, customAnchors, stroke, ex, pulse);
        break;
    }

    // Painter's algorithm sort
    final projectedFaces = faces.map((f) {
      final pts = f.pts.map((pt) => _project(pt, cx, cy, scale)).toList();
      final avgZ = pts.fold<double>(0, (s, p) => s + p.z) / pts.length;
      return (face: f, pts: pts, avgZ: avgZ);
    }).toList()
      ..sort((a, b) => a.avgZ.compareTo(b.avgZ));

    for (final item in projectedFaces) {
      final path = Path()..moveTo(item.pts.first.x, item.pts.first.y);
      for (int i = 1; i < item.pts.length; i++) {
        path.lineTo(item.pts[i].x, item.pts[i].y);
      }
      path.close();
      canvas.drawPath(path, Paint()..color = item.face.color);
      if (item.face.stroke != null) {
        canvas.drawPath(
          path,
          Paint()
            ..color = item.face.stroke!
            ..style = PaintingStyle.stroke
            ..strokeWidth = item.face.strokeWidth,
        );
      }
    }

    // Extra curves (cistern float arm + hose)
    if (issue.sceneType == SceneType.cistern) {
      _drawCisternCurves(canvas, cx, cy, scale, ex);
    }

    // Live animated fault effects
    if (animateEffects) {
      _drawEffects(canvas, cx, cy, scale, ex, pulse);
    }

    // Interactive hotspot pins + labels
    final anchors = <_ProjectedAnchor>[];
    for (final entry in issue.parts.entries) {
      final pt = customAnchors[entry.key] ?? entry.value.anchor;
      final pr = _project(pt, cx, cy, scale);
      anchors.add(_ProjectedAnchor(entry.key, entry.value.name, Offset(pr.x, pr.y), pr.z));
    }
    onAnchorsComputed(anchors);

    for (final a in anchors) {
      final isFocus = fault.focusParts.contains(a.id);
      final isLook = fault.lookParts.contains(a.id);
      final isSel = selectedPartId == a.id;

      if (isFocus || isLook) {
        final ringColor = isFocus
            ? (fault.isHighRisk ? const Color(0xFFEF4444) : const Color(0xFFEA580C))
            : const Color(0xFFF59E0B);
        canvas.drawCircle(
          a.pos,
          (10 + pulse * 10) * math.min(1.2, scale),
          Paint()
            ..color = ringColor.withValues(alpha: 0.78 - pulse * 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
      }

      canvas.drawCircle(
        a.pos,
        isSel ? 6.5 : 4.8,
        Paint()
          ..color = isFocus
              ? (fault.isHighRisk ? const Color(0xFFEF4444) : const Color(0xFFEA580C))
              : isLook
                  ? const Color(0xFFF59E0B)
                  : (isSel
                      ? (isDark ? const Color(0xFFF8FAFC) : const Color(0xFF111111))
                      : (isDark ? const Color(0xFF1E293B) : Colors.white)),
      );
      canvas.drawCircle(
        a.pos,
        isSel ? 6.5 : 4.8,
        Paint()
          ..color = isSel ? Colors.white : (isDark ? Colors.white : const Color(0xFF0F172A))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );

    }

    if (showLabels) {
      final drawnRects = <Rect>[];
      final isNarrow = w < 520;
      for (final a in anchors) {
        final isFocus = fault.focusParts.contains(a.id);
        final isLook = fault.lookParts.contains(a.id);
        final isSel = selectedPartId == a.id;
        final shouldDraw = isNarrow
            ? isSel
            : (isFocus || isLook || isSel || anchors.length <= 4);
        if (!shouldDraw) continue;

        final tp = TextPainter(
          text: TextSpan(
            text: a.name,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: (isFocus || isSel) ? FontWeight.w700 : FontWeight.w500,
              color: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

        final boxW = tp.width + 14;
        final boxH = tp.height + 6;
        final bx = (a.pos.dx + 10).clamp(8.0, math.max(8.0, w - boxW - 52)).toDouble();
        double by = (a.pos.dy - boxH / 2).clamp(10.0, math.max(10.0, h - boxH - 10)).toDouble();

        for (int tries = 0; tries < 5; tries++) {
          final candidate = Rect.fromLTWH(bx, by, boxW, boxH).inflate(2);
          final collides = drawnRects.any((r) => r.overlaps(candidate));
          if (!collides) break;
          by = (by + boxH + 6).clamp(10.0, math.max(10.0, h - boxH - 10)).toDouble();
        }
        final rect = Rect.fromLTWH(bx, by, boxW, boxH);
        drawnRects.add(rect);

        final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(6));
        canvas.drawRRect(
          rrect,
          Paint()..color = (isDark ? const Color(0xFF1E293B) : Colors.white).withValues(alpha: 0.94),
        );
        canvas.drawRRect(
          rrect,
          Paint()
            ..color = isFocus
                ? (fault.isHighRisk ? const Color(0xFFEF4444) : const Color(0xFFEA580C)).withValues(alpha: 0.75)
                : (isDark ? Colors.white24 : const Color(0xFFCBD5E1))
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
        tp.paint(canvas, Offset(bx + 7, by + 3));
      }
    }
  }

  // ---------------------------------------------------------------------------
  // SCENE 1: CISTERN
  // ---------------------------------------------------------------------------
  void _buildCisternScene(List<_Face3D> faces, Map<String, List<double>> anchors, Color stroke, double ex, double pulse) {
    final ceramic = isDark ? const Color(0xFFCBD5E1) : const Color(0xFFE8ECF2);
    final darkCeramic = isDark ? const Color(0xFF94A3B8) : const Color(0xFFD0D8E4);
    const brass = Color(0xFFD6AC44);
    const rubber = Color(0xFF2B323D);
    const pipe = Color(0xFF94A3B8);
    const water = Color(0xFF3898EC);
    final boltYOff = -ex * 22;

    faces.addAll(_box(-56, 56, -96, -46, -24, 34, darkCeramic, stroke, alpha: 0.9));
    faces.addAll(_cylY(0, 10, -96, -60, 32, 12, ceramic, stroke, alpha: 0.85));
    faces.addAll(_cylY(-24, 0, -54 + boltYOff, -40 + boltYOff, 4.5, 8, _tintPart('bolts', brass, pulse), stroke));
    faces.addAll(_cylY(34, 0, -54 + boltYOff, -40 + boltYOff, 4.5, 8, _tintPart('bolts', brass, pulse), stroke));
    faces.addAll(_cylY(-90, -6, -74, -64, 7, 10, _tintPart('hose', pipe, pulse), stroke));

    final wallAlpha = transparent ? 0.22 : 0.94;
    faces.addAll(_box(-72, 72, -44, 52, -32, -28, ceramic, stroke, alpha: wallAlpha + 0.14));
    faces.addAll(_box(-72, -68, -44, 52, -32, 32, ceramic, stroke, alpha: wallAlpha + 0.08));
    faces.addAll(_box(68, 72, -44, 52, -32, 32, ceramic, stroke, alpha: wallAlpha + 0.08));
    faces.addAll(_box(-72, 72, -46, -41, -32, 32, darkCeramic, stroke, alpha: 0.86));

    final wave = animateEffects ? math.sin(time * 0.5) * 1.4 : 0.0;
    final waterTop = math.min(43.0, fault.waterLevel + wave);
    if (!transparent || ex < 0.7) {
      faces.addAll(_box(-67, 67, -40, waterTop, -27, 27, water, water.withValues(alpha: 0.35), alpha: transparent ? 0.28 : 0.16));
    }

    final valveX = -44.0 - ex * 24;
    final valveY = ex * 10;
    faces.addAll(_cylY(valveX, 0, -41 + valveY, 26 + valveY, 7.5, 10, _tintPart('valve', pipe, pulse), stroke));
    faces.addAll(_cylY(valveX, 0, 26 + valveY, 34 + valveY, 10, 10, _tintPart('valve', const Color(0xFFBCC8D6), pulse), stroke));
    faces.addAll(_cylY(valveX, 0, -56 + valveY * 0.3, -41 + valveY * 0.3, 6, 8, _tintPart('valve', brass, pulse), stroke));

    final screwX = valveX + 8;
    final screwY = 34 + valveY + ex * 14;
    faces.addAll(_cylY(screwX, 6, screwY, screwY + 8, 4.5, 8, _tintPart('screw', brass, pulse), stroke));

    final floatX = -10.0 - ex * 12;
    final floatY = (fault.effectMode == EffectMode.slowTrickle ? -14.0 : 18.0) + ex * 14 + wave * 0.6;
    faces.addAll(_cylY(floatX, 10, floatY - 10, floatY + 10, 12, 12, _tintPart('float', const Color(0xFF38BDF8), pulse), stroke, alpha: 0.96));

    final overX = 24.0 + ex * 20;
    faces.addAll(_cylY(overX, -4, -41, 34, 6.8, 10, _tintPart('overflow', const Color(0xFFB8C7D9), pulse), stroke));

    final bellX = 8.0 + ex * 10;
    final bellY = ex * 22;
    faces.addAll(_cylY(bellX, 6, -32 + bellY, 22 + bellY, 13, 12, _tintPart('bell', const Color(0xFFDFE5EC), pulse), stroke));
    faces.addAll(_cylY(bellX, 6, 22 + bellY, 44 + bellY, 4, 8, _tintPart('bell', pipe, pulse), stroke));

    final gasketY = -40.0 + ex * 8;
    faces.addAll(_cylY(bellX, 6, gasketY, gasketY + 6.5, 16, 14, _tintPart('gasket', rubber, pulse), stroke));

    final lidY = 53.0 + ex * 48;
    faces.addAll(_box(-76, 76, lidY, lidY + 8, -36, 36, _tintPart('lid', ceramic, pulse), stroke, alpha: transparent ? 0.34 : 0.96));
    faces.addAll(_cylY(0, 0, lidY + 8, lidY + 15, 12, 12, _tintPart('lid', pipe, pulse), stroke));

    // Front wall
    faces.addAll(_box(-72, 72, -44, 52, 29, 32, ceramic, stroke, alpha: transparent ? 0.14 : 0.94));

    anchors['lid'] = [0, lidY + 10, 0];
    anchors['screw'] = [screwX, screwY + 8, 6];
    anchors['float'] = [floatX, floatY, 10];
    anchors['valve'] = [valveX, valveY, 0];
    anchors['overflow'] = [overX, 16, -4];
    anchors['bell'] = [bellX, bellY - 2, 6];
    anchors['gasket'] = [bellX, gasketY + 3, 6];
    anchors['bolts'] = [34, -49 + boltYOff, 0];
    anchors['hose'] = [-68, -68, -4];
  }

  void _drawCisternCurves(Canvas canvas, double cx, double cy, double scale, double ex) {
    final valveX = -44.0 - ex * 24;
    final valveY = ex * 10;
    final floatX = -10.0 - ex * 12;
    final floatY = (fault.effectMode == EffectMode.slowTrickle ? -14.0 : 18.0) + ex * 14;

    final a = _project([valveX + 2, 28 + valveY, 2], cx, cy, scale);
    final b = _project([floatX, floatY + 2, 10], cx, cy, scale);
    canvas.drawLine(
      Offset(a.x, a.y),
      Offset(b.x, b.y),
      Paint()
        ..color = fault.focusParts.contains('float')
            ? (fault.isHighRisk ? const Color(0xFFEF4444) : const Color(0xFFEA580C))
            : const Color(0xFF94A3B8)
        ..strokeWidth = math.max(2.5, 4 * scale)
        ..strokeCap = StrokeCap.round,
    );

    final h0 = _project([-90, -69, -6], cx, cy, scale);
    final h1 = _project([-76, -94, -2], cx, cy, scale);
    final h2 = _project([-44 - ex * 10, -84, 2], cx, cy, scale);
    final h3 = _project([valveX, -55 + valveY * 0.3, 0], cx, cy, scale);
    final path = Path()
      ..moveTo(h0.x, h0.y)
      ..cubicTo(h1.x, h1.y, h2.x, h2.y, h3.x, h3.y);
    canvas.drawPath(
      path,
      Paint()
        ..color = fault.focusParts.contains('hose')
            ? (fault.isHighRisk ? const Color(0xFFEF4444) : const Color(0xFFEA580C))
            : const Color(0xFF64748B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(4, 6.5 * scale)
        ..strokeCap = StrokeCap.round,
    );
  }

  // ---------------------------------------------------------------------------
  // SCENE 2: FAUCET
  // ---------------------------------------------------------------------------
  void _buildFaucetScene(List<_Face3D> faces, Map<String, List<double>> anchors, Color stroke, double ex, double pulse) {
    const chrome = Color(0xFFCBD5E1);
    const darkMetal = Color(0xFF64748B);
    const ceramicBlue = Color(0xFF38BDF8);
    const rubber = Color(0xFF27272A);

    // Counter deck
    faces.addAll(_box(-75, 75, -24, -10, -34, 34, isDark ? const Color(0xFF475569) : const Color(0xFFD6DCE5), stroke, alpha: 0.92));
    // Supply hoses
    faces.addAll(_cylY(-12, 0, -76, -12, 5.5, 10, _tintPart('hoses', const Color(0xFFEF4444), pulse), stroke));
    faces.addAll(_cylY(12, 0, -76, -12, 5.5, 10, _tintPart('hoses', const Color(0xFF3B82F6), pulse), stroke));
    // Base O-ring
    faces.addAll(_cylY(0, 0, -10, -2, 22, 16, _tintPart('oring', rubber, pulse), stroke));
    // Faucet body
    faces.addAll(_cylY(0, 0, -2, 42, 17, 16, chrome, stroke, alpha: transparent ? 0.36 : 0.96));
    // Ceramic cartridge inside
    faces.addAll(_cylY(0, 0, 10 + ex * 22, 38 + ex * 22, 11, 12, _tintPart('cartridge', ceramicBlue, pulse), stroke));
    // Lever handle
    final levY = 42 + ex * 44;
    faces.addAll(_cylY(0, 0, levY, levY + 12, 18, 16, _tintPart('lever', chrome, pulse), stroke));
    faces.addAll(_box(-8, 42, levY + 8, levY + 14, -6, 6, _tintPart('lever', darkMetal, pulse), stroke));
    // Spout
    faces.addAll(_box(12, 58, 16, 28, -7, 7, _tintPart('spout', chrome, pulse), stroke));
    // Aerator nozzle
    faces.addAll(_cylY(54 + ex * 10, 0, 4 - ex * 14, 18 - ex * 14, 7.5, 12, _tintPart('aerator', const Color(0xFFD6AC44), pulse), stroke));

    anchors['lever'] = [0, levY + 14, 0];
    anchors['cartridge'] = [0, 24 + ex * 22, 0];
    anchors['oring'] = [0, -6, 0];
    anchors['spout'] = [38, 22, 0];
    anchors['aerator'] = [54 + ex * 10, 10 - ex * 14, 0];
    anchors['hoses'] = [-12, -48, 0];
  }

  // ---------------------------------------------------------------------------
  // SCENE 3: SIPHON
  // ---------------------------------------------------------------------------
  void _buildSiphonScene(List<_Face3D> faces, Map<String, List<double>> anchors, Color stroke, double ex, double pulse) {
    const pvc = Color(0xFFE2E8F0);
    const nut = Color(0xFF94A3B8);
    const rubber = Color(0xFF1F2937);

    // Sink base
    faces.addAll(_box(-64, 14, 46, 56, -28, 28, isDark ? const Color(0xFF64748B) : const Color(0xFFD8E0EC), stroke, alpha: 0.85));
    faces.addAll(_cylY(-26, 0, 42, 48, 16, 14, _tintPart('drain', nut, pulse), stroke));
    // Tailpiece
    faces.addAll(_cylY(-26, 0, 6, 42, 9, 12, pvc, stroke, alpha: transparent ? 0.55 : 0.96));
    // Top union nut
    faces.addAll(_cylY(-26, 0, 12 + ex * 10, 22 + ex * 10, 13, 12, _tintPart('nut_top', nut, pulse), stroke));
    // U-trap bowl
    final trapY = -ex * 22;
    faces.addAll(_cylY(-26, 0, -28 + trapY, 6 + trapY, 9.5, 12, _tintPart('trap', pvc, pulse), stroke));
    faces.addAll(_cylY(22, 0, -28 + trapY, 8 + trapY, 9.5, 12, _tintPart('trap', pvc, pulse), stroke));
    faces.addAll(_box(-35, 31, -34 + trapY, -20 + trapY, -9, 9, _tintPart('trap', pvc, pulse), stroke));
    // Seal ring
    faces.addAll(_cylY(22, 0, 2, 10, 13, 12, _tintPart('seal', rubber, pulse), stroke));
    // Horizontal wall pipe
    faces.addAll(_box(18, 66, 0, 16, -9, 9, _tintPart('wall_pipe', pvc, pulse), stroke));
    // Wall collar
    faces.addAll(_box(62, 70, -18, 34, -26, 26, isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1), stroke, alpha: 0.85));

    anchors['drain'] = [-26, 48, 0];
    anchors['nut_top'] = [-26, 17 + ex * 10, 0];
    anchors['trap'] = [-2, -28 + trapY, 0];
    anchors['seal'] = [22, 6, 0];
    anchors['wall_pipe'] = [50, 8, 0];
  }

  // ---------------------------------------------------------------------------
  // SCENE 4: ELECTRICAL BREAKER PANEL
  // ---------------------------------------------------------------------------
  void _buildBreakerScene(List<_Face3D> faces, Map<String, List<double>> anchors, Color stroke, double ex, double pulse) {
    final panel = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    const white = Color(0xFFF1F5F9);
    const red = Color(0xFFDC2626);
    const blue = Color(0xFF2563EB);
    const gray = Color(0xFF475569);

    // Enclosure
    faces.addAll(_box(-68, 68, -46, 56, -24, 6, panel, stroke, alpha: 0.94));
    // DIN rail
    faces.addAll(_box(-58, 58, 2, 16, 4, 8, gray, stroke));
    // Main switch (left)
    faces.addAll(_box(-54, -32, -22, 34, 6, 20, _tintPart('main', white, pulse), stroke));
    faces.addAll(_box(-49, -37, 2, 16, 20, 26, _tintPart('main', red, pulse), stroke));
    // RCD switch (center-left)
    faces.addAll(_box(-26, 2, -22, 34, 6, 20, _tintPart('rcd', white, pulse), stroke));
    faces.addAll(_box(-20, -4, 0, 12, 20, 26, _tintPart('rcd', blue, pulse), stroke));
    // Test button T
    faces.addAll(_box(-16, -8, 22, 30, 20, 25, _tintPart('test_btn', const Color(0xFFF59E0B), pulse), stroke));
    // MCB breakers (right)
    for (int i = 0; i < 4; i++) {
      final bx = 10.0 + i * 12;
      final isTripped = i == 1 && fault.focusParts.contains('mcb');
      faces.addAll(_box(bx, bx + 10.5, -22, 34, 6, 18, _tintPart('mcb', white, pulse), stroke));
      faces.addAll(_box(
        bx + 2, bx + 8.5,
        isTripped ? -6 : 6,
        isTripped ? 4 : 16,
        18, 24,
        isTripped ? const Color(0xFFEF4444) : gray,
        stroke,
      ));
    }
    // Transparent safety cover (keeps closed in safety mode!)
    faces.addAll(_box(-70, 70, -48, 58, 24 + ex * 28, 28 + ex * 28, _tintPart('cover', const Color(0xFF94A3B8), pulse), stroke, alpha: transparent ? 0.16 : 0.65));

    anchors['main'] = [-43, 10, 14];
    anchors['rcd'] = [-12, 8, 16];
    anchors['test_btn'] = [-12, 26, 22];
    anchors['mcb'] = [28, 10, 18];
    anchors['cover'] = [0, 48, 26 + ex * 28];
  }

  // ---------------------------------------------------------------------------
  // SCENE 5: CAR BATTERY
  // ---------------------------------------------------------------------------
  void _buildBatteryScene(List<_Face3D> faces, Map<String, List<double>> anchors, Color stroke, double ex, double pulse) {
    const casing = Color(0xFF1E293B);
    const lid = Color(0xFF334155);
    const posRed = Color(0xFFDC2626);
    const negDark = Color(0xFF475569);
    const metal = Color(0xFF94A3B8);

    // Battery body
    faces.addAll(_box(-44, 34, -36, 14, -24, 24, _tintPart('body', casing, pulse), stroke));
    // Battery top lid
    faces.addAll(_box(-46, 36, 14, 22 + ex * 8, -26, 26, lid, stroke));
    // Positive terminal (+)
    faces.addAll(_cylY(-28, 6, 22 + ex * 8, 34 + ex * 8, 7.5, 12, _tintPart('pos', posRed, pulse), stroke));
    // Negative terminal (-)
    faces.addAll(_cylY(20, 6, 22 + ex * 8, 34 + ex * 8, 7.5, 12, _tintPart('neg', negDark, pulse), stroke));
    // Chassis metal ground bracket to the right
    faces.addAll(_box(44, 72, -16, -4, -18, 18, _tintPart('ground', metal, pulse), stroke));
    faces.addAll(_cylY(58, 0, -4, 6, 6, 10, _tintPart('ground', const Color(0xFFD6AC44), pulse), stroke));

    anchors['pos'] = [-28, 32 + ex * 8, 6];
    anchors['neg'] = [20, 32 + ex * 8, 6];
    anchors['ground'] = [58, 2, 0];
    anchors['body'] = [-5, -10, 24];
  }

  // ---------------------------------------------------------------------------
  // SCENE 6: CAR WHEEL
  // ---------------------------------------------------------------------------
  void _buildWheelScene(List<_Face3D> faces, Map<String, List<double>> anchors, Color stroke, double ex, double pulse) {
    const tireCol = Color(0xFF1F2937);
    const rimCol = Color(0xFFCBD5E1);
    const discCol = Color(0xFF64748B);
    const jackCol = Color(0xFFF59E0B);

    // Tire outer drum
    faces.addAll(_cylZ(0, 6, -18, 18, 46, 20, _tintPart('tire', tireCol, pulse), stroke));
    // Rim face
    faces.addAll(_cylZ(0, 6, 16 + ex * 18, 21 + ex * 18, 30, 18, _tintPart('rim', rimCol, pulse), stroke));
    // Brake disc behind
    faces.addAll(_cylZ(0, 6, -2, 8, 26, 16, discCol, stroke));
    // 5 lug nuts in circle
    for (int i = 0; i < 5; i++) {
      final a = (i / 5) * math.pi * 2;
      final lx = math.cos(a) * 12;
      final ly = 6 + math.sin(a) * 12;
      faces.addAll(_cylZ(lx, ly, 21 + ex * 28, 26 + ex * 28, 3.2, 6, _tintPart('lug_nuts', const Color(0xFFD6AC44), pulse), stroke));
    }
    // Scissor jack pad near bottom-left
    faces.addAll(_box(-62, -32, -46, -34, -12, 12, _tintPart('jack', jackCol, pulse), stroke));
    faces.addAll(_box(-52, -42, -34, -26, -8, 8, const Color(0xFF334155), stroke));

    anchors['tire'] = [0, 48, 0];
    anchors['rim'] = [22, 6, 20 + ex * 18];
    anchors['lug_nuts'] = [0, 6, 26 + ex * 28];
    anchors['jack'] = [-47, -38, 0];
  }

  // ---------------------------------------------------------------------------
  // SCENE 7: GENERIC APPLIANCE / HVAC / DOOR
  // ---------------------------------------------------------------------------
  void _buildApplianceScene(List<_Face3D> faces, Map<String, List<double>> anchors, Color stroke, double ex, double pulse) {
    final body = isDark ? const Color(0xFF475569) : const Color(0xFFE2E8F0);
    const door = Color(0xFF334155);
    const accent = Color(0xFF38BDF8);

    faces.addAll(_box(-44, 44, -46, 52, -28, 24, body, stroke, alpha: transparent ? 0.34 : 0.94));
    // Drum / front glass window
    faces.addAll(_cylZ(0, 12, 22, 28, 26, 18, door, stroke, alpha: 0.72));
    faces.addAll(_cylZ(0, 12, 16, 22, 18, 16, accent, stroke, alpha: 0.35));
    // Access filter hatch (bottom-right)
    faces.addAll(_box(12, 38, -40, -16, 24 + ex * 22, 28 + ex * 22, _tintPart('panel', const Color(0xFF94A3B8), pulse), stroke));
    // Inner filter cartridge
    faces.addAll(_cylZ(25, -28, 12, 24, 9, 12, _tintPart('filter', accent, pulse), stroke));
    // Rear hose / coil
    faces.addAll(_box(-52, -44, -36, 36, -24, -12, _tintPart('hose', const Color(0xFF64748B), pulse), stroke));

    anchors['panel'] = [25, -28, 28 + ex * 22];
    anchors['filter'] = [25, -28, 18];
    anchors['hose'] = [-48, 0, -18];
  }

  // ---------------------------------------------------------------------------
  // SCENE 8: REAL-TIME DYNAMIC 3D BLUEPRINT
  // ---------------------------------------------------------------------------
  void _buildDynamicScene(
    List<_Face3D> faces,
    Map<String, List<double>> anchors,
    Color stroke,
    double ex,
    double pulse,
  ) {
    final specs = issue.dynamicParts;
    if (specs.isEmpty) {
      faces.addAll(_box(-42, 42, -32, 32, -26, 26, const Color(0xFF94A3B8), stroke, alpha: transparent ? 0.32 : 0.94));
      return;
    }

    for (int i = 0; i < specs.length; i++) {
      final p = specs[i];
      // Deterministic gentle explode direction even if explodeOffset is zero
      final dirX = p.explodeOffset[0] != 0 ? p.explodeOffset[0] : (p.position[0] * 0.45);
      final dirY = p.explodeOffset[1] != 0 ? p.explodeOffset[1] : (p.position[1] * 0.45);
      final dirZ = p.explodeOffset[2] != 0 ? p.explodeOffset[2] : (p.isShell ? -22.0 : p.position[2] * 0.45);
      final px = p.position[0] + dirX * ex;
      final py = p.position[1] + dirY * ex;
      final pz = p.position[2] + dirZ * ex;

      final tinted = _tintPart(p.id, p.color, p.animation == 'pulse' ? pulse : pulse * 0.7);
      final alpha = p.isShell ? (transparent ? 0.24 : 0.92) : p.alpha;

      switch (p.shape) {
        case DynamicPartShape.box:
          final hw = p.size[0] / 2;
          final hh = p.size[1] / 2;
          final hd = p.size[2] / 2;
          faces.addAll(_box(px - hw, px + hw, py - hh, py + hh, pz - hd, pz + hd, tinted, stroke, alpha: alpha));
          break;
        case DynamicPartShape.cylinder:
        case DynamicPartShape.pipe:
          final r = math.max(2.0, p.size[0]);
          final halfLen = math.max(3.0, p.size[1] / 2);
          final segs = p.shape == DynamicPartShape.pipe ? 10 : 14;
          final caps = p.shape != DynamicPartShape.pipe || !transparent;
          switch (p.axis) {
            case DynamicPartAxis.x:
              faces.addAll(_cylX(px - halfLen, px + halfLen, py, pz, r, segs, tinted, stroke, alpha: alpha, caps: caps));
              break;
            case DynamicPartAxis.y:
              faces.addAll(_cylY(px, pz, py - halfLen, py + halfLen, r, segs, tinted, stroke, alpha: alpha, caps: caps));
              break;
            case DynamicPartAxis.z:
              faces.addAll(_cylZ(px, py, pz - halfLen, pz + halfLen, r, segs, tinted, stroke, alpha: alpha));
              break;
          }
          break;
        case DynamicPartShape.ring:
          final outerR = math.max(6.0, p.size[0]);
          final thick = math.max(2.5, p.size[1]);
          final innerR = p.size[2] > 0 ? p.size[2] : outerR * 0.52;
          faces.addAll(_ring3D(px, py, pz, outerR, innerR, thick, p.axis, 16, tinted, stroke, alpha: alpha));
          break;
        case DynamicPartShape.sphere:
          final r = math.max(4.0, p.size[0]);
          faces.addAll(_sphere3D(px, py, pz, r, tinted, stroke, alpha: alpha));
          break;
      }

      anchors[p.id] = [px, py, pz];
    }
  }

  // ---------------------------------------------------------------------------
  // ANIMATED EFFECTS
  // ---------------------------------------------------------------------------
  void _drawEffects(Canvas canvas, double cx, double cy, double scale, double ex, double pulse) {
    if (issue.sceneType == SceneType.dynamic) {
      _drawDynamicEffects(canvas, cx, cy, scale, pulse);
      return;
    }
    final mode = fault.effectMode;
    if (mode == EffectMode.overflow) {
      final overX = 24.0 + ex * 20;
      for (int i = 0; i < 20; i++) {
        final p = (i / 20.0 + time * 0.25) % 1.0;
        final pt = _project([overX + ((i % 3) - 1) * 1.6, 35 - p * 86, -4], cx, cy, scale);
        canvas.drawCircle(Offset(pt.x, pt.y), 2.8 * scale, Paint()..color = const Color(0xFF3898EC).withValues(alpha: 0.85 * (1 - p * 0.5)));
      }
    } else if (mode == EffectMode.gasketLeak) {
      final bellX = 8.0 + ex * 10;
      for (int i = 0; i < 16; i++) {
        final p = (i / 16.0 + time * 0.22) % 1.0;
        final ang = i * 0.7;
        final pt = _project([bellX + math.cos(ang) * 12, -40 - p * 46, 6 + math.sin(ang) * 12], cx, cy, scale);
        canvas.drawCircle(Offset(pt.x, pt.y), 2.5 * scale, Paint()..color = const Color(0xFF3898EC).withValues(alpha: 0.8));
      }
    } else if (mode == EffectMode.hoseDrip) {
      final dx = issue.sceneType == SceneType.faucet ? 54.0 : (issue.sceneType == SceneType.siphon ? 22.0 : (issue.sceneType == SceneType.appliance ? 25.0 : -44.0 - ex * 24));
      final dy = issue.sceneType == SceneType.faucet ? 4.0 : (issue.sceneType == SceneType.siphon ? 2.0 : (issue.sceneType == SceneType.appliance ? -28.0 : -56.0));
      for (int i = 0; i < 10; i++) {
        final p = (i / 10.0 + time * 0.20) % 1.0;
        final pt = _project([dx, dy - p * 44, issue.sceneType == SceneType.appliance ? 24 : 0], cx, cy, scale);
        canvas.drawCircle(Offset(pt.x, pt.y), 2.8 * scale, Paint()..color = const Color(0xFF3898EC).withValues(alpha: 0.9 * (1 - p * 0.3)));
      }
    } else if (mode == EffectMode.slowTrickle) {
      final dx = issue.sceneType == SceneType.faucet ? 54.0 : (issue.sceneType == SceneType.siphon ? -2.0 : -38.0);
      final dy = issue.sceneType == SceneType.faucet ? 4.0 : (issue.sceneType == SceneType.siphon ? -16.0 : 12.0);
      for (int i = 0; i < 6; i++) {
        final p = (i / 6.0 + time * 0.12) % 1.0;
        final pt = _project([dx, dy - p * 26, 2], cx, cy, scale);
        canvas.drawCircle(Offset(pt.x, pt.y), 2.1 * scale, Paint()..color = const Color(0xFF60A5FA).withValues(alpha: 0.7));
      }
    } else if (mode == EffectMode.electricTrip) {
      final pt = _project([fault.focusParts.contains('rcd') ? -12 : 28, 10, 24], cx, cy, scale);
      canvas.drawCircle(
        Offset(pt.x, pt.y),
        (16 + pulse * 14) * scale,
        Paint()
          ..color = const Color(0xFFF59E0B).withValues(alpha: 0.55 - pulse * 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
    } else if (mode == EffectMode.batteryPulse) {
      final a = _project([-28, 32, 6], cx, cy, scale);
      final b = _project([58, 4, 0], cx, cy, scale);
      canvas.drawLine(
        Offset(a.x, a.y),
        Offset(b.x, b.y),
        Paint()
          ..color = const Color(0xFFEF4444).withValues(alpha: 0.28 + pulse * 0.4)
          ..strokeWidth = 2.5,
      );
    } else if (mode == EffectMode.tireLeak) {
      for (int i = 0; i < 8; i++) {
        final p = (i / 8.0 + time * 0.22) % 1.0;
        final pt = _project([p * 30, 48 + p * 18, 0], cx, cy, scale);
        canvas.drawCircle(Offset(pt.x, pt.y), (2.5 + p * 4) * scale, Paint()..color = const Color(0xFFF59E0B).withValues(alpha: 0.55 * (1 - p)));
      }
    } else if (mode == EffectMode.airFlow) {
      for (int i = 0; i < 8; i++) {
        final p = (i / 8.0 + time * 0.18) % 1.0;
        final pt = _project([-20 + p * 60, -10 + (i % 3) * 14, 30], cx, cy, scale);
        canvas.drawCircle(Offset(pt.x, pt.y), 2.4 * scale, Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.65 * (1 - p * 0.5)));
      }
    }
  }

  void _drawDynamicEffects(Canvas canvas, double cx, double cy, double scale, double pulse) {
    final origin = issue.effectOrigin ?? const [0.0, 0.0, 0.0];
    final ox = origin[0], oy = origin[1], oz = origin[2];

    // Part-level animated flows (water/air/gas/electric/drip)
    for (final p in issue.dynamicParts) {
      final px = p.position[0], py = p.position[1], pz = p.position[2];
      if (p.animation == 'water' || p.animation == 'drip') {
        for (int i = 0; i < 6; i++) {
          final t = (i / 6.0 + time * 0.18) % 1.0;
          final pt = _project([px, py - t * 28, pz + 4], cx, cy, scale);
          canvas.drawCircle(
            Offset(pt.x, pt.y),
            2.2 * scale,
            Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.85 * (1 - t * 0.4)),
          );
        }
      } else if (p.animation == 'air') {
        for (int i = 0; i < 6; i++) {
          final t = (i / 6.0 + time * 0.20) % 1.0;
          final pt = _project([px + t * 26, py + math.sin(t * 6) * 4, pz + 4], cx, cy, scale);
          canvas.drawCircle(
            Offset(pt.x, pt.y),
            2.0 * scale,
            Paint()..color = const Color(0xFF7DD3FC).withValues(alpha: 0.72 * (1 - t * 0.5)),
          );
        }
      } else if (p.animation == 'gas') {
        for (int i = 0; i < 7; i++) {
          final t = (i / 7.0 + time * 0.16) % 1.0;
          final pt = _project([px + math.sin(t * 5 + i) * 10, py + t * 34, pz + 6], cx, cy, scale);
          canvas.drawCircle(
            Offset(pt.x, pt.y),
            (2.4 + t * 3.8) * scale,
            Paint()..color = const Color(0xFFF97316).withValues(alpha: 0.62 * (1 - t)),
          );
        }
      } else if (p.animation == 'electric') {
        final pt = _project([px, py, pz + 10], cx, cy, scale);
        canvas.drawCircle(
          Offset(pt.x, pt.y),
          (12 + pulse * 10) * scale,
          Paint()
            ..color = const Color(0xFFF59E0B).withValues(alpha: 0.65 - pulse * 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      }
    }

    // Primary fault effect overlay anchored at effectOrigin
    final mode = fault.effectMode;
    if (mode == EffectMode.hoseDrip || mode == EffectMode.slowTrickle) {
      final count = mode == EffectMode.hoseDrip ? 8 : 5;
      for (int i = 0; i < count; i++) {
        final t = (i / count + time * 0.22) % 1.0;
        final pt = _project([ox, oy - t * 40, oz], cx, cy, scale);
        canvas.drawCircle(
          Offset(pt.x, pt.y),
          2.6 * scale,
          Paint()..color = const Color(0xFF3898EC).withValues(alpha: 0.85 * (1 - t * 0.35)),
        );
      }
    } else if (mode == EffectMode.electricTrip) {
      final pt = _project([ox, oy, oz], cx, cy, scale);
      canvas.drawCircle(
        Offset(pt.x, pt.y),
        (16 + pulse * 14) * scale,
        Paint()
          ..color = const Color(0xFFEF4444).withValues(alpha: 0.62 - pulse * 0.38)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
    } else if (mode == EffectMode.tireLeak) {
      for (int i = 0; i < 8; i++) {
        final t = (i / 8.0 + time * 0.20) % 1.0;
        final pt = _project([ox + math.cos(i * 0.9) * t * 18, oy + t * 28, oz], cx, cy, scale);
        canvas.drawCircle(
          Offset(pt.x, pt.y),
          (2.6 + t * 4.2) * scale,
          Paint()..color = const Color(0xFFEF4444).withValues(alpha: 0.58 * (1 - t)),
        );
      }
    } else if (mode == EffectMode.airFlow) {
      for (int i = 0; i < 7; i++) {
        final t = (i / 7.0 + time * 0.18) % 1.0;
        final pt = _project([ox + t * 32, oy + (i % 3) * 8, oz], cx, cy, scale);
        canvas.drawCircle(
          Offset(pt.x, pt.y),
          2.3 * scale,
          Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.65 * (1 - t * 0.45)),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Scene3DPainter oldDelegate) => true;
}
