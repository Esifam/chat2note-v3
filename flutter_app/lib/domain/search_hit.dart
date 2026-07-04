import '../domain/models.dart';

class MessageSearchHit {
  final Message message;
  final Contact contact;
  final String snippet;

  MessageSearchHit({
    required this.message,
    required this.contact,
    required this.snippet,
  });
}