import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'usuario.dart';

class DBHelper {
  static final DBHelper _instance = DBHelper._internal();
  factory DBHelper() => _instance;
  DBHelper._internal();

  Database? _db;
  bool _useMemoryFallback = false;

  // Fallback en memoria, misma "forma" que la tabla SQL
  final List<Map<String, dynamic>> _memoryUsuarios = [];
  int _memoryAutoId = 1;

  Future<Database?> get database async {
    if (_useMemoryFallback) return null;
    if (_db != null) return _db;
    try {
      _db = await _initDB();
      return _db;
    } catch (e) {
      // Si sqflite falla al inicializar, cae al fallback en memoria
      _useMemoryFallback = true;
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
      },
    );
  }

  Future<bool> insertUsuario(Usuario usuario) async {
    final db = await database;

    if (db == null) {
      // Fallback en memoria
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
      // Probablemente username duplicado (UNIQUE constraint)
      return false;
    }
  }

  Future<Usuario?> getUsuarioByUsername(String username) async {
    final db = await database;

    if (db == null) {
      // Fallback en memoria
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
}