// import 'package:believers_book/providers/note_provider.dart';
// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import 'package:flutter_quill/flutter_quill.dart';

// class QuillNoteEditorPage extends StatefulWidget {
//   final String folderId;
//   final bool isEditing;
//   final String? noteId;

//   const QuillNoteEditorPage({
//     super.key,
//     required this.folderId,
//     required this.isEditing,
//     this.noteId,
//   });

//   @override
//   State<QuillNoteEditorPage> createState() => _QuillNoteEditorPageState();
// }

// class _QuillNoteEditorPageState extends State<QuillNoteEditorPage> {
//   final _titleController = TextEditingController();
//   late QuillController _quillController;
//   final _focusNode = FocusNode();
//   final _scrollController = ScrollController();
//   String _appBarTitle = "New Note";
//   bool _hasUnsavedChanges = false;

//   @override
//   void initState() {
//     super.initState();
    
//     // Initialize Quill controller with empty document
//     _quillController = QuillController.basic();
    
//     // Load existing note if editing
//     if (widget.isEditing && widget.noteId != null) {
//       _loadExistingNote();
//     }

//     // Listen for changes
//     _titleController.addListener(_onTitleChanged);
//     _quillController.addListener(_onContentChanged);
//   }

//   void _loadExistingNote() {
//     final noteProvider = Provider.of<NoteProvider>(context, listen: false);
//     final note = noteProvider.getNoteById(widget.noteId!);
    
//     if (note != null) {
//       _titleController.text = note.title;
//       _appBarTitle = note.title.isNotEmpty ? note.title : "Edit Note";
      
//       // Load the document content
//       _quillController.document = noteProvider.getQuillDocument(note);
//     }
//   }

//   void _onTitleChanged() {
//     setState(() {
//       _appBarTitle = _titleController.text.trim().isEmpty
//           ? (widget.isEditing ? "Edit Note" : "New Note")
//           : _titleController.text.trim();
//       _hasUnsavedChanges = true;
//     });
//   }

//   void _onContentChanged() {
//     setState(() {
//       _hasUnsavedChanges = true;
//     });
//   }

//   @override
//   void dispose() {
//     _titleController.dispose();
//     _quillController.dispose();
//     _focusNode.dispose();
//     _scrollController.dispose();
//     super.dispose();
//   }

//   Future<bool> _onWillPop() async {
//     if (_hasUnsavedChanges) {
//       final shouldSave = await showDialog<bool>(
//         context: context,
//         builder: (context) => AlertDialog(
//           title: const Text('Save Changes?'),
//           content: const Text('You have unsaved changes. Would you like to save them?'),
//           actions: [
//             TextButton(
//               onPressed: () => Navigator.pop(context, false),
//               child: const Text('Discard'),
//             ),
//             TextButton(
//               onPressed: () => Navigator.pop(context, true),
//               child: const Text('Save'),
//             ),
//           ],
//         ),
//       );

//       if (shouldSave == true) {
//         await _saveNote();
//       }
//     }
//     return true;
//   }

//   Future<void> _saveNote() async {
//     final title = _titleController.text.trim();
//     final plainText = _quillController.document.toPlainText().trim();

//     if (title.isEmpty || plainText.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text("Title and content cannot be empty."),
//           backgroundColor: Colors.red,
//         ),
//       );
//       return;
//     }

//     final noteProvider = Provider.of<NoteProvider>(context, listen: false);
    
//     try {
//       if (widget.isEditing && widget.noteId != null) {
//         noteProvider.updateRichNote(
//           widget.noteId!, 
//           title, 
//           _quillController.document,
//         );
//       } else {
//         noteProvider.addRichNote(
//           widget.folderId, 
//           title, 
//           _quillController.document,
//         );
//       }

//       setState(() {
//         _hasUnsavedChanges = false;
//       });

//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text("Note saved successfully!"),
//           backgroundColor: Colors.green,
//         ),
//       );
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text("Error saving note: $e"),
//           backgroundColor: Colors.red,
//         ),
//       );
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return WillPopScope(
//       onWillPop: _onWillPop,
//       child: Scaffold(
//         appBar: AppBar(
//           leading: IconButton(
//             icon: const Icon(Icons.arrow_back),
//             onPressed: () async {
//               if (await _onWillPop()) {
//                 Navigator.pop(context);
//               }
//             },
//           ),
//           title: Text(
//             _appBarTitle,
//             style: const TextStyle(
//               fontWeight: FontWeight.w600,
//               fontSize: 20,
//             ),
//           ),
//           actions: [
//             if (_hasUnsavedChanges)
//               Container(
//                 margin: const EdgeInsets.only(right: 8),
//                 child: const Icon(
//                   Icons.circle,
//                   color: Colors.orange,
//                   size: 12,
//                 ),
//               ),
//             IconButton(
//               icon: const Icon(Icons.save),
//               onPressed: _saveNote,
//             ),
//           ],
//         ),
//         body: Column(
//           children: [
//             // Title field
//             Container(
//               padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
//               child: TextField(
//                 controller: _titleController,
//                 style: const TextStyle(
//                   fontSize: 22,
//                   fontWeight: FontWeight.w600,
//                 ),
//                 decoration: const InputDecoration(
//                   hintText: "Title",
//                   border: InputBorder.none,
//                   contentPadding: EdgeInsets.zero,
//                 ),
//               ),
//             ),
//             const Divider(thickness: 1.5),
            
//             // Rich text toolbar
//             Container(
//               decoration: BoxDecoration(
//                 color: Colors.grey.shade50,
//                 border: Border(
//                   bottom: BorderSide(color: Colors.grey.shade300),
//                 ),
//               ),
//               child: QuillToolbar.basic(
//                 controller: _quillController,
//                 showBoldButton: true,
//                 showItalicButton: true,
//                 showUnderLineButton: true,
//                 showStrikeThrough: true,
//                 showColorButton: true,
//                 showBackgroundColorButton: true,
//                 showListNumbers: true,
//                 showListBullets: true,
//                 showCodeBlock: true,
//                 showQuote: true,
//                 showIndent: true,
//                 showUndo: true,
//                 showRedo: true,
//                 showFontSize: true,
//                 showClearFormat: true,
//                 showInlineCode: true,
//                 multiRowsDisplay: false,
//                 showFontFamily: false,
//                 showLink: false,
//                 showDirection: false,
//                 showSearchButton: false,
//                 showSubscript: false,
//                 showSuperscript: false,
//               ),
//             ),
            
//             const Divider(height: 1),
            
//             // Rich text editor
//             Expanded(
//               child: Container(
//                 padding: const EdgeInsets.all(20),
//                 child: QuillEditor.basic(
//                   controller: _quillController,
//                   readOnly: false,
//                   placeholder: 'Start writing your note...',
//                   expands: true,
//                   autoFocus: false,
//                   focusNode: _focusNode,
//                   scrollController: _scrollController,
//                   scrollable: true,
//                   padding: EdgeInsets.zero,
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }