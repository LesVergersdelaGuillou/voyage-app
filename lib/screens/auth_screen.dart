import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services.dart';
import '../theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isLogin = true;
  String? _error;
  bool _busy = false;

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final auth = AuthService();
      final cred = _isLogin
          ? await auth.signIn(_email.text.trim(), _password.text)
          : await auth.signUp(_email.text.trim(), _password.text);
      if (!_isLogin) {
        await TripService()
            .registerUserProfile(cred.user!.uid, _email.text.trim());
      }
    } catch (e) {
      String msg = 'Erreur inconnue';
      if (e is FirebaseAuthException) {
        switch (e.code) {
          case 'email-already-in-use':
            msg = 'Ce compte existe déjà : connectez-vous.';
            break;
          case 'invalid-email':
            msg = 'Adresse email invalide.';
            break;
          case 'weak-password':
            msg = 'Mot de passe trop faible (6 caractères min).';
            break;
          case 'invalid-credential':
          case 'wrong-password':
          case 'user-not-found':
            msg = 'Email ou mot de passe incorrect.';
            break;
          case 'network-request-failed':
            msg = 'Pas de connexion internet.';
            break;
          case 'operation-not-allowed':
            msg = 'Connexion email/mot de passe non activée dans Firebase.';
            break;
          default:
            msg = 'Erreur (${e.code}) : ${e.message ?? ''}';
        }
      }
      setState(() => _error = msg);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AegeanBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Text('🌴🏖️🌊', style: TextStyle(fontSize: 64)),
                  const SizedBox(height: 8),
                  Text(
                    'Voyage App',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Préparez vos vacances sans rien oublier',
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: Colors.white.withOpacity(0.9)),
                  ),
                  const SizedBox(height: 32),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          TextField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                                labelText: 'Email', prefixIcon: Icon(Icons.email)),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _password,
                            obscureText: true,
                            decoration: const InputDecoration(
                                labelText: 'Mot de passe',
                                prefixIcon: Icon(Icons.lock)),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            Text(_error!,
                                style: const TextStyle(color: Colors.red)),
                          ],
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: _busy ? null : _submit,
                              child: _busy
                                  ? const CircularProgressIndicator()
                                  : Text(_isLogin ? 'Se connecter' : 'Créer mon compte'),
                            ),
                          ),
                          TextButton(
                            onPressed: () =>
                                setState(() => _isLogin = !_isLogin),
                            child: Text(_isLogin
                                ? 'Pas encore de compte ? Inscrivez-vous'
                                : 'Déjà un compte ? Connectez-vous'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
