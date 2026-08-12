// coverage:ignore-file

import 'dart:io';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';

/// Disables TLS certificate validation so that requests to hosts with
/// self-signed or otherwise untrusted certificates still succeed.
///
/// SECURITY: this makes the connection trivially interceptable (MITM). It is
/// therefore gated on [kDebugMode] and is a no-op in profile and release
/// builds. Previously this was gated only on `!kIsWeb`, and the call site in
/// `dio_client_provider.dart` sits outside that file's `if (kDebugMode)`
/// block, so every shipped mobile/desktop release build ran with certificate
/// validation switched off.
///
/// Also disabled on web, where the browser owns the TLS stack.
void fixBadCertificate({required Dio dio}) {
  if (kDebugMode && !kIsWeb) {
    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        // Don't trust any certificate just because their root cert is trusted.
        final HttpClient client =
            HttpClient(context: SecurityContext(withTrustedRoots: false));
        // You can test the intermediate / root cert here. We just ignore it.
        client.badCertificateCallback = (cert, host, port) => true;
        return client;
      },
      validateCertificate: (cert, host, port) => true,
    );
  }
}
