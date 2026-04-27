import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:url_launcher/url_launcher.dart' as url_launcher;

class QwenService {
  static String get _apiKey => dotenv.env['QWEN_API_KEY'] ?? '';

  static const String _url =
      'https://dashscope-intl.aliyuncs.com/compatible-mode/v1/chat/completions';

  static Future<String> chat(String userMessage) async {
    final key = _apiKey.trim();

    try {
      final res = await http.post(
        Uri.parse(_url),
        headers: {
          'Authorization': 'Bearer $key',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          "model": "qwen-plus",
          "messages": [
            {
              "role": "system",
              "content":
                  'Bạn là trợ lý ảo Mira chuyên lái xe và dẫn đường chuyên nghiệp tại Việt Nam. '
                  '1. Nếu user yêu cầu dẫn đường, hãy trả về: NAVIGATE:[Tên địa điểm]. '
                  '2. Nếu user yêu cầu dẫn đường từ A tới B, trả về: NAVIGATE_AB:[Điểm A]|[Điểm B]. '
                  '3. Nếu user hỏi gợi ý địa điểm, hãy liệt kê và trả thêm: PLACES:[Điểm 1|Điểm 2|...]. '
                  'Luôn ưu tiên Việt Nam. Trả lời ngắn gọn, súc tích, chuyên nghiệp. KHÔNG dùng "ạ hihi".'
            },
            {"role": "user", "content": userMessage}
          ]
        }),
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        return data['choices'][0]['message']['content'];
      }
      return "Mira đang bận một chút, xin lỗi bạn.";
    } catch (e) {
      return "Kết nối của Mira gặp sự cố rồi.";
    }
  }

  static Future<void> openApp(String scheme) async {
    final uri = Uri.parse(scheme);
    if (await url_launcher.canLaunchUrl(uri)) {
      await url_launcher.launchUrl(uri, mode: url_launcher.LaunchMode.externalApplication);
    }
  }

  static Future<void> startNavigation(String destination) async {
    final url = 'google.navigation:q=${Uri.encodeComponent(destination)}';
    await url_launcher.launchUrl(Uri.parse(url));
  }
}
