class EmergencyContact {
  final int contactId;
  final String contactName;
  final String phoneNumber;

  EmergencyContact({
    required this.contactId,
    required this.contactName,
    required this.phoneNumber,
  });

  factory EmergencyContact.fromJson(Map<String, dynamic> json) {
    return EmergencyContact(
      contactId: json['contact_id'] ?? 0,
      contactName: (json['contact_name'] ?? 'Không tên').toString(),
      phoneNumber: (json['phone_number'] ?? '').toString(),
    );
  }

  // Giữ lại fromMap nếu cần dùng ở nơi khác
  factory EmergencyContact.fromMap(Map<String, dynamic> map) => EmergencyContact.fromJson(map);
}
