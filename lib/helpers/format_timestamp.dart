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
    return DateFormat('h:mm a').format(date); // e.g., 4:30 AM
  } else if (difference.inHours < 48 && now.day - date.day == 1) {
    return 'Yesterday';
  } else {
    final day = date.day;
    final suffix = getDaySuffix(day);
    final formattedDate = DateFormat('MMMM, yyyy').format(date);
    return '$day$suffix $formattedDate'; // e.g., 21st July, 2025
  }
}

String getDaySuffix(int day) {
  if (day >= 11 && day <= 13) return 'th'; // Special case for 11th, 12th, 13th
  switch (day % 10) {
    case 1:
      return 'st';
    case 2:
      return 'nd';
    case 3:
      return 'rd';
    default:
      return 'th';
  }
}
