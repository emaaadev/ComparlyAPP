class Producto {
  final int? id;
  final String nombre;
  final String tipo; 
  final String? imagenUrl;
  final String tienda;
  final String direccion;
  final double precio;
  final String condicion; 
  final String vendedorUsername;

  Producto({
    this.id,
    required this.nombre,
    required this.tipo,
    this.imagenUrl,
    required this.tienda,
    required this.direccion,
    required this.precio,
    required this.condicion,
    required this.vendedorUsername,
  });

  static String condicionTexto(String condicion) {
    switch (condicion) {
      case 'A':
        return 'Nuevo';
      case 'B':
        return 'Reacondicionado';
      case 'C':
        return 'Usado con rasguños';
      default:
        return condicion;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'tipo': tipo,
      'imagenUrl': imagenUrl,
      'tienda': tienda,
      'direccion': direccion,
      'precio': precio,
      'condicion': condicion,
      'vendedorUsername': vendedorUsername,
    };
  }

  factory Producto.fromMap(Map<String, dynamic> map) {
    return Producto(
      id: map['id'] as int?,
      nombre: map['nombre'] as String,
      tipo: map['tipo'] as String,
      imagenUrl: map['imagenUrl'] as String?,
      tienda: map['tienda'] as String,
      direccion: map['direccion'] as String,
      precio: (map['precio'] as num).toDouble(),
      condicion: map['condicion'] as String,
      vendedorUsername: map['vendedorUsername'] as String,
    );
  }
}