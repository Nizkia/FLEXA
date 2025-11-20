class UserModel {
  final String userId;
  final String name;
  final String email;
  final List<String> role;
  final String address;
  final String phone;
  final String location;

  UserModel({
    required this.userId,
    required this.name,
    required this.email,
    required this.role,
    required this.address,
    required this.phone,
    required this.location,
  });

  Map<String, dynamic> toMap() {
    return {
      'UserID': userId,
      'UName': name,
      'UEmail': email,
      'URole': role,
      'UAddress': address,
      'UPhoneNo': phone,
      'ULoc': location,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      userId: map['UserID'] ?? '',
      name: map['UName'] ?? '',
      email: map['UEmail'] ?? '',
      role: map['URole'] ?? '',
      address: map['UAddress'] ?? '',
      phone: map['UPhoneNo'] ?? '',
      location: map['ULoc'] ?? '',
    );
  }
}
