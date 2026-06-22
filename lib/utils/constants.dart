class AppConstants {
  static const String appName = 'DigiLocker';

  // Firestore collection names
  static const String usersCollection = 'users';
  static const String filesCollection = 'files';

  // Storage paths
  static const String uploadsPath = 'uploads';

  // Shared prefs keys
  static const String themePrefKey = 'isDarkMode';

  // Supported file extensions
  static const List<String> imageExtensions = ['jpg', 'jpeg', 'png', 'gif', 'webp'];
  static const List<String> videoExtensions = ['mp4', 'mov', 'avi', 'mkv'];
  static const List<String> docExtensions = ['pdf', 'doc', 'docx', 'txt', 'xls', 'xlsx'];
}
