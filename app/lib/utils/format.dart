/// จัดรูปแบบตัวเลข/วันที่แบบไทย โดยไม่ต้องพึ่ง package เพิ่ม
const _thaiMonths = [
  'ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.',
  'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.',
];

String _comma(String digits) {
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
    buf.write(digits[i]);
  }
  return buf.toString();
}

/// 1234.5 → ฿1,234.50  ·  5 → ฿5
String baht(num value) {
  final isWhole = value == value.roundToDouble();
  final fixed = value.abs().toStringAsFixed(isWhole ? 0 : 2);
  final parts = fixed.split('.');
  final sign = value < 0 ? '-' : '';
  return '$sign฿${_comma(parts[0])}${parts.length > 1 ? '.${parts[1]}' : ''}';
}

String number(num value) => _comma(value.round().toString());

/// 17 ธ.ค. 69 18:30 (ปี พ.ศ. 2 หลัก)
String thaiDate(DateTime d, {bool withTime = true}) {
  final local = d.toLocal();
  final year = (local.year + 543) % 100;
  final date = '${local.day} ${_thaiMonths[local.month - 1]} ${year.toString().padLeft(2, '0')}';
  if (!withTime) return date;
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  return '$date $hh:$mm';
}

String timeAgo(DateTime d, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(d);
  if (diff.inMinutes < 1) return 'เมื่อสักครู่';
  if (diff.inHours < 1) return '${diff.inMinutes} นาทีที่แล้ว';
  if (diff.inDays < 1) return '${diff.inHours} ชั่วโมงที่แล้ว';
  if (diff.inDays < 7) return '${diff.inDays} วันที่แล้ว';
  return thaiDate(d, withTime: false);
}
