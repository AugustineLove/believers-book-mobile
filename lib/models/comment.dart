import 'package:cloud_firestore/cloud_firestore.dart';

class Comment {
  final String id;
  final String userId;
  final String text;
  final DateTime timestamp;
  final String? username;
  String? prefix;

  Comment({
    required this.id,
    required this.userId,
    required this.text,
    required this.timestamp,
    this.username,
    this.prefix,
  });

  factory Comment.fromDoc(DocumentSnapshot doc) {
  final data = doc.data() as Map<String, dynamic>;

  return Comment(
    id: doc.id,
    userId: data['userId'],
    text: data['text'],
    timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    username: data['username'],
    prefix: data['prefix']
  );
}

}
