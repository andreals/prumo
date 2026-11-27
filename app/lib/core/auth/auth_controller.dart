// Wraps Firebase Auth when a real Firebase project is configured
// (`flutterfire configure` — Sprint 0), and falls back to a "dev session"
// otherwise: the person types any email, and that string is sent as the
// bearer token. The backend's AUTH_MODE=dev accepts exactly that shape, so
// the whole login -> /me round trip works before Firebase exists.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// True once main.dart has successfully called Firebase.initializeApp().
/// Set once at startup; read by [authControllerProvider].
bool firebaseAvailable = false;

class AuthSession {
  const AuthSession({required this.token, required this.email});

  /// Firebase ID token in prod, or the raw email in dev mode — this is
  /// exactly what core/graphql/graphql_client.dart sends as
  /// `Authorization: Bearer <token>`.
  final String token;
  final String email;
}

class AuthController extends StateNotifier<AuthSession?> {
  AuthController() : super(null) {
    if (firebaseAvailable) {
      FirebaseAuth.instance.authStateChanges().listen((user) async {
        if (user == null) {
          state = null;
          return;
        }
        final token = await user.getIdToken();
        state = AuthSession(token: token ?? '', email: user.email ?? '');
      });
    }
  }

  Future<void> signInWithGoogle() async {
    if (!firebaseAvailable) {
      throw StateError('Firebase não configurado — use o modo dev.');
    }
    final googleUser = await GoogleSignIn().signIn();
    if (googleUser == null) return; // user cancelled
    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    await FirebaseAuth.instance.signInWithCredential(credential);
  }

  /// Dev-mode-only: pretend to log in as [email]. Mirrors the backend's
  /// DevVerifier, which treats the bearer token itself as uid+email.
  void signInAsDev(String email) {
    state = AuthSession(token: email, email: email);
  }

  Future<void> signOut() async {
    if (firebaseAvailable) {
      await FirebaseAuth.instance.signOut();
    }
    state = null;
  }
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthSession?>((ref) {
  return AuthController();
});
