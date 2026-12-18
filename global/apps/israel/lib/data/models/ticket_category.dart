enum TicketCategory {
  b('B'),
  a('A'),
  c1('C1'),
  c('C'),
  d('D'),
  tractor('1');

  const TicketCategory(this.label);
  final String label;
  int questionCount(String language) => switch (language) {
    'he' => [1270, 1155, 1383, 1314, 1316, 1127],
    'en' => [1275, 1163, 1395, 1322, 1326, 1146],
    _ => [1274, 1162, 1394, 1321, 1325, 1145],
  }[index];
  static TicketCategory parse(String? value) => values.firstWhere(
    (c) => c.name == value || c.label == value,
    orElse: () => b,
  );
}
