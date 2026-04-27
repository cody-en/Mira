import 'package:isar/isar.dart';

part 'chat_message.g.dart';

@collection
class ChatMessage {
  Id get id => fastHash(uid); // Tạo ID từ String UID để an toàn trên Web

  @Index(unique: true) 
  late String uid; // UUID
  
  late String role; // 'user' or 'assistant'
  late String text;
  late DateTime timestamp;
  String? deviceId;
  String? accountId; // New: Associate message with an account
}

/// Hàm helper tạo ID kiểu Int từ String UID (an toàn cho Web)
int fastHash(String string) {
  var hash = 0xcbf29ce484222325;
  var i = 0;
  while (i < string.length) {
    var codeUnit = string.codeUnitAt(i++);
    hash ^= codeUnit;
    hash *= 0x100000001b3;
  }
  return hash.toUnsigned(32); // Dùng 32-bit để tuyệt đối an toàn trên JS
}
