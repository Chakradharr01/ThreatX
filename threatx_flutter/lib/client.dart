import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:threatx_client/threatx_client.dart';
import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';
import 'package:serverpod_flutter/serverpod_flutter.dart';

final serverUrl = getServerUrl();

late final Client client;

const googleClientId = String.fromEnvironment(
  'GOOGLE_CLIENT_ID',
);

const googleRedirectUri = String.fromEnvironment(
  'GOOGLE_WEB_REDIRECT_URI',
);

Future<void> initializeClient() async {
  client = Client(await serverUrl)
    ..connectivityMonitor = FlutterConnectivityMonitor()
    ..authSessionManager = FlutterAuthSessionManager();

  unawaited(client.auth.initialize());

  if (kIsWeb) {
    client.auth.initializeGoogleSignIn(
      clientId: googleClientId,
      redirectUri: googleRedirectUri,
    );
  } else {
    client.auth.initializeGoogleSignIn(
      serverClientId: googleClientId,
    );
  }
}