import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/models/user_profile.dart';

class AdminRepository {
  AdminRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<List<UserProfile>> watchUsers() {
    return _firestore.collection('users').snapshots().map((snap) {
      final list = snap.docs.map(UserProfile.fromFirestore).toList();
      list.sort((a, b) {
        final aPending = !a.active && a.role == UserRole.pendente;
        final bPending = !b.active && b.role == UserRole.pendente;
        if (aPending != bPending) {
          return aPending ? -1 : 1;
        }
        final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bDate.compareTo(aDate);
      });
      return list;
    });
  }

  Future<void> updateUserAccess({
    required UserProfile targetUser,
    required UserRole role,
    required bool active,
    required String entidadeId,
    required UserProfile adminUser,
  }) async {
    await _firestore.collection('users').doc(targetUser.uid).update({
      'role': role.value,
      'active': active,
      'entidadeId': entidadeId.trim().isEmpty ? 'all' : entidadeId.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final statusLabel = active ? 'Ativo' : 'Bloqueado';
    await _firestore.collection('auditoria_logs').add({
      'modulo': 'Administração',
      'acao': 'UPDATE',
      'registroId': targetUser.uid,
      'resumo':
          'Acesso atualizado para ${targetUser.name} (${targetUser.email}): perfil ${role.label}, status $statusLabel.',
      'usuarioUid': adminUser.uid,
      'usuarioNome': adminUser.name,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
