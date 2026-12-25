class CndRegularidade {
  const CndRegularidade({
    this.cndFederalValidade,
    this.cndFgtsValidade,
    this.cndtTrabalhistaValidade,
    this.cndEstadualMunicipalValidade,
  });

  final DateTime? cndFederalValidade;
  final DateTime? cndFgtsValidade;
  final DateTime? cndtTrabalhistaValidade;
  final DateTime? cndEstadualMunicipalValidade;

  bool get isFederalValida =>
      cndFederalValidade != null &&
      cndFederalValidade!.isAfter(
        DateTime.now().subtract(const Duration(days: 1)),
      );

  bool get isFgtsValido =>
      cndFgtsValidade != null &&
      cndFgtsValidade!.isAfter(
        DateTime.now().subtract(const Duration(days: 1)),
      );

  bool get isTrabalhistaValida =>
      cndtTrabalhistaValidade != null &&
      cndtTrabalhistaValidade!.isAfter(
        DateTime.now().subtract(const Duration(days: 1)),
      );

  bool get isEstadualValida =>
      cndEstadualMunicipalValidade != null &&
      cndEstadualMunicipalValidade!.isAfter(
        DateTime.now().subtract(const Duration(days: 1)),
      );

  bool get isTotalmenteRegular =>
      isFederalValida &&
      isFgtsValido &&
      isTrabalhistaValida &&
      isEstadualValida;

  factory CndRegularidade.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const CndRegularidade();
    return CndRegularidade(
      cndFederalValidade: map['cndFederalValidade'] != null
          ? DateTime.tryParse(map['cndFederalValidade'].toString())
          : null,
      cndFgtsValidade: map['cndFgtsValidade'] != null
          ? DateTime.tryParse(map['cndFgtsValidade'].toString())
          : null,
      cndtTrabalhistaValidade: map['cndtTrabalhistaValidade'] != null
          ? DateTime.tryParse(map['cndtTrabalhistaValidade'].toString())
          : null,
      cndEstadualMunicipalValidade: map['cndEstadualMunicipalValidade'] != null
          ? DateTime.tryParse(map['cndEstadualMunicipalValidade'].toString())
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'cndFederalValidade': cndFederalValidade?.toIso8601String(),
      'cndFgtsValidade': cndFgtsValidade?.toIso8601String(),
      'cndtTrabalhistaValidade': cndtTrabalhistaValidade?.toIso8601String(),
      'cndEstadualMunicipalValidade': cndEstadualMunicipalValidade?.toIso8601String(),
    };
  }
}
