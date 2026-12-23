/// Exact three-decimal transport boundary. Arithmetic uses integer units only.
/// No rounding: unsupported precision, NaN and infinity are rejected.
int scoreUnits(num value) {
  final match = RegExp(r'^(-?)([0-9]+)(?:\.([0-9]{1,3}))?$')
      .firstMatch(value.toString());
  if (match == null || value.abs() > 1000000) {
    throw const FormatException('Invalid score precision');
  }
  final units =
      int.parse(match[2]!) * 1000 +
      int.parse((match[3] ?? '').padRight(3, '0'));
  return match[1] == '-' ? -units : units;
}

num scoreValue(int units) => units % 1000 == 0 ? units ~/ 1000 : units / 1000;
num exactScore(num value) => scoreValue(scoreUnits(value));
num sumScores(Iterable<num> scores) =>
    scoreValue(scores.fold<int>(0, (sum, value) => sum + scoreUnits(value)));
String scoreText(num value) => exactScore(value).toString();

int integralScore(num value) {
  final units = scoreUnits(value);
  if (units % 1000 != 0) {
    throw const FormatException('Non-integral legacy score');
  }
  return units ~/ 1000;
}
