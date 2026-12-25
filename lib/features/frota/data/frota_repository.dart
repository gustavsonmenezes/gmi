import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/models/user_profile.dart';
import '../domain/abastecimento.dart';
import '../domain/requisicao_abastecimento.dart';
import '../domain/veiculo.dart';

class FrotaRepository {
  FrotaRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<List<Veiculo>> watchVeiculos() {
    return _firestore
        .collection('frota_veiculos')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map(Veiculo.fromFirestore).toList(),
        );
  }

  Stream<List<Abastecimento>> watchAbastecimentos() {
    return _firestore
        .collection('frota_abastecimentos')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map(Abastecimento.fromFirestore).toList(),
        );
  }

  Stream<List<RequisicaoAbastecimento>> watchRequisicoes() {
    return _firestore
        .collection('frota_requisicoes')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map(RequisicaoAbastecimento.fromFirestore).toList(),
        );
  }

  Future<RequisicaoAbastecimento> createRequisicao({
    required Veiculo veiculo,
    required String motoristaNome,
    required String motoristaCpf,
    required double cotaMaximaLitros,
    required UserProfile user,
  }) async {
    final docRef = _firestore.collection('frota_requisicoes').doc();
    final randomPin = (100000 + Random().nextInt(899999)).toString();

    final payload = <String, dynamic>{
      'pinCodigo': randomPin,
      'veiculoId': veiculo.id,
      'veiculoPlaca': veiculo.placa,
      'veiculoModelo': veiculo.modelo,
      'secretariaLotacao': veiculo.secretariaLotacao,
      'motoristaNome': motoristaNome.trim(),
      'motoristaCpf': motoristaCpf.trim(),
      'combustivelTipo': veiculo.combustivelTipo,
      'cotaMaximaLitros': cotaMaximaLitros,
      'validadeData': Timestamp.fromDate(DateTime.now().add(const Duration(hours: 24))),
      'status': RequisicaoStatus.pendente,
      'litrosAbastecidos': 0.0,
      'valorTotal': 0.0,
      'postoNome': '',
      'createdByUid': user.uid,
      'createdByName': user.name,
      'createdAt': FieldValue.serverTimestamp(),
    };

    await docRef.set(payload);

    await _logAuditoria(
      modulo: 'Frota & Combustível',
      acao: 'CREATE',
      registroId: docRef.id,
      resumo:
          'Geração de Requisição Digital PIN $randomPin (${veiculo.placa} — ${motoristaNome.trim()})',
      user: user,
    );

    final snapshot = await docRef.get();
    return RequisicaoAbastecimento.fromFirestore(snapshot);
  }

  Future<RequisicaoAbastecimento?> getRequisicaoByPinOrId(String query) async {
    final clean = query.replaceAll(RegExp(r'[^0-9a-zA-Z]'), '').trim();
    if (clean.isEmpty) return null;

    // Busca por PIN de 6 dígitos
    final pinQuery = await _firestore
        .collection('frota_requisicoes')
        .where('pinCodigo', isEqualTo: clean)
        .limit(1)
        .get();

    if (pinQuery.docs.isNotEmpty) {
      return RequisicaoAbastecimento.fromFirestore(pinQuery.docs.first);
    }

    // Busca por ID do documento
    final idDoc = await _firestore.collection('frota_requisicoes').doc(clean).get();
    if (idDoc.exists) {
      return RequisicaoAbastecimento.fromFirestore(idDoc);
    }

    return null;
  }

  Future<void> fulfillRequisicao({
    required RequisicaoAbastecimento requisicao,
    required String postoNome,
    required String postoCnpj,
    required double litrosAbastecidos,
    required double valorLitro,
    required double kmAtual,
  }) async {
    final valorTotal = litrosAbastecidos * valorLitro;

    await _firestore.collection('frota_requisicoes').doc(requisicao.id).update({
      'status': RequisicaoStatus.utilizado,
      'litrosAbastecidos': litrosAbastecidos,
      'valorTotal': valorTotal,
      'postoNome': postoNome.trim(),
      'dataUtilizacao': FieldValue.serverTimestamp(),
    });

    // Registra o abastecimento no histórico geral
    final dummyUser = UserProfile(
      uid: requisicao.createdByUid.isNotEmpty ? requisicao.createdByUid : 'sistema_posto',
      name: postoNome.isNotEmpty ? postoNome : 'Posto Conveniado',
      email: 'posto@gmi.gov.br',
      role: UserRole.operador,
      entidadeId: 'all',
      active: true,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await saveAbastecimento(
      veiculoId: requisicao.veiculoId,
      veiculoPlaca: requisicao.veiculoPlaca,
      veiculoModelo: requisicao.veiculoModelo,
      motoristaNome: requisicao.motoristaNome,
      motoristaCpf: requisicao.motoristaCpf,
      postoNome: postoNome,
      postoCnpj: postoCnpj,
      combustivelTipo: requisicao.combustivelTipo,
      litros: litrosAbastecidos,
      valorLitro: valorLitro,
      valorTotal: valorTotal,
      kmAnterior: 0,
      kmAtual: kmAtual,
      dataAbastecimento: DateTime.now(),
      licitacaoVinculadaId: '',
      observacoes: 'Abastecimento via Requisição Digital PIN ${requisicao.pinCodigo}',
      anexoUrl: '',
      anexoNome: '',
      user: dummyUser,
    );
  }

  Future<void> saveVeiculo({
    String? id,
    required String placa,
    required String modelo,
    required String categoria,
    required String combustivelTipo,
    required String secretariaLotacao,
    required String entidadeId,
    required String entidadeNome,
    required double quilometragemAtual,
    required bool ativo,
    required int anoModelo,
    required UserProfile user,
  }) async {
    final isNew = id == null;
    final docRef = isNew
        ? _firestore.collection('frota_veiculos').doc()
        : _firestore.collection('frota_veiculos').doc(id);

    final payload = <String, dynamic>{
      'placa': placa.trim().toUpperCase(),
      'modelo': modelo.trim(),
      'categoria': categoria.trim(),
      'combustivelTipo': combustivelTipo.trim(),
      'secretariaLotacao': secretariaLotacao.trim(),
      'entidadeId': entidadeId.trim(),
      'entidadeNome': entidadeNome.trim(),
      'quilometragemAtual': quilometragemAtual,
      'ativo': ativo,
      'anoModelo': anoModelo,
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
      modulo: 'Frota & Combustível',
      acao: isNew ? 'CREATE' : 'UPDATE',
      registroId: docRef.id,
      resumo:
          '${isNew ? "Cadastro" : "Edição"} de veículo ${modelo.trim()} (${placa.trim().toUpperCase()})',
      user: user,
    );
  }

  Future<void> saveAbastecimento({
    String? id,
    required String veiculoId,
    required String veiculoPlaca,
    required String veiculoModelo,
    required String motoristaNome,
    required String motoristaCpf,
    required String postoNome,
    required String postoCnpj,
    required String combustivelTipo,
    required double litros,
    required double valorLitro,
    required double valorTotal,
    required double kmAnterior,
    required double kmAtual,
    required DateTime? dataAbastecimento,
    required String licitacaoVinculadaId,
    required String observacoes,
    required String anexoUrl,
    required String anexoNome,
    required UserProfile user,
  }) async {
    final isNew = id == null;
    final docRef = isNew
        ? _firestore.collection('frota_abastecimentos').doc()
        : _firestore.collection('frota_abastecimentos').doc(id);

    final payload = <String, dynamic>{
      'veiculoId': veiculoId.trim(),
      'veiculoPlaca': veiculoPlaca.trim().toUpperCase(),
      'veiculoModelo': veiculoModelo.trim(),
      'motoristaNome': motoristaNome.trim(),
      'motoristaCpf': motoristaCpf.trim(),
      'postoNome': postoNome.trim(),
      'postoCnpj': postoCnpj.trim(),
      'combustivelTipo': combustivelTipo.trim(),
      'litros': litros,
      'valorLitro': valorLitro,
      'valorTotal': valorTotal,
      'kmAnterior': kmAnterior,
      'kmAtual': kmAtual,
      'dataAbastecimento': dataAbastecimento != null ? Timestamp.fromDate(dataAbastecimento) : null,
      'licitacaoVinculadaId': licitacaoVinculadaId.trim(),
      'observacoes': observacoes.trim(),
      'anexoUrl': anexoUrl.trim(),
      'anexoNome': anexoNome.trim(),
    };

    if (isNew) {
      payload['createdByUid'] = user.uid;
      payload['createdByName'] = user.name;
      payload['createdAt'] = FieldValue.serverTimestamp();
      await docRef.set(payload);
    } else {
      await docRef.update(payload);
    }

    // Atualiza a quilometragem atual do veículo no documento do veículo
    if (veiculoId.isNotEmpty && kmAtual > 0) {
      await _firestore.collection('frota_veiculos').doc(veiculoId).update({
        'quilometragemAtual': kmAtual,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    await _logAuditoria(
      modulo: 'Frota & Combustível',
      acao: isNew ? 'CREATE' : 'UPDATE',
      registroId: docRef.id,
      resumo:
          'Abastecimento de ${litros.toStringAsFixed(1)}L (${veiculoPlaca.trim().toUpperCase()}) no valor de R\$ ${valorTotal.toStringAsFixed(2)}',
      user: user,
    );
  }

  Future<void> deleteVeiculo({
    required Veiculo veiculo,
    required UserProfile user,
  }) async {
    await _firestore.collection('frota_veiculos').doc(veiculo.id).delete();
    await _logAuditoria(
      modulo: 'Frota & Combustível',
      acao: 'DELETE',
      registroId: veiculo.id,
      resumo: 'Exclusão do veículo ${veiculo.modelo} (${veiculo.placa})',
      user: user,
    );
  }

  Future<void> deleteAbastecimento({
    required Abastecimento abastecimento,
    required UserProfile user,
  }) async {
    await _firestore.collection('frota_abastecimentos').doc(abastecimento.id).delete();
    await _logAuditoria(
      modulo: 'Frota & Combustível',
      acao: 'DELETE',
      registroId: abastecimento.id,
      resumo: 'Exclusão do registro de abastecimento (${abastecimento.veiculoPlaca})',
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
