import 'package:flutter/material.dart';
import '../models/produto.dart';
import '../repositories/gestao_repository.dart';
import '../utils/formatters.dart';

class StockScreen extends StatefulWidget {
  final VoidCallback onDadosAlterados;

  const StockScreen({
    super.key,
    required this.onDadosAlterados,
  });

  @override
  State<StockScreen> createState() => StockScreenState();
}

class StockScreenState extends State<StockScreen> {
  final GestaoRepository _repo = GestaoRepository();
  bool _carregando = true;
  List<Produto> _produtos = [];

  @override
  void initState() {
    super.initState();
    carregarStock();
  }

  Future<void> carregarStock() async {
    setState(() => _carregando = true);
    final lista = await _repo.listarProdutos();
    if (!mounted) return;
    setState(() {
      _produtos = lista;
      _carregando = false;
    });
  }

  double get _valorTotalVendaStock {
    double total = 0;
    for (final p in _produtos) {
      if (!p.isServico) {
        total += p.precoVenda * p.quantidadeStock;
      }
    }
    return total;
  }

  int get _totalAlertasStock => _produtos.where((p) => p.isStockBaixo).length;

  Future<void> _dialogoReporStock(Produto produto) async {
    final controller = TextEditingController(text: '10');
    final adicionar = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Repor Stock — ${produto.nome}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Stock atual: ${produto.quantidadeStock} un. (Mínimo: ${produto.stockMinimo})'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Quantidade a adicionar',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final qtd = int.tryParse(controller.text.trim()) ?? 0;
              Navigator.pop(ctx, qtd);
            },
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );

    if (adicionar != null && adicionar > 0 && produto.id != null) {
      await _repo.reporStock(produto.id!, adicionar);
      await carregarStock();
      widget.onDadosAlterados();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Adicionadas $adicionar un. a ${produto.nome}.'),
          backgroundColor: const Color(0xFF2E7D32),
        ),
      );
    }
  }

  Future<void> _dialogoNovoProduto() async {
    final nomeCtrl = TextEditingController();
    final categoriaCtrl = TextEditingController(text: 'Materiais');
    final custoCtrl = TextEditingController();
    final vendaCtrl = TextEditingController();
    final stockCtrl = TextEditingController(text: '20');
    final minimoCtrl = TextEditingController(text: '5');
    String tipoItem = 'produto';

    final salvou = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: const Text('Novo Produto ou Serviço'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: tipoItem,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de Item',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'produto', child: Text('Produto Físico')),
                    DropdownMenuItem(value: 'servico', child: Text('Serviço')),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => tipoItem = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nomeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nome do item',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: categoriaCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Categoria',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: custoCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Preço de Custo (MT)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: vendaCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Preço de Venda (MT)',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (tipoItem == 'produto') ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: stockCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Quantidade Inicial',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: minimoCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Stock Mínimo de Alerta',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    if (salvou == true) {
      final nome = nomeCtrl.text.trim();
      final categoria = categoriaCtrl.text.trim().isEmpty
          ? 'Geral'
          : categoriaCtrl.text.trim();
      final custo = double.tryParse(custoCtrl.text.replaceAll(',', '.').trim()) ?? 0;
      final venda = double.tryParse(vendaCtrl.text.replaceAll(',', '.').trim()) ?? 0;
      final stock = tipoItem == 'servico'
          ? 0
          : (int.tryParse(stockCtrl.text.trim()) ?? 0);
      final minimo = tipoItem == 'servico'
          ? 0
          : (int.tryParse(minimoCtrl.text.trim()) ?? 0);

      if (nome.isEmpty || venda <= 0) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Preencha o nome e um preço de venda válido.'),
            backgroundColor: Color(0xFFC62828),
          ),
        );
        return;
      }

      await _repo.adicionarProduto(
        Produto(
          nome: nome,
          categoria: categoria,
          tipoItem: tipoItem,
          precoCusto: custo,
          precoVenda: venda,
          quantidadeStock: stock,
          stockMinimo: minimo,
        ),
      );

      await carregarStock();
      widget.onDadosAlterados();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('"$nome" adicionado ao catálogo.'),
          backgroundColor: const Color(0xFF2E7D32),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Stock & Catálogo',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
            ),
            Text(
              'Inventário, Margens e Alertas Mínimos',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton.icon(
              onPressed: _dialogoNovoProduto,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Novo Item'),
            ),
          ),
        ],
      ),
      body: _carregando
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: carregarStock,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _buildResumoChip(
                          titulo: 'Valor Potencial em Stock',
                          valor: AppFormatters.formatMT(_valorTotalVendaStock),
                          cor: const Color(0xFF0D47A1),
                          fundo: const Color(0xFFE3F2FD),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildResumoChip(
                          titulo: 'Alertas Stock Baixo',
                          valor: '$_totalAlertasStock item(ns)',
                          cor: _totalAlertasStock > 0
                              ? const Color(0xFFD84315)
                              : const Color(0xFF2E7D32),
                          fundo: _totalAlertasStock > 0
                              ? const Color(0xFFFBE9E7)
                              : const Color(0xFFE8F5E9),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ..._produtos.map((p) => _buildProdutoCard(p)),
                ],
              ),
            ),
    );
  }

  Widget _buildResumoChip({
    required String titulo,
    required String valor,
    required Color cor,
    required Color fundo,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cor.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: cor),
          ),
          const SizedBox(height: 4),
          Text(
            valor,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: cor),
          ),
        ],
      ),
    );
  }

  Widget _buildProdutoCard(Produto p) {
    final baixo = p.isStockBaixo;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: baixo
            ? const BorderSide(color: Color(0xFFFF8A65), width: 1.2)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    p.nome,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: p.isServico
                        ? const Color(0xFFEDE7F6)
                        : baixo
                            ? const Color(0xFFFBE9E7)
                            : const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    p.isServico
                        ? 'SERVIÇO'
                        : baixo
                            ? 'STOCK BAIXO'
                            : 'OK',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: p.isServico
                          ? const Color(0xFF4527A0)
                          : baixo
                              ? const Color(0xFFD84315)
                              : const Color(0xFF2E7D32),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Categoria: ${p.categoria}',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Venda: ${AppFormatters.formatMT(p.precoVenda)}',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                Text(
                  'Margem: ${AppFormatters.formatMT(p.margemUnitaria)} (${p.percentualMargem.toStringAsFixed(0)}%)',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF2E7D32),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  p.isServico
                      ? 'Sem controlo físico de unidades'
                      : 'Stock atual: ${p.quantidadeStock} un. (Mín: ${p.stockMinimo})',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: baixo ? FontWeight.bold : FontWeight.normal,
                    color: baixo ? const Color(0xFFD84315) : Colors.black87,
                  ),
                ),
                if (!p.isServico)
                  OutlinedButton.icon(
                    onPressed: () => _dialogoReporStock(p),
                    icon: const Icon(Icons.add_box_outlined, size: 16),
                    label: const Text('Repor'),
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}