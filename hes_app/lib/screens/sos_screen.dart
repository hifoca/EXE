import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:posthog_flutter/posthog_flutter.dart'; // 1. Import PostHog
import 'package:hes_app/models/emergency_contact.dart';
import 'package:hes_app/config/routes.dart';

class SOSScreen extends StatefulWidget {
  const SOSScreen({super.key});

  @override
  State<SOSScreen> createState() => _SOSScreenState();
}

class _SOSScreenState extends State<SOSScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  List<EmergencyContact> _contacts = [];
  bool _isLoading = true;

  final List<String> _relations = ["Bố", "Mẹ", "Anh", "Chị", "Em", "Ông", "Bà", "Người thân"];

  @override
  void initState() {
    super.initState();
    _fetchContacts();
    // 2. THEO DÕI: Người dùng mở màn hình SOS
    Posthog().capture(eventName: 'sos_screen_viewed');
  }

  // --- LOGIC HỖ TRỢ ---
  Future<int?> _getInternalUserId() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return null;
      final data = await _supabase.from('users').select('user_id').eq('uuid', user.id).maybeSingle();
      return data != null ? data['user_id'] as int : null;
    } catch (e) { return null; }
  }

  bool _isValidVNPhone(String phone) {
    return RegExp(r'^(0|\+84)(3|5|7|8|9)[0-9]{8}$').hasMatch(phone);
  }

  Future<void> _fetchContacts() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final id = await _getInternalUserId();
    if (id == null) { if (mounted) setState(() => _isLoading = false); return; }
    try {
      final res = await _supabase.from('user_emergency_contacts').select().eq('user_id', id);
      if (mounted) {
        setState(() {
          _contacts = (res as List).map<EmergencyContact>((e) => EmergencyContact.fromJson(e)).toList();
          _isLoading = false;
        });
      }
    } catch (e) { if (mounted) setState(() => _isLoading = false); }
  }

  Future<void> _makeCall(String phone, {bool isEmergencySystem = false}) async {
    final String cleanPhone = phone.trim().replaceAll(RegExp(r'\D'), '');
    final Uri uri = Uri.parse("tel:$cleanPhone");
    
    // 3. THEO DÕI: Hành động gọi điện cứu hộ
    Posthog().capture(
      eventName: isEmergencySystem ? 'sos_emergency_call' : 'sos_contact_call',
      properties: {
        'phone_number': cleanPhone,
        'label': isEmergencySystem ? 'System' : 'Personal Contact'
      },
    );

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint("Lỗi gọi điện: $e");
    }
  }

  // --- UI CHÍNH ---
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bool isTablet = size.width > 600;
    final double horizontalPadding = size.width * 0.05;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FBFC),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _fetchContacts,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(horizontalPadding, 20, horizontalPadding, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(size),
                    const SizedBox(height: 25),

                    LayoutBuilder(
                      builder: (context, constraints) {
                        double itemWidth = isTablet
                            ? (constraints.maxWidth - 24) / 3
                            : constraints.maxWidth;

                        return Wrap(
                          spacing: 12,
                          runSpacing: 10,
                          children: [
                            SizedBox(width: itemWidth, child: _buildEmergencyRow("115", "Cấp cứu y tế", Colors.red, isTablet)),
                            SizedBox(width: itemWidth, child: _buildEmergencyRow("114", "Cứu hỏa & Cứu nạn", Colors.orange, isTablet)),
                            SizedBox(width: itemWidth, child: _buildEmergencyRow("113", "An ninh trật tự", Colors.blue, isTablet)),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 35),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Danh bạ người thân",
                            style: TextStyle(
                                fontSize: isTablet ? 24 : 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.blueGrey
                            )),
                        IconButton(
                          onPressed: _showAddDialog,
                          icon: Icon(Icons.add_circle, color: Colors.cyan, size: isTablet ? 40 : 32),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),

            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              sliver: _contacts.isEmpty
                  ? SliverToBoxAdapter(child: _buildEmptyState())
                  : SliverList(
                delegate: SliverChildBuilderDelegate(
                      (context, index) => _buildContactCard(_contacts[index], size),
                  childCount: _contacts.length,
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(Size size) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Cứu hộ khẩn cấp",
                style: TextStyle(
                    fontSize: size.width > 400 ? 28 : 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.red.shade800
                ),
              ),
              const Text("Gọi trợ giúp ngay lập tức", style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
        _buildMapActionIcon(size),
      ],
    );
  }

  Widget _buildMapActionIcon(Size size) {
    return InkWell(
      onTap: () {
        // 4. THEO DÕI: Xem bản đồ bệnh viện
        Posthog().capture(eventName: 'sos_view_hospitals');
        Navigator.pushNamed(context, AppRoutes.hospitals);
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.1), blurRadius: 10, spreadRadius: 2)],
        ),
        child: const Column(
          children: [
            Icon(Icons.place_rounded, color: Colors.redAccent, size: 30),
            Text("Bệnh viện", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.redAccent)),
          ],
        ),
      ),
    );
  }

  Widget _buildEmergencyRow(String number, String label, Color color, bool isTablet) {
    return Container(
      height: 70,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [BoxShadow(color: color.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Center(
        child: ListTile(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 15),
          leading: CircleAvatar(
            radius: 18,
            backgroundColor: color.withOpacity(0.1),
            child: Text(number, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14)),
          ),
          title: Text(label,
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: isTablet ? 15 : 13
              )
          ),
          trailing: const Icon(Icons.call, color: Colors.green, size: 22),
          onTap: () => _makeCall(number, isEmergencySystem: true),
        ),
      ),
    );
  }

  Widget _buildContactCard(EmergencyContact contact, Size size) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: Colors.cyan.shade50, child: const Icon(Icons.person, color: Colors.cyan)),
        title: Text(contact.contactName, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(contact.phoneNumber),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(icon: const Icon(Icons.phone, color: Colors.green), onPressed: () => _makeCall(contact.phoneNumber)),
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined, color: Colors.redAccent),
              onPressed: () async {
                // 5. THEO DÕI: Xóa liên hệ
                Posthog().capture(
                  eventName: 'sos_contact_deleted',
                  properties: {'relation': contact.contactName}
                );
                await _supabase.from('user_emergency_contacts').delete().eq('contact_id', contact.contactId);
                _fetchContacts();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(40),
      child: const Column(
        children: [
          Icon(Icons.people_outline, color: Colors.grey, size: 50),
          SizedBox(height: 10),
          Text("Chưa có danh sách người thân", style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  void _showAddDialog() {
    String selectedRelation = _relations.first;
    final TextEditingController phoneController = TextEditingController();
    String? errorText;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
          title: const Text("Thêm người thân", style: TextStyle(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedRelation,
                  decoration: InputDecoration(
                    labelText: "Mối quan hệ",
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                  items: _relations.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (val) => setDialogState(() {
                    selectedRelation = val!;
                    errorText = null;
                  }),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  onChanged: (_) => setDialogState(() => errorText = null),
                  decoration: InputDecoration(
                    labelText: "Số điện thoại",
                    hintText: "Ví dụ: 0912345678",
                    errorText: errorText,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                    prefixIcon: const Icon(Icons.phone_android),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Hủy")),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.cyan,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                final phone = phoneController.text.trim();
                if (!_isValidVNPhone(phone)) {
                  setDialogState(() => errorText = "Số điện thoại Việt Nam không hợp lệ");
                  return;
                }
                final internalId = await _getInternalUserId();
                if (internalId != null) {
                  try {
                    await _supabase.from('user_emergency_contacts').insert({
                      'user_id': internalId,
                      'contact_name': selectedRelation,
                      'phone_number': phone,
                    });
                    
                    // 6. THEO DÕI: Thêm thành công liên hệ người thân
                    Posthog().capture(
                      eventName: 'sos_contact_added',
                      properties: {'relation': selectedRelation}
                    );

                    if (mounted) {
                      Navigator.pop(ctx);
                      _fetchContacts();
                    }
                  } catch (e) {
                    setDialogState(() => errorText = "Lỗi kết nối Server");
                  }
                }
              },
              child: const Text("Lưu", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}
