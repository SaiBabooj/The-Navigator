class TripPoint {
  const TripPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  List<double> toJson() => [latitude, longitude];

  factory TripPoint.fromJson(List<dynamic> json) {
    return TripPoint((json[0] as num).toDouble(), (json[1] as num).toDouble());
  }
}

class RouteStep {
  const RouteStep({
    required this.instruction,
    required this.distanceMeters,
    required this.durationSeconds,
  });

  final String instruction;
  final double distanceMeters;
  final double durationSeconds;

  factory RouteStep.fromJson(Map<String, dynamic> json) {
    return RouteStep(
      instruction: json['instruction'] as String,
      distanceMeters: (json['distanceMeters'] as num).toDouble(),
      durationSeconds: (json['durationSeconds'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'instruction': instruction,
        'distanceMeters': distanceMeters,
        'durationSeconds': durationSeconds,
      };
}

/// A computed route: full geometry plus precomputed turn instructions,
/// so navigation can follow it with no network later (Phase 5).
class TripRoute {
  const TripRoute({
    required this.distanceMeters,
    required this.durationSeconds,
    required this.points,
    required this.steps,
  });

  final double distanceMeters;
  final double durationSeconds;
  final List<TripPoint> points;
  final List<RouteStep> steps;

  double get distanceKm => distanceMeters / 1000;

  Duration get duration => Duration(seconds: durationSeconds.round());

  factory TripRoute.fromJson(Map<String, dynamic> json) {
    return TripRoute(
      distanceMeters: (json['distanceMeters'] as num).toDouble(),
      durationSeconds: (json['durationSeconds'] as num).toDouble(),
      points: (json['points'] as List<dynamic>)
          .map((p) => TripPoint.fromJson(p as List<dynamic>))
          .toList(growable: false),
      steps: (json['steps'] as List<dynamic>)
          .map((s) => RouteStep.fromJson(Map<String, dynamic>.from(s as Map)))
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() => {
        'distanceMeters': distanceMeters,
        'durationSeconds': durationSeconds,
        'points': points.map((p) => p.toJson()).toList(growable: false),
        'steps': steps.map((s) => s.toJson()).toList(growable: false),
      };
}
