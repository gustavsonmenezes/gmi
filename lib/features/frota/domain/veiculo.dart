import 'package:cloud_firestore/cloud_firestore.dart';

class VeiculoCategoria {
  static const List<String> all = [
    'Ambulância / Saúde',
    'Ônibus Escolar',
    'Máquina Agrícola / Trator',
    'Viatura / Segurança',
    'Caminhão / Coleta de Lixo',
    'Carro de Passeio / Serviço',
  ];
}

class CombustivelTipo {
  static const List<String> all = [
    'Diesel S10',
    'Diesel S500',
    'Gasolina Comum',
    'Gasolina Aditivada',
    'Etanol',
    'Flex (Gasolina/Etanol)',
  ];
}

class Veiculo {
  const Veiculo({
    required this.id,
    required this.placa,
    required this.modelo,
    required this.categoria,
    required this.combustivelTipo,
    required this.secretariaLotacao,
    required this.entidadeId,
    required this.entidadeNome,
    required this.quilometragemAtual,
    required this.ativo,
    required this.anoModelo,
    required this.createdByUid,
    required this.createdByName,
    required this.createdAt,
    required this.updatedByUid,
    required this.updatedByName,
    required this.updatedAt,
  });

  final String id;
  final String placa;
  final String modelo;
  final String categoria;
  final String combustivelTipo;
  final String secretariaLotacao;
  final String entidadeId;
  final String entidadeNome;
  final double quilometragemAtual;
  final bool ativo;
  final int anoModelo;
  final String createdByUid;
  final String createdByName;
  final DateTime? createdAt;
  final String updatedByUid;
  final String updatedByName;
  final DateTime? updatedAt;

  factory Veiculo.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return Veiculo(
      id: doc.id,
      placa: (data['placa'] as String?) ?? '',
      modelo: (data['modelo'] as String?) ?? '',
      categoria: (data['categoria'] as String?) ?? VeiculoCategoria.all.first,
      combustivelTipo: (data['combustivelTipo'] as String?) ?? CombustivelTipo.all.first,
      secretariaLotacao: (data['secretariaLotacao'] as String?) ?? '',
      entidadeId: (data['entidadeId'] as String?) ?? '',
      entidadeNome: (data['entidadeNome'] as String?) ?? '',
      quilometragemAtual: (data['quilometragemAtual'] as num?)?.toDouble() ?? 0,
      ativo: (data['ativo'] as bool?) ?? true,
      anoModelo: (data['anoModelo'] as num?)?.toInt() ?? DateTime.now().year,
      createdByUid: (data['createdByUid'] as String?) ?? '',
      createdByName: (data['createdByName'] as String?) ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedByUid: (data['updatedByUid'] as String?) ?? '',
      updatedByName: (data['updatedByName'] as String?) ?? '',
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'placa': placa,
      'modelo': modelo,
      'categoria': categoria,
      'combustivelTipo': combustivelTipo,
      'secretariaLotacao': secretariaLotacao,
      'entidadeId': entidadeId,
      'entidadeNome': entidadeNome,
      'quilometragemAtual': quilometragemAtual,
      'ativo': ativo,
      'anoModelo': anoModelo,
      'createdByUid': createdByUid,
      'createdByName': createdByName,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'updatedByUid': updatedByUid,
      'updatedByName': updatedByName,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
