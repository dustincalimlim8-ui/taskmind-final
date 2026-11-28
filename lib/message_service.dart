import 'auth_service.dart';

class AppMessage {
  final String fromName;
  final String toName;
  final String body;
  final DateTime sentAt;

  const AppMessage({
    required this.fromName,
    required this.toName,
    required this.body,
    required this.sentAt,
  });
}

class MessageService {
  MessageService._();

  static final List<AppMessage> _messages = [];

  static List<AppMessage> get all => List.unmodifiable(_messages);

  static List<AppMessage> sentTo(String personName) {
    return _messages.where((m) => m.toName == personName).toList();
  }

  static void send({required String toName, required String body}) {
    final fromName = AuthService.currentUser?.name ?? 'Guest';
    _messages.add(
      AppMessage(
        fromName: fromName,
        toName: toName,
        body: body.trim(),
        sentAt: DateTime.now(),
      ),
    );
  }
}
