class Movimento {
  final int? id;
  final String codigoRecibo;
  final String tipo; // 'venda' ou 'despesa'
  final String descricao;
  final String? clienteNome;
  final int? produtoId;
  final int quantidade;
  final double valorTotal;
  final String canalPagamento; // Dinheiro, M-Pesa, e-Mola, POS/Cartão, Transferência BIM/BCI
  final String estadoPagamento; // 'pago' ou 'pendente'
  final String dataRegisto;
  final String? dataVencimento;

  Movimento({
    this.id,
    required this.codigoRecibo,
    required this.tipo,
    required this.descricao,
    this.clienteNome,
    this.produtoId,
    this.quantidade = 0,
    required this.valorTotal,
    required this.canalPagamento,
    required this.estadoPagamento,
    required this.dataRegisto,
    this.dataVencimento,
  });

  bool get isVenda => tipo == 'venda';
  bool get isPago => estadoPagamento == 'pago';

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'codigo_recibo': codigoRecibo,
      'tipo': tipo,
      'descricao': descricao,
      'cliente_nome': clienteNome,
      'produto_id': produtoId,
      'quantidade': quantidade,
      'valor_total': valorTotal,
      'canal_pagamento': canalPagamento,
      'estado_pagamento': estadoPagamento,
      'data_registo': dataRegisto,
      'data_vencimento': dataVencimento,
    };
  }

  factory Movimento.fromMap(Map<String, dynamic> map) {
    return Movimento(
      id: map['id'] as int?,
      codigoRecibo: map['codigo_recibo'] as String,
      tipo: map['tipo'] as String,
      descricao: map['descricao'] as String,
      clienteNome: map['cliente_nome'] as String?,
      produtoId: map['produto_id'] as int?,
      quantidade: (map['quantidade'] as int?) ?? 0,
      valorTotal: (map['valor_total'] as num).toDouble(),
      canalPagamento: map['canal_pagamento'] as String,
      estadoPagamento: map['estado_pagamento'] as String,
      dataRegisto: map['data_registo'] as String,
      dataVencimento: map['data_vencimento'] as String?,
    );
  }
}