import 'package:cloud_firestore/cloud_firestore.dart';

class RequisicaoStatus {
  static const String pendente = 'PENDENTE';
  static const String utilizado = 'UTILIZADO';
  static const String cancelado = 'CANCELADO';
  static const String expirado = 'EXPIRADO';
}

class RequisicaoAbastecimento {
  const RequisicaoAbastecimento({
    required this.id,
    required this.pinCodigo,
    required this.veiculoId,
    required this.veiculoPlaca,
    required this.veiculoModelo,
    required this.secretariaLotacao,
    required this.motoristaNome,
    required this.motoristaCpf,
    required this.combustivelTipo,
    required this.cotaMaximaLitros,
    required this.validadeData,
    required this.status,
    required this.litrosAbastecidos,
    required this.valorTotal,
    required this.postoNome,
    required this.dataUtilizacao,
    required this.createdByUid,
    required this.createdByName,
    required this.createdAt,
  });

  final String id;
  final String pinCodigo; // PIN curto de 6 dígitos (ex: 841923)
  final String veiculoId;
  final String veiculoPlaca;
  final String veiculoModelo;
  final String secretariaLotacao;
  final String motoristaNome;
  final String motoristaCpf;
  final String combustivelTipo;
  final double cotaMaximaLitros;
  final DateTime validadeData;
  final String status;
  final double litrosAbastecidos;
  final double valorTotal;
  final String postoNome;
  final DateTime? dataUtilizacao;
  final String createdByUid;
  final String createdByName;
  final DateTime? createdAt;

  bool get isPendente =>
      status == RequisicaoStatus.pendente &&
      validadeData.isAfter(DateTime.now().subtract(const Duration(minutes: 5)));

  bool get isExpirado =>
      status == RequisicaoStatus.pendente &&
      validadeData.isBefore(DateTime.now().subtract(const Duration(minutes: 5)));

  bool get isUtilizado => status == RequisicaoStatus.utilizado;

  factory RequisicaoAbastecimento.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return RequisicaoAbastecimento(
      id: doc.id,
      pinCodigo: (data['pinCodigo'] as String?) ?? '',
      veiculoId: (data['veiculoId'] as String?) ?? '',
      veiculoPlaca: (data['veiculoPlaca'] as String?) ?? '',
      veiculoModelo: (data['veiculoModelo'] as String?) ?? '',
      secretariaLotacao: (data['secretariaLotacao'] as String?) ?? '',
      motoristaNome: (data['motoristaNome'] as String?) ?? '',
      motoristaCpf: (data['motoristaCpf'] as String?) ?? '',
      combustivelTipo: (data['combustivelTipo'] as String?) ?? '',
      cotaMaximaLitros: (data['cotaMaximaLitros'] as num?)?.toDouble() ?? 50.0,
      validadeData: (data['validadeData'] as Timestamp?)?.toDate() ?? DateTime.now().add(const Duration(hours: 24)),
      status: (data['status'] as String?) ?? RequisicaoStatus.pendente,
      litrosAbastecidos: (data['litrosAbastecidos'] as num?)?.toDouble() ?? 0.0,
      valorTotal: (data['valorTotal'] as num?)?.toDouble() ?? 0.0,
      postoNome: (data['postoNome'] as String?) ?? '',
      dataUtilizacao: (data['dataUtilizacao'] as Timestamp?)?.toDate(),
      createdByUid: (data['createdByUid'] as String?) ?? '',
      createdByName: (data['createdByName'] as String?) ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'pinCodigo': pinCodigo,
      'veiculoId': veiculoId,
      'veiculoPlaca': veiculoPlaca,
      'veiculoModelo': veiculoModelo,
      'secretariaLotacao': secretariaLotacao,
      'motoristaNome': motoristaNome,
      'motoristaCpf': motoristaCpf,
      'combustivelTipo': combustivelTipo,
      'cotaMaximaLitros': cotaMaximaLitros,
      'validadeData': Timestamp.fromDate(validadeData),
      'status': status,
      'litrosAbastecidos': litrosAbastecidos,
      'valorTotal': valorTotal,
      'postoNome': postoNome,
      'dataUtilizacao': dataUtilizacao != null ? Timestamp.fromDate(dataUtilizacao!) : null,
      'createdByUid': createdByUid,
      'createdByName': createdByName,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
    };
  }
}
