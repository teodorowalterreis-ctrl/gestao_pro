import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class DBHelper {
  static final DBHelper instance = DBHelper._internal();
  static Database? _database;

  DBHelper._internal();

  static const String _dbName = 'gestao_comercial_pro.db';
  static const int _dbVersion = 1;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    if (!kIsWeb && (Platform.isMacOS || Platform.isLinux || Platform.isWindows)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE produtos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nome TEXT NOT NULL,
        categoria TEXT NOT NULL,
        tipo_item TEXT NOT NULL,
        preco_custo REAL NOT NULL,
        preco_venda REAL NOT NULL,
        quantidade_stock INTEGER NOT NULL,
        stock_minimo INTEGER NOT NULL,
        ativo INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE movimentos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        codigo_recibo TEXT NOT NULL,
        tipo TEXT NOT NULL,
        descricao TEXT NOT NULL,
        cliente_nome TEXT,
        produto_id INTEGER,
        quantidade INTEGER DEFAULT 0,
        valor_total REAL NOT NULL,
        canal_pagamento TEXT NOT NULL,
        estado_pagamento TEXT NOT NULL,
        data_registo TEXT NOT NULL,
        data_vencimento TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE auditoria_fecho (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        data_fecho TEXT NOT NULL,
        canal_pagamento TEXT NOT NULL,
        valor_sistema REAL NOT NULL,
        valor_contado REAL NOT NULL,
        diferenca REAL NOT NULL,
        observacao TEXT
      )
    ''');

    await _seedDadosIniciais(db);
  }

  Future<void> _seedDadosIniciais(Database db) async {
    final cimentoId = await db.insert('produtos', {
      'nome': 'Cimento Portland 50kg',
      'categoria': 'Materiais',
      'tipo_item': 'produto',
      'preco_custo': 460.0,
      'preco_venda': 540.0,
      'quantidade_stock': 42,
      'stock_minimo': 15,
      'ativo': 1,
    });

    await db.insert('produtos', {
      'nome': 'Tubo PVC 110mm (6m)',
      'categoria': 'Canalização',
      'tipo_item': 'produto',
      'preco_custo': 680.0,
      'preco_venda': 850.0,
      'quantidade_stock': 8,
      'stock_minimo': 10,
      'ativo': 1,
    });

    final tintaId = await db.insert('produtos', {
      'nome': 'Tinta Plástica Branca 20L',
      'categoria': 'Pintura',
      'tipo_item': 'produto',
      'preco_custo': 1850.0,
      'preco_venda': 2300.0,
      'quantidade_stock': 14,
      'stock_minimo': 5,
      'ativo': 1,
    });

    final kitId = await db.insert('produtos', {
      'nome': 'Kit Instalação Elétrica Residencial',
      'categoria': 'Elétrica',
      'tipo_item': 'produto',
      'preco_custo': 1200.0,
      'preco_venda': 1650.0,
      'quantidade_stock': 19,
      'stock_minimo': 6,
      'ativo': 1,
    });

    await db.insert('produtos', {
      'nome': 'Serviço de Manutenção & Suporte Técnico',
      'categoria': 'Serviços',
      'tipo_item': 'servico',
      'preco_custo': 0.0,
      'preco_venda': 2500.0,
      'quantidade_stock': 0,
      'stock_minimo': 0,
      'ativo': 1,
    });

    final agora = DateTime.now();
    final hojeIso = DateTime(agora.year, agora.month, agora.day, 9, 30).toIso8601String();
    final meioDiaIso = DateTime(agora.year, agora.month, agora.day, 11, 45).toIso8601String();
    final tardeIso = DateTime(agora.year, agora.month, agora.day, 14, 15).toIso8601String();
    final despesaIso = DateTime(agora.year, agora.month, agora.day, 15, 00).toIso8601String();
    final vencimentoIso = agora.add(const Duration(days: 5)).toIso8601String();

    await db.insert('movimentos', {
      'codigo_recibo': 'REC-1041',
      'tipo': 'venda',
      'descricao': '10x Cimento Portland 50kg',
      'cliente_nome': 'Construtora Horizonte Lda',
      'produto_id': cimentoId,
      'quantidade': 10,
      'valor_total': 5400.0,
      'canal_pagamento': 'Transferência BIM/BCI',
      'estado_pagamento': 'pago',
      'data_registo': hojeIso,
      'data_vencimento': null,
    });

    await db.insert('movimentos', {
      'codigo_recibo': 'REC-1042',
      'tipo': 'venda',
      'descricao': '2x Tinta Plástica Branca 20L',
      'cliente_nome': 'Cliente Balcão',
      'produto_id': tintaId,
      'quantidade': 2,
      'valor_total': 4600.0,
      'canal_pagamento': 'M-Pesa',
      'estado_pagamento': 'pago',
      'data_registo': meioDiaIso,
      'data_vencimento': null,
    });

    await db.insert('movimentos', {
      'codigo_recibo': 'REC-1043',
      'tipo': 'venda',
      'descricao': '3x Kit Instalação Elétrica Residencial',
      'cliente_nome': 'Oficina Auto Matola',
      'produto_id': kitId,
      'quantidade': 3,
      'valor_total': 4950.0,
      'canal_pagamento': 'POS/Cartão',
      'estado_pagamento': 'pendente',
      'data_registo': tardeIso,
      'data_vencimento': vencimentoIso,
    });

    await db.insert('movimentos', {
      'codigo_recibo': 'DSP-208',
      'tipo': 'despesa',
      'descricao': 'Combustível viatura de entrega',
      'cliente_nome': null,
      'produto_id': null,
      'quantidade': 0,
      'valor_total': 1200.0,
      'canal_pagamento': 'Dinheiro',
      'estado_pagamento': 'pago',
      'data_registo': despesaIso,
      'data_vencimento': null,
    });
  }

  Future<void> resetarDadosDemonstracao() async {
    final db = await database;
    await db.delete('auditoria_fecho');
    await db.delete('movimentos');
    await db.delete('produtos');
    await _seedDadosIniciais(db);
  }
}