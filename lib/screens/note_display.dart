// import 'package:flutter/material.dart';
// import 'package:flutter_quill/flutter_quill.dart';
// import 'package:believers_book/models/note.dart';
// import 'package:believers_book/providers/note_provider.dart';
// import 'package:provider/provider.dart';

// class NoteDisplayWidget extends StatelessWidget {
//   final Note note;
//   final VoidCallback? onTap;
//   final VoidCallback? onLongPress;

//   const NoteDisplayWidget({
//     super.key,
//     required this.note,
//     this.onTap,
//     this.onLongPress,
//   });

//   @override
//   Widget build(BuildContext context) {
//     final noteProvider = Provider.of<NoteProvider>(context, listen: false);
    
//     return Card(
//       margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//       elevation: 2,
//       child: InkWell(
//         onTap: onTap,
//         onLongPress: onLongPress,
//         borderRadius: BorderRadius.circular(8),
//         child: Padding(
//           padding: const EdgeInsets.all(16),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               // Note title
//               Text(
//                 note.title,
//                 style: const TextStyle(
//                   fontSize: 18,
//                   fontWeight: FontWeight.w600,
//                 ),
//                 maxLines: 2,
//                 overflow: TextOverflow.ellipsis,
//               ),
              
//               const SizedBox(height: 8),
              
//               // Note content preview
//               if (note.isDeltaFormat)
//                 _buildRichTextPreview(noteProvider)
//               else
//                 _buildPlainTextPreview(),
              
//               const SizedBox(height: 12),
              
//               // Metadata row
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   // Content type indicator
//                   Container(
//                     padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                     decoration: BoxDecoration(
//                       color: note.isDeltaFormat ? Colors.blue.shade100 : Colors.grey.shade200,
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                     child: Text(
//                       note.isDeltaFormat ? 'Rich Text' : 'Plain Text',
//                       style: TextStyle(
//                         fontSize: 12,
//                         color: note.isDeltaFormat ? Colors.blue.shade700 : Colors.grey.shade600,
//                         fontWeight: FontWeight.w500,
//                       ),
//                     ),
//                   ),
                  
//                   // Last updated
//                   Text(
//                     _formatDate(note.updatedAt),
//                     style: TextStyle(
//                       fontSize: 12,
//                       color: Colors.grey.shade600,
//                     ),
//                   ),
//                 ],
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildRichTextPreview(NoteProvider noteProvider) {
//     try {
//       final document = noteProvider.getQuillDocument(note);
//       final plainText = document.toPlainText();
      
//       return Text(
//         plainText.trim(),
//         style: const TextStyle(
//           fontSize: 14,
//           color: Colors.black87,
//           height: 1.4,
//         ),
//         maxLines: 3,
//         overflow: TextOverflow.ellipsis,
//       );
//     } catch (e) {
//       return Text(
//         note.content,
//         style: const TextStyle(
//           fontSize: 14,
//           color: Colors.black87,
//           height: 1.4,
//         ),
//         maxLines: 3,
//         overflow: TextOverflow.ellipsis,
//       );
//     }
//   }

//   Widget _buildPlainTextPreview() {
//     return Text(
//       note.content,
//       style: const TextStyle(
//         fontSize: 14,
//         color: Colors.black87,
//         height: 1.4,
//       ),
//       maxLines: 3,
//       overflow: TextOverflow.ellipsis,
//     );
//   }

//   String _formatDate(DateTime date) {
//     final now = DateTime.now();
//     final difference = now.difference(date);

//     if (difference.inDays == 0) {
//       return 'Today';
//     } else if (difference.inDays == 1) {
//       return 'Yesterday';
//     } else if (difference.inDays < 7) {
//       return '${difference.inDays} days ago';
//     } else {
//       return '${date.day}/${date.month}/${date.year}';
//     }
//   }
// }

// // Alternative: Full Rich Text Preview Widget (shows actual formatting)
// class RichNotePreviewWidget extends StatelessWidget {
//   final Note note;
//   final VoidCallback? onTap;
//   final VoidCallback? onLongPress;

//   const RichNotePreviewWidget({
//     super.key,
//     required this.note,
//     this.onTap,
//     this.onLongPress,
//   });

//   @override
//   Widget build(BuildContext context) {
//     final noteProvider = Provider.of<NoteProvider>(context, listen: false);
    
//     return Card(
//       margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//       elevation: 2,
//       child: InkWell(
//         onTap: onTap,
//         onLongPress: onLongPress,
//         borderRadius: BorderRadius.circular(8),
//         child: Padding(
//           padding: const EdgeInsets.all(16),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               // Note title
//               Text(
//                 note.title,
//                 style: const TextStyle(
//                   fontSize: 18,
//                   fontWeight: FontWeight.w600,
//                 ),
//                 maxLines: 2,
//                 overflow: TextOverflow.ellipsis,
//               ),
              
//               const SizedBox(height: 8),
              
//               // Rich content preview with limited height
//               if (note.isDeltaFormat)
//                 Container(
//                   height: 60, // Fixed height for preview
//                   child: QuillEditor(
//                     controller: QuillController(
//                       document: noteProvider.getQuillDocument(note),
//                       selection: const TextSelection.collapsed(offset: 0),
//                     ),
//                     focusNode: FocusNode(),
//                     scrollController: ScrollController(),
//                     configurations: const QuillEditorConfigurations(
//                       readOnly: true,
//                       showCursor: false,
//                       padding: EdgeInsets.zero,
//                       scrollable: false,
//                     ),
//                   ),
//                 )
//               else
//                 Text(
//                   note.content,
//                   style: const TextStyle(
//                     fontSize: 14,
//                     color: Colors.black87,
//                     height: 1.4,
//                   ),
//                   maxLines: 3,
//                   overflow: TextOverflow.ellipsis,
//                 ),
              
//               const SizedBox(height: 12),
              
//               // Metadata
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   Container(
//                     padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                     decoration: BoxDecoration(
//                       color: note.isDeltaFormat ? Colors.blue.shade100 : Colors.grey.shade200,
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                     child: Text(
//                       note.isDeltaFormat ? 'Rich Text' : 'Plain Text',
//                       style: TextStyle(
//                         fontSize: 12,
//                         color: note.isDeltaFormat ? Colors.blue.shade700 : Colors.grey.shade600,
//                         fontWeight: FontWeight.w500,
//                       ),
//                     ),
//                   ),
//                   Text(
//                     _formatDate(note.updatedAt),
//                     style: TextStyle(
//                       fontSize: 12,
//                       color: Colors.grey.shade600,
//                     ),
//                   ),
//                 ],
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   String _formatDate(DateTime date) {
//     final now = DateTime.now();
//     final difference = now.difference(date);

//     if (difference.inDays == 0) {
//       return 'Today';
//     } else if (difference.inDays == 1) {
//       return 'Yesterday';
//     } else if (difference.inDays < 7) {
//       return '${difference.inDays} days ago';
//     } else {
//       return '${date.day}/${date.month}/${date.year}';
//     }
//   }
// }