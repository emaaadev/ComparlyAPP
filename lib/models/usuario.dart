class Usuario {
  final int? id;
  final String username;
  final String password;
  final String nombreCompleto;
  final String correo;
  final String celular;
  final String rol; // 'Usuario' o 'Vendedor'
  final String? direccion; // solo Vendedor
  final String? zona; // solo Vendedor

  Usuario({
    this.id,
    required this.username,
    required this.password,
    required this.nombreCompleto,
    required this.correo,
    required this.celular,
    required this.rol,
    this.direccion,
    this.zona,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'password': password,
      'nombreCompleto': nombreCompleto,
      'correo': correo,
      'celular': celular,
      'rol': rol,
      'direccion': direccion,
      'zona': zona,
    };
  }

  factory Usuario.fromMap(Map<String, dynamic> map) {
    return Usuario(
      id: map['id'] as int?,
      username: map['username'] as String,
      password: map['password'] as String,
      nombreCompleto: map['nombreCompleto'] as String,
      correo: map['correo'] as String,
      celular: map['celular'] as String,
      rol: map['rol'] as String,
      direccion: map['direccion'] as String?,
      zona: map['zona'] as String?,
    );
  }
}