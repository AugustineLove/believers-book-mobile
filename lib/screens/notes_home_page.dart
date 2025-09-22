import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/models/note.dart';
import 'package:believers_book/models/note_folder.dart';
import 'package:believers_book/providers/note_provider.dart';
import 'package:believers_book/widgets/profile_avatar_widget.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import 'note_list_page.dart';

class NotesHomePage extends StatefulWidget {
  const NotesHomePage({super.key});

  @override
  State<NotesHomePage> createState() => _NotesHomePageState();
}

class _NotesHomePageState extends State<NotesHomePage> {

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;


    return Scaffold(
      backgroundColor: isDark ? darkScaffold : Colors.white,
      appBar: AppBar(
        backgroundColor: isDark ? darkScaffold : primaryColor,
        title: const Text('My Notes'),
        elevation: 2,
        actions: [
                  ProfileAvatar(),
                ],
      ),
      body: Consumer<NoteProvider>(
        builder: (context, noteProvider, child) {
          final folders = noteProvider.folders;

          if (folders.isEmpty) {
            return _buildEmptyState();
          }

          return ListView.builder(
            padding: const EdgeInsets.all(8.0),
            itemCount: folders.length,
            itemBuilder: (context, index) {
              final folder = folders[index];
              return Card(
                color: isDark ? const Color.fromARGB(255, 29, 27, 27) : const Color.fromARGB(255, 255, 254, 254),
                margin: const EdgeInsets.symmetric(vertical: 4.0),
                child: ListTile(
                  leading: const Icon(
                    Icons.folder,
                    color: Colors.orange,
                    size: 32,
                  ),
                  title: Text(
                    folder.name,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  subtitle: Consumer<NoteProvider>(
                    builder: (context, noteProvider, child) {
                      final noteCount = noteProvider.getNotesByFolder(folder.id).length;
                      return Text(
                        '$noteCount ${noteCount == 1 ? 'note' : 'notes'}',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      );
                    },
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => _showDeleteConfirmation(context, folder.id, folder.name),
                    tooltip: 'Delete folder',
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => NoteListPage(folder: folder),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: isDark ? Colors.white : primaryColor,
        onPressed: () => _showAddFolderDialog(context),
        tooltip: 'Create new folder',
        child: Icon(Icons.create_new_folder, color: isDark ? Colors.black : Colors.white),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.folder_open,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No folders yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap the + button to create your first folder',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, String folderId, String folderName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Folder'),
        content: Text(
          'Are you sure you want to delete "$folderName"? This action cannot be undone and will delete all notes in this folder.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Provider.of<NoteProvider>(context, listen: false)
                  .deleteFolder(folderId);
              Navigator.pop(context);
              
              // Show success message
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Folder "$folderName" deleted'),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showAddFolderDialog(BuildContext context) {
    final folderController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Folder'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: folderController,
            decoration: const InputDecoration(
              hintText: 'Enter folder name',
              border: OutlineInputBorder(),
            ),
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter a folder name';
              }
              if (value.trim().length > 80) {
                return 'Folder name must be 80 characters or less';
              }
              
              // Check for duplicate folder names
              final noteProvider = Provider.of<NoteProvider>(context, listen: false);
              final existingNames = noteProvider.folders
                  .map((folder) => folder.name.toLowerCase())
                  .toList();
              
              if (existingNames.contains(value.trim().toLowerCase())) {
                return 'A folder with this name already exists';
              }
              
              return null;
            },
            onFieldSubmitted: (_) => _createFolder(context, formKey, folderController),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => _createFolder(context, formKey, folderController),
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _createFolder(BuildContext context, GlobalKey<FormState> formKey, TextEditingController controller) {
    if (formKey.currentState!.validate()) {
      final folderName = controller.text.trim();
      Provider.of<NoteProvider>(context, listen: false).addFolder(folderName);
      Navigator.pop(context);
      
      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Folder "$folderName" created'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}