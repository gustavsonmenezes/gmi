import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/models/user_profile.dart';
import '../domain/despesa.dart';

class DespesasRepository {
  DespesasRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<List<Despesa>> watchDespesas() {
    return _firestore
        .collection('despesas')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map(Despesa.fromFirestore).toList(),
        );
  }

  Future<void> saveDespesa({
    String? id,
    required String numeroEmpenho,
    required int ano,
    required String entidadeId,
    required String entidadeNome,
    required String licitacaoId,
    required String licitacaoNumeroProcesso,
    required String elementoDespesa,
    required String categoria,
    required String status,
    required String fornecedorNome,
    required String fornecedorCnpjCpf,
    required double valorEmpenhado,
    required double valorLiquidado,
    required double valorPago,
    required DateTime? dataEmissao,
    required DateTime? dataVencimento,
    required String descricaoHist,
    required String centroDeCusto,
    required String anexoUrl,
    required String anexoNome,
    required UserProfile user,
  }) async {
    final isNew = id == null;
    final docRef = isNew
        ? _firestore.collection('despesas').doc()
        : _firestore.collection('despesas').doc(id);

    final payload = <String, dynamic>{
      'numeroEmpenho': numeroEmpenho.trim(),
      'ano': ano,
      'entidadeId': entidadeId.trim(),
      'entidadeNome': entidadeNome.trim(),
      'licitacaoId': licitacaoId.trim(),
      'licitacaoNumeroProcesso': licitacaoNumeroProcesso.trim(),
      'elementoDespesa': elementoDespesa.trim(),
      'categoria': categoria.trim(),
      'status': status.trim(),
      'fornecedorNome': fornecedorNome.trim(),
      'fornecedorCnpjCpf': fornecedorCnpjCpf.trim(),
      'valorEmpenhado': valorEmpenhado,
      'valorLiquidado': valorLiquidado,
      'valorPago': valorPago,
      'dataEmissao': dataEmissao != null ? Timestamp.fromDate(dataEmissao) : null,
      'dataVencimento': dataVencimento != null ? Timestamp.fromDate(dataVencimento) : null,
      'descricaoHist': descricaoHist.trim(),
      'centroDeCusto': centroDeCusto.trim(),
      'anexoUrl': anexoUrl.trim(),
      'anexoNome': anexoNome.trim(),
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
      modulo: 'Biblioteca de Despesas',
      acao: isNew ? 'CREATE' : 'UPDATE',
      registroId: docRef.id,
      resumo:
          '${isNew ? "Registro" : "Edição"} de empenho/despesa ${numeroEmpenho.trim()} ($status)',
      user: user,
    );
  }

  Future<void> deleteDespesa({
    required Despesa despesa,
    required UserProfile user,
  }) async {
    await _firestore.collection('despesas').doc(despesa.id).delete();
    await _logAuditoria(
      modulo: 'Biblioteca de Despesas',
      acao: 'DELETE',
      registroId: despesa.id,
      resumo: 'Exclusão da despesa/empenho ${despesa.numeroEmpenho}',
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
