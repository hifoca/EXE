import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AIService {
  final String _baseUrl = dotenv.get('N8N_WEBHOOK_URL', fallback: '');
  final _supabase = Supabase.instance.client;

  Future<String> sendMessage(String message) async {
    if (_baseUrl.isEmpty) {
      return "Hệ thống AI đang được bảo trì. Vui lòng quay lại sau ít phút.";
    }

    try {
      final String sessionId = _supabase.auth.currentUser?.id ?? "guest_session";

      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'chatInput': message, 
          'sessionId': sessionId,
        }),
      ).timeout(const Duration(seconds: 30)); // Giới hạn chờ 30 giây

      if (response.statusCode == 200) {
        if (response.body.isEmpty) {
          return "Trợ lý ảo hiện không thể đưa ra phản hồi. Bạn vui lòng thử lại bằng câu hỏi khác nhé.";
        }
        
        try {
          final data = jsonDecode(response.body);
          // Trả về kết quả từ n8n, ưu tiên trường 'output' hoặc 'text'
          return data['output'] ?? data['text'] ?? "Xin lỗi, tôi chưa hiểu câu hỏi của bạn. Bạn có thể mô tả chi tiết hơn được không?";
        } catch (e) {
          // Nếu không phải JSON, trả về nguyên văn nếu có nội dung
          return response.body.isNotEmpty ? response.body : "Có lỗi nhỏ xảy ra trong lúc trả lời. Bạn thử lại nhé!";
        }
      } else if (response.statusCode == 429) {
        return "Hiện tại có quá nhiều người đang đặt câu hỏi. Bạn vui lòng đợi 1-2 phút rồi thử lại nhé!";
      } else {
        return "Kết nối với trợ lý ảo bị gián đoạn. Bạn vui lòng kiểm tra mạng hoặc thử lại sau.";
      }
    } on TimeoutException {
      return "Trợ lý AI đang xử lý hơi lâu do mạng chậm. Bạn vui lòng gửi lại câu hỏi nhé!";
    } on http.ClientException {
      return "Không có kết nối Internet. Vui lòng kiểm tra lại mạng của bạn.";
    } catch (e) {
      return "Hệ thống đang gặp chút sự cố kỹ thuật. Chúng tôi sẽ khắc phục ngay!";
    }
  }
}
