import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/db_helper.dart';
import '../models/producto.dart';
import '../models/usuario.dart';
import '../theme/theme_provider.dart';
import 'login_view.dart';
import 'product_form_view.dart';
import 'wishlist_view.dart';

class HomeView extends StatefulWidget {
  final String username;
  const HomeView({super.key, required this.username});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final _dbHelper = DBHelper();
  final _searchCtrl = TextEditingController();

  Usuario? _usuario;
  List<Producto> _productos = [];
  bool _cargando = true;

  bool get _esVendedor => _usuario?.rol == 'Vendedor';

  @override
  void initState() {
    super.initState();
    _cargarTodo();
  }

  Future<void> _cargarTodo({String? query}) async {
    setState(() => _cargando = true);
    final usuario = _usuario ?? await _dbHelper.getUsuarioByUsername(widget.username);
    final productos = await _dbHelper.getProductos(query: query);
    setState(() {
      _usuario = usuario;
      _productos = productos;
      _cargando = false;
    });
  }

  Future<void> _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('sesion_username');
    if (context.mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginView()),
      );
    }
  }

  Future<void> _irAAgregar() async {
    final creado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ProductFormView(vendedorUsername: widget.username),
      ),
    );
    if (creado == true) _cargarTodo(query: _searchCtrl.text);
  }

  Future<void> _irAEditar(Producto producto) async {
    final editado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ProductFormView(
          vendedorUsername: widget.username,
          producto: producto,
        ),
      ),
    );
    if (editado == true) _cargarTodo(query: _searchCtrl.text);
  }

  Future<void> _eliminar(Producto producto) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar producto'),
        content: Text('¿Seguro que quieres eliminar "${producto.nombre}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar == true) {
      await _dbHelper.deleteProducto(producto.id!);
      _cargarTodo(query: _searchCtrl.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('ComparlyApp'),
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite_border),
            tooltip: 'Lista de deseos',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => WishlistView(username: widget.username),
                ),
              );
            },
          ),
          Row(
            children: [
              Icon(
                themeProvider.isDarkMode ? Icons.dark_mode : Icons.light_mode,
                size: 20,
              ),
              Switch(
                value: themeProvider.isDarkMode,
                onChanged: (valor) => themeProvider.toggleModoOscuro(valor),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _logout(context),
          ),
        ],
      ),
      floatingActionButton: _esVendedor
          ? FloatingActionButton.extended(
              onPressed: _irAAgregar,
              icon: const Icon(Icons.add),
              label: const Text('Agregar producto'),
            )
          : null,
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Buscar producto...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (v) => _cargarTodo(query: v),
                  ),
                ),
                Expanded(
                  child: _productos.isEmpty
                      ? const Center(child: Text('No hay productos'))
                      : ListView.builder(
                          itemCount: _productos.length,
                          itemBuilder: (context, i) {
                            final p = _productos[i];
                            final esDueno = p.vendedorUsername == widget.username;
                            return Card(
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              child: ListTile(
                                leading: p.imagenUrl != null
                                    ? Image.network(p.imagenUrl!,
                                        width: 56, height: 56, fit: BoxFit.cover)
                                    : const Icon(Icons.devices, size: 40),
                                title: Text(p.nombre),
                                subtitle: Text(
                                    '${p.tipo} • RD\$${p.precio.toStringAsFixed(0)} • ${Producto.condicionTexto(p.condicion)}\n${p.tienda} — ${p.direccion}'),
                                isThreeLine: true,
                                trailing: _esVendedor && esDueno
                                    ? Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            icon: const Icon(Icons.edit),
                                            onPressed: () => _irAEditar(p),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete),
                                            onPressed: () => _eliminar(p),
                                          ),
                                        ],
                                      )
                                    : IconButton(
                                        icon: const Icon(
                                            Icons.favorite_border),
                                        onPressed: () async {
                                          await _dbHelper.addDeseo(
                                              widget.username, p.id!);
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(const SnackBar(
                                                    content: Text(
                                                        'Agregado a deseos')));
                                          }
                                        },
                                      ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}