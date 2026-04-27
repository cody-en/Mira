import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Mới thêm
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'services/voice_service.dart';
import 'services/cloud_sync.dart';
import 'services/auth_service.dart'; // New import
import 'models/chat_message.dart';
import 'models/journey.dart';
import 'widgets/home_screen.dart';
import 'screens/login_screen.dart'; // New import
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // FIX: Khóa màn hình ngang (Landscape)
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  await dotenv.load(fileName: "assets/.env");
  await Permission.microphone.request();
  await Permission.location.request();
  
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final dir = await getApplicationDocumentsDirectory();
  final isar = await Isar.open([ChatMessageSchema, JourneySchema], directory: dir.path);

  runApp(
    MultiProvider(
      providers: [
        Provider<Isar>.value(value: isar),
        ChangeNotifierProvider(create: (_) => AuthService()), // Auth Service Provider
        ChangeNotifierProxyProvider<AuthService, CloudSync>(
          create: (context) => CloudSync(context.read<Isar>(), context.read<AuthService>()),
          update: (_, authService, cloudSync) => cloudSync!, // CloudSync handles auth changes internally
        ),
        ChangeNotifierProxyProvider<CloudSync, VoiceService>(
          create: (context) => VoiceService(context.read<CloudSync>()),
          update: (context, cloudSync, voiceService) => voiceService!..init(),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: '🌸 Mira Assistant',
      theme: ThemeData(primarySwatch: Colors.deepPurple, useMaterial3: true),
      home: ValueListenableBuilder<bool>(
        valueListenable: authService.isLoggedIn,
        builder: (context, isLoggedIn, child) {
          if (isLoggedIn) {
            return const HomeScreen();
          } else {
            return const LoginScreen();
          }
        },
      ),
    );
  }
}
