import 'package:cloud_firestore/cloud_firestore.dart';

class ServidorVinculo {
  static const List<String> all = [
    'Efetivo',
    'Comissionado',
    'Contratado / Temporário',
    'Estagiário',
    'Agente Político / Eletivo',
  ];
}

class ServidorStatus {
  static const List<String> all = [
    'Ativo',
    'Licença',
    'Aposentado',
    'Desligado',
  ];
}

class Servidor {
  const Servidor({
    required this.id,
    required this.matricula,
    required this.nome,
    required this.cpf,
    required this.cargo,
    required this.vinculo,
    required this.status,
    required this.entidadeId,
    required this.entidadeNome,
    required this.secretariaLotacao,
    required this.remuneracaoBase,
    required this.dataAdmissao,
    required this.dataDesligamento,
    required this.emailContato,
    required this.telefoneContato,
    required this.observacoes,
    required this.createdByUid,
    required this.createdByName,
    required this.createdAt,
    required this.updatedByUid,
    required this.updatedByName,
    required this.updatedAt,
  });

  final String id;
  final String matricula;
  final String nome;
  final String cpf;
  final String cargo;
  final String vinculo;
  final String status;
  final String entidadeId;
  final String entidadeNome;
  final String secretariaLotacao;
  final double remuneracaoBase;
  final DateTime? dataAdmissao;
  final DateTime? dataDesligamento;
  final String emailContato;
  final String telefoneContato;
  final String observacoes;
  final String createdByUid;
  final String createdByName;
  final DateTime? createdAt;
  final String updatedByUid;
  final String updatedByName;
  final DateTime? updatedAt;

  bool get isAtivo => status == 'Ativo';

  factory Servidor.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return Servidor(
      id: doc.id,
      matricula: (data['matricula'] as String?) ?? '',
      nome: (data['nome'] as String?) ?? '',
      cpf: (data['cpf'] as String?) ?? '',
      cargo: (data['cargo'] as String?) ?? '',
      vinculo: (data['vinculo'] as String?) ?? ServidorVinculo.all.first,
      status: (data['status'] as String?) ?? ServidorStatus.all.first,
      entidadeId: (data['entidadeId'] as String?) ?? '',
      entidadeNome: (data['entidadeNome'] as String?) ?? '',
      secretariaLotacao: (data['secretariaLotacao'] as String?) ?? '',
      remuneracaoBase: (data['remuneracaoBase'] as num?)?.toDouble() ?? 0,
      dataAdmissao: (data['dataAdmissao'] as Timestamp?)?.toDate(),
      dataDesligamento: (data['dataDesligamento'] as Timestamp?)?.toDate(),
      emailContato: (data['emailContato'] as String?) ?? '',
      telefoneContato: (data['telefoneContato'] as String?) ?? '',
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
      'matricula': matricula,
      'nome': nome,
      'cpf': cpf,
      'cargo': cargo,
      'vinculo': vinculo,
      'status': status,
      'entidadeId': entidadeId,
      'entidadeNome': entidadeNome,
      'secretariaLotacao': secretariaLotacao,
      'remuneracaoBase': remuneracaoBase,
      'dataAdmissao': dataAdmissao != null ? Timestamp.fromDate(dataAdmissao!) : null,
      'dataDesligamento': dataDesligamento != null ? Timestamp.fromDate(dataDesligamento!) : null,
      'emailContato': emailContato,
      'telefoneContato': telefoneContato,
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
