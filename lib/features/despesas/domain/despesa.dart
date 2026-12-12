import 'package:cloud_firestore/cloud_firestore.dart';

class DespesaElemento {
  static const List<String> all = [
    '3.3.90.30 - Material de Consumo',
    '3.3.90.39 - Outros Serviços de Terceiros - Pessoa Jurídica',
    '3.3.90.36 - Outros Serviços de Terceiros - Pessoa Física',
    '4.4.90.52 - Equipamentos e Material Permanente',
    '3.1.90.11 - Vencimentos e Vantagens Fixas - Pessoal Civil',
    '3.3.90.40 - Serviços de Tecnologia da Informação',
    '4.4.90.51 - Obras e Instalações',
    '3.3.90.92 - Despesas de Exercícios Anteriores',
  ];
}

class DespesaStatus {
  static const List<String> all = [
    'Empenhado',
    'Liquidado',
    'Pago',
    'Anulado',
  ];
}

class DespesaCategoria {
  static const List<String> all = [
    'Ordinário',
    'Estimativo',
    'Global',
  ];
}

class Despesa {
  const Despesa({
    required this.id,
    required this.numeroEmpenho,
    required this.ano,
    required this.entidadeId,
    required this.entidadeNome,
    required this.licitacaoId,
    required this.licitacaoNumeroProcesso,
    required this.elementoDespesa,
    required this.categoria,
    required this.status,
    required this.fornecedorNome,
    required this.fornecedorCnpjCpf,
    required this.valorEmpenhado,
    required this.valorLiquidado,
    required this.valorPago,
    required this.dataEmissao,
    required this.dataVencimento,
    required this.descricaoHist,
    required this.centroDeCusto,
    required this.anexoUrl,
    required this.anexoNome,
    required this.createdByUid,
    required this.createdByName,
    required this.createdAt,
    required this.updatedByUid,
    required this.updatedByName,
    required this.updatedAt,
  });

  final String id;
  final String numeroEmpenho;
  final int ano;
  final String entidadeId;
  final String entidadeNome;
  final String licitacaoId;
  final String licitacaoNumeroProcesso;
  final String elementoDespesa;
  final String categoria;
  final String status;
  final String fornecedorNome;
  final String fornecedorCnpjCpf;
  final double valorEmpenhado;
  final double valorLiquidado;
  final double valorPago;
  final DateTime? dataEmissao;
  final DateTime? dataVencimento;
  final String descricaoHist;
  final String centroDeCusto;
  final String anexoUrl;
  final String anexoNome;
  final String createdByUid;
  final String createdByName;
  final DateTime? createdAt;
  final String updatedByUid;
  final String updatedByName;
  final DateTime? updatedAt;

  double get saldoAPagar => valorEmpenhado - valorPago;

  bool get isPagoTotalmente => status == 'Pago' || (valorEmpenhado > 0 && valorPago >= valorEmpenhado);

  factory Despesa.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return Despesa(
      id: doc.id,
      numeroEmpenho: (data['numeroEmpenho'] as String?) ?? '',
      ano: (data['ano'] as num?)?.toInt() ?? DateTime.now().year,
      entidadeId: (data['entidadeId'] as String?) ?? '',
      entidadeNome: (data['entidadeNome'] as String?) ?? '',
      licitacaoId: (data['licitacaoId'] as String?) ?? '',
      licitacaoNumeroProcesso: (data['licitacaoNumeroProcesso'] as String?) ?? '',
      elementoDespesa: (data['elementoDespesa'] as String?) ?? DespesaElemento.all.first,
      categoria: (data['categoria'] as String?) ?? DespesaCategoria.all.first,
      status: (data['status'] as String?) ?? DespesaStatus.all.first,
      fornecedorNome: (data['fornecedorNome'] as String?) ?? '',
      fornecedorCnpjCpf: (data['fornecedorCnpjCpf'] as String?) ?? '',
      valorEmpenhado: (data['valorEmpenhado'] as num?)?.toDouble() ?? 0,
      valorLiquidado: (data['valorLiquidado'] as num?)?.toDouble() ?? 0,
      valorPago: (data['valorPago'] as num?)?.toDouble() ?? 0,
      dataEmissao: (data['dataEmissao'] as Timestamp?)?.toDate(),
      dataVencimento: (data['dataVencimento'] as Timestamp?)?.toDate(),
      descricaoHist: (data['descricaoHist'] as String?) ?? '',
      centroDeCusto: (data['centroDeCusto'] as String?) ?? '',
      anexoUrl: (data['anexoUrl'] as String?) ?? '',
      anexoNome: (data['anexoNome'] as String?) ?? '',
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
      'numeroEmpenho': numeroEmpenho,
      'ano': ano,
      'entidadeId': entidadeId,
      'entidadeNome': entidadeNome,
      'licitacaoId': licitacaoId,
      'licitacaoNumeroProcesso': licitacaoNumeroProcesso,
      'elementoDespesa': elementoDespesa,
      'categoria': categoria,
      'status': status,
      'fornecedorNome': fornecedorNome,
      'fornecedorCnpjCpf': fornecedorCnpjCpf,
      'valorEmpenhado': valorEmpenhado,
      'valorLiquidado': valorLiquidado,
      'valorPago': valorPago,
      'dataEmissao': dataEmissao != null ? Timestamp.fromDate(dataEmissao!) : null,
      'dataVencimento': dataVencimento != null ? Timestamp.fromDate(dataVencimento!) : null,
      'descricaoHist': descricaoHist,
      'centroDeCusto': centroDeCusto,
      'anexoUrl': anexoUrl,
      'anexoNome': anexoNome,
      'createdByUid': createdByUid,
      'createdByName': createdByName,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'updatedByUid': updatedByUid,
      'updatedByName': updatedByName,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
