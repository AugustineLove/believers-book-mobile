import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/constants/global_constants.dart';
import 'package:believers_book/providers/note_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class NoteEditorPage extends StatefulWidget {
  final String folderId;
  final bool isEditing;
  final String? noteId;

  const NoteEditorPage({
    super.key,
    required this.folderId,
    required this.isEditing,
    this.noteId,
  });

  @override
  State<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends State<NoteEditorPage> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  String _appBarTitle = "New Note";
  bool noteSaved = false;

  @override
  void initState() {
    super.initState();
    if (widget.isEditing && widget.noteId != null) {
      final note = Provider.of<NoteProvider>(context, listen: false)
          .getNoteById(widget.noteId!);
      _titleController.text = note?.title ?? '';
      _contentController.text = note?.content ?? '';
      _appBarTitle = note?.title.isNotEmpty == true ? note!.title : "Edit Note";
    }

    _titleController.addListener(() {
      setState(() {
        _appBarTitle = _titleController.text.trim().isEmpty
            ? (widget.isEditing ? "Edit Note" : "New Note")
            : _titleController.text.trim();
      });
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

bool _isSaving = false;
int saveCount = 0;


 void _saveNote() async {
  if (_isSaving) return; // Prevent multiple taps
  _isSaving = true;

  final title = _titleController.text.trim();
  final content = _contentController.text.trim();

  if (title.isEmpty || content.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Title and content cannot be empty.")),
    );
    _isSaving = false;
    return;
  }

  final noteProvider = Provider.of<NoteProvider>(context, listen: false);

  final isActuallyEditing = widget.noteId != null;

  try {
    if (isActuallyEditing) {
      logger.d('save count: $saveCount');
     noteProvider.updateNote(widget.noteId!, title, content);
    } else if(!isActuallyEditing && saveCount == 0) {
      logger.d('Save count here: $saveCount');
      setState(() {
        saveCount = saveCount + 1;
      });
     noteProvider.addNote(widget.folderId, title, content);
    }

  
  } catch (e) {
    // Handle errors (optional)
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error saving note: $e')),
    );
  } finally {
    _isSaving = false;
  }
}


  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? darkScaffold : Colors.white,
      appBar: AppBar(
        backgroundColor: isDark ? darkScaffold : primaryColor,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            _saveNote(); 
            Navigator.pop(context);
          },
        ),
        title: Text(
          _appBarTitle,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveNote,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: _titleController,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
              ),
              decoration: const InputDecoration(
                hintText: "Title",
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
            const Divider(thickness: 1.5),
            const SizedBox(height: 8),
            Expanded(
              child: TextField(
                controller: _contentController,
                keyboardType: TextInputType.multiline,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                style: const TextStyle(fontSize: 18, height: 1.5),
                decoration: const InputDecoration(
                  hintText: "Start writing your note...",
                  border: InputBorder.none,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
