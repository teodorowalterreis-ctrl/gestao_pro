import 'package:flutter/material.dart';
import '../models/auditoria_fecho.dart';
import '../models/movimento.dart';
import '../repositories/gestao_repository.dart';
import '../utils/formatters.dart';

class CaixaCreditoScreen extends StatefulWidget {
  final VoidCallback onDadosAlterados;

  const CaixaCreditoScreen({
    super.key,
    required this.onDadosAlterados,
  });

  @override
  State<CaixaCreditoScreen> createState() => CaixaCreditoScreenState();
}

class CaixaCreditoScreenState extends State<CaixaCreditoScreen> {
  final GestaoRepository _repo = GestaoRepository();
  bool _carregando = true;
  Map<String, double> _saldosPorCanal = {};
  List<Movimento> _creditosPendentes = [];
  List<AuditoriaFecho> _auditorias = [];

  @override
  void initState() {
    super.initState();
    carregarDados();
  }

  Future<void> carregarDados() async {
    setState(() => _carregando = true);
    final saldos = await _repo.obterSaldoPorCanal();
    final creditos = await _repo.listarCreditosPendentes();
    final auditorias = await _repo.listarAuditorias();
    if (!mounted) return;
    setState(() {
      _saldosPorCanal = saldos;
      _creditosPendentes = creditos;
      _auditorias = auditorias;
      _carregando = false;
    });
  }

  Future<void> _dialogoConferirCanal(String canal, double valorSistema) async {
    final contadoCtrl = TextEditingController(
      text: valorSistema.toStringAsFixed(2),
    );
    final obsCtrl = TextEditingController();

    final salvou = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reconciliar — $canal'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Valor no sistema: ${AppFormatters.formatMT(valorSistema)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: contadoCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Valor contado / verificado (MT)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: obsCtrl,
              decoration: const InputDecoration(
                labelText: 'Observação (opcional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Registar Conferência'),
          ),
        ],
      ),
    );

    if (salvou == true) {
      final valorContado =
          double.tryParse(contadoCtrl.text.replaceAll(',', '.').trim()) ??
              valorSistema;
      final diferenca = valorContado - valorSistema;

      await _repo.registarAuditoriaFecho(
        AuditoriaFecho(
          dataFecho: DateTime.now().toIso8601String(),
          canalPagamento: canal,
          valorSistema: valorSistema,
          valorContado: valorContado,
          diferenca: diferenca,
          observacao: obsCtrl.text.trim().isEmpty ? null : obsCtrl.text.trim(),
        ),
      );

      await carregarDados();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Conferência de $canal registada. Diferença: ${AppFormatters.formatMT(diferenca)}',
          ),
          backgroundColor: diferenca == 0
              ? const Color(0xFF2E7D32)
              : const Color(0xFFE65100),
        ),
      );
    }
  }

  Future<void> _liquidarCredito(Movimento mov) async {
    if (mov.id == null) return;
    String canalEscolhido = mov.canalPagamento;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: const Text('Liquidar Cobrança'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cliente: ${mov.clienteNome ?? 'Cliente'}'),
              Text('Referência: ${mov.codigoRecibo}'),
              const SizedBox(height: 6),
              Text(
                'Valor a receber: ${AppFormatters.formatMT(mov.valorTotal)}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const SizedBox(height: 12),
              const Text('Canal de recebimento:'),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: canalEscolhido,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                items: GestaoRepository.canaisPagamento
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => canalEscolhido = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirmar Recebimento'),
            ),
          ],
        ),
      ),
    );

    if (confirmar == true) {
      await _repo.liquidarCredito(mov.id!, canalEscolhido);
      await carregarDados();
      widget.onDadosAlterados();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Recebimento de ${mov.codigoRecibo} confirmado via $canalEscolhido.',
          ),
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
              'Reconciliação & Cobranças',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
            ),
            Text(
              'Conferência por Canal & Contas a Receber',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
      ),
      body: _carregando
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: carregarDados,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'Saldo Líquido por Canal (Entradas - Saídas)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  ...GestaoRepository.canaisPagamento.map((canal) {
                    final valor = _saldosPorCanal[canal] ?? 0.0;
                    final cor = AppFormatters.canalColor(canal);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: cor.withOpacity(0.14),
                          child: Icon(AppFormatters.canalIcon(canal), color: cor),
                        ),
                        title: Text(
                          canal,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          AppFormatters.formatMT(valor),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: valor >= 0
                                ? const Color(0xFF1B5E20)
                                : const Color(0xFFC62828),
                          ),
                        ),
                        trailing: OutlinedButton(
                          onPressed: () => _dialogoConferirCanal(canal, valor),
                          child: const Text('Conferir'),
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 20),
                  const Text(
                    'Cobranças Pendentes (Vendas a Crédito)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  if (_creditosPendentes.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(18),
                        child: Text('Sem cobranças pendentes neste momento.'),
                      ),
                    )
                  else
                    ..._creditosPendentes.map((m) => Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            title: Text(
                              '${m.clienteNome ?? 'Cliente'} • ${m.descricao}',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '${m.codigoRecibo} • Vencimento: ${m.dataVencimento != null ? AppFormatters.formatDate(m.dataVencimento!) : 'A combinar'}',
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  AppFormatters.formatMT(m.valorTotal),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFE65100),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                InkWell(
                                  onTap: () => _liquidarCredito(m),
                                  child: const Text(
                                    'Liquidar',
                                    style: TextStyle(
                                      color: Color(0xFF1565C0),
                                      fontWeight: FontWeight.bold,
                                      decoration: TextDecoration.underline,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )),

                  if (_auditorias.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Text(
                      'Histórico de Conferências Registadas',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    ..._auditorias.map((a) {
                      final semDiferenca = a.diferenca == 0;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: Icon(
                            semDiferenca
                                ? Icons.check_circle_rounded
                                : Icons.warning_amber_rounded,
                            color: semDiferenca
                                ? const Color(0xFF2E7D32)
                                : const Color(0xFFE65100),
                          ),
                          title: Text(
                            '${a.canalPagamento} • ${AppFormatters.formatDateTime(a.dataFecho)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                          subtitle: Text(
                            'Sistema: ${AppFormatters.formatMT(a.valorSistema)} | Contado: ${AppFormatters.formatMT(a.valorContado)}${a.observacao != null ? '\nObs.: ${a.observacao}' : ''}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Text(
                            'Dif.: ${AppFormatters.formatMT(a.diferenca)}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                              color: semDiferenca
                                  ? const Color(0xFF2E7D32)
                                  : const Color(0xFFC62828),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
    );
  }
}