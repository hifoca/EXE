import 'dart:convert';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AIService {
  final String _baseUrl = dotenv.get('N8N_WEBHOOK_URL', fallback: '');
  final String _authHeaderKey = 'X-N8N-API-KEY';
  final String _authHeaderValue = dotenv.get('N8N_AUTH_TOKEN', fallback: '');

  final _supabase = Supabase.instance.client;

  Future<String> sendMessage(String message) async {
    if (_baseUrl.isEmpty) {
      return "Trợ lý HES đang nghỉ ngơi một chút để nâng cấp tốt hơn. Bạn quay lại sau ít phút nhé!";
    }

    try {
      final String sessionId = _supabase.auth.currentUser?.id ?? "guest_session";

      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Content-Type': 'application/json',
          _authHeaderKey: _authHeaderValue,
        },
        body: jsonEncode({
          'chatInput': message, 
          'sessionId': sessionId,
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        if (response.body.isEmpty) {
          return "Trợ lý đang bận xử lý dữ liệu, bạn gửi lại câu hỏi cho mình sau vài giây nhé!";
        }
        
        final dynamic data = jsonDecode(response.body);
        
        if (data is List) {
          if (data.isNotEmpty) {
            final firstItem = data[0];
            return firstItem['output'] ?? firstItem['text'] ?? "Câu hỏi này hơi khó một chút, mình chưa tìm thấy hướng dẫn ngay. Bạn thử hỏi cách khác nhé!";
          }
          return "Hiện tại mình chưa tìm thấy câu trả lời phù hợp. Bạn thử mô tả lại nhé!";
        } else if (data is Map) {
          return data['output'] ?? data['text'] ?? "Mình chưa rõ ý bạn lắm, bạn có thể mô tả chi tiết hơn được không?";
        }
        
        return response.body;
      } else {
        debugPrint("--- AI SERVICE ERROR --- Status: ${response.statusCode}, Body: ${response.body}");

        if (response.statusCode == 401 || response.statusCode == 403) {
          return "Phiên làm việc đã hết hạn. Bạn vui lòng đăng nhập lại để tiếp tục trò chuyện nhé!";
        }
        return "Kết nối với trợ lý HES đang gặp chút trục trặc. Bạn thử lại sau ít phút nhé!";
      }
    } on TimeoutException {
      return "Mạng hơi chậm nên mình chưa kịp trả lời. Bạn gửi lại câu hỏi để mình phản hồi nhé!";
    } on http.ClientException {
      return "Có vẻ thiết bị của bạn đang mất kết nối Internet. Bạn kiểm tra lại mạng nhé!";
    } catch (e) {
      debugPrint("SYSTEM ERROR: $e");
      return "Có một sự cố nhỏ xảy ra. Mình sẽ sớm quay lại để hỗ trợ bạn!";
    }
  }
}
