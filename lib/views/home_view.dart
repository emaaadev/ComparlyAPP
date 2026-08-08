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
  List<Producto> _productosFiltrados = [];
  bool _cargando = true;
  String _filtroCondicion = 'Todas';

  bool get _esVendedor => _usuario?.rol == 'Vendedor';

  @override
  void initState() {
    super.initState();
    _cargarTodo();
  }

  Future<void> _cargarTodo() async {
    setState(() => _cargando = true);
    _usuario = await _dbHelper.getUsuarioByUsername(widget.username);
    _productos = await _dbHelper.getProductos();
    _aplicarFiltros();
    setState(() => _cargando = false);
  }

  void _aplicarFiltros() {
    String query = _searchCtrl.text.trim().toLowerCase();

    List<Producto> temp = _productos.where((p) {
      bool coincideBusqueda = p.nombre.toLowerCase().contains(query);
      bool coincideCondicion = _filtroCondicion == 'Todas' || p.condicion == _filtroCondicion;
      return coincideBusqueda && coincideCondicion;
    }).toList();

    // Ordenar de menor a mayor precio
    temp.sort((a, b) => a.precio.compareTo(b.precio));

    setState(() {
      _productosFiltrados = temp;
    });
  }

  Future<void> _agregarADeseos(Producto p) async {
    if (p.id == null) return;
    bool agregado = await _dbHelper.addDeseo(widget.username, p.id!);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(agregado ? '${p.nombre} agregado a deseos' : 'Este producto ya está en tus deseos'),
        duration: const Duration(seconds: 2),
        backgroundColor: agregado ? Colors.green : Colors.orange,
      ),
    );
  }

  Future<void> _editarProducto(Producto p) async {
    final recargar = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductFormView(
          vendedorUsername: widget.username,
          producto: p,
        ),
      ),
    );
    if (recargar == true) _cargarTodo();
  }

  Future<void> _eliminarProducto(Producto p) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar Producto'),
        content: Text('¿Estás seguro de que deseas eliminar ${p.nombre}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmar == true && p.id != null) {
      await _dbHelper.deleteProducto(p.id!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Producto eliminado exitosamente')),
        );
      }
      _cargarTodo();
    }
  }

  Future<void> _cerrarSesion() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('sesion_username');

    if (!mounted) return;

    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginView()),
          (Route<dynamic> route) => false,
    );
  }

  void _mostrarDetallesPopUp(Producto p) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: Text(p.nombre, textAlign: TextAlign.center),
          content: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: p.imagenUrl != null && p.imagenUrl!.isNotEmpty
                        ? Image.network(
                      p.imagenUrl!,
                      height: 180,
                      width: MediaQuery.of(context).size.width,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image, size: 100, color: Colors.grey),
                    )
                        : const Icon(Icons.devices, size: 100, color: Colors.grey),
                  ),
                  const SizedBox(height: 15),
                  // Precio
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Precio:', style: TextStyle(fontWeight: FontWeight.bold)),
                      Text(
                        'RD\$${p.precio.toStringAsFixed(0)}',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  // --- VENDEDOR (Con protección para nombres largos) ---
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Vendedor:', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          p.vendedorUsername,
                          textAlign: TextAlign.right,
                          overflow: TextOverflow.ellipsis, // Si es muy largo, pone "..."
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  // ----------------------------------------------------
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Espacio:', style: TextStyle(fontWeight: FontWeight.bold)),
                      Text(p.espacio),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Color:', style: TextStyle(fontWeight: FontWeight.bold)),
                      Text(p.color),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Ubicación:', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          p.direccion,
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      children: [
                        const Text('Contactar al vendedor:', style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 5),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.phone, color: Colors.blue, size: 20),
                            const SizedBox(width: 8),
                            Text(p.telefonoVendedor, style: const TextStyle(fontSize: 18, color: Colors.blue, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ],
                    ),
                  )
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('ComparlyAPP'),
        actions: [
          Row(
            children: [
              Icon(themeProvider.isDarkMode ? Icons.dark_mode : Icons.light_mode, size: 20),
              Switch(
                value: themeProvider.isDarkMode,
                onChanged: (valor) => themeProvider.toggleModoOscuro(valor),
                activeColor: Colors.white,
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.favorite),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => WishlistView(username: widget.username)),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _cerrarSesion,
          ),
        ],
      ),
      floatingActionButton: _esVendedor
          ? FloatingActionButton.extended(
        onPressed: () async {
          final recargar = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ProductFormView(vendedorUsername: widget.username),
            ),
          );
          if (recargar == true) _cargarTodo();
        },
        icon: const Icon(Icons.add),
        label: const Text('Agregar Producto'),
      )
          : null,
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => _aplicarFiltros(),
                    decoration: InputDecoration(
                      hintText: 'Buscar modelo...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _filtroCondicion,
                      items: const [
                        DropdownMenuItem(value: 'Todas', child: Text('Todas')),
                        DropdownMenuItem(value: 'A', child: Text('Nuevo')),
                        DropdownMenuItem(value: 'B', child: Text('Reacondic.')),
                        DropdownMenuItem(value: 'C', child: Text('Rasguños')),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          setState(() => _filtroCondicion = v);
                          _aplicarFiltros();
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _productosFiltrados.isEmpty
                ? const Center(child: Text('No se encontraron dispositivos.'))
                : ListView.builder(
              itemCount: _productosFiltrados.length,
              itemBuilder: (context, i) {
                final p = _productosFiltrados[i];
                final isMejorOferta = i == 0 && _searchCtrl.text.isNotEmpty;

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: isMejorOferta ? Colors.green : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: ListTile(
                    onTap: () => _mostrarDetallesPopUp(p),
                    leading: p.imagenUrl != null
                        ? Image.network(
                      p.imagenUrl!,
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image, size: 40),
                    )
                        : const Icon(Icons.devices, size: 40),
                    title: Row(
                      children: [
                        Expanded(child: Text(p.nombre, style: const TextStyle(fontWeight: FontWeight.bold))),
                        if (isMejorOferta)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.green,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: const Text('Mejor Oferta', style: TextStyle(color: Colors.white, fontSize: 10)),
                          )
                      ],
                    ),
                    subtitle: Text('${p.tipo} • RD\$${p.precio.toStringAsFixed(0)} \nCondición: ${Producto.condicionTexto(p.condicion)}'),
                    isThreeLine: true,
                    trailing: p.vendedorUsername == widget.username
                        ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _editarProducto(p),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _eliminarProducto(p),
                        ),
                      ],
                    )
                        : IconButton(
                      icon: const Icon(Icons.favorite_border, color: Colors.red),
                      onPressed: () => _agregarADeseos(p),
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