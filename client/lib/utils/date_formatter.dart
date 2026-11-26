/// Utility per formattare date in formato leggibile (dd/MM/yyyy HH:mm).
String formatDate(DateTime date, {bool includeTime = false}) {
  final d = date.toLocal();
  final day = d.day.toString().padLeft(2, '0');
  final month = d.month.toString().padLeft(2, '0');
  final year = d.year.toString();
  if (!includeTime) {
    return '$day/$month/$year';
  }
  final hour = d.hour.toString().padLeft(2, '0');
  final minute = d.minute.toString().padLeft(2, '0');
  return '$day/$month/$year $hour:$minute';
}
