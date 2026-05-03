class EmergencyContact {
  final int id;
  final String name;
  final String phone;

  EmergencyContact({required this.id, required this.name, required this.phone});

  factory EmergencyContact.fromMap(Map<String, dynamic> map) {
    return EmergencyContact(
      id: map['contact_id'] ?? 0,
      name: (map['contact_name'] ?? 'Không tên').toString(),
      phone: (map['phone_number'] ?? '').toString(),
    );
  }
}