class ApiEndpoints {
  static const String baseUrl = 'http://127.0.0.1:3000';

  static const String register = '/api/auth/register';
  static const String login = '/api/auth/login';
  static const String refresh = '/api/auth/refresh';
  static const String logout = '/api/auth/logout';

  static const String userMe = '/api/user/me';

  static const String conversations = '/api/conversations';
  static String conversation(String id) => '/api/conversations/$id';

  static const String wsBase = 'ws://127.0.0.1:3000';
  static String wsConversation(String id) => '$wsBase/ws/conversation/$id';
}
