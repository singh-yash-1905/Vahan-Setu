class FirmModel {
  final String name;
  final String? registrationNumber;
  final String? contactPerson;
  final String? phone;
  final bool isActive;
  final int id;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final int vehicleCount;

  FirmModel({
    required this.name,
    this.registrationNumber,
    this.contactPerson,
    this.phone,
    required this.isActive,
    required this.id,
    this.createdAt,
    this.updatedAt,
    required this.vehicleCount,
  });

  factory FirmModel.fromJson(Map<String, dynamic> json) {
    return FirmModel(
      name: json['name']?.toString() ?? '',
      registrationNumber: json['registration_number']?.toString(),
      contactPerson: json['contact_person']?.toString(),
      phone: json['phone']?.toString(),
      isActive: json['is_active'] ?? true,
      id: json['id'] ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'].toString())
          : null,
      vehicleCount: json['vehicle_count'] ?? 0,
    );
  }
}
