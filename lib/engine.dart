import 'dart:math' as m;

double sq(double x) => x * x;

/// Statistical prior learned only from validated matches in the same
/// championship and season. Strength is deliberately capped by the caller.
class PredictionPrior {
  final double homeGoals;
  final double awayGoals;
  final double strength;
  final int leagueMatches;
  const PredictionPrior({
    required this.homeGoals,
    required this.awayGoals,
    required this.strength,
    required this.leagueMatches,
  });
}

class Score {
  final int home, away;
  final double p;
  const Score(this.home, this.away, this.p);
}

class Prediction {
  final List<Score> top;
  final double home, draw, away, btts, over25, lh, la, error;
  const Prediction(this.top, this.home, this.draw, this.away, this.btts,
      this.over25, this.lh, this.la, this.error);
}

class _Market {
  double h = 0, x = 0, a = 0, bt = 0;
  final over = List<double>.filled(5, 0);
  final List<Score> scores = [];
}

_Market _matrix(double a, double b, double rho, {bool scores = false}) {
  List<double> pois(double l) {
    final p = List<double>.filled(11, 0);
    p[0] = m.exp(-l);
    for (var i = 1; i <= 10; i++) {
      p[i] = p[i - 1] * l / i;
    }
    return p;
  }

  final ph = pois(a), pa = pois(b), r = _Market();
  double sum = 0;
  for (var i = 0; i <= 10; i++) {
    for (var j = 0; j <= 10; j++) {
      double t = 1;
      if (i == 0 && j == 0) t = 1 - a * b * rho;
      if (i == 0 && j == 1) t = 1 + a * rho;
      if (i == 1 && j == 0) t = 1 + b * rho;
      if (i == 1 && j == 1) t = 1 - rho;
      final p = ph[i] * pa[j] * m.max(0.0, t);
      sum += p;
      if (i > j) {
        r.h += p;
      } else if (i == j) {
        r.x += p;
      } else {
        r.a += p;
      }
      if (i > 0 && j > 0) r.bt += p;
      for (var k = 0; k < 5; k++) {
        if (i + j > k + 0.5) r.over[k] += p;
      }
      if (scores) r.scores.add(Score(i, j, p));
    }
  }
  r.h /= sum;
  r.x /= sum;
  r.a /= sum;
  r.bt /= sum;
  for (var k = 0; k < 5; k++) {
    r.over[k] /= sum;
  }
  if (scores) {
    for (var i = 0; i < r.scores.length; i++) {
      final s = r.scores[i];
      r.scores[i] = Score(s.home, s.away, s.p / sum);
    }
  }
  return r;
}

Prediction predict(Map<String, double> odds, double rho, bool no00,
    {PredictionPrior? prior}) {
  if (!rho.isFinite || rho < -0.25 || rho > 0) {
    throw const FormatException('Paramètre rho invalide.');
  }
  if (odds.values.any((v) => !v.isFinite || v <= 1)) {
    throw const FormatException(
        'Toutes les cotes doivent être finies et supérieures à 1.');
  }
  double? o(String k) => odds[k];
  double? h, x, a;
  final v = o('V1'), d = o('X'), w = o('V2'), u = o('1X'), z = o('12'), q = o('X2');
  if (v != null && d != null && w != null) {
    final s = 1 / v + 1 / d + 1 / w;
    h = 1 / v / s;
    x = 1 / d / s;
    a = 1 / w / s;
  } else if (u != null && z != null && q != null) {
    final s = (1 / u + 1 / z + 1 / q) / 2;
    final aa = 1 / u / s, bb = 1 / q / s, cc = 1 / z / s;
    h = (aa + cc - bb) / 2;
    x = (aa + bb - cc) / 2;
    a = (bb + cc - aa) / 2;
    if (h < 0 || x < 0 || a < 0) {
      throw const FormatException('Doubles chances incohérentes.');
    }
  } else {
    throw const FormatException('Renseigne V1, X, V2 ou 1X, 12, X2.');
  }

  final priorStrength = (prior?.strength ?? 0).clamp(0.0, 0.35).toDouble();
  final priorHome = prior?.homeGoals ?? 1.45;
  final priorAway = prior?.awayGoals ?? 1.15;

  double loss(double l, double r) {
    final t = _matrix(l, r, rho);
    double e = sq(t.h - h!) + sq(t.x - x!) + sq(t.a - a!);
    if (u != null && z != null && q != null && v != null && d != null && w != null) {
      final s = (1 / u + 1 / z + 1 / q) / 2;
      e += 0.5 * (sq(t.h + t.x - 1 / u / s) +
          sq(t.x + t.a - 1 / q / s));
    }
    for (var k = 0; k < 5; k++) {
      final ov = o('Over $k,5'), un = o('Under $k,5');
      if (ov != null && un != null) {
        e += 1.2 * sq(t.over[k] - (1 / ov) / (1 / ov + 1 / un));
      }
    }
    final yes = o('BTTS OUI'), no = o('BTTS NON');
    if (yes != null && no != null) {
      e += 1.2 * sq(t.bt - (1 / yes) / (1 / yes + 1 / no));
    }
    if (1 - l * r * rho < 0 || 1 + l * rho < 0 || 1 + r * rho < 0) {
      return double.infinity;
    }
    // The local statistical prior is a weak regularizer, not a replacement
    // for the bookmaker markets. Its influence increases with validated data.
    e += 0.002 * priorStrength * (sq(l - priorHome) + sq(r - priorAway));
    final targetTotal = prior == null ? 2.7 : priorHome + priorAway;
    e += 0.0001 * sq(l + r - targetTotal);
    return e;
  }

  double l = 1.4, r = 1.1, best = double.infinity;
  for (var i = 1; i <= 22; i++) {
    for (var j = 1; j <= 22; j++) {
      final aa = i * 0.2, bb = j * 0.2, e = loss(aa, bb);
      if (e < best) {
        best = e;
        l = aa;
        r = bb;
      }
    }
  }
  for (var step = 0.1; step > 0.0001; step /= 2) {
    for (var iter = 0; iter < 20; iter++) {
      bool improved = false;
      for (final delta in [
        [step, 0.0],
        [-step, 0.0],
        [0.0, step],
        [0.0, -step]
      ]) {
        final aa = l + delta[0], bb = r + delta[1];
        if (aa < 0.05 || bb < 0.05 || aa > 6 || bb > 6) continue;
        final e = loss(aa, bb);
        if (e < best) {
          best = e;
          l = aa;
          r = bb;
          improved = true;
        }
      }
      if (!improved) break;
    }
  }
  final t = _matrix(l, r, rho, scores: true);
  if (no00) t.scores.removeWhere((s) => s.home == 0 && s.away == 0);
  t.scores.sort((a, b) => b.p.compareTo(a.p));
  return Prediction(t.scores.take(3).toList(), t.h, t.x, t.a, t.bt,
      t.over[2], l, r, m.sqrt(best / 3));
}
