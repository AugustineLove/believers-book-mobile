import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/comment.dart';

class CommentCard extends StatelessWidget {
  final Comment comment;

  const CommentCard({super.key, required this.comment});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar with initials
            CircleAvatar(
              radius: 20,
              backgroundColor: Colors.blueGrey.shade300,
              child: Text(
                (comment.username?.isNotEmpty == true)
                    ? comment.username!.substring(0, 2).toUpperCase()
                    : '?',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 12),

            // Comment content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Username and timestamp
                  Row(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Expanded(
      child: Text(
        '${comment.prefix} ${comment.username}' ?? "User",
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 15,
        ),
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
      ),
    ),
    const SizedBox(width: 8),
    Text(
      DateFormat('MMM d, h:mm a').format(comment.timestamp),
      style: const TextStyle(
        fontSize: 12,
        color: Colors.grey,
      ),
    ),
  ],
),

                  const SizedBox(height: 4),
                  Text(
                    comment.text,
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
