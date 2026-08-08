import 'package:flutter/material.dart';
import '../models/db_helper.dart';
import '../models/producto.dart';

class ProductFormView extends StatefulWidget {
  final String vendedorUsername;
  final Producto? producto; // null = crear, no null = editar

  const ProductFormView({
    super.key,
    required this.vendedorUsername,
    this.producto,
  });

  @override
  State<ProductFormView> createState() => _ProductFormViewState();
}

class _ProductFormViewState extends State<ProductFormView> {
  final _formKey = GlobalKey<FormState>();
  final _dbHelper = DBHelper();

  late final TextEditingController _nombreCtrl;
  late final TextEditingController _imagenCtrl;
  late final TextEditingController _tiendaCtrl;
  late final TextEditingController _direccionCtrl;
  late final TextEditingController _precioCtrl;

  // Nuevos controladores
  late final TextEditingController _espacioCtrl;
  late final TextEditingController _colorCtrl;
  late final TextEditingController _telefonoVendedorCtrl;

  String _tipo = 'Telefono';
  String _condicion = 'A';
  bool _guardando = false;

  bool get _esEdicion => widget.producto != null;

  @override
  void initState() {
    super.initState();
    final p = widget.producto;
    _nombreCtrl = TextEditingController(text: p?.nombre ?? '');
    _imagenCtrl = TextEditingController(text: p?.imagenUrl ?? '');
    _tiendaCtrl = TextEditingController(text: p?.tienda ?? '');
    _direccionCtrl = TextEditingController(text: p?.direccion ?? '');
    _precioCtrl = TextEditingController(text: p?.precio.toString() ?? '');
    // Inicializar nuevos campos
    _espacioCtrl = TextEditingController(text: p?.espacio ?? '');
    _colorCtrl = TextEditingController(text: p?.color ?? '');
    _telefonoVendedorCtrl = TextEditingController(text: p?.telefonoVendedor ?? '');
    _tipo = p?.tipo ?? 'Telefono';
    _condicion = p?.condicion ?? 'A';
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _guardando = true);

    final producto = Producto(
      id: widget.producto?.id,
      nombre: _nombreCtrl.text.trim(),
      tipo: _tipo,
      imagenUrl: _imagenCtrl.text.trim().isEmpty ? null : _imagenCtrl.text.trim(),
      tienda: _tiendaCtrl.text.trim(),
      direccion: _direccionCtrl.text.trim(),
      precio: double.parse(_precioCtrl.text.trim()),
      condicion: _condicion,
      vendedorUsername: widget.vendedorUsername,
      espacio: _espacioCtrl.text.trim(),
      color: _colorCtrl.text.trim(),
      telefonoVendedor: _telefonoVendedorCtrl.text.trim(),
    );

    if (_esEdicion) {
      await _dbHelper.updateProducto(producto);
    } else {
      await _dbHelper.insertProducto(producto);
    }

    setState(() => _guardando = false);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_esEdicion ? 'Editar producto' : 'Agregar producto'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nombreCtrl,
                decoration: const InputDecoration(labelText: 'Nombre del producto'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _tipo,
                decoration: const InputDecoration(labelText: 'Tipo de dispositivo'),
                items: const [
                  DropdownMenuItem(value: 'Telefono', child: Text('Teléfono')),
                  DropdownMenuItem(value: 'Laptop', child: Text('Laptop')),
                  DropdownMenuItem(value: 'Tablet', child: Text('Tablet')),
                ],
                onChanged: (v) => setState(() => _tipo = v!),
              ),
              const SizedBox(height: 12),
              // Nuevos campos en el formulario
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _espacioCtrl,
                      decoration: const InputDecoration(labelText: 'Espacio (ej. 128GB)'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _colorCtrl,
                      decoration: const InputDecoration(labelText: 'Color'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _telefonoVendedorCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Teléfono de contacto'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
              ),
              const SizedBox(height: 12),
              // Fin nuevos campos
              TextFormField(
                controller: _imagenCtrl,
                decoration: const InputDecoration(
                    labelText: 'URL de imagen (opcional)'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _tiendaCtrl,
                decoration: const InputDecoration(labelText: 'Nombre de la tienda'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _direccionCtrl,
                decoration: const InputDecoration(labelText: 'Dirección'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _precioCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Precio (RD\$)'),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Requerido';
                  if (double.tryParse(v.trim()) == null) return 'Número inválido';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _condicion,
                decoration: const InputDecoration(labelText: 'Condición'),
                items: [
                  DropdownMenuItem(
                      value: 'A', child: Text('A: ${Producto.condicionTexto('A')}')),
                  DropdownMenuItem(
                      value: 'B', child: Text('B: ${Producto.condicionTexto('B')}')),
                  DropdownMenuItem(
                      value: 'C', child: Text('C: ${Producto.condicionTexto('C')}')),
                ],
                onChanged: (v) => setState(() => _condicion = v!),
              ),
              const SizedBox(height: 24),
              _guardando
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                      onPressed: _guardar,
                      child: Text(_esEdicion ? 'Guardar cambios' : 'Agregar producto'),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}