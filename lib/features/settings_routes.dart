/// Stable page IDs. Only registered pages should appear on the landing.
enum SettingsDestination {
  profile('profile'),
  general('general'),
  categories('categories'),
  appearance('appearance'),
  transactionList('transaction-list'),
  transactionEntry('transaction-entry'),
  calendarFormat('calendar-format'),
  numberFormat('number-format'),
  data('data'),
  about('about');

  const SettingsDestination(this.segment);

  static const landingPath = '/settings';
  static const recoveryPath = '/data';

  final String segment;

  String get routeName => 'settings-$segment';
}
