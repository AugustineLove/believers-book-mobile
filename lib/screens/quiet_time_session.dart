import 'dart:io';

import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/constants/global_constants.dart';
import 'package:believers_book/helpers/format_timestamp.dart';
import 'package:believers_book/models/devotion.dart';
import 'package:believers_book/widgets/profile_avatar_widget.dart';
import 'package:believers_book/widgets/quote_card.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class QuietTimeScreen extends StatefulWidget {
  const QuietTimeScreen({super.key});

  @override
  State<QuietTimeScreen> createState() => _QuietTimeScreenState();
}

class _QuietTimeScreenState extends State<QuietTimeScreen> {

  bool likedPost = false;

  late List<String> _topics = ['All', 'Faith', 'Prayer', 'Grace'];
String _selectedTopic = 'All';
double _fontSize = 16;

@override
void initState() {
  super.initState();
  _getCategories();
}

void _getCategories() async {

  final snapshot = await FirebaseFirestore.instance.collection('messages').get();
  setState(() {
    _topics =['All', ...snapshot.docs.map((doc) => doc['category'] as String).toSet().toList()];
  });
}

Widget _buildFilterChips() {
  final isDark = Theme.of(context).brightness == Brightness.dark;

  return SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: _topics.map((topic) {
        final isSelected = topic == _selectedTopic;

        return Padding(
          padding: const EdgeInsets.only(right: 8.0),
          child: ChoiceChip(
            label: Text(
              topic,
              style: TextStyle(
                color: isSelected
                    ? Colors.white
                    : (!isSelected && isDark)
                        ? Colors.white
                        : Colors.black,
              ),
            ),
            selected: isSelected,
            onSelected: (_) {
              setState(() => _selectedTopic = topic);
            },
            selectedColor: isDark ? lightPrimaryColor : primaryColor,
            backgroundColor: isDark ? Colors.transparent : Colors.white,
            shape: StadiumBorder(
              side: BorderSide(color: Colors.grey.shade400),
            ),
          ),
        );
      }).toList(),
    ),
  );
}




Widget _buildDevotionCard(Devotion devotion) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
final bgColor = isDark ? Colors.black : Colors.white;
final textColor = isDark ? Colors.white : Colors.black;
Timestamp timestamp = devotion.time;
      String formattedTime = getTimeAgo(timestamp);

  return QuoteCard(devotion: devotion, formattedTime: formattedTime, fontSize: _fontSize);
}


 @override
Widget build(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
return Scaffold(
  backgroundColor: isDark ? darkScaffold : Colors.white,
  
  body: Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16.0, right: 16, top: 16),
          child: _buildFilterChips(),
        ),
        const SizedBox(height: 16),
        Expanded(
  child: StreamBuilder<QuerySnapshot>(
    stream: _selectedTopic == 'All'
        ? FirebaseFirestore.instance
            .collection('messages')
            .orderBy('createdAt', descending: true)
            .snapshots()
        : FirebaseFirestore.instance
            .collection('messages')
            .where('category', isEqualTo: _selectedTopic)
            .orderBy('createdAt', descending: true)
            .snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) return Center(child: Text("Something went wrong: ${snapshot.error}"));
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.data == null || snapshot.data!.docs.isEmpty) {
        return const Center(child: Text("No devotions available"));
      }

      final docs = snapshot.data!.docs;
      final devotions = docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return Devotion.fromMap(data, doc.id); // ✅ Include the Firestore doc ID
    }).toList();

      return ListView.builder(
        itemCount: devotions.length,
        itemBuilder: (context, index) => _buildDevotionCard(devotions[index]),
      );
    },
  ),
),

      ],
    ),
  ),
);
}

}
