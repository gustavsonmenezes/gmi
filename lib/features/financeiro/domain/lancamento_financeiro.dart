import 'package:cloud_firestore/cloud_firestore.dart';

class LancamentoTipo {
  static const List<String> all = [
    'Receita Arrecadada',
    'Receita Prevista',
    'Dotação Inicial',
    'Crédito Adicional / Suplementação',
    'Reserva Orçamentária',
  ];
}

class LancamentoCategoria {
  static const List<String> all = [
    'Transferências Constitucionais (FPM, ICMS, FUNDEB)',
    'Impostos e Taxas Municipais (IPTU, ISS, ITBI)',
    'Receitas Próprias / Serviços',
    'Convênios e Repasses Federais/Estaduais',
    'Despesa Orçamentária Fixada',
  ];
}

class LancamentoFinanceiro {
  const LancamentoFinanceiro({
    required this.id,
    required this.codigoConta,
    required this.descricao,
    required this.ano,
    required this.tipo,
    required this.categoria,
    required this.entidadeId,
    required this.entidadeNome,
    required this.valorPrevisto,
    required this.valorRealizado,
    required this.dataLancamento,
    required this.fonteRecurso,
    required this.observacoes,
    required this.createdByUid,
    required this.createdByName,
    required this.createdAt,
    required this.updatedByUid,
    required this.updatedByName,
    required this.updatedAt,
  });

  final String id;
  final String codigoConta;
  final String descricao;
  final int ano;
  final String tipo;
  final String categoria;
  final String entidadeId;
  final String entidadeNome;
  final double valorPrevisto;
  final double valorRealizado;
  final DateTime? dataLancamento;
  final String fonteRecurso;
  final String observacoes;
  final String createdByUid;
  final String createdByName;
  final DateTime? createdAt;
  final String updatedByUid;
  final String updatedByName;
  final DateTime? updatedAt;

  double get diferenca => valorRealizado - valorPrevisto;

  factory LancamentoFinanceiro.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return LancamentoFinanceiro(
      id: doc.id,
      codigoConta: (data['codigoConta'] as String?) ?? '',
      descricao: (data['descricao'] as String?) ?? '',
      ano: (data['ano'] as num?)?.toInt() ?? DateTime.now().year,
      tipo: (data['tipo'] as String?) ?? LancamentoTipo.all.first,
      categoria: (data['categoria'] as String?) ?? LancamentoCategoria.all.first,
      entidadeId: (data['entidadeId'] as String?) ?? '',
      entidadeNome: (data['entidadeNome'] as String?) ?? '',
      valorPrevisto: (data['valorPrevisto'] as num?)?.toDouble() ?? 0,
      valorRealizado: (data['valorRealizado'] as num?)?.toDouble() ?? 0,
      dataLancamento: (data['dataLancamento'] as Timestamp?)?.toDate(),
      fonteRecurso: (data['fonteRecurso'] as String?) ?? '',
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
      'codigoConta': codigoConta,
      'descricao': descricao,
      'ano': ano,
      'tipo': tipo,
      'categoria': categoria,
      'entidadeId': entidadeId,
      'entidadeNome': entidadeNome,
      'valorPrevisto': valorPrevisto,
      'valorRealizado': valorRealizado,
      'dataLancamento': dataLancamento != null ? Timestamp.fromDate(dataLancamento!) : null,
      'fonteRecurso': fonteRecurso,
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
