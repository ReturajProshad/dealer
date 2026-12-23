const currencyPrefix = 'Tk ';

/// Formats whole taka with lakh grouping: 1234567 -> `Tk 12,34,567`.
String formatMoney(int amount) {
  final digits = amount.abs().toString();
  var result = digits;
  if (digits.length > 3) {
    final head = digits
        .substring(0, digits.length - 3)
        .replaceAllMapped(RegExp(r'\B(?=(\d{2})+$)'), (_) => ',');
    result = '$head,${digits.substring(digits.length - 3)}';
  }
  return '${amount < 0 ? '-' : ''}$currencyPrefix$result';
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String formatDate(DateTime date) => '${date.day} ${_months[date.month - 1]}';

String formatTime(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';

String plural(int count, String noun) => '$count $noun${count == 1 ? '' : 's'}';
