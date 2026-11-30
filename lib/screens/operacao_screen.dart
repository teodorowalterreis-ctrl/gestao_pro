import 'package:flutter/material.dart';
import '../models/produto.dart';
import '../repositories/gestao_repository.dart';
import '../utils/formatters.dart';

class OperacaoScreen extends StatefulWidget {
  final VoidCallback onDadosAlterados;

  const OperacaoScreen({
    super.key,
    required this.onDadosAlterados,
  });

  @override
  State<OperacaoScreen> createState() => OperacaoScreenState();
}

class OperacaoScreenState extends State<OperacaoScreen> {
  final GestaoRepository _repo = GestaoRepository();

  int _modoIndice = 0; // 0 = Venda, 1 = Despesa
  bool _carregandoProdutos = true;
  bool _aGuardar = false;

  List<Produto> _produtos = [];
  Produto? _produtoSelecionado;
  int _quantidade = 1;
  String _canalVenda = 'M-Pesa';
  bool _aCredito = false;
  int _diasVencimento = 7;

  final TextEditingController _clienteController = TextEditingController();
  final TextEditingController _descricaoDespesaController = TextEditingController();
  final TextEditingController _valorDespesaController = TextEditingController();
  String _canalDespesa = 'Dinheiro';

  @override
  void initState() {
    super.initState();
    carregarProdutos();
  }

  @override
  void dispose() {
    _clienteController.dispose();
    _descricaoDespesaController.dispose();
    _valorDespesaController.dispose();
    super.dispose();
  }

  Future<void> carregarProdutos() async {
    setState(() => _carregandoProdutos = true);
    final lista = await _repo.listarProdutos();
    if (!mounted) return;
    setState(() {
      _produtos = lista;
      if (lista.isNotEmpty) {
        if (_produtoSelecionado == null) {
          _produtoSelecionado = lista.first;
        } else {
          final match = lista.where((p) => p.id == _produtoSelecionado!.id);
          _produtoSelecionado = match.isNotEmpty ? match.first : lista.first;
        }
      } else {
        _produtoSelecionado = null;
      }
      _carregandoProdutos = false;
    });
  }

  double get _totalVendaAtual {
    if (_produtoSelecionado == null) return 0;
    return _produtoSelecionado!.precoVenda * _quantidade;
  }

  Future<void> _guardarVenda() async {
    final item = _produtoSelecionado;
    if (item == null) return;

    if (!item.isServico && _quantidade > item.quantidadeStock) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Stock insuficiente para ${item.nome} (disponível: ${item.quantidadeStock}).',
          ),
          backgroundColor: const Color(0xFFC62828),
        ),
      );
      return;
    }

    setState(() => _aGuardar = true);
    try {
      final mov = await _repo.registarVenda(
        item: item,
        quantidade: _quantidade,
        canalPagamento: _canalVenda,
        aCredito: _aCredito,
        clienteNome: _clienteController.text,
        diasVencimento: _diasVencimento,
      );

      await carregarProdutos();
      widget.onDadosAlterados();

      if (!mounted) return;
      setState(() {
        _quantidade = 1;
        _aCredito = false;
        _clienteController.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Venda ${mov.codigoRecibo} registada (${AppFormatters.formatMT(mov.valorTotal)}).',
          ),
          backgroundColor: const Color(0xFF2E7D32),
        ),
      );
    } finally {
      if (mounted) setState(() => _aGuardar = false);
    }
  }

  Future<void> _guardarDespesa() async {
    final descricao = _descricaoDespesaController.text.trim();
    final valorLimpo = _valorDespesaController.text.replaceAll(',', '.').trim();
    final valor = double.tryParse(valorLimpo);

    if (descricao.isEmpty || valor == null || valor <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informe uma descrição e um valor válido em MT.'),
          backgroundColor: Color(0xFFC62828),
        ),
      );
      return;
    }

    setState(() => _aGuardar = true);
    try {
      await _repo.registarDespesa(
        descricao: descricao,
        valorTotal: valor,
        canalPagamento: _canalDespesa,
      );

      widget.onDadosAlterados();

      if (!mounted) return;
      _descricaoDespesaController.clear();
      _valorDespesaController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Despesa registada (${AppFormatters.formatMT(valor)}).'),
          backgroundColor: const Color(0xFF1565C0),
        ),
      );
    } finally {
      if (mounted) setState(() => _aGuardar = false);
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
              'Caixa & Operações',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
            ),
            Text(
              'Registo de Vendas, Crédito e Despesas',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<int>(
            segments: const [
              ButtonSegment<int>(
                value: 0,
                label: Text('Nova Venda'),
                icon: Icon(Icons.point_of_sale_rounded),
              ),
              ButtonSegment<int>(
                value: 1,
                label: Text('Nova Despesa'),
                icon: Icon(Icons.receipt_long_rounded),
              ),
            ],
            selected: {_modoIndice},
            onSelectionChanged: (novo) {
              setState(() => _modoIndice = novo.first);
            },
          ),
          const SizedBox(height: 18),
          if (_modoIndice == 0) _buildFormularioVenda() else _buildFormularioDespesa(),
        ],
      ),
    );
  }

  Widget _buildFormularioVenda() {
    if (_carregandoProdutos) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_produtos.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text('Nenhum produto ou serviço disponível no catálogo.'),
        ),
      );
    }

    final item = _produtoSelecionado!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Produto ou Serviço',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<Produto>(
          value: item,
          isExpanded: true,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
          items: _produtos.map((p) {
            final infoStock = p.isServico
                ? 'Serviço'
                : 'Stock: ${p.quantidadeStock}';
            return DropdownMenuItem<Produto>(
              value: p,
              child: Text(
                '${p.nome} • ${AppFormatters.formatMT(p.precoVenda)} ($infoStock)',
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: (novo) {
            if (novo != null) {
              setState(() {
                _produtoSelecionado = novo;
                _quantidade = 1;
              });
            }
          },
        ),
        const SizedBox(height: 16),

        // Quantidade
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Quantidade',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
            ),
            Text(
              item.isServico
                  ? 'Item de serviço'
                  : 'Disponível: ${item.quantidadeStock} un.',
              style: TextStyle(
                fontSize: 12.5,
                color: item.isStockBaixo ? const Color(0xFFD84315) : Colors.black54,
                fontWeight: item.isStockBaixo ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.black26),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: _quantidade > 1
                    ? () => setState(() => _quantidade--)
                    : null,
                icon: const Icon(Icons.remove_circle_outline_rounded),
              ),
              Text(
                '$_quantidade',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              IconButton(
                onPressed: () {
                  if (!item.isServico && _quantidade >= item.quantidadeStock) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Quantidade máxima em stock atingida.'),
                      ),
                    );
                    return;
                  }
                  setState(() => _quantidade++);
                },
                icon: const Icon(Icons.add_circle_outline_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Cliente
        const Text(
          'Cliente (Opcional)',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _clienteController,
          decoration: InputDecoration(
            hintText: 'Ex.: Construtora Horizonte Lda ou Cliente Balcão',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
        const SizedBox(height: 16),

        // Canal de Pagamento
        const Text(
          'Canal de Pagamento / Liquidação',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: GestaoRepository.canaisPagamento.map((canal) {
            final selecionado = _canalVenda == canal;
            final cor = AppFormatters.canalColor(canal);
            return ChoiceChip(
              label: Text(canal),
              selected: selecionado,
              selectedColor: cor.withOpacity(0.18),
              labelStyle: TextStyle(
                color: selecionado ? cor : Colors.black87,
                fontWeight: selecionado ? FontWeight.bold : FontWeight.w500,
              ),
              onSelected: (_) => setState(() => _canalVenda = canal),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),

        // Opção A Crédito
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Venda a Crédito (Pagamento Pendente)',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          subtitle: const Text(
            'Regista em "A Receber" para cobrança posterior.',
            style: TextStyle(fontSize: 12),
          ),
          value: _aCredito,
          onChanged: (val) => setState(() => _aCredito = val),
        ),

        if (_aCredito) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Text('Prazo de vencimento: '),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('7 dias'),
                selected: _diasVencimento == 7,
                onSelected: (_) => setState(() => _diasVencimento = 7),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('15 dias'),
                selected: _diasVencimento == 15,
                onSelected: (_) => setState(() => _diasVencimento = 15),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('30 dias'),
                selected: _diasVencimento == 30,
                onSelected: (_) => setState(() => _diasVencimento = 30),
              ),
            ],
          ),
        ],

        const SizedBox(height: 18),

        // Resumo do Total
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F8E9),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFA5D6A7)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TOTAL DA VENDA',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2E7D32),
                    ),
                  ),
                  Text(
                    _aCredito ? 'A Crédito ($_diasVencimento dias)' : 'Pago via $_canalVenda',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
              Text(
                AppFormatters.formatMT(_totalVendaAtual),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1B5E20),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        FilledButton.icon(
          onPressed: _aGuardar ? null : _guardarVenda,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          icon: _aGuardar
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.check_circle_outline_rounded),
          label: Text(
            _aGuardar ? 'A guardar...' : 'Confirmar & Gerar Recibo',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _buildFormularioDespesa() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Descrição da Despesa',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _descricaoDespesaController,
          decoration: InputDecoration(
            hintText: 'Ex.: Transporte de carga, energia, embalagem',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
        const SizedBox(height: 16),

        const Text(
          'Valor (MT)',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _valorDespesaController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            hintText: 'Ex.: 1500',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
        const SizedBox(height: 16),

        const Text(
          'Canal de Saída',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: GestaoRepository.canaisPagamento.map((canal) {
            final selecionado = _canalDespesa == canal;
            final cor = AppFormatters.canalColor(canal);
            return ChoiceChip(
              label: Text(canal),
              selected: selecionado,
              selectedColor: cor.withOpacity(0.18),
              labelStyle: TextStyle(
                color: selecionado ? cor : Colors.black87,
                fontWeight: selecionado ? FontWeight.bold : FontWeight.w500,
              ),
              onSelected: (_) => setState(() => _canalDespesa = canal),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),

        FilledButton.icon(
          onPressed: _aGuardar ? null : _guardarDespesa,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFC62828),
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          icon: const Icon(Icons.remove_shopping_cart_rounded),
          label: Text(
            _aGuardar ? 'A guardar...' : 'Registar Despesa',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}