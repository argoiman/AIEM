/// Helper format kecil yang dipakai bersama oleh View.
/// Tidak memakai paket `intl` agar dependensi tetap ringan.
class Fmt {
  Fmt._();

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  static const List<String> _days = [
    'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu',
  ];

  /// 1250000 -> "Rp1.250.000"
  static String rupiah(int amount) {
    final negative = amount < 0;
    final digits = amount.abs().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final fromEnd = digits.length - i;
      buffer.write(digits[i]);
      if (fromEnd > 1 && fromEnd % 3 == 1) buffer.write('.');
    }
    return '${negative ? '-' : ''}Rp$buffer';
  }

  /// 1250000 -> "Rp1,25 jt"
  static String rupiahShort(int amount) {
    final abs = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (abs >= 1000000) {
      final value = abs / 1000000;
      final text = value.toStringAsFixed(value >= 10 ? 1 : 2)
          .replaceAll(RegExp(r'\.?0+$'), '')
          .replaceAll('.', ',');
      return '${sign}Rp$text jt';
    }
    if (abs >= 1000) {
      return '${sign}Rp${(abs / 1000).round()} rb';
    }
    return '${sign}Rp$abs';
  }

  static String date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')} ${_months[d.month - 1]} ${d.year}';

  static String dateShort(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')} ${_months[d.month - 1]}';

  static String dayDate(DateTime d) =>
      '${_days[d.weekday - 1]}, ${date(d)}';

  /// Konversi DateTime ke Waktu Indonesia Barat (WIB / UTC+7) secara konsisten.
  static DateTime toWib(DateTime d) => d.toUtc().add(const Duration(hours: 7));

  static String time(DateTime d) {
    final w = toWib(d);
    return '${w.hour.toString().padLeft(2, '0')}:${w.minute.toString().padLeft(2, '0')}';
  }

  static String timeWib(DateTime d) => '${time(d)} WIB';

  static String timeWibSeconds(DateTime d) {
    final w = toWib(d);
    return '${w.hour.toString().padLeft(2, '0')}:'
        '${w.minute.toString().padLeft(2, '0')}:'
        '${w.second.toString().padLeft(2, '0')} WIB';
  }

  static String dateTime(DateTime d) => '${dateShort(toWib(d))} • ${timeWib(d)}';

  /// Durasi bertanda untuk F1 Delta: "+03:12" / "-01:05" / "00:00".
  static String delta(Duration d) {
    final negative = d.isNegative;
    final abs = d.abs();
    final minutes = abs.inMinutes;
    final seconds = abs.inSeconds % 60;
    final body =
        '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    if (abs.inSeconds == 0) return body;
    return '${negative ? '-' : '+'}$body';
  }

  /// "01:23:45" atau "23:45".
  static String clock(Duration d) {
    final abs = d.abs();
    final h = abs.inHours;
    final m = abs.inMinutes % 60;
    final s = abs.inSeconds % 60;
    final mm = m.toString().padLeft(2, '0');
    final ss = s.toString().padLeft(2, '0');
    return h > 0 ? '${h.toString().padLeft(2, '0')}:$mm:$ss' : '$mm:$ss';
  }

  static String relative(DateTime d, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final diff = ref.difference(d);
    if (diff.inSeconds < 60) return 'baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays < 7) return '${diff.inDays} hari lalu';
    return dateShort(d);
  }

  /// Label H-n untuk tenggat. Negatif berarti terlambat.
  static String dueLabel(DateTime due, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final target = DateTime(due.year, due.month, due.day);
    final days = target.difference(today).inDays;
    if (days > 0) return 'H-$days';
    if (days == 0) return 'Hari ini';
    return 'Telat ${days.abs()} hr';
  }

  static int digitsToInt(String raw) =>
      int.tryParse(raw.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
}
