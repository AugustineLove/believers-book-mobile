import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/models/note_folder.dart';
import 'package:believers_book/providers/note_provider.dart';
import 'package:believers_book/screens/note_editor_page.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';


class NoteListPage extends StatelessWidget {
  final NoteFolder folder;
  const NoteListPage({super.key, required this.folder});

  @override
  Widget build(BuildContext context) {
    final noteProvider = Provider.of<NoteProvider>(context);
    final notes = noteProvider.getNotesByFolder(folder.id);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? darkScaffold : Colors.white,
      appBar: AppBar(
        backgroundColor: isDark ? darkPrimary : primaryColor,
        title: Text(folder.name),
      ),
      body: notes.isEmpty
          ? const Center(child: Text("No notes yet. Tap + to add one."))
          : ListView.builder(
              itemCount: notes.length,
              itemBuilder: (context, index) {
                final note = notes[index];
                return ListTile(
                  leading: const Icon(Icons.note),
                  title: Text(note.title),
                  subtitle: Text(
                    note.content.length > 50
                        ? "${note.content.substring(0, 50)}..."
                        : note.content,
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () {
                      noteProvider.deleteNote(note.id);
                    },
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => NoteEditorPage(
                          folderId: folder.id,
                          isEditing: true,
                          noteId: note.id,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: isDark ? Colors.white : primaryColor,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  NoteEditorPage(folderId: folder.id, isEditing: false),
            ),
          );
        },
        child: Icon(Icons.add, color: isDark ? Colors.black : Colors.white),
      ),
    );
  }
}
