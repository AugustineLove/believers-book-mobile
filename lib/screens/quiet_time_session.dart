import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/constants/global_constants.dart';
import 'package:believers_book/helpers/format_timestamp.dart';
import 'package:believers_book/models/devotion.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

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
List<Devotion> _allDevotions = [
  Devotion(
    title: '63-0714M — Why Cry? Speak!',
    time: Timestamp.now(),
    scripture: 'Rev. William Marrion Branham',
    content: '162 Faith is a long-range vision. It don’t lower its sights. It holds to the target. Amen! Any good shooter knows that. See? That, it’s long range. It’s a—it’s a telescope. It’s a binocular, that you don’t look around here. You don’t use binoculars to look to see what time it is; see, you don’t use that. But you use binoculars to look a way off.',
    category: 'Faith',
  ),
  Devotion(
    title: '56-0513 — Teaching On Moses',
    time: Timestamp.now(),
    scripture: 'Rev. William Marrion Branham',
    content: '134 You know, sometime people when they pray, they get tired. Don’t they, mother and dad? Oh, get so tired! Brother Branham sometime get so tired I almost faint when I go to praying a long time; just get faint, go without eating, and things, for days; and pray and pray and pray, and preach. And I just get to a place I’m going to faint, nearly. And sometimes people get that way. That’s no time to give up. Keep on! God will answer! [Brother Branham knocks on the pulpit three times—Ed.] Yes, sir. Keep holding on! Yes, sir.',
    category: 'Prayer',
  ),
  Devotion(
    title: '61-0827 — The Message Of Grace',
    time: Timestamp.now(),
    scripture: 'Rev. William Marrion Branham',
    content: '138 That’s what it is, grace, the grace of God. The grace of God has brought forth a shadow…God brought grace into our lives by His love for us. Here’s something else grace can’t do; grace cannot be bought, grace cannot be sold. It’s grace! It’s by a sovereign One. Yes, sir. You cannot bargain for it. You can say, “God, I’ll do so-and-so if You’ll do so-and-so.” You can’t do that. God won’t do it. You can’t pull nothing out of God. God gives it to you by His grace. Oh, oh, oh, my! 139 “Not he that willeth or him that runneth, but God that’s showing mercy.” That’s right.',
    category: 'Grace',
  ),
  // Add more devotion entries here
];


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
  return Wrap(
    spacing: 8,
    children: _topics.map((topic) {
      final isSelected = topic == _selectedTopic;
      return ChoiceChip(
        iconTheme: IconThemeData(color: isSelected ? Colors.white : Colors.black),
  label: Text(
    topic,
    style: TextStyle(
      color: isSelected ? Colors.white : (!isSelected && isDark) ? Colors.white : Colors.black, // Adjust as needed
    ),
  ),
  selected: isSelected,
  onSelected: (_) {
    setState(() => _selectedTopic = topic);
  },
  selectedColor: isDark ? lightPrimaryColor : primaryColor,
  backgroundColor: isDark ? Colors.transparent : Colors.white, // Or Colors.transparent if you want
  shape: StadiumBorder(side: BorderSide(color: Colors.grey.shade400)), // optional styling
);

    }).toList(),
  );
}



Widget _buildDevotionCard(Devotion devotion) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
final bgColor = isDark ? Colors.black : Colors.white;
final textColor = isDark ? Colors.white : Colors.black;
Timestamp timestamp = devotion.time;
      String formattedTime = getTimeAgo(timestamp);

  return Container(
    decoration: BoxDecoration(border: Border(top: BorderSide(color: isDark ?Color.fromARGB(71, 209, 209, 209): Color.fromARGB(239, 218, 217, 217))),
    color: isDark ? null : const Color.fromARGB(255, 255, 255, 255),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
  children: [
    ClipOval(
      child: Container(
        width: 50,
        height: 50,
        color: Colors.white, // Optional: for background
        child: Image.asset(
          'assets/images/believerscorner.jpg',
          fit: BoxFit.cover,
        ),
      ),
    ),
    const SizedBox(width: 12),
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Believers Corner', style: TextStyle(fontSize: _fontSize + 2, fontWeight: FontWeight.bold, color: isDark ? Colors.amber : primaryColor)),
        Text(formattedTime, style: TextStyle(fontSize: _fontSize, color: isDark ? const Color.fromARGB(146, 255, 255, 255) : Colors.black54)),
      ],
    ),
  ],
),
  
(devotion.imageUrl != null)
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Image.network(
                devotion.imageUrl!,
                fit: BoxFit.cover,
                width: double.infinity,
                height: 200,
              ),
            )
          : const SizedBox.shrink(),
const SizedBox(height: 12),
          Text(devotion.content, style: TextStyle( fontSize: _fontSize)),
          const SizedBox(height: 16),

          Text(devotion.title, style: TextStyle( fontSize: _fontSize + 4, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text("Rev. William Marrion Branham", style: TextStyle(color: isDark? Colors.amber : primaryColor)),
          const SizedBox(height: 12),


          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              // IconButton(icon: Icon(Icons.favorite_border, color: likedPost ? Colors.red : Colors.black),color: likedPost ? Colors.red : Colors.transparent , onPressed: () {
                
              // }),
              // IconButton(icon: Icon(Icons.comment), onPressed: () { /* comment logic */ }),
              IconButton(icon: Icon(Icons.copy), onPressed: () { /* copy logic */ }),
              IconButton(icon: Icon(Icons.share), onPressed: () { /* share logic */ }),
            ],
          )
        ],
      ),
    ),
  );
}


 @override
Widget build(BuildContext context) {
  final filtered = _selectedTopic == 'All'
      ? _allDevotions
      : _allDevotions.where((d) => d.category == _selectedTopic).toList();
return Scaffold(
  appBar: AppBar(
    title: const Text("Read"),
    backgroundColor: Theme.of(context).appBarTheme.backgroundColor ?? primaryColor,
    iconTheme: Theme.of(context).appBarTheme.iconTheme ?? const IconThemeData(color: Colors.white),
    titleTextStyle: Theme.of(context).appBarTheme.titleTextStyle ??
        const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
  ),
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
        return Devotion.fromMap(data);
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
