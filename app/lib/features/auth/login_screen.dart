import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_controller.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _devEmailController = TextEditingController(text: 'andre@prumo.app');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Prumo',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
                const Text('Finanças do casal, num lugar só.'),
                const SizedBox(height: 32),
                if (firebaseAvailable)
                  FilledButton.icon(
                    icon: const Icon(Icons.login),
                    label: const Text('Entrar com Google'),
                    onPressed: () => ref
                        .read(authControllerProvider.notifier)
                        .signInWithGoogle(),
                  )
                else ...[
                  const Text(
                    'Firebase ainda não configurado (rode flutterfire configure). '
                    'Modo dev: entre com um e-mail para testar a API local.',
                    style: TextStyle(color: Colors.orange),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _devEmailController,
                    decoration: const InputDecoration(
                      labelText: 'E-mail (modo dev)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => ref
                        .read(authControllerProvider.notifier)
                        .signInAsDev(_devEmailController.text.trim()),
                    child: const Text('Entrar (dev)'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
