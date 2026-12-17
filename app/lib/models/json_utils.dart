/// ตัวช่วยแปลงค่าจาก JSON ให้ปลอดภัย (server อาจส่งตัวเลขเป็น int, double หรือ String)
int asInt(Object? v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse('${v ?? ''}') ?? fallback;
}

double asDouble(Object? v, [double fallback = 0]) {
  if (v is num) return v.toDouble();
  return double.tryParse('${v ?? ''}') ?? fallback;
}

double? asDoubleOrNull(Object? v) => v == null ? null : asDouble(v);

DateTime asDate(Object? v) =>
    v == null ? DateTime.now() : DateTime.parse(v.toString()).toLocal();

DateTime? asDateOrNull(Object? v) =>
    v == null ? null : DateTime.parse(v.toString()).toLocal();
