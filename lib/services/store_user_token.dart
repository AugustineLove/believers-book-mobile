import 'package:believers_book/constants/global_constants.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

Future<void> saveAnonymousToken() async {
  try {
    final token = await FirebaseMessaging.instance.getToken()
        .timeout(const Duration(seconds: 10), onTimeout: () {
      throw Exception('Token fetch timed out');
    });

    if (token == null) {
      logger.e('❌ Could not fetch token');
      return;
    }

    await FirebaseFirestore.instance
        .collection('device_tokens')
        .doc(token)
        .set({
          'token': token,
          'platform': defaultTargetPlatform.name,
          'timestamp': FieldValue.serverTimestamp(),
        })
        .timeout(const Duration(seconds: 10), onTimeout: () {
          throw Exception('Firestore write timed out');
        });

    logger.d('✅ Token saved anonymously: $token');
  } catch (e, stack) {
    logger.e('❌ Failed to save token: $e\n$stack');
  }
}
