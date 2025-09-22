import 'package:hive/hive.dart';

part 'note.g.dart';

@HiveType(typeId: 1)
class Note extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String title;

  @HiveField(2)
  String content;

  @HiveField(3)
  String folderId;

  @HiveField(4)
  DateTime createdAt;

  @HiveField(5)
  DateTime updatedAt;

  @HiveField(6)
  String contentType; // 'plain', 'delta', 'html'

  Note({
    required this.id,
    required this.title,
    required this.content,
    required this.folderId,
    required this.createdAt,
    required this.updatedAt,
    this.contentType = 'plain', // Default to plain text for backward compatibility
  });

  factory Note.fromJson(Map<String, dynamic> json) {
    return Note(
      id: json['id'],
      title: json['title'],
      content: json['content'],
      folderId: json['folderId'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
      contentType: json['contentType'] ?? 'plain', // Handle old notes without contentType
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'folderId': folderId,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'contentType': contentType,
      };

  Note copyWith({
    String? title,
    String? content,
    String? folderId,
    String? contentType,
    DateTime? updatedAt,
  }) {
    return Note(
      id: id,
      title: title ?? this.title,
      content: content ?? this.content,
      folderId: folderId ?? this.folderId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      contentType: contentType ?? this.contentType,
    );
  }

  // Helper methods for content type checking
  bool get isPlainText => contentType == 'plain';
  bool get isDeltaFormat => contentType == 'delta';
  bool get isHtmlFormat => contentType == 'html';

  // Helper method to get plain text content regardless of format
  String getPlainTextContent() {
    switch (contentType) {
      case 'plain':
        return content;
      case 'delta':
        // You'll need to implement delta to plain text conversion
        // This is a placeholder - implement based on your needs
        try {
          // If using flutter_quill, you can convert delta to plain text
          // final document = Document.fromJson(jsonDecode(content));
          // return document.toPlainText();
          return content; // Fallback
        } catch (e) {
          return content;
        }
      case 'html':
        // Remove HTML tags for plain text
        return content.replaceAll(RegExp(r'<[^>]*>'), '');
      default:
        return content;
    }
  }

  // Helper method to create a note with rich content
  static Note createRichNote({
    required String id,
    required String title,
    required String content,
    required String folderId,
    required String contentType,
  }) {
    final now = DateTime.now();
    return Note(
      id: id,
      title: title,
      content: content,
      folderId: folderId,
      createdAt: now,
      updatedAt: now,
      contentType: contentType,
    );
  }
}