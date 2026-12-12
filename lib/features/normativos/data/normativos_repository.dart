import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/models/user_profile.dart';
import '../domain/normativo.dart';

class NormativosRepository {
  NormativosRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<List<Normativo>> watchNormativos() {
    return _firestore
        .collection('normativos')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map(Normativo.fromFirestore).toList(),
        );
  }

  Future<void> saveNormativo({
    String? id,
    required String numero,
    required int ano,
    required String tipo,
    required String status,
    required String entidadeId,
    required String entidadeNome,
    required String ementa,
    required DateTime? dataPublicacao,
    required DateTime? dataVigor,
    required String autor,
    required String anexoUrl,
    required String anexoNome,
    required String observacoes,
    required UserProfile user,
  }) async {
    final isNew = id == null;
    final docRef = isNew
        ? _firestore.collection('normativos').doc()
        : _firestore.collection('normativos').doc(id);

    final payload = <String, dynamic>{
      'numero': numero.trim(),
      'ano': ano,
      'tipo': tipo.trim(),
      'status': status.trim(),
      'entidadeId': entidadeId.trim(),
      'entidadeNome': entidadeNome.trim(),
      'ementa': ementa.trim(),
      'dataPublicacao': dataPublicacao != null ? Timestamp.fromDate(dataPublicacao) : null,
      'dataVigor': dataVigor != null ? Timestamp.fromDate(dataVigor) : null,
      'autor': autor.trim(),
      'anexoUrl': anexoUrl.trim(),
      'anexoNome': anexoNome.trim(),
      'observacoes': observacoes.trim(),
      'updatedByUid': user.uid,
      'updatedByName': user.name,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (isNew) {
      payload['createdByUid'] = user.uid;
      payload['createdByName'] = user.name;
      payload['createdAt'] = FieldValue.serverTimestamp();
      await docRef.set(payload);
    } else {
      await docRef.update(payload);
    }

    await _logAuditoria(
      modulo: 'Leis, Decretos e Convênios',
      acao: isNew ? 'CREATE' : 'UPDATE',
      registroId: docRef.id,
      resumo:
          '${isNew ? "Publicação" : "Edição"} de ato normativo ${tipo.trim()} ${numero.trim()} ($status)',
      user: user,
    );
  }

  Future<void> deleteNormativo({
    required Normativo normativo,
    required UserProfile user,
  }) async {
    await _firestore.collection('normativos').doc(normativo.id).delete();
    await _logAuditoria(
      modulo: 'Leis, Decretos e Convênios',
      acao: 'DELETE',
      registroId: normativo.id,
      resumo: 'Exclusão do ato normativo ${normativo.tipo} ${normativo.numero}',
      user: user,
    );
  }

  Future<void> _logAuditoria({
    required String modulo,
    required String acao,
    required String registroId,
    required String resumo,
    required UserProfile user,
  }) async {
    await _firestore.collection('auditoria_logs').add({
      'modulo': modulo,
      'acao': acao,
      'registroId': registroId,
      'resumo': resumo,
      'usuarioUid': user.uid,
      'usuarioNome': user.name,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
