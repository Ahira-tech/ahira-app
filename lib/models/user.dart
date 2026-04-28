class UserModel {
  final String name;
  final String email;

  const UserModel({required this.name, required this.email});

  factory UserModel.fromJson(Map<String, dynamic> json) =>
      UserModel(
        name: json['name']?.toString() ?? '',
        email: json['email']?.toString() ?? '',
      );

  Map<String, dynamic> toJson() => {'name': name, 'email': email};
}
