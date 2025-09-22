import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import 'dart:convert';

import '../models/note_folder.dart';
import '../models/note.dart';

class NoteProvider with ChangeNotifier {
  final Uuid _uuid = const Uuid();

  final Box<NoteFolder> folderBox = Hive.box<NoteFolder>('noteFolders');
  final Box<Note> noteBox = Hive.box<Note>('notes');

  // ------------------------------
  // Getters
  // ------------------------------
  List<NoteFolder> get folders => folderBox.values.toList();
  List<Note> get allNotes => noteBox.values.toList();

  NoteFolder? getFolderById(String id) => folderBox.get(id);
  Note? getNoteById(String id) => noteBox.get(id);

  List<Note> getNotesByFolder(String folderId) =>
      noteBox.values.where((n) => n.folderId == folderId).toList();

  int getNoteCountForFolder(String folderId) =>
      noteBox.values.where((n) => n.folderId == folderId).length;

  int get totalFolders => folderBox.length;
  int get totalNotes => noteBox.length;

  Map<String, int> get folderStatistics => {
        for (var folder in folderBox.values)
          folder.name: getNoteCountForFolder(folder.id),
      };

  // ------------------------------
  // Folder Operations
  // ------------------------------
  void addFolder(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError('Folder name cannot be empty');

    if (folderBox.values.any((f) => f.name.toLowerCase() == trimmed.toLowerCase())) {
      throw ArgumentError('A folder with this name already exists');
    }

    final folder = NoteFolder(
      id: _uuid.v4(),
      name: trimmed,
      createdAt: DateTime.now(),
    );

    folderBox.put(folder.id, folder);
    notifyListeners();
  }

  void updateFolder(String folderId, String newName) {
    final folder = folderBox.get(folderId);
    if (folder == null) throw ArgumentError('Folder not found');

    final trimmed = newName.trim();
    if (trimmed.isEmpty) throw ArgumentError('Folder name cannot be empty');

    if (folderBox.values.any((f) =>
        f.id != folderId && f.name.toLowerCase() == trimmed.toLowerCase())) {
      throw ArgumentError('A folder with this name already exists');
    }

    final updatedFolder = folder.copyWith(name: trimmed);
    folderBox.put(folderId, updatedFolder);
    notifyListeners();
  }

  void deleteFolder(String folderId) {
    if (!folderBox.containsKey(folderId)) throw ArgumentError('Folder not found');

    // Delete related notes
    final relatedNotes = noteBox.values.where((n) => n.folderId == folderId);
    for (final note in relatedNotes) {
      noteBox.delete(note.id);
    }

    folderBox.delete(folderId);
    notifyListeners();
  }

  void sortFolders({bool byName = true, bool ascending = true}) {
    final sorted = folders;
    sorted.sort((a, b) {
      int cmp = byName
          ? a.name.toLowerCase().compareTo(b.name.toLowerCase())
          : a.createdAt.compareTo(b.createdAt);
      return ascending ? cmp : -cmp;
    });

    // Hive box doesn't support sorting directly, so we don't persist this
    // Instead, call this when displaying
    notifyListeners();
  }

  // ------------------------------
  // Note Operations (Plain Text - Backward Compatibility)
  // ------------------------------
  void addNote(String folderId, String title, String content) {
    if (title.trim().isEmpty) throw ArgumentError('Note title cannot be empty');
    if (!folderBox.containsKey(folderId)) {
      throw ArgumentError('Folder not found');
    }

    final note = Note(
      id: _uuid.v4(),
      title: title.trim(),
      content: content.trim(),
      folderId: folderId,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      contentType: 'plain', // Explicitly set as plain text
    );

    noteBox.put(note.id, note);
    notifyListeners();
  }

  void updateNote(String noteId, String newTitle, String newContent) {
    final note = noteBox.get(noteId);
    if (note == null) throw ArgumentError('Note not found');

    final updatedNote = note.copyWith(
      title: newTitle.trim(),
      content: newContent.trim(),
      updatedAt: DateTime.now(),
      // Keep original contentType unless explicitly changed
    );

    noteBox.put(noteId, updatedNote);
    notifyListeners();
  }

  // ------------------------------
  // Rich Text Note Operations (Flutter Quill)
  // ------------------------------
  // void addRichNote(String folderId, String title, Document document) {
  //   if (title.trim().isEmpty) throw ArgumentError('Note title cannot be empty');
  //   if (!folderBox.containsKey(folderId)) {
  //     throw ArgumentError('Folder not found');
  //   }

  //   // Convert Quill document to JSON string
  //   final deltaJson = jsonEncode(document.toDelta().toJson());
    
  //   final note = Note(
  //     id: _uuid.v4(),
  //     title: title.trim(),
  //     content: deltaJson,
  //     folderId: folderId,
  //     createdAt: DateTime.now(),
  //     updatedAt: DateTime.now(),
  //     contentType: 'delta',
  //   );

  //   noteBox.put(note.id, note);
  //   notifyListeners();
  // }

  // void updateRichNote(String noteId, String title, Document document) {
  //   final note = noteBox.get(noteId);
  //   if (note == null) throw ArgumentError('Note not found');

  //   // Convert Quill document to JSON string
  //   final deltaJson = jsonEncode(document.toDelta().toJson());

  //   final updatedNote = note.copyWith(
  //     title: title.trim(),
  //     content: deltaJson,
  //     contentType: 'delta',
  //     updatedAt: DateTime.now(),
  //   );

  //   noteBox.put(noteId, updatedNote);
  //   notifyListeners();
  // }

  // // Convert note content type (e.g., from plain to rich or vice versa)
  // void convertNoteContentType(String noteId, String newContentType) {
  //   final note = noteBox.get(noteId);
  //   if (note == null) throw ArgumentError('Note not found');

  //   String convertedContent = note.content;

  //   // Handle conversion between content types
  //   if (note.contentType == 'plain' && newContentType == 'delta') {
  //     // Convert plain text to Quill delta
  //     final document = Document()..insert(0, note.content);
  //     convertedContent = jsonEncode(document.toDelta().toJson());
  //   } else if (note.contentType == 'delta' && newContentType == 'plain') {
  //     // Convert Quill delta to plain text
  //     try {
  //       final deltaJson = jsonDecode(note.content);
  //       final document = Document.fromJson(deltaJson);
  //       convertedContent = document.toPlainText();
  //     } catch (e) {
  //       // If conversion fails, keep original content
  //       convertedContent = note.content;
  //     }
  //   }

  //   final updatedNote = note.copyWith(
  //     content: convertedContent,
  //     contentType: newContentType,
  //     updatedAt: DateTime.now(),
  //   );

  //   noteBox.put(noteId, updatedNote);
  //   notifyListeners();
  // }

  // // ------------------------------
  // // Quill Helper Methods
  // // ------------------------------
  // Document getQuillDocument(Note note) {
  //   if (note.isDeltaFormat) {
  //     try {
  //       final deltaJson = jsonDecode(note.content);
  //       return Document.fromJson(deltaJson);
  //     } catch (e) {
  //       // Fallback to plain text if JSON parsing fails
  //       return Document()..insert(0, note.content);
  //     }
  //   } else {
  //     // Convert plain text to Document
  //     return Document()..insert(0, note.content);
  //   }
  // }

  // String getPlainTextContent(Note note) {
  //   if (note.isDeltaFormat) {
  //     try {
  //       final document = getQuillDocument(note);
  //       return document.toPlainText();
  //     } catch (e) {
  //       return note.content;
  //     }
  //   } else {
  //     return note.content;
  //   }
  // }

  // // Get a preview of note content (first few words)
  // String getNotePreview(Note note, {int maxWords = 20}) {
  //   final plainText = getPlainTextContent(note);
  //   final words = plainText.trim().split(RegExp(r'\s+'));
    
  //   if (words.length <= maxWords) {
  //     return plainText;
  //   }
    
  //   return '${words.take(maxWords).join(' ')}...';
  // }

  // ------------------------------
  // Enhanced Note Operations
  // ------------------------------
  void deleteNote(String noteId) {
    if (!noteBox.containsKey(noteId)) throw ArgumentError('Note not found');
    noteBox.delete(noteId);
    notifyListeners();
  }

  void moveNote(String noteId, String newFolderId) {
    final note = noteBox.get(noteId);
    if (note == null) throw ArgumentError('Note not found');

    if (!folderBox.containsKey(newFolderId)) {
      throw ArgumentError('Target folder not found');
    }

    final movedNote = note.copyWith(
      folderId: newFolderId,
      updatedAt: DateTime.now(),
    );

    noteBox.put(noteId, movedNote);
    notifyListeners();
  }

  void duplicateNote(String noteId) {
    final note = noteBox.get(noteId);
    if (note == null) throw ArgumentError('Note not found');

    final duplicatedNote = Note(
      id: _uuid.v4(),
      title: '${note.title} (Copy)',
      content: note.content,
      folderId: note.folderId,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      contentType: note.contentType,
    );

    noteBox.put(duplicatedNote.id, duplicatedNote);
    notifyListeners();
  }

  List<Note> getSortedNotes(
    String folderId, {
    bool byTitle = false,
    bool ascending = true,
  }) {
    final notes = getNotesByFolder(folderId);
    notes.sort((a, b) {
      int cmp = byTitle
          ? a.title.toLowerCase().compareTo(b.title.toLowerCase())
          : a.updatedAt.compareTo(b.updatedAt);
      return ascending ? cmp : -cmp;
    });
    return notes;
  }

  // Get notes by content type
  List<Note> getNotesByContentType(String contentType) {
    return noteBox.values.where((note) => note.contentType == contentType).toList();
  }

  List<Note> getRichTextNotes() => getNotesByContentType('delta');
  List<Note> getPlainTextNotes() => getNotesByContentType('plain');

  // ------------------------------
  // Enhanced Search
  // ------------------------------
  // List<Note> searchNotes(String query, {String? contentType}) {
  //   final q = query.trim().toLowerCase();
  //   if (q.isEmpty) return [];

  //   var results = noteBox.values.where((note) {
  //     // Filter by content type if specified
  //     if (contentType != null && note.contentType != contentType) {
  //       return false;
  //     }

  //     // Search in title
  //     if (note.title.toLowerCase().contains(q)) {
  //       return true;
  //     }

  //     // Search in content (convert to plain text for rich notes)
  //     final searchableContent = getPlainTextContent(note).toLowerCase();
  //     return searchableContent.contains(q);
  //   }).toList();

  //   // Sort by relevance (title matches first, then content matches)
  //   results.sort((a, b) {
  //     final aTitleMatch = a.title.toLowerCase().contains(q);
  //     final bTitleMatch = b.title.toLowerCase().contains(q);
      
  //     if (aTitleMatch && !bTitleMatch) return -1;
  //     if (!aTitleMatch && bTitleMatch) return 1;
      
  //     // If both or neither match title, sort by update time
  //     return b.updatedAt.compareTo(a.updatedAt);
  //   });

  //   return results;
  // }

  // List<Note> searchRichNotes(String query) => searchNotes(query, contentType: 'delta');
  // List<Note> searchPlainNotes(String query) => searchNotes(query, contentType: 'plain');

  // ------------------------------
  // Recent & Statistics
  // ------------------------------
  List<Note> getRecentNotes({int days = 7}) {
    final cutoff = DateTime.now().subtract(Duration(days: days));
    return noteBox.values
        .where((n) => n.createdAt.isAfter(cutoff))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  List<Note> getRecentlyUpdatedNotes({int days = 7}) {
    final cutoff = DateTime.now().subtract(Duration(days: days));
    return noteBox.values
        .where((n) => n.updatedAt.isAfter(cutoff))
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  // Get statistics about content types
  Map<String, int> getContentTypeStatistics() {
    final stats = <String, int>{};
    for (final note in noteBox.values) {
      stats[note.contentType] = (stats[note.contentType] ?? 0) + 1;
    }
    return stats;
  }

  // ------------------------------
  // Bulk Operations
  // ------------------------------
  void bulkDeleteNotes(List<String> noteIds) {
    for (final noteId in noteIds) {
      if (noteBox.containsKey(noteId)) {
        noteBox.delete(noteId);
      }
    }
    notifyListeners();
  }

  void bulkMoveNotes(List<String> noteIds, String targetFolderId) {
    if (!folderBox.containsKey(targetFolderId)) {
      throw ArgumentError('Target folder not found');
    }

    for (final noteId in noteIds) {
      final note = noteBox.get(noteId);
      if (note != null) {
        final movedNote = note.copyWith(
          folderId: targetFolderId,
          updatedAt: DateTime.now(),
        );
        noteBox.put(noteId, movedNote);
      }
    }
    notifyListeners();
  }

  // void bulkConvertContentType(List<String> noteIds, String newContentType) {
  //   for (final noteId in noteIds) {
  //     try {
  //       convertNoteContentType(noteId, newContentType);
  //     } catch (e) {
  //       // Continue with other notes if one fails
  //       debugPrint('Failed to convert note $noteId: $e');
  //     }
  //   }
  //   // No need to call notifyListeners() as convertNoteContentType already does
  // }

  // ------------------------------
  // Data Management
  // ------------------------------
  Future<void> clearAll() async {
    await folderBox.clear();
    await noteBox.clear();
    notifyListeners();
  }

  Future<void> clearNotes() async {
    await noteBox.clear();
    notifyListeners();
  }

  // ------------------------------
  // Enhanced Import & Export
  // ------------------------------
  Map<String, dynamic> exportData() => {
        'folders': folders.map((f) => f.toJson()).toList(),
        'notes': allNotes.map((n) => n.toJson()).toList(),
        'exportedAt': DateTime.now().toIso8601String(),
        'version': '2.0', // Version to handle migration
        'contentTypes': getContentTypeStatistics(),
      };

  void importData(Map<String, dynamic> data) {
    try {
      folderBox.clear();
      noteBox.clear();

      if (data['folders'] != null) {
        for (final item in data['folders']) {
          final folder = NoteFolder.fromJson(item);
          folderBox.put(folder.id, folder);
        }
      }

      if (data['notes'] != null) {
        for (final item in data['notes']) {
          final note = Note.fromJson(item);
          noteBox.put(note.id, note);
        }
      }

      notifyListeners();
    } catch (e) {
      throw Exception('Failed to import data: $e');
    }
  }

  // Export specific content type
  Map<String, dynamic> exportNotesByContentType(String contentType) {
    final filteredNotes = getNotesByContentType(contentType);
    return {
      'notes': filteredNotes.map((n) => n.toJson()).toList(),
      'contentType': contentType,
      'exportedAt': DateTime.now().toIso8601String(),
      'count': filteredNotes.length,
    };
  }

  // Import notes with conflict resolution
  void importDataWithMerge(Map<String, dynamic> data, {bool overwriteExisting = false}) {
    try {
      // Import folders
      if (data['folders'] != null) {
        for (final item in data['folders']) {
          final folder = NoteFolder.fromJson(item);
          
          if (!folderBox.containsKey(folder.id) || overwriteExisting) {
            folderBox.put(folder.id, folder);
          }
        }
      }

      // Import notes
      if (data['notes'] != null) {
        for (final item in data['notes']) {
          final note = Note.fromJson(item);
          
          if (!noteBox.containsKey(note.id) || overwriteExisting) {
            noteBox.put(note.id, note);
          }
        }
      }

      notifyListeners();
    } catch (e) {
      throw Exception('Failed to import data with merge: $e');
    }
  }

  // ------------------------------
  // Validation & Health Check
  // ------------------------------
  Map<String, dynamic> validateData() {
    final issues = <String>[];
    int orphanedNotes = 0;
    int corruptedRichNotes = 0;

    // Check for orphaned notes (notes without valid folders)
    for (final note in noteBox.values) {
      if (!folderBox.containsKey(note.folderId)) {
        orphanedNotes++;
        issues.add('Note "${note.title}" has invalid folder ID: ${note.folderId}');
      }

      // Check rich text notes for corruption
      if (note.isDeltaFormat) {
        try {
          jsonDecode(note.content);
        } catch (e) {
          corruptedRichNotes++;
          issues.add('Rich note "${note.title}" has corrupted content');
        }
      }
    }

    return {
      'isHealthy': issues.isEmpty,
      'issues': issues,
      'orphanedNotes': orphanedNotes,
      'corruptedRichNotes': corruptedRichNotes,
      'totalFolders': totalFolders,
      'totalNotes': totalNotes,
      'contentTypeStats': getContentTypeStatistics(),
    };
  }

  // Fix orphaned notes by moving them to a default folder
  void fixOrphanedNotes() {
    // Create a default folder if none exists
    if (folders.isEmpty) {
      addFolder('Default');
    }

    final defaultFolder = folders.first;
    final orphanedNotes = noteBox.values
        .where((note) => !folderBox.containsKey(note.folderId))
        .toList();

    for (final note in orphanedNotes) {
      final fixedNote = note.copyWith(folderId: defaultFolder.id);
      noteBox.put(note.id, fixedNote);
    }

    if (orphanedNotes.isNotEmpty) {
      notifyListeners();
    }
  }
}