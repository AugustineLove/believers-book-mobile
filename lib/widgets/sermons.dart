
// import 'package:believers_book/constants/colors.dart';
// import 'package:believers_book/screens/sermon_home_page.dart';
// import 'package:believers_book/services/sermons.dart';
// import 'package:flutter/material.dart';

// Widget buildFloatingAppBar (bool isVisible, BuildContext context, bool isDark, double fontSize, String title, VoidCallback loadSermonById) {
//   return // Floating AppBar with animation (manually placed)
//           AnimatedSlide(
//             duration: const Duration(milliseconds: 300),
//             offset: isVisible ? Offset.zero : const Offset(0, -1),
//             child: AnimatedOpacity(
//               duration: const Duration(milliseconds: 300),
//               opacity: isVisible ? 1.0 : 0.0,
//               child: Container(
//                 height: 100,
//                 color: isDark ? darkScaffold : primaryColor,
//                 padding: const EdgeInsets.symmetric(horizontal: 8),
//                 child: SafeArea(
//                   child: Row(
//                     children: [
//                       IconButton(
//   icon: Icon(Icons.menu),
//   onPressed: () async {
//     final selectedSermonId = await Navigator.push(
//       context,
//       MaterialPageRoute(builder: (_) => SermonHomePage()),
//     );

//     if (selectedSermonId != null) {
//       loadSermonById(selectedSermonId);
//       SermonService.saveLastSermonId(selectedSermonId);
//     }
//   },
// )
// ,
//                       Expanded(
//                         child: Center(
//                           child: InkWell(
//                             // onTap: _isTablet(context) ? _showBibleNavigationPopup : null,
//                             child: Text(
//                               title,
//                               style: Theme.of(context).appBarTheme.titleTextStyle ??
//                                   const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
//                             ),
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//             ),
//           );
// }