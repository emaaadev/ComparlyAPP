import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'usuario.dart';
import 'producto.dart';

class DBHelper {
  static final DBHelper _instance = DBHelper._internal();
  factory DBHelper() => _instance;
  DBHelper._internal();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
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

        // Tabla de productos con TODAS las columnas requeridas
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
            vendedorUsername TEXT,
            espacio TEXT,
            color TEXT,
            telefonoVendedor TEXT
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

  List<Map<String, dynamic>> _productosDefault() {
    return [
      {
        'nombre': 'iPhone 14',
        'tipo': 'Telefono',
        'imagenUrl': 'https://images.unsplash.com/photo-1663499482523-1c0c1bae4ce1?w=500',
        'tienda': 'TechStore RD',
        'direccion': 'Av. Winston Churchill, Santo Domingo',
        'precio': 32000.0,
        'condicion': 'A',
        'vendedorUsername': 'sistema',
        'espacio': '128 GB',
        'color': 'Midnight',
        'telefonoVendedor': '809-555-1234',
      },
      {
        'nombre': 'MacBook Air M2',
        'tipo': 'Laptop',
        'imagenUrl': 'https://images.unsplash.com/photo-1517336714731-489689fd1ca8?w=500',
        'tienda': 'ComputStore',
        'direccion': 'Av. 27 de Febrero, Santo Domingo',
        'precio': 55000.0,
        'condicion': 'A',
        'vendedorUsername': 'sistema',
        'espacio': '256 GB SSD',
        'color': 'Starlight',
        'telefonoVendedor': '809-555-5678',
      },
      {
        'nombre': 'iPad 10ma Gen',
        'tipo': 'Tablet',
        'imagenUrl': 'https://images.unsplash.com/photo-1544244015-0df4b3ffc6b0?w=500',
        'tienda': 'MobileWorld',
        'direccion': 'Plaza Central, Santiago',
        'precio': 21000.0,
        'condicion': 'B',
        'vendedorUsername': 'sistema',
        'espacio': '64 GB',
        'color': 'Azul',
        'telefonoVendedor': '809-555-9012',
      },
    ];
  }

  Future<void> _seedProductosDefaultSQL(Database db) async {
    for (final p in _productosDefault()) {
      await db.insert('productos', p);
    }
  }

  // --- USUARIOS ---

  Future<bool> insertUsuario(Usuario usuario) async {
    final db = await database;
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

  // --- PRODUCTOS (CRUD) ---

  Future<int> insertProducto(Producto producto) async {
    final db = await database;
    return db.insert('productos', producto.toMap()..remove('id'));
  }

  Future<List<Producto>> getProductos({String? query}) async {
    final db = await database;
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
    await db.delete('deseos', where: 'productoId = ?', whereArgs: [id]);
    final filas = await db.delete('productos', where: 'id = ?', whereArgs: [id]);
    return filas > 0;
  }

  // --- LISTA DE DESEOS ---

  Future<bool> addDeseo(String username, int productoId) async {
    final db = await database;
    try {
      await db.insert(
        'deseos',
        {'username': username, 'productoId': productoId},
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> removeDeseo(String username, int productoId) async {
    final db = await database;
    await db.delete(
      'deseos',
      where: 'username = ? AND productoId = ?',
      whereArgs: [username, productoId],
    );
  }

  Future<bool> esDeseo(String username, int productoId) async {
    final db = await database;
    final result = await db.query(
      'deseos',
      where: 'username = ? AND productoId = ?',
      whereArgs: [username, productoId],
    );
    return result.isNotEmpty;
  }

  Future<List<Producto>> getDeseosDeUsuario(String username) async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT productos.* FROM productos
      INNER JOIN deseos ON productos.id = deseos.productoId
      WHERE deseos.username = ?
    ''', [username]);

    return result.map((m) => Producto.fromMap(m)).toList();
  }
}