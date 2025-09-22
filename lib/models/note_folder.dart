import 'package:hive/hive.dart';

part 'note_folder.g.dart';

@HiveType(typeId: 0)
class NoteFolder extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  DateTime createdAt;

  NoteFolder({
    required this.id,
    required this.name,
    required this.createdAt,
  });

  NoteFolder copyWith({String? name}) {
    return NoteFolder(
      id: id,
      name: name ?? this.name,
      createdAt: createdAt,
    );
  }

  factory NoteFolder.fromJson(Map<String, dynamic> json) {
    return NoteFolder(
      id: json['id'],
      name: json['name'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'createdAt': createdAt.toIso8601String(),
      };
}
