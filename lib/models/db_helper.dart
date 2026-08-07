import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'usuario.dart';
import 'producto.dart';

class DBHelper {
  static final DBHelper _instance = DBHelper._internal();
  factory DBHelper() => _instance;
  DBHelper._internal();

  Database? _db;
  bool _useMemoryFallback = false;

  // Fallback en memoria, misma "forma" que las tablas SQL
  final List<Map<String, dynamic>> _memoryUsuarios = [];
  int _memoryAutoId = 1;

  final List<Map<String, dynamic>> _memoryProductos = [];
  int _memoryProductoAutoId = 1;
  bool _memoryProductosSeeded = false;

  final List<Map<String, dynamic>> _memoryDeseos = [];
  int _memoryDeseoAutoId = 1;

  Future<Database?> get database async {
    if (_useMemoryFallback) {
      _seedMemoryProductosSiHaceFalta();
      return null;
    }
    if (_db != null) return _db;
    try {
      _db = await _initDB();
      return _db;
    } catch (e) {
      _useMemoryFallback = true;
      _seedMemoryProductosSiHaceFalta();
      return null;
    }
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'comparly_app.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE usuarios(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT UNIQUE,
            password TEXT,
            nombreCompleto TEXT,
            correo TEXT,
            celular TEXT,
            rol TEXT,
            direccion TEXT,
            zona TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE productos(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            nombre TEXT,
            tipo TEXT,
            imagenUrl TEXT,
            tienda TEXT,
            direccion TEXT,
            precio REAL,
            condicion TEXT,
            vendedorUsername TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE deseos(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT,
            productoId INTEGER,
            UNIQUE(username, productoId)
          )
        ''');
        await _seedProductosDefaultSQL(db);
      },
    );
  }

  //  Seed de los 3 productos por defecto 

  List<Map<String, dynamic>> _productosDefault() {
    return [
      {
        'nombre': 'iPhone 14',
        'tipo': 'Telefono',
        'imagenUrl':
            'https://images.unsplash.com/photo-1663499482523-1c0c1bae4ce1?w=500',
        'tienda': 'TechStore RD',
        'direccion': 'Av. Winston Churchill, Santo Domingo',
        'precio': 32000.0,
        'condicion': 'A',
        'vendedorUsername': 'sistema',
      },
      {
        'nombre': 'MacBook Air M2',
        'tipo': 'Laptop',
        'imagenUrl':
            'https://images.unsplash.com/photo-1517336714731-489689fd1ca8?w=500',
        'tienda': 'ComputStore',
        'direccion': 'Av. 27 de Febrero, Santo Domingo',
        'precio': 55000.0,
        'condicion': 'A',
        'vendedorUsername': 'sistema',
      },
      {
        'nombre': 'iPad 10ma Gen',
        'tipo': 'Tablet',
        'imagenUrl':
            'https://images.unsplash.com/photo-1544244015-0df4b3ffc6b0?w=500',
        'tienda': 'MobileWorld',
        'direccion': 'Plaza Central, Santiago',
        'precio': 21000.0,
        'condicion': 'B',
        'vendedorUsername': 'sistema',
      },
    ];
  }

  Future<void> _seedProductosDefaultSQL(Database db) async {
    for (final p in _productosDefault()) {
      await db.insert('productos', p);
    }
  }

  void _seedMemoryProductosSiHaceFalta() {
    if (_memoryProductosSeeded) return;
    _memoryProductosSeeded = true;
    for (final p in _productosDefault()) {
      final map = Map<String, dynamic>.from(p);
      map['id'] = _memoryProductoAutoId++;
      _memoryProductos.add(map);
    }
  }

  // Usuarios 

  Future<bool> insertUsuario(Usuario usuario) async {
    final db = await database;

    if (db == null) {
      final existe = _memoryUsuarios.any((u) => u['username'] == usuario.username);
      if (existe) return false;
      final map = usuario.toMap();
      map['id'] = _memoryAutoId++;
      _memoryUsuarios.add(map);
      return true;
    }

    try {
      await db.insert(
        'usuarios',
        usuario.toMap()..remove('id'),
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<Usuario?> getUsuarioByUsername(String username) async {
    final db = await database;

    if (db == null) {
      final match = _memoryUsuarios.where((u) => u['username'] == username);
      if (match.isEmpty) return null;
      return Usuario.fromMap(match.first);
    }

    final result = await db.query(
      'usuarios',
      where: 'username = ?',
      whereArgs: [username],
    );

    if (result.isEmpty) return null;
    return Usuario.fromMap(result.first);
  }

  Future<Usuario?> validarLogin(String username, String password) async {
    final usuario = await getUsuarioByUsername(username);
    if (usuario == null) return null;
    if (usuario.password != password) return null;
    return usuario;
  }

  //Productos (CRUD)

  Future<int> insertProducto(Producto producto) async {
    final db = await database;

    if (db == null) {
      final map = producto.toMap();
      map['id'] = _memoryProductoAutoId++;
      _memoryProductos.add(map);
      return map['id'] as int;
    }

    return db.insert('productos', producto.toMap()..remove('id'));
  }

  Future<List<Producto>> getProductos({String? query}) async {
    final db = await database;

    if (db == null) {
      var lista = _memoryProductos;
      if (query != null && query.trim().isNotEmpty) {
        final q = query.trim().toLowerCase();
        lista = lista
            .where((p) => (p['nombre'] as String).toLowerCase().contains(q))
            .toList();
      }
      return lista.map((m) => Producto.fromMap(m)).toList();
    }

    final result = (query != null && query.trim().isNotEmpty)
        ? await db.query(
            'productos',
            where: 'nombre LIKE ?',
            whereArgs: ['%${query.trim()}%'],
          )
        : await db.query('productos');

    return result.map((m) => Producto.fromMap(m)).toList();
  }

  Future<bool> updateProducto(Producto producto) async {
    final db = await database;

    if (db == null) {
      final index = _memoryProductos.indexWhere((p) => p['id'] == producto.id);
      if (index == -1) return false;
      _memoryProductos[index] = producto.toMap();
      return true;
    }

    final filas = await db.update(
      'productos',
      producto.toMap(),
      where: 'id = ?',
      whereArgs: [producto.id],
    );
    return filas > 0;
  }

  Future<bool> deleteProducto(int id) async {
    final db = await database;

    if (db == null) {
      _memoryProductos.removeWhere((p) => p['id'] == id);
      _memoryDeseos.removeWhere((d) => d['productoId'] == id);
      return true;
    }

    await db.delete('deseos', where: 'productoId = ?', whereArgs: [id]);
    final filas = await db.delete('productos', where: 'id = ?', whereArgs: [id]);
    return filas > 0;
  }

  // Lista de deseos 

  Future<bool> addDeseo(String username, int productoId) async {
    final db = await database;

    if (db == null) {
      final existe = _memoryDeseos.any(
          (d) => d['username'] == username && d['productoId'] == productoId);
      if (existe) return false;
      _memoryDeseos.add({
        'id': _memoryDeseoAutoId++,
        'username': username,
        'productoId': productoId,
      });
      return true;
    }

    try {
      await db.insert('deseos', {'username': username, 'productoId': productoId},
          conflictAlgorithm: ConflictAlgorithm.abort);
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> removeDeseo(String username, int productoId) async {
    final db = await database;

    if (db == null) {
      _memoryDeseos.removeWhere(
          (d) => d['username'] == username && d['productoId'] == productoId);
      return;
    }

    await db.delete(
      'deseos',
      where: 'username = ? AND productoId = ?',
      whereArgs: [username, productoId],
    );
  }

  Future<bool> esDeseo(String username, int productoId) async {
    final db = await database;

    if (db == null) {
      return _memoryDeseos.any(
          (d) => d['username'] == username && d['productoId'] == productoId);
    }

    final result = await db.query(
      'deseos',
      where: 'username = ? AND productoId = ?',
      whereArgs: [username, productoId],
    );
    return result.isNotEmpty;
  }

  Future<List<Producto>> getDeseosDeUsuario(String username) async {
    final db = await database;

    if (db == null) {
      final ids = _memoryDeseos
          .where((d) => d['username'] == username)
          .map((d) => d['productoId'])
          .toSet();
      return _memoryProductos
          .where((p) => ids.contains(p['id']))
          .map((m) => Producto.fromMap(m))
          .toList();
    }

    final result = await db.rawQuery('''
      SELECT productos.* FROM productos
      INNER JOIN deseos ON productos.id = deseos.productoId
      WHERE deseos.username = ?
    ''', [username]);

    return result.map((m) => Producto.fromMap(m)).toList();
  }
}