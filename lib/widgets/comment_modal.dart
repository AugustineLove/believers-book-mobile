import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/constants/global_constants.dart';
import 'package:believers_book/models/comment.dart';
import 'package:believers_book/models/user_model.dart';
import 'package:believers_book/providers/auth_provider.dart';
import 'package:believers_book/screens/login_screen.dart';
import 'package:believers_book/widgets/comment_card.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class CommentModal extends StatefulWidget {
  final String postId;

  const CommentModal({Key? key, required this.postId}) : super(key: key);

  @override
  State<CommentModal> createState() => _CommentModalState();
}

class _CommentModalState extends State<CommentModal> {
  final TextEditingController _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isSubmitting = false;
  

  void _submitComment(String userId, String username, String prefix) async {
    if (_controller.text.trim().isEmpty || _isSubmitting) return;

    setState(() => _isSubmitting = true);
    await FirebaseFirestore.instance
        .collection('messages')
        .doc(widget.postId)
        .collection('comments')
        .add({
      'userId': userId,
      'username': username,
      'prefix': prefix,
      'text': _controller.text.trim(),
      'timestamp': FieldValue.serverTimestamp(),
    });

    _controller.clear();
    setState(() => _isSubmitting = false);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
final authProvider = Provider.of<MyAuthProvider>(context);
  final user = authProvider.user;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          height: MediaQuery.of(context).size.height * 0.6,
          padding:  EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: isDark ? darkScaffold : Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Form(
                  key: _formKey,
                  child: Row(
                    children: [
                      Expanded(
  child: TextFormField(
    controller: _controller,
    minLines: 1,
    maxLines: null, // Allows it to grow as needed
    keyboardType: TextInputType.multiline,
    decoration: InputDecoration(
      hintText: "Write a comment...",
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    ),
  ),
),
                      IconButton(
                        icon: _isSubmitting
      ? SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        )
      : Icon(Icons.send),
      onPressed: () {
      
      final uid = authProvider.user?.uid;

  if (uid == null) {
    Fluttertoast.showToast(msg: "Sign in to comment posts");
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => LoginScreen()),
    );
    return;
  }
        String prefix = user!.gender == 'Male' ? 'Bro.' : 'Sis.';
        String fullName = '${user.firstName} ${user.lastName}'.trim();
        _submitComment(user!.uid, fullName, prefix);
      },


                      )
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('messages')
                      .doc(widget.postId)
                      .collection('comments')
                      .orderBy('timestamp', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(child: Text("No comments yet."));
                    }

                    final comments = snapshot.data!.docs
                        .map((doc) => Comment.fromDoc(doc))
                        .toList();

                    return ListView.builder(
                      itemCount: comments.length,
                      itemBuilder: (context, index) {
                        final comment = comments[index];
                        return CommentCard(comment: comment);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
