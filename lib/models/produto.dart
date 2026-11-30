class Produto {
  final int? id;
  final String nome;
  final String categoria;
  final String tipoItem; // 'produto' ou 'servico'
  final double precoCusto;
  final double precoVenda;
  final int quantidadeStock;
  final int stockMinimo;
  final bool ativo;

  Produto({
    this.id,
    required this.nome,
    required this.categoria,
    required this.tipoItem,
    required this.precoCusto,
    required this.precoVenda,
    required this.quantidadeStock,
    required this.stockMinimo,
    this.ativo = true,
  });

  bool get isServico => tipoItem == 'servico';

  bool get isStockBaixo => !isServico && quantidadeStock <= stockMinimo;

  double get margemUnitaria => precoVenda - precoCusto;

  double get percentualMargem {
    if (precoVenda <= 0) return 0;
    return ((precoVenda - precoCusto) / precoVenda) * 100;
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nome': nome,
      'categoria': categoria,
      'tipo_item': tipoItem,
      'preco_custo': precoCusto,
      'preco_venda': precoVenda,
      'quantidade_stock': quantidadeStock,
      'stock_minimo': stockMinimo,
      'ativo': ativo ? 1 : 0,
    };
  }

  factory Produto.fromMap(Map<String, dynamic> map) {
    return Produto(
      id: map['id'] as int?,
      nome: map['nome'] as String,
      categoria: map['categoria'] as String,
      tipoItem: map['tipo_item'] as String,
      precoCusto: (map['preco_custo'] as num).toDouble(),
      precoVenda: (map['preco_venda'] as num).toDouble(),
      quantidadeStock: map['quantidade_stock'] as int,
      stockMinimo: map['stock_minimo'] as int,
      ativo: (map['ativo'] as int) == 1,
    );
  }
}