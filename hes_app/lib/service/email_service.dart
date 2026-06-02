import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class EmailService {
  final String _apiKey = dotenv.get('RESEND_API_KEY', fallback: '');
  final String _baseUrl = 'https://api.resend.com/emails';

  Future<bool> sendOTP(String email, String otp) async {
    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'from': 'HES App <onboarding@resend.dev>', // Sau này thay bằng domain của bạn
          'to': [email],
          'subject': 'Mã xác thực tài khoản HES',
          'html': '''
            <div style="font-family: sans-serif; max-width: 400px; margin: auto; padding: 20px; border: 1px solid #eee; border-radius: 10px;">
              <h2 style="color: #14A7B8; text-align: center;">Xác thực tài khoản HES</h2>
              <p>Chào bạn, mã OTP để hoàn tất đăng ký của bạn là:</p>
              <div style="background: #f4f4f4; padding: 15px; text-align: center; font-size: 24px; font-weight: bold; letter-spacing: 5px; color: #333;">
                $otp
              </div>
              <p style="font-size: 12px; color: #888; margin-top: 20px;">Mã này có hiệu lực trong 5 phút. Vui lòng không chia sẻ mã này với bất kỳ ai.</p>
            </div>
          ''',
        }),
      );

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      return false;
    }
  }
}
