import 'package:flutter/material.dart';
import '../models/usuario.dart';
import '../models/db_helper.dart';

const List<String> zonasRD = [
  'Distrito Nacional',
  'Santo Domingo Norte',
  'Santo Domingo Este',
  'Santo Domingo Oeste',
  'Boca Chica',
  'Azua',
  'Bahoruco',
  'Barahona',
  'Dajabón',
  'Duarte',
  'Elías Piña',
  'El Seibo',
  'Espaillat',
  'Hato Mayor',
  'Hermanas Mirabal',
  'Independencia',
  'La Altagracia',
  'La Romana',
  'La Vega',
  'María Trinidad Sánchez',
  'Monseñor Nouel',
  'Monte Cristi',
  'Monte Plata',
  'Pedernales',
  'Peravia',
  'Puerto Plata',
  'Samaná',
  'Sánchez Ramírez',
  'San Cristóbal',
  'San José de Ocoa',
  'San Juan',
  'San Pedro de Macorís',
  'Valverde',
];

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmarPasswordCtrl = TextEditingController();
  final _nombreCtrl = TextEditingController();
  final _correoCtrl = TextEditingController();
  final _celularCtrl = TextEditingController();
  final _direccionCtrl = TextEditingController();

  String _rol = 'Usuario';
  String? _zonaSeleccionada;
  final _dbHelper = DBHelper();
  bool _cargando = false;

  Future<void> _registrar() async {
    if (!_formKey.currentState!.validate()) return;

    if (_rol == 'Vendedor' && _zonaSeleccionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona una zona')),
      );
      return;
    }

    setState(() => _cargando = true);

    final nuevoUsuario = Usuario(
      username: _usernameCtrl.text.trim(),
      password: _passwordCtrl.text,
      nombreCompleto: _nombreCtrl.text.trim(),
      correo: _correoCtrl.text.trim(),
      celular: _celularCtrl.text.trim(),
      rol: _rol,
      direccion: _rol == 'Vendedor' ? _direccionCtrl.text.trim() : null,
      zona: _rol == 'Vendedor' ? _zonaSeleccionada : null,
    );

    final exito = await _dbHelper.insertUsuario(nuevoUsuario);

    setState(() => _cargando = false);

    if (!mounted) return;

    if (!exito) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ese username ya existe')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Registro exitoso, ahora inicia sesión')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Registrarse')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _usernameCtrl,
                decoration: const InputDecoration(labelText: 'Username'),
                validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Requerido' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passwordCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Contraseña'),
                validator: (v) =>
                (v == null || v.isEmpty) ? 'Requerido' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirmarPasswordCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Confirmar contraseña'),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Requerido';
                  if (v != _passwordCtrl.text) return 'Las contraseñas no coinciden';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nombreCtrl,
                decoration: const InputDecoration(labelText: 'Nombre completo'),
                validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Requerido' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _correoCtrl,
                decoration: const InputDecoration(labelText: 'Correo electrónico'),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Requerido';
                  if (!v.contains('@')) return 'Correo inválido';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _celularCtrl,
                decoration: const InputDecoration(labelText: 'Celular'),
                keyboardType: TextInputType.phone,
                validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Requerido' : null,
              ),
              const SizedBox(height: 20),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Rol', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              RadioListTile<String>(
                title: const Text('Usuario'),
                value: 'Usuario',
                groupValue: _rol,
                onChanged: (v) => setState(() => _rol = v!),
              ),
              RadioListTile<String>(
                title: const Text('Vendedor'),
                value: 'Vendedor',
                groupValue: _rol,
                onChanged: (v) => setState(() => _rol = v!),
              ),
              if (_rol == 'Vendedor') ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _direccionCtrl,
                  decoration: const InputDecoration(labelText: 'Dirección'),
                  validator: (v) {
                    if (_rol != 'Vendedor') return null;
                    return (v == null || v.trim().isEmpty) ? 'Requerido' : null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _zonaSeleccionada,
                  decoration: const InputDecoration(labelText: 'Zona'),
                  items: zonasRD
                      .map((z) => DropdownMenuItem(value: z, child: Text(z)))
                      .toList(),
                  onChanged: (v) => setState(() => _zonaSeleccionada = v),
                ),
              ],
              const SizedBox(height: 24),
              _cargando
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                onPressed: _registrar,
                child: const Text('Registrarse'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}