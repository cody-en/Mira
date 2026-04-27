import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:flutter/foundation.dart';

class NavigationService {
  static Future<List<Map<String, dynamic>>> getSuggestions(String query, {LatLng? proximity}) async {
    if (query.trim().length < 3) return [];
    
    String proximityBias = "";
    if (proximity != null) {
      double range = 0.5;
      // Định dạng viewbox Nominatim: left,top,right,bottom (lon1,lat1,lon2,lat2)
      double left = proximity.longitude - range;
      double top = proximity.latitude + range;
      double right = proximity.longitude + range;
      double bottom = proximity.latitude - range;
      proximityBias = "&viewbox=$left,$top,$right,$bottom&bounded=0";
    }

    final url = 'https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(query)}&format=json&addressdetails=1&limit=10&countrycodes=vn$proximityBias';
    
    try {
      final res = await http.get(Uri.parse(url), headers: {'User-Agent': 'mira_assistant'});
      if (res.statusCode == 200) {
        final List data = jsonDecode(res.body);
        return data.map((item) => {
          'display_name': item['display_name'] ?? 'Không rõ địa chỉ',
          'lat': double.tryParse(item['lat'] ?? '0') ?? 0.0,
          'lon': double.tryParse(item['lon'] ?? '0') ?? 0.0,
        }).toList();
      } else {
        debugPrint("⚠️ Nominatim Suggestion HTTP ${res.statusCode}: ${res.body}");
      }
    } catch (e) { 
      debugPrint("❌ Autosuggest Error: $e"); 
    }
    return [];
  }

  static Future<LatLng?> getCoordsFromAddress(String address) async {
    if (address.trim().isEmpty) return null;
    
    final url = 'https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(address)}&format=json&limit=1&countrycodes=vn';
    try {
      final res = await http.get(Uri.parse(url), headers: {'User-Agent': 'mira_assistant'});
      if (res.statusCode == 200) {
        final List data = jsonDecode(res.body);
        if (data.isNotEmpty) {
          return LatLng(
            double.tryParse(data[0]['lat'] ?? '0') ?? 0.0, 
            double.tryParse(data[0]['lon'] ?? '0') ?? 0.0
          );
        }
      }
    } catch (e) { 
      debugPrint("❌ Geocoding Error: $e"); 
    }
    return null;
  }

  static Future<Map<String, dynamic>> getFullRoute(LatLng start, LatLng end) async {
    // Kiểm tra tọa độ hợp lệ
    if (start.latitude == 0 || end.latitude == 0) return {};

    final url = 'https://router.project-osrm.org/route/v1/driving/${start.longitude},${start.latitude};${end.longitude},${end.latitude}?overview=full&geometries=geojson&steps=true';
    
    try {
      final res = await http.get(Uri.parse(url));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['routes'] != null && data['routes'] is List && (data['routes'] as List).isNotEmpty) {
          final route = data['routes'][0];
          return {
            'points': (route['geometry']['coordinates'] as List).map((c) => LatLng(c[1].toDouble(), c[0].toDouble())).toList(),
            'steps': route['legs'][0]['steps'],
            'distance': (route['distance'] as num).toDouble(),
          };
        }
      } else {
        debugPrint("⚠️ OSRM Routing HTTP ${res.statusCode}: ${res.body}");
      }
    } catch (e) { 
      debugPrint("❌ Routing Error: $e"); 
    }
    return {};
  }

  static Future<List<Map<String, dynamic>>> getTrafficAlerts(LatLng center) async {
    if (center.latitude == 0) return [];
    
    final query = '[out:json];node["highway"="speed_camera"](around:10000,${center.latitude},${center.longitude});out;';
    final url = 'https://overpass-api.de/api/interpreter?data=${Uri.encodeComponent(query)}';
    
    try {
      final res = await http.get(Uri.parse(url));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['elements'] == null) return [];
        return (data['elements'] as List).map((e) => {
          'type': 'camera',
          'lat': (e['lat'] as num).toDouble(),
          'lon': (e['lon'] as num).toDouble(),
          'name': '📸 Camera phạt nguội',
        }).toList();
      }
    } catch (e) { 
      debugPrint("❌ Traffic Alerts Error: $e"); 
    }
    return [];
  }
}
