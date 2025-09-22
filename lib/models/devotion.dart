import 'package:cloud_firestore/cloud_firestore.dart';

class Devotion {
  final String id; // ✅ Add this
  final String title;
  final String scripture;
  final String content;
  final String category;
  final Timestamp time;
  String? imageUrl;
  Map<String, dynamic> likes;

  Devotion({
    required this.id, // ✅ Required
    required this.title,
    required this.scripture,
    required this.content,
    required this.category,
    required this.time,
    this.imageUrl,
    this.likes = const {},
  });

  factory Devotion.fromMap(Map<String, dynamic> data, String documentId) {
    return Devotion(
      id: documentId, // ✅ Set document ID here
      scripture: data['scripture'] ?? '',
      title: data['title'] ?? '',
      content: data['message'] ?? '',
      category: data['category'] ?? '',
      imageUrl: data['imageUrl'],
      time: data['createdAt'] ?? Timestamp.now(),
      likes: Map<String, dynamic>.from(data['likes'] ?? {}),
    );
  }
}
