/// ค่าตั้งค่าของแอป – เปลี่ยนได้ตอนรันโดยไม่ต้องแก้โค้ด
///   fvm flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000   (server บนเครื่องตัวเอง, Emulator)
///   fvm flutter run --dart-define=USE_MOCK=true                        (ใช้ข้อมูลจำลอง ไม่ต้องมีเน็ต)
const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'https://mobile.antcv.org');
const useMock = bool.fromEnvironment('USE_MOCK');
