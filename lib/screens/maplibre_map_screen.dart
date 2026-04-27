import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter/services.dart';
import 'dart:convert';

class MapLibreMapScreen extends StatefulWidget {
  final double? lng;
  final double? lat;
  final double? zoom;

  const MapLibreMapScreen({super.key, this.lng, this.lat, this.zoom});

  @override
  State<MapLibreMapScreen> createState() => _MapLibreMapScreenState();
}

class _MapLibreMapScreenState extends State<MapLibreMapScreen> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(onNavigationRequest: (_) => NavigationDecision.prevent),
      )
      ..loadRequest(Uri.dataFromString(
        _maplibreHtml,
        mimeType: 'text/html',
        encoding: Encoding.getByName('utf-8'),
      ));

    if (widget.lng != null && widget.lat != null) {
      _controller.onPageFinished = (_) {
        _flyTo(widget.lng.toString(), widget.lat.toString(), widget.zoom?.toString() ?? '14');
      };
    }
  }

  Future<void> _flyTo(String lng, String lat, String zoom) async {
    await _controller.runJavaScript(
      'window.goToLocation($lng, $lat, $zoom);',
    );
  }

  Future<Map<String, double>> _getCurrentCenter() async {
    final res = await _controller.runJavaScript('window.getCurrentCenter();');
    final json = jsonDecode(res);
    return {'lng': json['lng'], 'lat': json['lat'], 'zoom': json['zoom']};
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('🗺️ Mira 3D Map')),
      body: WebViewWidget(controller: _controller),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: 'center',
            child: const Icon(Icons.my_location),
            onPressed: () async {
              final pos = await _getCurrentCenter();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('📍 ${pos['lat']?.toStringAsFixed(4)}, ${pos['lng']?.toStringAsFixed(4)}')),
              );
            },
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'reset',
            child: const Icon(Icons.refresh),
            onPressed: () => _flyTo('106.629', '10.823', '13'),
          ),
        ],
      ),
    );
  }

  final String _maplibreHtml = '''
<!DOCTYPE html>
<html lang="vi">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0, user-scalable=no">
  <script src="https://unpkg.com/maplibre-gl@5.6.1/dist/maplibre-gl.js"></script>
  <link href="https://unpkg.com/maplibre-gl@5.6.1/dist/maplibre-gl.css" rel="stylesheet">
  <style>
    body { margin: 0; padding: 0; overflow: hidden; }
    #map { width: 100vw; height: 100vh; }
    .maplibregl-ctrl-zoom-in, .maplibregl-ctrl-zoom-out, .maplibregl-ctrl-attrib { display: none; }
  </style>
</head>
<body>
  <div id="map"></div>
  <script>
    const map = new maplibregl.Map({
      container: 'map',
      style: {
        version: 8,
        sources: {
          osm: { type: 'raster', tiles: ['https://a.tile.openstreetmap.org/{z}/{x}/{y}.png'], tileSize: 256, attribution: '© OSM', maxzoom: 19 },
          terrainSource: { type: 'raster-dem', url: 'https://demotiles.maplibre.org/terrain-tiles/tiles.json', tileSize: 256 },
          hillshadeSource: { type: 'raster-dem', url: 'https://demotiles.maplibre.org/terrain-tiles/tiles.json', tileSize: 256 }
        },
        layers: [
          { id: 'osm', type: 'raster', source: 'osm' },
          { id: 'hills', type: 'hillshade', source: 'hillshadeSource', paint: { 'hillshade-shadow-color': '#384A6D' } }
        ],
        terrain: { source: 'terrainSource', exaggeration: 1.5 }
      },
      center: [106.629, 10.823], zoom: 13, pitch: 65, maxPitch: 85, antialias: true
    });

    map.on('load', () => {
      // 3D Buildings
      const layers = map.getStyle().layers;
      const labelLayerId = layers.find(l => l.type === 'symbol' && l.layout?.['text-field'])?.id;
      if (labelLayerId) {
        map.addLayer({
          id: '3d-buildings', source: 'openmaptiles', 'source-layer': 'building',
          filter: ['==', 'interpolation', 'none'], type: 'fill-extrusion', minzoom: 13,
          paint: {
            'fill-extrusion-color': '#cbd5e1',
            'fill-extrusion-height': ['interpolate', ['linear'], ['zoom'], 13, 0, 13.05, ['get', 'height']],
            'fill-extrusion-base': ['interpolate', ['linear'], ['zoom'], 13, 0, 13.05, ['get', 'min_height']],
            'fill-extrusion-opacity': 0.8, 'fill-extrusion-vertical-gradient': true
          }
        }, labelLayerId);
      }
    });

    window.goToLocation = (lng, lat, zoom) => map.flyTo({
      center: [parseFloat(lng), parseFloat(lat)], zoom: zoom || 14, pitch: 65, duration: 1200, essential: true
    });
    window.getCurrentCenter = () => JSON.stringify({
      lng: map.getCenter().lng, lat: map.getCenter().lat, zoom: map.getZoom()
    });
  </script>
</body>
</html>
''';
}