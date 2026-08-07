import 'package:flutter/material.dart';
import '../models/db_helper.dart';
import '../models/producto.dart';

class WishlistView extends StatefulWidget {
  final String username;
  const WishlistView({super.key, required this.username});

  @override
  State<WishlistView> createState() => _WishlistViewState();
}

class _WishlistViewState extends State<WishlistView> {
  final _dbHelper = DBHelper();
  List<Producto> _productos = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _cargando = true);
    final productos = await _dbHelper.getDeseosDeUsuario(widget.username);
    setState(() {
      _productos = productos;
      _cargando = false;
    });
  }

  Future<void> _quitar(Producto p) async {
    await _dbHelper.removeDeseo(widget.username, p.id!);
    _cargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mi lista de deseos')),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _productos.isEmpty
              ? const Center(child: Text('Aún no has agregado productos'))
              : ListView.builder(
                  itemCount: _productos.length,
                  itemBuilder: (context, i) {
                    final p = _productos[i];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: ListTile(
                        leading: p.imagenUrl != null
                            ? Image.network(p.imagenUrl!,
                                width: 56, height: 56, fit: BoxFit.cover)
                            : const Icon(Icons.devices, size: 40),
                        title: Text(p.nombre),
                        subtitle: Text(
                            '${p.tipo} • RD\$${p.precio.toStringAsFixed(0)} • ${Producto.condicionTexto(p.condicion)}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.favorite, color: Colors.red),
                          onPressed: () => _quitar(p),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}