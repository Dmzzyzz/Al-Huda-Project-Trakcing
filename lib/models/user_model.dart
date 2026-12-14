class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.username,
    required this.role,
    this.cabangId,
    this.email,
    this.notarisId,
  });

  final int id;
  final String name;
  final String username;
  final String role;
  final int? cabangId;
  final String? email;
  final int? notarisId;

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: int.tryParse('${json['id']}') ?? 0,
    name: '${json['nama'] ?? ''}',
    username: '${json['username'] ?? ''}',
    role: '${json['role'] ?? ''}',
    cabangId: int.tryParse('${json['cabang_id']}'),
    email: json['email']?.toString(),
    notarisId: int.tryParse('${json['notaris_id']}'),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': name,
    'username': username,
    'role': role,
    'cabang_id': cabangId,
    'email': email,
    'notaris_id': notarisId,
  };
}
