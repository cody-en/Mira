import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class NavigationService {
  static Future<List<Map<String, dynamic>>> getSuggestions(String query, {LatLng? proximity}) async {
    if (query.length < 3) return [];
    String proximityBias = "";
    if (proximity != null) {
      double range = 0.5;
      proximityBias = "&viewbox=${proximity.longitude - range},${proximity.latitude + range},${proximity.longitude + range},${proximity.latitude - range}&bounded=0";
    }
    final url = 'https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(query)}&format=json&addressdetails=1&limit=10&countrycodes=vn$proximityBias';
    try {
      final res = await http.get(Uri.parse(url), headers: {'User-Agent': 'mira_assistant'});
      if (res.statusCode == 200) {
        final List data = jsonDecode(res.body);
        return data.map((item) => {
          'display_name': item['display_name'],
          'lat': double.parse(item['lat']),
          'lon': double.parse(item['lon']),
        }).toList();
      }
    } catch (e) { print("❌ Autosuggest Error: $e"); }
    return [];
  }

  static Future<LatLng?> getCoordsFromAddress(String address) async {
    final url = 'https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(address)}&format=json&limit=1&countrycodes=vn';
    try {
      final res = await http.get(Uri.parse(url), headers: {'User-Agent': 'mira_assistant'});
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data.isNotEmpty) return LatLng(double.parse(data[0]['lat']), double.parse(data[0]['lon']));
      }
    } catch (e) { print("❌ Geocoding Error: $e"); }
    return null;
  }

  static Future<Map<String, dynamic>> getFullRoute(LatLng start, LatLng end) async {
    final url = 'https://router.project-osrm.org/route/v1/driving/${start.longitude},${start.latitude};${end.longitude},${end.latitude}?overview=full&geometries=geojson&steps=true';
    try {
      final res = await http.get(Uri.parse(url));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final route = data['routes'][0];
          return {
            'points': (route['geometry']['coordinates'] as List).map((c) => LatLng(c[1].toDouble(), c[0].toDouble())).toList(),
            'steps': route['legs'][0]['steps'],
            'distance': route['distance'],
          };
        }
      }
    } catch (e) { print("❌ Routing Error: $e"); }
    return {};
  }

  // MỚI: Lấy danh sách Camera/Cảnh báo từ OpenStreetMap (Overpass API)
  static Future<List<Map<String, dynamic>>> getTrafficAlerts(LatLng center) async {
    // Tìm các node có tag highway=speed_camera trong bán kính 10km
    final query = '[out:json];node["highway"="speed_camera"](around:10000,${center.latitude},${center.longitude});out;';
    final url = 'https://overpass-api.de/api/interpreter?data=${Uri.encodeComponent(query)}';
    
    try {
      final res = await http.get(Uri.parse(url));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return (data['elements'] as List).map((e) => {
          'type': 'camera',
          'lat': e['lat'],
          'lon': e['lon'],
          'name': '📸 Camera phạt nguội',
        }).toList();
      }
    } catch (e) { print("❌ Traffic Alerts Error: $e"); }
    return [];
  }
}
