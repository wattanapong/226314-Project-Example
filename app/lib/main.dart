import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'state/auth_state.dart';

void main() {
  runApp(
    // ทุกหน้าเข้าถึง AuthState ได้ด้วย context.read / context.watch
    ChangeNotifierProvider(
      create: (_) => AuthState()..init(),
      child: const LoyaltyApp(),
    ),
  );
}
