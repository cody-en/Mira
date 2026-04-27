import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/voice_service.dart';
import '../services/cloud_sync.dart';
import '../services/navigation_service.dart';
import '../services/auth_service.dart'; // New import
import '../widgets/emotion_widget.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final TextEditingController _startCtrl = TextEditingController();
  final TextEditingController _destCtrl = TextEditingController();
  final FocusNode _startFocus = FocusNode();
  final FocusNode _destFocus = FocusNode();
  late AnimationController _speedAnimCtrl;

  // Tỉ lệ chiều rộng bản đồ (mặc định 65%)
  double _mapWidthFactor = 0.65;

  @override
  void initState() {
    super.initState();
    _speedAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _speedAnimCtrl.dispose();
    _startCtrl.dispose();
    _destCtrl.dispose();
    _startFocus.dispose();
    _destFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vs = context.watch<VoiceService>();
    final sync = context.watch<CloudSync>();
    final screenWidth = MediaQuery.of(context).size.width;
    final authService = context.read<AuthService>(); // Get AuthService

    return Scaffold(
      body: Row(
        children: [
          // PHẦN 1: BẢN ĐỒ (BÊN TRÁI)
          SizedBox(
            width: screenWidth * _mapWidthFactor,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: vs.mapController,
                  options: MapOptions(
                    initialCenter: vs.currentLocation,
                    initialZoom: 15.0,
                    onTap: (_, __) {
                      if (vs.isSearchVisible) {
                        vs.toggleSearch();
                        FocusScope.of(context).unfocus();
                      }
                    },
                  ),
                  children: [
                    // TILE LAYER: MapTiler SwissTopo Style (Raster 3D Buildings)
                    TileLayer(
                      urlTemplate: 'https://api.maptiler.com/maps/ch-swisstopo-lbm/256/{z}/{x}/{y}.png?key=LJs6mGNCDo2Vhxn3bHmi',
                      userAgentPackageName: 'com.app.mira_assistant',
                    ),
                    if (vs.routePoints.isNotEmpty)
                      PolylineLayer(
                        polylines: [
                          Polyline(points: vs.routePoints, strokeWidth: 6.0, color: Colors.blueAccent.withBlue(8)),
                        ],
                      ),
                    MarkerLayer(
                      markers: [
                        // XE DI CHUYỂN - XOAY THEO LA BÀN REALTIME
                        Marker(
                          point: vs.currentLocation,
                          width: 60, height: 60,
                          child: Transform.rotate(
                            angle: (vs.currentHeading * (3.1415926535897932 / 180)),
                            child: const Icon(Icons.navigation, color: Colors.blueAccent, size: 40),
                          ),
                        ),
                        // ✅ FIX: Dùng ...[] để condition bao phủ nhiều widget cùng lúc
                        if (vs.routePoints.isNotEmpty) ...[
                          //Start POI icon
                          Marker(
                            point: vs.routePoints.first,
                            width: 50, height: 50,
                            child: const Icon(Icons.place, color: Colors.redAccent, size: 20),
                          ),
                          //End POI icon
                          Marker(
                            point: vs.routePoints.last,
                            width: 50, height: 50,
                            child: const Icon(Icons.flag_sharp, color: Colors.redAccent, size: 40),
                          ),
                        ],
                        ...vs.alertMarkers,
                        ...vs.poiMarkers,
                      ],
                    ),
                  ],
                ),

                // THÔNG BÁO ĐIỀU HƯỚNG TOP (VOICE UI)
                if (vs.nextInstruction.isNotEmpty)
                  Positioned(
                    top: 15, left: 50, right: 50,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 500),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade900.withAlpha(1),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 15, offset: Offset(0, 5))],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                            child: Icon(vs.trafficSign ?? Icons.directions, color: Colors.blue.shade900, size: 30),
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  vs.nextInstruction,
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                                  maxLines: 1, overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  "Cách ${vs.distanceToNextStep.toStringAsFixed(0)} mét nữa",
                                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // NÚT ĐIỀU KHIỂN HÀNH TRÌNH (GÓC PHẢI MAP)
                if (vs.routePoints.isNotEmpty)
                  Positioned(
                    bottom: 80, right: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (!vs.isNavigating)
                          ElevatedButton.icon(
                            onPressed: vs.startNavMode,
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text("Bắt đầu đi"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blueAccent, 
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                            ),
                          ),
                        if (vs.isNavigating)
                          ElevatedButton.icon(
                            onPressed: vs.stopNavMode,
                            icon: const Icon(Icons.stop_circle),
                            label: const Text("Dừng dẫn đường"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.redAccent, 
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                            ),
                          ),
                        const SizedBox(height: 10),
                        ElevatedButton.icon(
                          onPressed: () => _showNavigationPreview(context, vs),
                          icon: const Icon(Icons.remove_red_eye),
                          label: const Text("Lộ trình"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white, foregroundColor: Colors.blueAccent,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                          ),
                        ),
                      ],
                    ),
                  ),

                // SEARCH PANEL (Expandable)
                Positioned(
                  top: 20, left: 20,
                  child: AnimatedCrossFade(
                    duration: const Duration(milliseconds: 300),
                    crossFadeState: vs.isSearchVisible ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                    firstChild: FloatingActionButton(
                      mini: true, heroTag: "search_btn",
                      onPressed: vs.toggleSearch,
                      backgroundColor: Colors.white,
                      child: const Icon(Icons.search, color: Colors.blueAccent),
                    ),
                    secondChild: Card(
                      elevation: 10, color: Colors.white.withAlpha(1),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 220,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(children: [
                                    Expanded(child: _buildAutocompleteField(_startCtrl, _startFocus, Icons.my_location, "Từ...", Colors.blue, vs.currentLocation)),
                                    IconButton(icon: const Icon(Icons.gps_fixed, size: 16), onPressed: () => setState(() => _startCtrl.text = "Vị trí của tôi")),
                                  ]),
                                  const Divider(),
                                  _buildAutocompleteField(_destCtrl, _destFocus, Icons.location_on, "Đến...", Colors.redAccent, vs.currentLocation),
                                ],
                              ),
                            ),
                            IconButton.filled(onPressed: () => vs.findRoute(_startCtrl.text, _destCtrl.text), icon: const Icon(Icons.directions)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // NÚT DƯỚI TRÁI (NHẬT KÝ HÀNH TRÌNH)
                Positioned(
                  bottom: 20, left: 20,
                  child: Column(
                    children: [
                      FloatingActionButton.small(
                        heroTag: "journey_btn", onPressed: () => _showJourneys(context, sync, vs),
                        backgroundColor: Colors.white, child: const Icon(Icons.map_outlined, color: Colors.blueAccent),
                      ),
                      const SizedBox(height: 10),
                      FloatingActionButton.small(
                        heroTag: "recenter_btn", onPressed: vs.recenter,
                        backgroundColor: Colors.white, child: const Icon(Icons.explore, color: Colors.blueAccent),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // THANH CHIA MÀN HÌNH LINH HOẠT (VUỐT ĐỂ ĐỔI TỈ LỆ)
          GestureDetector(
            onHorizontalDragUpdate: (details) {
              setState(() {
                _mapWidthFactor += details.delta.dx / screenWidth;
                if (_mapWidthFactor < 0.5) _mapWidthFactor = 0.5;
                if (_mapWidthFactor > 0.8) _mapWidthFactor = 0.8;
              });
            },
            child: Container(
              width: 12,
              color: Colors.black87,
              child: Center(child: Container(width: 3, height: 80, color: Colors.white24)),
            ),
          ),

          // PHẦN 2: DASHBOARD (BÊN PHẢI) - CĂN GIỮA TUYỆT ĐỐI
          Expanded(
            child: Container(
              color: Colors.grey.shade900,
              child: Stack(
                children: [
                  Center( // GIỮ CÁC VIEW CON CHÍNH GIỮA
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(height: 20),
                          // SPEED GAUGE
                          FadeTransition(
                            opacity: vs.isOverSpeed ? _speedAnimCtrl : const AlwaysStoppedAnimation(1.0),
                            child: Column(
                              children: [
                                Text(
                                  vs.currentSpeed.toStringAsFixed(0),
                                  style: const TextStyle(fontSize: 80, fontWeight: FontWeight.bold, color: Colors.greenAccent, fontFamily: 'monospace'),
                                ),
                                const Text('KM/H', style: TextStyle(color: Colors.white54, fontSize: 16, letterSpacing: 5)),
                              ],
                            ),
                          ),

                          const SizedBox(height: 30),
                          const EmotionWidget(),
                          
                          const SizedBox(height: 20),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              vs.currentText.isEmpty ? "Đang sẵn sàng..." : vs.currentText,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white70, fontSize: 14, fontStyle: FontStyle.italic),
                            ),
                          ),

                          const SizedBox(height: 30),

                          GestureDetector(
                            onTap: vs.isListening ? vs.stopListening : vs.startListening,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              width: 80, height: 80,
                              decoration: BoxDecoration(
                                color: vs.isListening ? Colors.redAccent : Colors.blueAccent,
                                shape: BoxShape.circle,
                                boxShadow: [BoxShadow(color: (vs.isListening ? Colors.red : Colors.blueAccent).withBlue(4), blurRadius: 15)],
                              ),
                              child: Icon(vs.isListening ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: 40),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10, right: 10,
                    child: IconButton(
                      icon: const Icon(Icons.chat_bubble_outline, color: Colors.white70, size: 24),
                      onPressed: () => _showChatHistory(context, sync),
                    ),
                  ),
                  // New: Settings button
                  Positioned(
                    top: 10, right: 60, // Adjusted position to be next to chat history
                    child: IconButton(
                      icon: const Icon(Icons.settings, color: Colors.white70, size: 24),
                      onPressed: () => _showSettingsSheet(context, authService),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAutocompleteField(TextEditingController ctrl, FocusNode node, IconData icon, String hint, Color color, LatLng pos) {
    return RawAutocomplete<Map<String, dynamic>>(
      textEditingController: ctrl, focusNode: node,
      optionsBuilder: (val) async {
        if (val.text.length < 3 || val.text == "Vị trí của tôi") return [];
        return await NavigationService.getSuggestions(val.text, proximity: pos);
      },
      displayStringForOption: (opt) => opt['display_name'],
      fieldViewBuilder: (ctx, controller, focusNode, onSub) => TextField(
        controller: controller, focusNode: focusNode, onSubmitted: (_) => onSub(),
        textAlignVertical: TextAlignVertical.center,
        style: const TextStyle(fontSize: 12, color: Colors.black87),
        decoration: InputDecoration(prefixIcon: Icon(icon, color: color, size: 18), hintText: hint, border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(vertical: 10)),
      ),
      optionsViewBuilder: (ctx, onSelected, options) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 8, borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 250, 
              child: ListView.builder(
                padding: EdgeInsets.zero, shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (ctx, i) => ListTile(
                  dense: true,
                  title: Text(options.elementAt(i)['display_name'], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
                  onTap: () => onSelected(options.elementAt(i)),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showChatHistory(BuildContext context, CloudSync sync) {
    _showBottomSheet(context, '💬 Nhật ký trò chuyện', FutureBuilder(
      future: sync.getHistory(),
      builder: (ctx, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final msgs = snap.data!;
        return ListView.builder(
          itemCount: msgs.length,
          itemBuilder: (ctx, i) => ListTile(
            leading: Icon(msgs[i].role == 'user' ? Icons.person : Icons.auto_awesome, color: Colors.blueAccent, size: 16),
            title: Text(msgs[i].text, style: const TextStyle(fontSize: 14)),
          ),
        );
      },
    ));
  }

  void _showJourneys(BuildContext context, CloudSync sync, VoiceService vs) {
    _showBottomSheet(context, '🗺️ Nhật ký hành trình', FutureBuilder(
      future: sync.getJourneyHistory(),
      builder: (ctx, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final journeys = snap.data!;
        if (journeys.isEmpty) return const Center(child: Text("Chưa có hành trình nào hihi"));
        return ListView.builder(
          itemCount: journeys.length,
          itemBuilder: (ctx, i) => ListTile(
            leading: const Icon(Icons.route, color: Colors.blueAccent),
            title: Text('${journeys[i].startPoint} ➔ ${journeys[i].endPoint}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            subtitle: Text("Ngày đi: ${journeys[i].timestamp.toString().substring(0, 16)}"),
            onTap: () {
              vs.findRoute(journeys[i].startPoint, journeys[i].endPoint);
              Navigator.pop(context);
            },
          ),
        );
      },
    ));
  }

  void _showNavigationPreview(BuildContext context, VoiceService vs) {
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.white,
      shape:  RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
      builder: (_) => Container(
        height: MediaQuery.of(context).size.height * 0.8,
        child: Column(children: [
          const Padding(padding: EdgeInsets.all(15), child: Text("🚀 Preview điều hướng", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          Expanded(
            child: ListView.builder(
              itemCount: vs.navigationSteps.length,
              itemBuilder: (ctx, i) {
                final step = vs.navigationSteps[i];
                return ListTile(
                  leading: const Icon(Icons.navigation, color: Colors.blueAccent),
                  title: Text(step['maneuver']?['instruction'] ?? "Tiếp tục đi thẳng"),
                  subtitle: Text("Còn ${(step['distance'] ?? 0).toStringAsFixed(0)} mét"),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }

  void _showBottomSheet(BuildContext context, String title, Widget content) {
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (_) => SizedBox(
        width: MediaQuery.of(context).size.width, // Mở rộng chiều ngang tối đa
        height: MediaQuery.of(context).size.height * 0.8, 
        child: Column(children: [
          Padding(padding: const EdgeInsets.all(15), child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          Expanded(child: content),
        ]),
      ),
    );
  }

  void _showSettingsSheet(BuildContext context, AuthService authService) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (_) => SizedBox(
        width: MediaQuery.of(context).size.width * 0.4, // Simulate a right navigation sheet
        height: MediaQuery.of(context).size.height * 0.8,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(15),
              child: Text('⚙️ Settings', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.redAccent),
              title: const Text('Logout', style: TextStyle(fontSize: 16, color: Colors.redAccent)),
              onTap: () async {
                Navigator.pop(context); // Close the bottom sheet
                await authService.logout();
                await authService.logoutFirebase();
              },
            ),
          ],
        ),
      ),
    );
  }
}
