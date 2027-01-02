import 'package:flutter/material.dart';

import 'app.dart';
import 'services/trusted_roots.dart';
import 'services/vpn_fallback.dart';
import 'vpn/vpn_platform.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await trustLetsEncrypt();
  unsupportedByPhone = await VpnPlatform().unsupportedTypes();
  runApp(const AndVpnApp(askDataNotice: true));
}
