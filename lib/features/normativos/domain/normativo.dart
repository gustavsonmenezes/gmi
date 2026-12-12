import 'package:cloud_firestore/cloud_firestore.dart';

class NormativoTipo {
  static const List<String> all = [
    'Lei Ordinária',
    'Lei Complementar',
    'Decreto Municipal',
    'Portaria',
    'Convênio / Acordo',
    'Resolução',
    'Instrução Normativa',
  ];
}

class NormativoStatus {
  static const List<String> all = [
    'Em Vigor',
    'Revogado',
    'Alterado',
    'Suspenso',
    'Em Tramitação',
  ];
}

class Normativo {
  const Normativo({
    required this.id,
    required this.numero,
    required this.ano,
    required this.tipo,
    required this.status,
    required this.entidadeId,
    required this.entidadeNome,
    required this.ementa,
    required this.dataPublicacao,
    required this.dataVigor,
    required this.autor,
    required this.anexoUrl,
    required this.anexoNome,
    required this.observacoes,
    required this.createdByUid,
    required this.createdByName,
    required this.createdAt,
    required this.updatedByUid,
    required this.updatedByName,
    required this.updatedAt,
  });

  final String id;
  final String numero;
  final int ano;
  final String tipo;
  final String status;
  final String entidadeId;
  final String entidadeNome;
  final String ementa;
  final DateTime? dataPublicacao;
  final DateTime? dataVigor;
  final String autor;
  final String anexoUrl;
  final String anexoNome;
  final String observacoes;
  final String createdByUid;
  final String createdByName;
  final DateTime? createdAt;
  final String updatedByUid;
  final String updatedByName;
  final DateTime? updatedAt;

  bool get isEmVigor => status == 'Em Vigor';

  factory Normativo.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return Normativo(
      id: doc.id,
      numero: (data['numero'] as String?) ?? '',
      ano: (data['ano'] as num?)?.toInt() ?? DateTime.now().year,
      tipo: (data['tipo'] as String?) ?? NormativoTipo.all.first,
      status: (data['status'] as String?) ?? NormativoStatus.all.first,
      entidadeId: (data['entidadeId'] as String?) ?? '',
      entidadeNome: (data['entidadeNome'] as String?) ?? '',
      ementa: (data['ementa'] as String?) ?? '',
      dataPublicacao: (data['dataPublicacao'] as Timestamp?)?.toDate(),
      dataVigor: (data['dataVigor'] as Timestamp?)?.toDate(),
      autor: (data['autor'] as String?) ?? '',
      anexoUrl: (data['anexoUrl'] as String?) ?? '',
      anexoNome: (data['anexoNome'] as String?) ?? '',
      observacoes: (data['observacoes'] as String?) ?? '',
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
      'numero': numero,
      'ano': ano,
      'tipo': tipo,
      'status': status,
      'entidadeId': entidadeId,
      'entidadeNome': entidadeNome,
      'ementa': ementa,
      'dataPublicacao': dataPublicacao != null ? Timestamp.fromDate(dataPublicacao!) : null,
      'dataVigor': dataVigor != null ? Timestamp.fromDate(dataVigor!) : null,
      'autor': autor,
      'anexoUrl': anexoUrl,
      'anexoNome': anexoNome,
      'observacoes': observacoes,
      'createdByUid': createdByUid,
      'createdByName': createdByName,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'updatedByUid': updatedByUid,
      'updatedByName': updatedByName,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
