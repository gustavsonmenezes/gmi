import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/models/user_profile.dart';
import '../domain/servidor.dart';

class ServidoresRepository {
  ServidoresRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<List<Servidor>> watchServidores() {
    return _firestore
        .collection('servidores')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map(Servidor.fromFirestore).toList(),
        );
  }

  Future<void> saveServidor({
    String? id,
    required String matricula,
    required String nome,
    required String cpf,
    required String cargo,
    required String vinculo,
    required String status,
    required String entidadeId,
    required String entidadeNome,
    required String secretariaLotacao,
    required double remuneracaoBase,
    required DateTime? dataAdmissao,
    required DateTime? dataDesligamento,
    required String emailContato,
    required String telefoneContato,
    required String observacoes,
    required UserProfile user,
  }) async {
    final isNew = id == null;
    final docRef = isNew
        ? _firestore.collection('servidores').doc()
        : _firestore.collection('servidores').doc(id);

    final payload = <String, dynamic>{
      'matricula': matricula.trim(),
      'nome': nome.trim(),
      'cpf': cpf.trim(),
      'cargo': cargo.trim(),
      'vinculo': vinculo.trim(),
      'status': status.trim(),
      'entidadeId': entidadeId.trim(),
      'entidadeNome': entidadeNome.trim(),
      'secretariaLotacao': secretariaLotacao.trim(),
      'remuneracaoBase': remuneracaoBase,
      'dataAdmissao': dataAdmissao != null ? Timestamp.fromDate(dataAdmissao) : null,
      'dataDesligamento': dataDesligamento != null ? Timestamp.fromDate(dataDesligamento) : null,
      'emailContato': emailContato.trim(),
      'telefoneContato': telefoneContato.trim(),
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
      modulo: 'Recursos Humanos',
      acao: isNew ? 'CREATE' : 'UPDATE',
      registroId: docRef.id,
      resumo:
          '${isNew ? "Cadastro" : "Edição"} de servidor ${nome.trim()} (Matrícula ${matricula.trim()})',
      user: user,
    );
  }

  Future<void> deleteServidor({
    required Servidor servidor,
    required UserProfile user,
  }) async {
    await _firestore.collection('servidores').doc(servidor.id).delete();
    await _logAuditoria(
      modulo: 'Recursos Humanos',
      acao: 'DELETE',
      registroId: servidor.id,
      resumo: 'Exclusão do servidor ${servidor.nome} (${servidor.matricula})',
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
