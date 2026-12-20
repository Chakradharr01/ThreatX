import 'dart:io';

import 'package:serverpod_auth_idp_server/core.dart';
import 'package:serverpod_auth_idp_server/providers/email.dart';
import 'package:serverpod_auth_idp_server/providers/google.dart';
import 'package:serverpod_cloud_storage/serverpod_cloud_storage.dart';

import 'src/cache_busting.dart';
import 'src/generated/serverpod.dart';
import 'src/web/routes/app_config_route.dart';

/// The starting point of the Serverpod server.
void run(List<String> args) async {
  // Initialize Serverpod.
  final pod = Serverpod(args);

  // Google OAuth callback for Flutter Web.
  pod.webServer.addRoute(
    FlutterWebAuth2CallbackRoute(),
    '/auth/callback',
  );

  // Initialize authentication services.
  pod.initializeAuthServices(
    tokenManagerBuilders: [
      // JWT authentication keys.
      JwtConfigFromPasswords(),
    ],
    identityProviderBuilders: [
      // Email and password authentication.
      ServerpodCloudEmailIdpConfig(
        appDisplayName: 'ThreatX',
      ),

      // Google authentication provider.
      GoogleIdpConfigFromPasswords(),
    ],
  );

  // Serve static web files.
  pod.webServer.addRoute(
    StaticRoute.withCacheBusting(cacheBustingConfig),
    cacheBustingConfig.mountPrefix,
  );

  // Flutter app configuration route.
  pod.webServer.addRoute(
    AppConfigRoute(apiConfig: pod.config.apiServer),
    '/assets/assets/config.json',
  );

  // Serve Flutter Web app from web/app.
  final appDir = Directory(Uri(path: 'web/app').toFilePath());

  if (appDir.existsSync()) {
    pod.webServer.addRoute(
      FlutterRoute(
        appDir,
        enableWasmHeaders: false,
      ),
      '/',
    );
  } else {
    final defaultRoute = StaticRoute.file(
      File(
        Uri(path: 'web/pages/build_flutter_app.html').toFilePath(),
      ),
    );

    pod.webServer.addMiddleware(
      FallbackMiddleware(
        fallback: defaultRoute,
        on: (response) => response.statusCode == 404,
      ).call,
      '/',
    );

    pod.webServer.addRoute(
      defaultRoute,
      '/**',
    );
  }

  // Configure private cloud storage.
  pod.addCloudStorage(
    await ServerpodCloudProvider.private(
      fallback: () => DatabaseCloudStorage('private'),
    ),
  );

  // Configure public cloud storage.
  pod.addCloudStorage(
    await ServerpodCloudProvider.public(
      fallback: () => DatabaseCloudStorage('public'),
    ),
  );

  // Start Serverpod.
  await pod.start();
}
