import 'dart:math';
import '../database/db_helper.dart';
import '../models/auditoria_fecho.dart';
import '../models/movimento.dart';
import '../models/produto.dart';

class ResumoFinanceiro {
  final double vendasPagas;
  final double despesasPagas;
  final double saldoLiquido;
  final double totalAReceber;
  final int totalMovimentos;
  final int alertasStock;
  final int creditosPendentes;

  ResumoFinanceiro({
    required this.vendasPagas,
    required this.despesasPagas,
    required this.saldoLiquido,
    required this.totalAReceber,
    required this.totalMovimentos,
    required this.alertasStock,
    required this.creditosPendentes,
  });
}

class GestaoRepository {
  final DBHelper _dbHelper = DBHelper.instance;

  static const List<String> canaisPagamento = [
    'Dinheiro',
    'M-Pesa',
    'e-Mola',
    'POS/Cartão',
    'Transferência BIM/BCI',
  ];

  Future<List<Produto>> listarProdutos() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'produtos',
      where: 'ativo = ?',
      whereArgs: [1],
      orderBy: 'nome ASC',
    );
    return maps.map((m) => Produto.fromMap(m)).toList();
  }

  Future<int> adicionarProduto(Produto produto) async {
    final db = await _dbHelper.database;
    return await db.insert('produtos', produto.toMap());
  }

  Future<void> reporStock(int produtoId, int quantidadeAdicionar) async {
    if (quantidadeAdicionar <= 0) return;
    final db = await _dbHelper.database;
    await db.rawUpdate(
      '''
      UPDATE produtos
      SET quantidade_stock = quantidade_stock + ?
      WHERE id = ? AND tipo_item = 'produto'
      ''',
      [quantidadeAdicionar, produtoId],
    );
  }

  Future<List<Movimento>> listarMovimentos() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'movimentos',
      orderBy: 'id DESC',
    );
    return maps.map((m) => Movimento.fromMap(m)).toList();
  }

  Future<List<Movimento>> listarCreditosPendentes() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'movimentos',
      where: "tipo = 'venda' AND estado_pagamento = 'pendente'",
      orderBy: 'id DESC',
    );
    return maps.map((m) => Movimento.fromMap(m)).toList();
  }

  String gerarCodigoRecibo({required bool isVenda}) {
    final prefixo = isVenda ? 'REC' : 'DSP';
    final sufixo = 1050 + Random().nextInt(8900);
    return '$prefixo-$sufixo';
  }

  Future<Movimento> registarVenda({
    required Produto item,
    required int quantidade,
    required String canalPagamento,
    required bool aCredito,
    String? clienteNome,
    int diasVencimento = 7,
  }) async {
    final db = await _dbHelper.database;
    final agora = DateTime.now();
    final valorTotal = item.precoVenda * quantidade;
    final estado = aCredito ? 'pendente' : 'pago';
    final vencimento = aCredito
        ? agora.add(Duration(days: diasVencimento)).toIso8601String()
        : null;

    final movimento = Movimento(
      codigoRecibo: gerarCodigoRecibo(isVenda: true),
      tipo: 'venda',
      descricao: '${quantidade}x ${item.nome}',
      clienteNome: (clienteNome == null || clienteNome.trim().isEmpty)
          ? 'Cliente Balcão'
          : clienteNome.trim(),
      produtoId: item.id,
      quantidade: quantidade,
      valorTotal: valorTotal,
      canalPagamento: canalPagamento,
      estadoPagamento: estado,
      dataRegisto: agora.toIso8601String(),
      dataVencimento: vencimento,
    );

    await db.transaction((txn) async {
      await txn.insert('movimentos', movimento.toMap());
      if (!item.isServico && item.id != null) {
        await txn.rawUpdate(
          '''
          UPDATE produtos
          SET quantidade_stock = CASE
            WHEN quantidade_stock - ? < 0 THEN 0
            ELSE quantidade_stock - ?
          END
          WHERE id = ?
          ''',
          [quantidade, quantidade, item.id],
        );
      }
    });

    return movimento;
  }

  Future<void> registarDespesa({
    required String descricao,
    required double valorTotal,
    required String canalPagamento,
  }) async {
    final db = await _dbHelper.database;
    final movimento = Movimento(
      codigoRecibo: gerarCodigoRecibo(isVenda: false),
      tipo: 'despesa',
      descricao: descricao.trim(),
      clienteNome: null,
      produtoId: null,
      quantidade: 0,
      valorTotal: valorTotal,
      canalPagamento: canalPagamento,
      estadoPagamento: 'pago',
      dataRegisto: DateTime.now().toIso8601String(),
      dataVencimento: null,
    );
    await db.insert('movimentos', movimento.toMap());
  }

  Future<void> liquidarCredito(int movimentoId, String canalRecebimento) async {
    final db = await _dbHelper.database;
    await db.update(
      'movimentos',
      {
        'estado_pagamento': 'pago',
        'canal_pagamento': canalRecebimento,
      },
      where: 'id = ?',
      whereArgs: [movimentoId],
    );
  }

  Future<ResumoFinanceiro> obterResumoFinanceiro() async {
    final produtos = await listarProdutos();
    final movimentos = await listarMovimentos();

    double vendasPagas = 0;
    double despesasPagas = 0;
    double totalAReceber = 0;
    int creditosPendentes = 0;

    for (final m in movimentos) {
      if (m.tipo == 'venda') {
        if (m.estadoPagamento == 'pago') {
          vendasPagas += m.valorTotal;
        } else {
          totalAReceber += m.valorTotal;
          creditosPendentes++;
        }
      } else if (m.tipo == 'despesa' && m.estadoPagamento == 'pago') {
        despesasPagas += m.valorTotal;
      }
    }

    final alertasStock = produtos.where((p) => p.isStockBaixo).length;

    return ResumoFinanceiro(
      vendasPagas: vendasPagas,
      despesasPagas: despesasPagas,
      saldoLiquido: vendasPagas - despesasPagas,
      totalAReceber: totalAReceber,
      totalMovimentos: movimentos.length,
      alertasStock: alertasStock,
      creditosPendentes: creditosPendentes,
    );
  }

  Future<Map<String, double>> obterSaldoPorCanal() async {
    final movimentos = await listarMovimentos();
    final Map<String, double> saldos = {
      for (final canal in canaisPagamento) canal: 0.0,
    };

    for (final m in movimentos) {
      if (m.estadoPagamento != 'pago') continue;
      final atual = saldos[m.canalPagamento] ?? 0.0;
      if (m.tipo == 'venda') {
        saldos[m.canalPagamento] = atual + m.valorTotal;
      } else if (m.tipo == 'despesa') {
        saldos[m.canalPagamento] = atual - m.valorTotal;
      }
    }

    return saldos;
  }

  Future<void> registarAuditoriaFecho(AuditoriaFecho fecho) async {
    final db = await _dbHelper.database;
    await db.insert('auditoria_fecho', fecho.toMap());
  }

  Future<List<AuditoriaFecho>> listarAuditorias() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'auditoria_fecho',
      orderBy: 'id DESC',
    );
    return maps.map((m) => AuditoriaFecho.fromMap(m)).toList();
  }

  Future<void> resetarBaseDados() async {
    await _dbHelper.resetarDadosDemonstracao();
  }
}
