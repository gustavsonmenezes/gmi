import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/models/user_profile.dart';

class AuthRepository {
  AuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  final Map<String, String> _pendingNamesByEmail = {};
  final Map<String, Future<void>> _inFlightProfileCreation = {};

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  Stream<UserProfile?> watchUserProfile(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((snap) => snap.exists ? UserProfile.fromFirestore(snap) : null);
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final trimmedName = name.trim();
    _pendingNamesByEmail[normalizedEmail] = trimmedName;

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw FirebaseAuthException(
          code: 'user-creation-failed',
          message: 'Não foi possível criar o usuário.',
        );
      }

      await user.updateDisplayName(trimmedName);
      await ensureProfileExists(user, preferredName: trimmedName);
    } finally {
      _pendingNamesByEmail.remove(normalizedEmail);
    }
  }

  Future<void> ensureProfileExists(
    User user, {
    String? preferredName,
  }) {
    return _inFlightProfileCreation.putIfAbsent(user.uid, () async {
      try {
        final ref = _firestore.collection('users').doc(user.uid);
        final doc = await ref.get();
        if (doc.exists) return;

        final emailKey = (user.email ?? '').trim().toLowerCase();
        final resolvedName = preferredName ??
            _pendingNamesByEmail[emailKey] ??
            ((user.displayName != null && user.displayName!.trim().isNotEmpty)
                ? user.displayName!.trim()
                : 'Servidor Municipal');

        final profile = UserProfile(
          uid: user.uid,
          name: resolvedName,
          email: user.email ?? '',
          role: UserRole.pendente,
          entidadeId: 'all',
          active: false,
        );
        await ref.set(profile.toCreateMap());
      } finally {
        _inFlightProfileCreation.remove(user.uid);
      }
    });
  }

  Future<void> signOut() => _auth.signOut();
}
