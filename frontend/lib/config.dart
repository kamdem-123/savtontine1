// Configuration of the backend API connection.
// Switch between the following options depending on your run configuration:
// - Physical Android device: Use your computer's local IP (e.g. '192.168.1.223')
// - Android Emulator: Use '10.0.2.2'
// - iOS Simulator / Web: Use 'localhost' or '127.0.0.1'

class AppConfig {
  // Current local IP address of the node server
  static const String serverIp = '192.168.1.223';
  
  // For Android Emulator, uncomment the line below and comment the one above:
  // static const String serverIp = '10.0.2.2';
  
  // For local web/simulator development, uncomment the line below and comment the one above:
  // static const String serverIp = 'localhost';

  static const String port = '3000';
  
  static const String rawBaseUrl = 'http://$serverIp:$port';
  static const String baseUrl = '$rawBaseUrl/api';
}
