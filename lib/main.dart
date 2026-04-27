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
import 'screens/home_screen.dart';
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

  // ✅ Khởi tạo Isar trước khi runApp
  final dir = await getApplicationDocumentsDirectory();
  final isar = await Isar.open([ChatMessageSchema, JourneySchema], directory: dir.path);

  runApp(
    MultiProvider(
      providers: [
        // ✅ 1. Cung cấp Isar instance
        Provider<Isar>.value(value: isar),

        // ✅ 2. Auth Service
        ChangeNotifierProvider(create: (_) => AuthService()),

        // ✅ 3. CloudSync cần cả Isar và AuthService → Dùng ProxyProvider2
        //old code, don't delete
        ChangeNotifierProxyProvider<AuthService, CloudSync>(
          create: (context) => CloudSync(context.read<Isar>(), context.read<AuthService>()),
          update: (_, authService, cloudSync) => cloudSync!, // CloudSync handles auth changes internally
        ),

        // ProxyProvider2<Isar, AuthService, CloudSync>(
        //   update: (context, isar, authService, cloudSync) {
        //     return cloudSync ?? CloudSync(isar, authService);
        //   },
        //   dispose: (context, cloudSync) => cloudSync.dispose(),
        // ),

        // ✅ 4. Voice Service
        ChangeNotifierProxyProvider<CloudSync, VoiceService>(
          create: (context) => VoiceService(context.read<CloudSync>()),
          update: (context, cloudSync, voiceService) => voiceService!..init(),
        ),
      ],
      // child: const MyApp(),
      child: MaterialApp(
        title: '🌸 Mira Assistant',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(primarySwatch: Colors.deepPurple, useMaterial3: true),
        home: const AuthRouter(),
      ),
    ),
  );
}

// ✅ Router tự động chuyển hướng theo trạng thái Auth
class AuthRouter extends StatelessWidget {
  const AuthRouter({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    return authService.isLoggedIn || authService.isLoggedInn.value ? const HomeScreen() : const LoginScreen();
  }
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
        valueListenable: authService.isLoggedInn,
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
