import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole {
  admin('admin', 'Administrador'),
  gestor('gestor', 'Gestor'),
  operador('operador', 'Operador'),
  auditor('auditor', 'Auditor'),
  pendente('pendente', 'Aguardando Aprovação');

  const UserRole(this.value, this.label);

  final String value;
  final String label;

  static UserRole fromValue(String? raw) {
    return UserRole.values.firstWhere(
      (role) => role.value == raw,
      orElse: () => UserRole.pendente,
    );
  }
}

class UserProfile {
  const UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.entidadeId,
    required this.active,
    this.createdAt,
    this.updatedAt,
  });

  final String uid;
  final String name;
  final String email;
  final UserRole role;
  final String entidadeId;
  final bool active;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isAuthorizedStaff => active && role != UserRole.pendente;
  bool get canEditLicitacoes =>
      active &&
      (role == UserRole.admin ||
          role == UserRole.gestor ||
          role == UserRole.operador);
  bool get isAdmin => active && role == UserRole.admin;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'GM';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory UserProfile.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return UserProfile(
      uid: (data['uid'] as String?) ?? doc.id,
      name: (data['name'] as String?) ?? 'Usuário',
      email: (data['email'] as String?) ?? '',
      role: UserRole.fromValue(data['role'] as String?),
      entidadeId: (data['entidadeId'] as String?) ?? 'all',
      active: (data['active'] as bool?) ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toCreateMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'role': role.value,
      'entidadeId': entidadeId,
      'active': active,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
