import 'package:isar/isar.dart';
import 'chat_message.dart';

part 'journey.g.dart';

@collection
class Journey {
  Id get id => fastHash(uid);

  @Index(unique: true)
  late String uid;
  late String startPoint;
  late String endPoint;
  late DateTime timestamp;
  String? accountId; // New: Associate journey with an account
}
