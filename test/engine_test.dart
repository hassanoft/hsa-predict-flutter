import 'package:flutter_test/flutter_test.dart';
import 'package:hsa_predict/engine.dart';

void main() {
  test('1X2 produces ordered probabilities', () {
    final r = predict({'V1': 1.85, 'X': 3.4, 'V2': 4.2}, -0.1, false);
    expect(r.top.length, 3);
    expect(r.home + r.draw + r.away, closeTo(1, 0.00001));
    expect(r.top.first.p, greaterThanOrEqualTo(r.top.last.p));
  });

  test('missing markets rejected', () => expect(
      () => predict({}, -0.1, false), throwsFormatException));

  test('exclude 0-0', () => expect(
      predict({'V1': 3, 'X': 3, 'V2': 3}, -0.1, true)
          .top.any((s) => s.home == 0 && s.away == 0), false));

  test('prior statistique accepté sans casser les probabilités', () {
    final r = predict(
      {'V1': 1.85, 'X': 3.4, 'V2': 4.2},
      -0.1,
      false,
      prior: const PredictionPrior(
        homeGoals: 2.1,
        awayGoals: 0.9,
        strength: 0.2,
        leagueMatches: 20,
      ),
    );
    expect(r.home + r.draw + r.away, closeTo(1, 0.00001));
    expect(r.lh, inInclusiveRange(0.05, 6));
    expect(r.la, inInclusiveRange(0.05, 6));
  });
}
