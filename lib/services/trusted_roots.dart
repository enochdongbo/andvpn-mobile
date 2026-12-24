import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds Let's Encrypt's public roots, which sign our servers' certificates, to
/// the ones the phone knows. Android 7.0 does not have them.
Future<void> trustLetsEncrypt() async {
  try {
    final pem = await rootBundle.load('assets/certs/isrg_roots.pem');
    SecurityContext.defaultContext
        .setTrustedCertificatesBytes(pem.buffer.asUint8List());
  } catch (error) {
    // The phone's own list still applies.
    debugPrint('Could not add certificate roots: $error');
  }
}
