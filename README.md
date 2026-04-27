# 🌸 Mira Assistant - AI Voice Companion

<div align="center">

![Flutter](https://img.shields.io/badge/Flutter-3.19+-blue?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-3.0+-blue?logo=dart)
![License](https://img.shields.io/badge/License-MIT-green.svg)
![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS-lightgrey)

**Trợ lý ảo giọng nói thông minh, cute & đa nền tảng**

</div>

## ✨ Tính năng nổi bật

- 🗣️ **Voice Interaction:** Trò chuyện hai chiều qua giọng nói (Speech-to-Text & Text-to-Speech).
- 🧠 **AI Powered:** Tích hợp API Qwen (DashScope) để trả lời thông minh, tự nhiên.
- 😊 **Emotion UI:** Giao diện động với các biểu cảm cute thay đổi theo trạng thái (Nghe, Suy nghĩ, Nói) sử dụng Lottie Animation.
- 🔔 **Wake Word:** Hỗ trợ đánh thức bằng giọng nói ("Hey Mira") hoặc nút bấm thủ công.
- 📱 **App Launcher:** Khả năng mở các ứng dụng có sẵn trên thiết bị (SĐT, Chrome, Settings...) qua lệnh thoại.
- ☁️ **Cloud Sync:** Đồng bộ lịch sử chat & hành trình lên Firebase Firestore (Multi-device).
- 💾 **Local Storage:** Lưu trữ offline nhanh chóng với Isar Database.
- 🌙 **Background & PiP:** Hỗ trợ chạy ngầm và chế độ Picture-in-Picture (trên Android).

## 🛠️ Công nghệ sử dụng

| Thành phần | Công nghệ/Package |
|------------|-------------------|
| **Framework** | Flutter 3.19+ / Dart 3.0+ |
| **State Management** | Provider |
| **Voice Recognition** | `speech_to_text` (Native OS Engine) |
| **Text to Speech** | `flutter_tts` |
| **AI Model** | Qwen-Turbo via DashScope API |
| **Local DB** | Isar (High-performance NoSQL) |
| **Cloud DB** | Firebase Firestore |
| **Auth** | Firebase Auth (Email/Password hoặc Anonymous) |
| **Animation** | Lottie |
| **Deep Linking** | `url_launcher` |

## 🚀 Hướng dẫn cài đặt & Chạy dự án

### 1. Yêu cầu hệ thống
- Flutter SDK >= 3.19.0
- Dart SDK >= 3.0.0
- Xcode >= 14.0 (cho iOS)
- Android Studio với SDK >= 33 (cho Android)
- Node.js & Homebrew (khuyên dùng cho macOS)

### 2. Clone Repository
```bash
git clone https://github.com/cody-en/Mira.git
cd Mira
```

