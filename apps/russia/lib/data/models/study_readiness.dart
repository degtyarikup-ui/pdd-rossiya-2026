/// While any question is outstanding, rounding must not imply completion.
int studyReadinessPercent(int correct, int total) {
  if (total <= 0) return 0;
  if (correct == total) return 100;
  return (100 * correct / total).round().clamp(0, 99);
}
