class UserModel {
  final String id;
  final String email;
  final String shopName;
  final String shopAddress;
  final String phone;
  final String pin; // Lockscreen PIN
  final DateTime createdAt;
  
  // Customization fields
  final String? logoBase64;
  final String? receiptHeader;
  final String? receiptFooter;
  final String? waTemplate;

  UserModel({
    required this.id,
    required this.email,
    required this.shopName,
    required this.shopAddress,
    required this.phone,
    this.pin = "", 
    required this.createdAt,
    this.logoBase64,
    this.receiptHeader,
    this.receiptFooter,
    this.waTemplate,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email,
      'shopName': shopName,
      'shopAddress': shopAddress,
      'phone': phone,
      'pin': pin,
      'createdAt': createdAt.toIso8601String(),
      'logoBase64': logoBase64,
      'receiptHeader': receiptHeader,
      'receiptFooter': receiptFooter,
      'waTemplate': waTemplate,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] ?? '',
      email: map['email'] ?? '',
      shopName: map['shopName'] ?? '',
      shopAddress: map['shopAddress'] ?? '',
      phone: map['phone'] ?? '',
      pin: map['pin'] ?? '',
      createdAt: map['createdAt'] != null 
          ? DateTime.parse(map['createdAt']) 
          : DateTime.now(),
      logoBase64: map['logoBase64'],
      receiptHeader: map['receiptHeader'],
      receiptFooter: map['receiptFooter'],
      waTemplate: map['waTemplate'],
    );
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? shopName,
    String? shopAddress,
    String? phone,
    String? pin,
    DateTime? createdAt,
    String? logoBase64,
    String? receiptHeader,
    String? receiptFooter,
    String? waTemplate,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      shopName: shopName ?? this.shopName,
      shopAddress: shopAddress ?? this.shopAddress,
      phone: phone ?? this.phone,
      pin: pin ?? this.pin,
      createdAt: createdAt ?? this.createdAt,
      logoBase64: logoBase64 ?? this.logoBase64,
      receiptHeader: receiptHeader ?? this.receiptHeader,
      receiptFooter: receiptFooter ?? this.receiptFooter,
      waTemplate: waTemplate ?? this.waTemplate,
    );
  }
}
