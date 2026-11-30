import 'package:flutter/material.dart';
import 'screens/caixa_credito_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/operacao_screen.dart';
import 'screens/stock_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GestaoComercialProApp());
}

class GestaoComercialProApp extends StatelessWidget {
  const GestaoComercialProApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gestão Comercial Pro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF0D47A1),
        scaffoldBackgroundColor: const Color(0xFFF7F9FC),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          elevation: 0.5,
        ),
      ),
      home: const NavegacaoPrincipal(),
    );
  }
}

class NavegacaoPrincipal extends StatefulWidget {
  const NavegacaoPrincipal({super.key});

  @override
  State<NavegacaoPrincipal> createState() => _NavegacaoPrincipalState();
}

class _NavegacaoPrincipalState extends State<NavegacaoPrincipal> {
  int _indiceAtual = 0;

  final GlobalKey<DashboardScreenState> _dashboardKey =
      GlobalKey<DashboardScreenState>();
  final GlobalKey<OperacaoScreenState> _operacaoKey =
      GlobalKey<OperacaoScreenState>();
  final GlobalKey<StockScreenState> _stockKey =
      GlobalKey<StockScreenState>();
  final GlobalKey<CaixaCreditoScreenState> _caixaKey =
      GlobalKey<CaixaCreditoScreenState>();

  void _atualizarTodosModulos() {
    _dashboardKey.currentState?.recarregar();
    _operacaoKey.currentState?.carregarProdutos();
    _stockKey.currentState?.carregarStock();
    _caixaKey.currentState?.carregarDados();
  }

  void _irParaAba(int indice) {
    setState(() => _indiceAtual = indice);
    if (indice == 0) _dashboardKey.currentState?.recarregar();
    if (indice == 1) _operacaoKey.currentState?.carregarProdutos();
    if (indice == 2) _stockKey.currentState?.carregarStock();
    if (indice == 3) _caixaKey.currentState?.carregarDados();
  }

  @override
  Widget build(BuildContext context) {
    final telas = [
      DashboardScreen(
        key: _dashboardKey,
        onNavigateToOperacao: () => _irParaAba(1),
        onNavigateToStock: () => _irParaAba(2),
        onNavigateToCaixa: () => _irParaAba(3),
      ),
      OperacaoScreen(
        key: _operacaoKey,
        onDadosAlterados: _atualizarTodosModulos,
      ),
      StockScreen(
        key: _stockKey,
        onDadosAlterados: _atualizarTodosModulos,
      ),
      CaixaCreditoScreen(
        key: _caixaKey,
        onDadosAlterados: _atualizarTodosModulos,
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _indiceAtual,
        children: telas,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indiceAtual,
        onDestinationSelected: _irParaAba,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Painel',
          ),
          NavigationDestination(
            icon: Icon(Icons.point_of_sale_outlined),
            selectedIcon: Icon(Icons.point_of_sale_rounded),
            label: 'Operações',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2_rounded),
            label: 'Stock',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet_rounded),
            label: 'Caixa/Crédito',
          ),
        ],
      ),
    );
  }
}