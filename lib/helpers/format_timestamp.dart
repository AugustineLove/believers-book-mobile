import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

String getTimeAgo(Timestamp timestamp) {
  final now = DateTime.now();
  final date = timestamp.toDate();
  final difference = now.difference(date);

  if (difference.inSeconds < 60) {
    return '${difference.inSeconds}s ago';
  } else if (difference.inMinutes < 60) {
    return '${difference.inMinutes}min ago';
  } else if (difference.inHours < 24 && date.day == now.day) {
    // Same day but over an hour ago
    return DateFormat('h:mm a').format(date); // e.g., 4:30 AM
  } else if (difference.inHours < 48 && now.day - date.day == 1) {
    return 'Yesterday';
  } else {
    return DateFormat("d'th' MMMM, yyyy").format(date); // e.g., 4th July, 2025
  }
}
