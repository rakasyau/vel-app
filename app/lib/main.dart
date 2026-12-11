import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/env.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: VelEnv.supabaseUrl,
    publishableKey: VelEnv.supabaseKey,
  );

  runApp(const ProviderScope(child: VelApp()));
}
