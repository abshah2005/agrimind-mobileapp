import 'dart:async';

import 'package:google_fonts/google_fonts.dart';

/// Runs before every test file. Fonts come from assets/fonts; tests never touch the network.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  await testMain();
}
