import 'package:cloud_firestore/cloud_firestore.dart';

class Devotion {
  final String title;
  final String scripture;
  final String content;
  final String category;
  final Timestamp time;
  String? imageUrl;

  Devotion({
    required this.title,
    required this.scripture,
    required this.content,
    required this.category,
    required this.time,
    this.imageUrl,
  });

  factory Devotion.fromMap(Map<String, dynamic> data) {
    return Devotion(
      scripture: data['scripture'] ?? '',
      title: data['title'] ?? '',
      content: data['message'] ?? '',
      category: data['category'] ?? '',
      imageUrl: data['imageUrl'],
      time: data['createdAt'] ?? '', 
    );
  }
}
