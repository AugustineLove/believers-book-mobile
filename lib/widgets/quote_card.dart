import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/constants/global_constants.dart';
import 'package:believers_book/models/devotion.dart';
import 'package:believers_book/providers/auth_provider.dart';
import 'package:believers_book/screens/login_screen.dart';
import 'package:believers_book/screens/register_screen.dart';
import 'package:believers_book/widgets/comment_modal.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

class QuoteCard extends StatefulWidget {
  final Devotion devotion;
  final String formattedTime;
  final double fontSize;
  const QuoteCard({super.key, required this.devotion, required this.formattedTime, required this.fontSize});

  @override
  State<QuoteCard> createState() => _QuoteCardState();
}

class _QuoteCardState extends State<QuoteCard> {
  bool isLikedByCurrentUser = false;
int likeCount = 0;
int? commentCount = 0;

@override
  void initState() {
    // TODO: implement initState
    super.initState();
    _loadCommentCount();
  }


void _loadCommentCount() async {
  final snapshot = await FirebaseFirestore.instance
      .collection('messages')
      .doc(widget.devotion.id)
      .collection('comments')
      .count()
      .get();

  setState(() {
    commentCount = snapshot.count;
  });
}


  @override
  Widget build(BuildContext context) {
     final authProvider = Provider.of<MyAuthProvider>(context);
  final user = authProvider.user;
  final uid = user?.uid;
  final likes = widget.devotion.likes ?? {};

  final isDark = Theme.of(context).brightness == Brightness.dark;

  // 👇 Always recalculate like state inside build
  isLikedByCurrentUser = uid != null && likes.containsKey(uid);
  likeCount = likes.length;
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
        Text('Believers Corner', style: TextStyle(fontSize: widget.fontSize + 2, fontWeight: FontWeight.bold, color: isDark ? Colors.amber : primaryColor)),
        Text(widget.formattedTime, style: TextStyle(fontSize: widget.fontSize, color: isDark ? const Color.fromARGB(146, 255, 255, 255) : Colors.black54)),
      ],
    ),
  ],
),
  
(widget.devotion.imageUrl != null)
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Image.network(
                widget.devotion.imageUrl!,
                fit: BoxFit.cover,
                width: double.infinity,
                
              ),
            )
          : const SizedBox.shrink(),
const SizedBox(height: 12),
          Text(widget.devotion.content, style: TextStyle( fontSize: widget.fontSize,)),
          const SizedBox(height: 16),

          Text(widget.devotion.title, style: TextStyle( fontSize: widget.fontSize + 4, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text("Rev. William Marrion Branham", style: TextStyle(color: isDark? Colors.amber : primaryColor)),
          const SizedBox(height: 12),


          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              IconButton(
  icon: Icon(
    isLikedByCurrentUser ? Icons.favorite : Icons.favorite_border,
    color: isLikedByCurrentUser ? Colors.red : null,
  ),
  onPressed: () async {
  final authProvider = Provider.of<MyAuthProvider>(context, listen: false);
  final uid = authProvider.user?.uid;

  if (uid == null) {
    Fluttertoast.showToast(msg: "Sign in to like posts");
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => LoginScreen()),
    );
    return;
  }

  final docRef = FirebaseFirestore.instance
      .collection('messages')
      .doc(widget.devotion.id);

  final isLiked = widget.devotion.likes.containsKey(uid);

  try {
    if (isLiked) {
      await docRef.update({'likes.$uid': FieldValue.delete()});
      widget.devotion.likes.remove(uid); // ✅ Remove the key locally
    } else {
      await docRef.update({'likes.$uid': true});
      widget.devotion.likes[uid] = true; // ✅ Add the key locally
    }

    setState(() {
      isLikedByCurrentUser = !isLiked;
      likeCount = widget.devotion.likes.length; // ✅ Recalculate from map length
    });
  } catch (e) {
    Fluttertoast.showToast(msg: "Failed to update like");
  }
},

      ),
      Text('$likeCount',
        style: TextStyle(fontSize: widget.fontSize - 2, color: Colors.grey),
      ),

              IconButton(
  icon: Icon(Icons.comment),
  onPressed: () {

    final authProvider = Provider.of<MyAuthProvider>(context, listen: false);
  final uid = authProvider.user?.uid;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => CommentModal(postId: widget.devotion.id),
    );
  },
),
Text(
  '$commentCount',
  style: TextStyle(fontSize: widget.fontSize - 2, color: Colors.grey),
),


              IconButton(icon: Icon(Icons.copy), onPressed: () { 
                Clipboard.setData(ClipboardData(text: '${widget.devotion.content}\n\n${widget.devotion.title}\nRev. William Marrion Branham'));
    Fluttertoast.showToast(msg: 'Copied to clipboard');
              }),
              IconButton(icon: Icon(Icons.share), onPressed: () { 
                Share.share('${widget.devotion.content}\n\n${widget.devotion.title}\nRev. William Marrion Branham');
               }),

            ],
          )
        ],
      ),
    ),
  );
}}