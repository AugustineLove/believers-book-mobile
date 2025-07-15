import 'package:believers_book/services/store_user_token.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

bool tokenSaved = false;

void listenForNetworkAndRetryToken() {
  Connectivity().onConnectivityChanged.listen((List<ConnectivityResult> results) async {
    final hasNetwork = results.any((r) => r != ConnectivityResult.none);

    if (hasNetwork && !tokenSaved) {
      try {
        await saveAnonymousToken();
        tokenSaved = true;
      } catch (e) {
        // You can log this if needed
      }
    }
  });
}
