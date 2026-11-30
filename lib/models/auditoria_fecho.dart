class AuditoriaFecho {
  final int? id;
  final String dataFecho;
  final String canalPagamento;
  final double valorSistema;
  final double valorContado;
  final double diferenca;
  final String? observacao;

  AuditoriaFecho({
    this.id,
    required this.dataFecho,
    required this.canalPagamento,
    required this.valorSistema,
    required this.valorContado,
    required this.diferenca,
    this.observacao,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'data_fecho': dataFecho,
      'canal_pagamento': canalPagamento,
      'valor_sistema': valorSistema,
      'valor_contado': valorContado,
      'diferenca': diferenca,
      'observacao': observacao,
    };
  }

  factory AuditoriaFecho.fromMap(Map<String, dynamic> map) {
    return AuditoriaFecho(
      id: map['id'] as int?,
      dataFecho: map['data_fecho'] as String,
      canalPagamento: map['canal_pagamento'] as String,
      valorSistema: (map['valor_sistema'] as num).toDouble(),
      valorContado: (map['valor_contado'] as num).toDouble(),
      diferenca: (map['diferenca'] as num).toDouble(),
      observacao: map['observacao'] as String?,
    );
  }
}