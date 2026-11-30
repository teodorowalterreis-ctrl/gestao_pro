import 'package:flutter/material.dart';
import '../models/movimento.dart';
import '../repositories/gestao_repository.dart';
import '../utils/formatters.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback onNavigateToOperacao;
  final VoidCallback onNavigateToStock;
  final VoidCallback onNavigateToCaixa;

  const DashboardScreen({
    super.key,
    required this.onNavigateToOperacao,
    required this.onNavigateToStock,
    required this.onNavigateToCaixa,
  });

  @override
  State<DashboardScreen> createState() => DashboardScreenState();
}

class DashboardScreenState extends State<DashboardScreen> {
  final GestaoRepository _repo = GestaoRepository();
  bool _carregando = true;
  ResumoFinanceiro? _resumo;
  List<Movimento> _movimentos = [];

  @override
  void initState() {
    super.initState();
    recarregar();
  }

  Future<void> recarregar() async {
    setState(() => _carregando = true);
    final resumo = await _repo.obterResumoFinanceiro();
    final movimentos = await _repo.listarMovimentos();
    if (!mounted) return;
    setState(() {
      _resumo = resumo;
      _movimentos = movimentos;
      _carregando = false;
    });
  }

  Future<void> _confirmarResetDemo() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restaurar Dados de Demonstração'),
        content: const Text(
          'Isto irá repor os produtos, vendas, despesas e alertas iniciais da demonstração. Deseja continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Restaurar'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      await _repo.resetarBaseDados();
      await recarregar();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Base de dados reposta para o cenário de demonstração.'),
        ),
      );
    }
  }

  void _mostrarRecibo(Movimento m) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              m.isVenda ? Icons.receipt_long_rounded : Icons.money_off_rounded,
              color: m.isVenda ? const Color(0xFF1B5E20) : const Color(0xFFB71C1C),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Comprovativo ${m.codigoRecibo}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Divider(),
            _linhaRecibo('Tipo:', m.isVenda ? 'Venda Comercial' : 'Despesa Operacional'),
            _linhaRecibo('Descrição:', m.descricao),
            if (m.clienteNome != null) _linhaRecibo('Cliente:', m.clienteNome!),
            _linhaRecibo('Canal:', m.canalPagamento),
            _linhaRecibo('Estado:', m.isPago ? 'PAGO' : 'PENDENTE (A CRÉDITO)'),
            _linhaRecibo('Data/Hora:', AppFormatters.formatDateTime(m.dataRegisto)),
            if (m.dataVencimento != null)
              _linhaRecibo('Vencimento:', AppFormatters.formatDate(m.dataVencimento!)),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'TOTAL:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Text(
                  AppFormatters.formatMT(m.valorTotal),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: m.isVenda ? const Color(0xFF1B5E20) : const Color(0xFFB71C1C),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }

  Widget _linhaRecibo(String label, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 95,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.black54,
              ),
            ),
          ),
          Expanded(
            child: Text(
              valor,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final resumo = _resumo;

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Gestão Comercial Pro',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
            ),
            Text(
              'Painel Executivo • Controlo & Reconciliação',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Restaurar dados de demonstração',
            icon: const Icon(Icons.restore_rounded),
            onPressed: _confirmarResetDemo,
          ),
        ],
      ),
      body: _carregando || resumo == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: recarregar,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Selo Offline-First SQLite
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFA5D6A7)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.verified_user_rounded,
                            color: Color(0xFF2E7D32), size: 20),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Modo Offline-First Ativo • Base SQLite Local Segura & Auditável',
                            style: TextStyle(
                              color: Color(0xFF1B5E20),
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Grelha de KPIs
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.55,
                    children: [
                      _buildKpiCard(
                        titulo: 'Vendas Recebidas',
                        valor: AppFormatters.formatMT(resumo.vendasPagas),
                        icone: Icons.trending_up_rounded,
                        cor: const Color(0xFF2E7D32),
                        fundo: const Color(0xFFF1F8E9),
                      ),
                      _buildKpiCard(
                        titulo: 'Despesas Pagas',
                        valor: AppFormatters.formatMT(resumo.despesasPagas),
                        icone: Icons.trending_down_rounded,
                        cor: const Color(0xFFC62828),
                        fundo: const Color(0xFFFFEBEE),
                      ),
                      _buildKpiCard(
                        titulo: 'Saldo Líquido',
                        valor: AppFormatters.formatMT(resumo.saldoLiquido),
                        icone: Icons.account_balance_wallet_rounded,
                        cor: const Color(0xFF0D47A1),
                        fundo: const Color(0xFFE3F2FD),
                      ),
                      _buildKpiCard(
                        titulo: 'A Receber (Crédito)',
                        valor: AppFormatters.formatMT(resumo.totalAReceber),
                        icone: Icons.schedule_rounded,
                        cor: const Color(0xFFEF6C00),
                        fundo: const Color(0xFFFFF3E0),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Alertas Operacionais
                  if (resumo.alertasStock > 0)
                    _buildAlertaBanner(
                      texto:
                          '${resumo.alertasStock} produto(s) com stock abaixo do nível mínimo.',
                      acao: 'Ver Stock',
                      cor: const Color(0xFFD84315),
                      fundo: const Color(0xFFFBE9E7),
                      icone: Icons.inventory_2_rounded,
                      onTap: widget.onNavigateToStock,
                    ),
                  if (resumo.creditosPendentes > 0) ...[
                    const SizedBox(height: 8),
                    _buildAlertaBanner(
                      texto:
                          '${resumo.creditosPendentes} venda(s) a crédito pendente(s) de liquidação.',
                      acao: 'Cobrar',
                      cor: const Color(0xFFE65100),
                      fundo: const Color(0xFFFFF3E0),
                      icone: Icons.request_quote_rounded,
                      onTap: widget.onNavigateToCaixa,
                    ),
                  ],
                  const SizedBox(height: 20),

                  // Cabeçalho da lista de movimentos
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Últimos Movimentos & Recibos',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: widget.onNavigateToOperacao,
                        icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                        label: const Text('Novo Registo'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  if (_movimentos.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text('Nenhum movimento registado ainda.'),
                        ),
                      ),
                    )
                  else
                    ..._movimentos.map((m) => _buildMovimentoTile(m)),
                ],
              ),
            ),
    );
  }

  Widget _buildKpiCard({
    required String titulo,
    required String valor,
    required IconData icone,
    required Color cor,
    required Color fundo,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cor.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icone, color: cor, size: 20),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  titulo,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: cor,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              valor,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: cor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertaBanner({
    required String texto,
    required String acao,
    required Color cor,
    required Color fundo,
    required IconData icone,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: fundo,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: cor.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(icone, color: cor, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                texto,
                style: TextStyle(
                  color: cor,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
              ),
            ),
            Text(
              acao,
              style: TextStyle(
                color: cor,
                fontWeight: FontWeight.bold,
                decoration: TextDecoration.underline,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMovimentoTile(Movimento m) {
    final corCanal = AppFormatters.canalColor(m.canalPagamento);
    final isVenda = m.isVenda;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0.8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        onTap: () => _mostrarRecibo(m),
        leading: CircleAvatar(
          backgroundColor: isVenda
              ? const Color(0xFFE8F5E9)
              : const Color(0xFFFFEBEE),
          child: Icon(
            isVenda ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
            color: isVenda ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
          ),
        ),
        title: Text(
          m.descricao,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '${m.codigoRecibo}${m.clienteNome != null ? ' • ${m.clienteNome}' : ''}',
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: corCanal.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  m.canalPagamento,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: corCanal,
                  ),
                ),
              ),
              if (!m.isPago)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'A CRÉDITO',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFE65100),
                    ),
                  ),
                ),
            ],
          ),
        ),
        trailing: Text(
          '${isVenda ? '+' : '-'} ${AppFormatters.formatMT(m.valorTotal)}',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
            color: isVenda ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
          ),
        ),
      ),
    );
  }
}