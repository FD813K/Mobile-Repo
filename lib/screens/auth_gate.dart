import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../data.dart';
import '../logbook_store.dart';
import 'dashboard_screen.dart';
import 'login_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late final Stream<User?> _userChanges;
  LogbookStore? _store;

  @override
  void initState() {
    super.initState();
    _userChanges = _auth.userChanges();
  }

  @override
  void dispose() {
    _store?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _userChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return _AuthStateError(onRetry: () => setState(() {}));
        }

        final user = snapshot.data;
        if (user == null) {
          _store?.dispose();
          _store = null;
          return const LoginPage();
        }

        if (_store?.userId != user.uid) {
          _store?.dispose();
          _store = LogbookStore.forUser(user.uid);
          unawaited(_store!.initialize());
        }

        final userName = user.displayName?.trim().isNotEmpty == true
            ? user.displayName!.trim()
            : (user.email?.split('@').first ?? 'there');
        return DashboardPage(userName: userName, store: _store!);
      },
    );
  }
}

class _AuthStateError extends StatelessWidget {
  final VoidCallback onRetry;

  const _AuthStateError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Could not check your sign-in status. Please try again.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ),
        ),
      ),
    );
  }
}

class FirebaseSetupErrorPage extends StatelessWidget {
  final String message;

  const FirebaseSetupErrorPage({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, color: accentRed, size: 36),
              const SizedBox(height: 12),
              const Text(
                'LOGBOOK could not connect to Firebase.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: textDark,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: textGrey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
