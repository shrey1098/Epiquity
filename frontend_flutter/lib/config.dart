/// Address of the backend. The default reaches a backend on your own computer
/// from the Android emulator. For anything else:
/// flutter run --dart-define=API_URL=https://your-server
const String apiUrl =
    String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:3000');
