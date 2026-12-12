import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/models/user_profile.dart';
import '../domain/licitacao.dart';

class LicitacoesRepository {
  LicitacoesRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<List<Licitacao>> watchLicitacoes() {
    return _firestore
        .collection('licitacoes')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map(Licitacao.fromFirestore).toList(),
        );
  }

  Stream<List<EntidadeModel>> watchEntidades() {
    return _firestore
        .collection('entidades')
        .orderBy('nome')
        .snapshots()
        .map(
          (snap) => snap.docs.map(EntidadeModel.fromFirestore).toList(),
        );
  }

  Future<void> createEntidade({
    required String nome,
    required String sigla,
    required String cnpj,
    required UserProfile user,
  }) async {
    final docRef = _firestore.collection('entidades').doc();
    await docRef.set({
      'nome': nome.trim(),
      'sigla': sigla.trim().toUpperCase(),
      'cnpj': cnpj.trim(),
      'ativa': true,
      'createdByUid': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await _logAuditoria(
      modulo: 'Administração',
      acao: 'CREATE',
      registroId: docRef.id,
      resumo: 'Entidade cadastrada: ${sigla.trim()} - ${nome.trim()}',
      user: user,
    );
  }

  Future<void> saveLicitacao({
    String? id,
    required String entidadeId,
    required String entidadeNome,
    required String numeroProcesso,
    required int ano,
    required String modalidade,
    required String status,
    required String fornecedorNome,
    required String fornecedorCnpj,
    required String numeroContrato,
    required DateTime? vencimentoVigencia,
    required double valorEstimado,
    required double valorHomologado,
    required DateTime? dataAbertura,
    required DateTime? dataHomologacao,
    required String objeto,
    required String observacoes,
    required String anexoUrl,
    required String anexoNome,
    required UserProfile user,
  }) async {
    final isNew = id == null;
    final docRef = isNew
        ? _firestore.collection('licitacoes').doc()
        : _firestore.collection('licitacoes').doc(id);

    final payload = <String, dynamic>{
      'entidadeId': entidadeId.trim(),
      'entidadeNome': entidadeNome.trim(),
      'numeroProcesso': numeroProcesso.trim(),
      'ano': ano,
      'modalidade': modalidade,
      'status': status,
      'fornecedorNome': fornecedorNome.trim(),
      'fornecedorCnpj': fornecedorCnpj.trim(),
      'numeroContrato': numeroContrato.trim(),
      'vencimentoVigencia': vencimentoVigencia != null
          ? Timestamp.fromDate(vencimentoVigencia)
          : null,
      'valorEstimado': valorEstimado,
      'valorHomologado': valorHomologado,
      'dataAbertura':
          dataAbertura != null ? Timestamp.fromDate(dataAbertura) : null,
      'dataHomologacao':
          dataHomologacao != null ? Timestamp.fromDate(dataHomologacao) : null,
      'objeto': objeto.trim(),
      'observacoes': observacoes.trim(),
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
      modulo: 'Licitações',
      acao: isNew ? 'CREATE' : 'UPDATE',
      registroId: docRef.id,
      resumo:
          '${isNew ? "Registro" : "Edição"} do processo ${numeroProcesso.trim()} ($modalidade)',
      user: user,
    );
  }

  Future<void> deleteLicitacao({
    required Licitacao licitacao,
    required UserProfile user,
  }) async {
    await _firestore.collection('licitacoes').doc(licitacao.id).delete();
    await _logAuditoria(
      modulo: 'Licitações',
      acao: 'DELETE',
      registroId: licitacao.id,
      resumo: 'Exclusão do processo ${licitacao.numeroProcesso}',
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
