import 'dart:async';

import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

void main() => runApp(const KlikApp());

class KlikApp extends StatelessWidget {
  const KlikApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Klik',
        theme: ThemeData(colorSchemeSeed: const Color(0xFF4F46E5), useMaterial3: true),
        home: const CameraScreen(),
      );
}

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _camera;
  StreamSubscription<dynamic>? _keys;
  String _status = 'Starting camera…';
  String _lastKey = 'No earbud command received';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _openCamera();
    _keys = const EventChannel('dev.klik/media_keys')
        .receiveBroadcastStream()
        .listen((key) {
      if (mounted) setState(() => _lastKey = key.toString());
    });
  }

  Future<void> _openCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw StateError('No camera found');
      final camera = CameraController(cameras.first, ResolutionPreset.medium,
          enableAudio: false);
      await camera.initialize();
      if (!mounted) {
        await camera.dispose();
        return;
      }
      setState(() {
        _camera = camera;
        _status = 'Camera ready';
      });
    } catch (error) {
      if (mounted) setState(() => _status = 'Camera error: $error');
    }
  }

  Future<void> _takePhoto() async {
    final camera = _camera;
    if (camera == null || _busy) return;
    setState(() => _busy = true);
    try {
      final photo = await camera.takePicture();
      if (mounted) setState(() => _status = 'Captured: ${photo.path}');
    } catch (error) {
      if (mounted) setState(() => _status = 'Capture failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _keys?.cancel();
    _camera?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    return Scaffold(
      appBar: AppBar(title: const Text('Klik')),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: camera == null
                ? Center(child: Text(_status))
                : Center(child: AspectRatio(
                    aspectRatio: camera.value.aspectRatio,
                    child: CameraPreview(camera),
                  )),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              Text(_lastKey),
              const SizedBox(height: 8),
              Text(_status, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: camera == null || _busy ? null : _takePhoto,
                icon: const Icon(Icons.camera_alt),
                label: const Text('Take photo'),
              ),
              TextButton(
                onPressed: () async {
                  try {
                    await const MethodChannel('dev.klik/camera_remote').invokeMethod('openCamera');
                  } catch (error) {
                    if (mounted) setState(() => _status = 'Could not open Camera: $error');
                  }
                },
                child: const Text('Test earbuds in Pixel Camera'),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
