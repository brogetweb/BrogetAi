import 'package:flutter/material.dart';

import 'package:beroget_agent/app/app.dart';
import 'package:beroget_agent/core/state/providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: BerogetAgentApp()));
}
