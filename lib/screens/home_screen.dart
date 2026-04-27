import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cancellable_tile_provider/flutter_map_cancellable_tile_provider.dart';
import '../services/voice_service.dart';
import '../services/cloud_sync.dart';
import '../services/navigation_service.dart';
import '../services/auth_service.dart';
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
    final authService = context.read<AuthService>();

    return Scaffold(
      body: Row(
        children: [
          // PHẦN 1: BẢN ĐỒ
          SizedBox(
            width: screenWidth * _mapWidthFactor,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: vs.mapController,
                  options: MapOptions(
                    initialCenter: vs.currentLocation,
                    initialZoom: 15.0,
                    maxZoom: 22.0,
                    onTap: (_, __) {
                      if (vs.isSearchVisible) {
                        vs.toggleSearch();
                        FocusScope.of(context).unfocus();
                      }
                    },
                  ),
                  children: [
                   // ko khả thi
                  /*  TileLayer(
                      urlTemplate: 'https://api.maptiler.com/tiles/hillshade/{z}/{x}/{y}.webp?key=LJs6mGNCDo2Vhxn3bHmi',
                      tileProvider: CancellableNetworkTileProvider(),
                    ),*/
                    Opacity(
                      opacity: 0.95,
                      child: TileLayer(
                        urlTemplate: 'https://api.maptiler.com/maps/hybrid-v4/{z}/{x}/{y}.png?key=LJs6mGNCDo2Vhxn3bHmi',
                        userAgentPackageName: 'com.app.mira_assistant',
                        tileProvider: CancellableNetworkTileProvider(),
                        tileDisplay: const TileDisplay.fadeIn(duration: Duration(milliseconds: 300)),
                      ),
                    ),
                    if (vs.routePoints.isNotEmpty)
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: vs.routePoints,
                            strokeWidth: 12.0,
                            color: Colors.greenAccent.withValues(alpha: 0.4),
                          ),
                          Polyline(
                            points: vs.routePoints,
                            strokeWidth: 5.0,
                            color: Colors.blueAccent,
                          ),
                        ],
                      ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: vs.currentLocation,
                          width: 60, height: 60,
                          child: Transform.rotate(
                            angle: (vs.currentHeading * (3.1415926535897932 / 180)),
                            child: const Icon(Icons.navigation, color: Colors.blueAccent, size: 40),
                          ),
                        ),
                        if (vs.routePoints.isNotEmpty) ...[
                          Marker(
                            point: vs.routePoints.first,
                            width: 50, height: 50,
                            child: const Icon(Icons.place, color: Colors.redAccent, size: 20),
                          ),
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

                if (vs.nextInstruction.isNotEmpty)
                  Positioned(
                    top: 15, left: 50, right: 50,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 500),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade900.withValues(alpha: 0.95),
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

                // ✅ NHÓM NÚT ĐIỀU KHIỂN HÀNH TRÌNH (GÓC DƯỚI PHẢI - NẰM NGANG)
                if (vs.routePoints.isNotEmpty)
                  Positioned(
                    bottom: 20, right: 20,
                    child: Row(
                      children: [
                        ElevatedButton.icon(
                          onPressed: () => _showNavigationPreview(context, vs),
                          icon: const Icon(Icons.remove_red_eye, size: 18),
                          label: const Text("Lộ trình", style: TextStyle(fontSize: 13)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white, foregroundColor: Colors.blueAccent,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        if (!vs.isNavigating)
                          ElevatedButton.icon(
                            onPressed: vs.startNavMode,
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text("Bắt đầu đi"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blueAccent, foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            ),
                          ),
                        if (vs.isNavigating)
                          ElevatedButton.icon(
                            onPressed: vs.stopNavMode,
                            icon: const Icon(Icons.stop_circle),
                            label: const Text("Dừng"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.redAccent, foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            ),
                          ),
                      ],
                    ),
                  ),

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
                      elevation: 10, color: Colors.white,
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

                // ✅ NHÓM NÚT BÊN TRÁI (NẰM NGANG ĐỐI DIỆN)
                Positioned(
                  bottom: 20, left: 20,
                  child: Row(
                    children: [
                      FloatingActionButton.small(
                        heroTag: "journey_btn", onPressed: () => _showJourneys(context, sync, vs),
                        backgroundColor: Colors.white, child: const Icon(Icons.map_outlined, color: Colors.blueAccent),
                      ),
                      const SizedBox(width: 10),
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

          // THANH CHIA MÀN HÌNH LINH HOẠT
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

          // PHẦN 2: DASHBOARD (RESPONSIVE)
          Expanded(
            child: Container(
              color: Colors.grey.shade900,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final h = constraints.maxHeight;
                  final bool showEmotion = h > 500;

                  return Stack(
                    children: [
                      Center(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // 1. TỐC ĐỘ (KM/H)
                              FadeTransition(
                                opacity: vs.isOverSpeed ? _speedAnimCtrl : const AlwaysStoppedAnimation(1.0),
                                child: Column(
                                  children: [
                                    Text(
                                      vs.currentSpeed.toStringAsFixed(0),
                                      style: TextStyle(fontSize: h * 0.15, fontWeight: FontWeight.bold, color: Colors.greenAccent, fontFamily: 'monospace'),
                                    ),
                                    Text('KM/H', style: TextStyle(color: Colors.white54, fontSize: h * 0.025, letterSpacing: 5)),
                                  ],
                                ),
                              ),

                              // 2. ICON CẢM XÚC
                              if (showEmotion) ...[
                                SizedBox(height: h * 0.03),
                                SizedBox(
                                  height: h * 0.13,
                                  child: const FittedBox(child: EmotionWidget()),
                                ),
                              ],

                              SizedBox(height: h * 0.03),

                              // 3. VĂN BẢN TRỢ LÝ
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  vs.currentText.isEmpty ? "Đang sẵn sàng..." : vs.currentText,
                                  textAlign: TextAlign.center,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: Colors.white70, fontSize: h * 0.03, fontStyle: FontStyle.italic),
                                ),
                              ),

                              SizedBox(height: h * 0.05),

                              // 4. NÚT MICRO
                              GestureDetector(
                                onTap: vs.isListening ? vs.stopListening : vs.startListening,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  width: h * 0.12, height: h * 0.12,
                                  decoration: BoxDecoration(
                                    color: vs.isListening ? Colors.redAccent : Colors.blueAccent,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(color: (vs.isListening ? Colors.red : Colors.blueAccent).withValues(alpha: 0.4), blurRadius: 15)
                                    ],
                                  ),
                                  child: Icon(vs.isListening ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: h * 0.06),
                                ),
                              ),
                              SizedBox(height: h * 0.02),
                            ],
                          ),
                        ),
                      ),

                      Positioned(
                        top: 10, right: 10,
                        child: IconButton(
                          icon: Icon(Icons.chat_bubble_outline, color: Colors.white70, size: h * 0.04),
                          onPressed: () => _showChatHistory(context, sync),
                        ),
                      ),
                      Positioned(
                        top: 10, left: 10,
                        child: IconButton(
                          icon: Icon(Icons.settings, color: Colors.white70, size: h * 0.04),
                          onPressed: () => _showSettingsSheet(context, authService),
                        ),
                      ),
                    ],
                  );
                },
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
        if (val.text.length < 3 || val.text == "Vị trí của tôi" || pos.latitude == 0) return [];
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
        if (journeys.isEmpty) return const Center(child: Text("Chưa có hành trình nào"));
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
      builder: (_) => SizedBox(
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
        width: MediaQuery.of(context).size.width,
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
        width: MediaQuery.of(context).size.width * 0.4,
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
                Navigator.pop(context);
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
