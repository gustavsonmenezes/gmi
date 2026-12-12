import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/models/user_profile.dart';
import '../domain/lancamento_financeiro.dart';

class FinanceiroRepository {
  FinanceiroRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<List<LancamentoFinanceiro>> watchLancamentos() {
    return _firestore
        .collection('financeiro_lancamentos')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map(LancamentoFinanceiro.fromFirestore).toList(),
        );
  }

  Future<void> saveLancamento({
    String? id,
    required String codigoConta,
    required String descricao,
    required int ano,
    required String tipo,
    required String categoria,
    required String entidadeId,
    required String entidadeNome,
    required double valorPrevisto,
    required double valorRealizado,
    required DateTime? dataLancamento,
    required String fonteRecurso,
    required String observacoes,
    required UserProfile user,
  }) async {
    final isNew = id == null;
    final docRef = isNew
        ? _firestore.collection('financeiro_lancamentos').doc()
        : _firestore.collection('financeiro_lancamentos').doc(id);

    final payload = <String, dynamic>{
      'codigoConta': codigoConta.trim(),
      'descricao': descricao.trim(),
      'ano': ano,
      'tipo': tipo.trim(),
      'categoria': categoria.trim(),
      'entidadeId': entidadeId.trim(),
      'entidadeNome': entidadeNome.trim(),
      'valorPrevisto': valorPrevisto,
      'valorRealizado': valorRealizado,
      'dataLancamento': dataLancamento != null ? Timestamp.fromDate(dataLancamento) : null,
      'fonteRecurso': fonteRecurso.trim(),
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
      modulo: 'Financeiro',
      acao: isNew ? 'CREATE' : 'UPDATE',
      registroId: docRef.id,
      resumo:
          '${isNew ? "Lançamento" : "Edição"} financeiro $tipo - ${descricao.trim()} (${codigoConta.trim()})',
      user: user,
    );
  }

  Future<void> deleteLancamento({
    required LancamentoFinanceiro item,
    required UserProfile user,
  }) async {
    await _firestore.collection('financeiro_lancamentos').doc(item.id).delete();
    await _logAuditoria(
      modulo: 'Financeiro',
      acao: 'DELETE',
      registroId: item.id,
      resumo: 'Exclusão do lançamento financeiro ${item.codigoConta} - ${item.descricao}',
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
