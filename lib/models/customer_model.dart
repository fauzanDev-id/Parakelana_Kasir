class CustomerModel {
  final String id;
  final String name;
  final String phone;

  final DateTime createdAt;

  CustomerModel({
    required this.id,
    required this.name,
    required this.phone,

    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,

      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory CustomerModel.fromMap(Map<String, dynamic> map) {
    return CustomerModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      phone: map['phone'] ?? '',

      createdAt: map['createdAt'] != null 
          ? DateTime.parse(map['createdAt']) 
          : DateTime.now(),
    );
  }

  CustomerModel copyWith({
    String? id,
    String? name,
    String? phone,

    DateTime? createdAt,
  }) {
    return CustomerModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,

      createdAt: createdAt ?? this.createdAt,
    );
  }
}
