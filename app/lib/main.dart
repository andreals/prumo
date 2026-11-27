import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql_flutter/graphql_flutter.dart';

import 'core/auth/auth_controller.dart';
import 'core/graphql/graphql_client.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // No firebase_options.dart exists until `flutterfire configure` runs
    // (Sprint 0 TODO) — that's expected before the Firebase project is
    // created, so this is a soft failure, not a crash.
    await Firebase.initializeApp();
    firebaseAvailable = true;
  } catch (_) {
    firebaseAvailable = false;
  }

  runApp(const ProviderScope(child: PrumoApp()));
}

class PrumoApp extends ConsumerWidget {
  const PrumoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final client = ref.watch(graphqlClientProvider);

    // AppColors' fields are getters, not consts, so flipping
    // AppColors.darkModeNotifier and rebuilding everything below it is
    // enough for every screen to repaint in the new palette — see the note
    // on AppColors for why that's safe without threading a Theme/context
    // through ~70 call sites.
    return ValueListenableBuilder<bool>(
      valueListenable: AppColors.darkModeNotifier,
      builder: (context, isDark, _) {
        return GraphQLProvider(
          client: ValueNotifier(client),
          child: MaterialApp.router(
            title: 'Prumo',
            theme: AppTheme.current(),
            themeMode: ThemeMode
                .light, // AppColors already encodes dark/light; never follow system.
            routerConfig: router,
            debugShowCheckedModeBanner: false,
          ),
        );
      },
    );
  }
}
