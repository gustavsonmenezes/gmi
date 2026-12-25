import 'package:cloud_firestore/cloud_firestore.dart';

class Abastecimento {
  const Abastecimento({
    required this.id,
    required this.veiculoId,
    required this.veiculoPlaca,
    required this.veiculoModelo,
    required this.motoristaNome,
    required this.motoristaCpf,
    required this.postoNome,
    required this.postoCnpj,
    required this.combustivelTipo,
    required this.litros,
    required this.valorLitro,
    required this.valorTotal,
    required this.kmAnterior,
    required this.kmAtual,
    required this.dataAbastecimento,
    required this.licitacaoVinculadaId,
    required this.observacoes,
    required this.anexoUrl,
    required this.anexoNome,
    required this.createdByUid,
    required this.createdByName,
    required this.createdAt,
  });

  final String id;
  final String veiculoId;
  final String veiculoPlaca;
  final String veiculoModelo;
  final String motoristaNome;
  final String motoristaCpf;
  final String postoNome;
  final String postoCnpj;
  final String combustivelTipo;
  final double litros;
  final double valorLitro;
  final double valorTotal;
  final double kmAnterior;
  final double kmAtual;
  final DateTime? dataAbastecimento;
  final String licitacaoVinculadaId;
  final String observacoes;
  final String anexoUrl;
  final String anexoNome;
  final String createdByUid;
  final String createdByName;
  final DateTime? createdAt;

  double get kmRodados => kmAtual > kmAnterior ? kmAtual - kmAnterior : 0.0;

  double get mediaKmLiter => (kmRodados > 0 && litros > 0) ? kmRodados / litros : 0.0;

  bool get isSuspeitoConsumo => mediaKmLiter > 0 && mediaKmLiter < 4.5;

  factory Abastecimento.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return Abastecimento(
      id: doc.id,
      veiculoId: (data['veiculoId'] as String?) ?? '',
      veiculoPlaca: (data['veiculoPlaca'] as String?) ?? '',
      veiculoModelo: (data['veiculoModelo'] as String?) ?? '',
      motoristaNome: (data['motoristaNome'] as String?) ?? '',
      motoristaCpf: (data['motoristaCpf'] as String?) ?? '',
      postoNome: (data['postoNome'] as String?) ?? '',
      postoCnpj: (data['postoCnpj'] as String?) ?? '',
      combustivelTipo: (data['combustivelTipo'] as String?) ?? '',
      litros: (data['litros'] as num?)?.toDouble() ?? 0,
      valorLitro: (data['valorLitro'] as num?)?.toDouble() ?? 0,
      valorTotal: (data['valorTotal'] as num?)?.toDouble() ?? 0,
      kmAnterior: (data['kmAnterior'] as num?)?.toDouble() ?? 0,
      kmAtual: (data['kmAtual'] as num?)?.toDouble() ?? 0,
      dataAbastecimento: (data['dataAbastecimento'] as Timestamp?)?.toDate(),
      licitacaoVinculadaId: (data['licitacaoVinculadaId'] as String?) ?? '',
      observacoes: (data['observacoes'] as String?) ?? '',
      anexoUrl: (data['anexoUrl'] as String?) ?? '',
      anexoNome: (data['anexoNome'] as String?) ?? '',
      createdByUid: (data['createdByUid'] as String?) ?? '',
      createdByName: (data['createdByName'] as String?) ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'veiculoId': veiculoId,
      'veiculoPlaca': veiculoPlaca,
      'veiculoModelo': veiculoModelo,
      'motoristaNome': motoristaNome,
      'motoristaCpf': motoristaCpf,
      'postoNome': postoNome,
      'postoCnpj': postoCnpj,
      'combustivelTipo': combustivelTipo,
      'litros': litros,
      'valorLitro': valorLitro,
      'valorTotal': valorTotal,
      'kmAnterior': kmAnterior,
      'kmAtual': kmAtual,
      'dataAbastecimento': dataAbastecimento != null ? Timestamp.fromDate(dataAbastecimento!) : null,
      'licitacaoVinculadaId': licitacaoVinculadaId,
      'observacoes': observacoes,
      'anexoUrl': anexoUrl,
      'anexoNome': anexoNome,
      'createdByUid': createdByUid,
      'createdByName': createdByName,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
    };
  }
}
