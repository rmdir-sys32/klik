import 'dart:async';

import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

void main() => runApp(const KlikApp());

class KlikApp extends StatelessWidget {
  const KlikApp({super.key});

  static const _lime = Color(0xFFD8FF67);
  static const _ink = Color(0xFF11130F);

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Klik',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: _ink,
          colorScheme: const ColorScheme.dark(
            primary: _lime,
            onPrimary: _ink,
            surface: Color(0xFF20231D),
            onSurface: Color(0xFFF5F5EF),
          ),
          useMaterial3: true,
          fontFamily: 'Roboto',
        ),
        home: const CameraScreen(),
      );
}

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with WidgetsBindingObserver {
  static const _lime = KlikApp._lime;
  static const _cameraChannel = MethodChannel('dev.klik/camera_remote');
  CameraController? _camera;
  StreamSubscription<dynamic>? _keys;
  StreamSubscription<dynamic>? _connectionEvents;
  String _status = 'Starting camera';
  String _lastKey = 'Waiting for an earbud press';
  bool? _earbudsConnected;
  bool _checkingConnection = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _openPreview();
    _refreshConnection();
    _connectionEvents = const EventChannel('dev.klik/earbud_status')
        .receiveBroadcastStream()
        .listen(_applyConnectionStatus);
    _keys = const EventChannel('dev.klik/media_keys')
        .receiveBroadcastStream()
        .listen((key) {
      if (mounted) {
        final label = key.toString().replaceFirst('KEYCODE_MEDIA_', '').replaceAll('_', ' ');
        setState(() => _lastKey = 'Earbud command · ${label.toLowerCase()}');
      }
    });
  }

  void _applyConnectionStatus(dynamic status) {
    if (!mounted || status is! Map) return;
    setState(() {
      _earbudsConnected = status['connected'] == true;
      _checkingConnection = false;
    });
  }

  Future<void> _refreshConnection() async {
    if (mounted) setState(() => _checkingConnection = true);
    try {
      final status = await _cameraChannel.invokeMapMethod<String, dynamic>('getEarbudStatus');
      _applyConnectionStatus(status);
    } on PlatformException {
      if (mounted) {
        setState(() {
          _earbudsConnected = null;
          _checkingConnection = false;
        });
      }
    }
  }

  Future<void> _openBluetoothSettings() async {
    try {
      await _cameraChannel.invokeMethod<void>('openBluetoothSettings');
    } on PlatformException {
      if (mounted) setState(() => _status = 'Open Bluetooth settings from phone settings');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      final camera = _camera;
      _camera = null;
      camera?.dispose();
      if (mounted) setState(() {});
    } else if (state == AppLifecycleState.resumed && _camera == null) {
      _openPreview();
      _refreshConnection();
    }
  }

  Future<void> _openPreview() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw StateError('No camera is available');
      final selected = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        selected,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _camera = controller;
        _status = 'Preview ready';
      });
    } catch (error) {
      if (mounted) setState(() => _status = 'Camera preview unavailable');
    }
  }

  Future<void> _takePhotoHere() async {
    final camera = _camera;
    if (camera == null || _busy) return;
    setState(() => _busy = true);
    try {
      final photo = await camera.takePicture();
      if (mounted) setState(() => _status = 'Photo captured');
      debugPrint('Klik photo saved to temporary path: ${photo.path}');
    } catch (error) {
      if (mounted) setState(() => _status = 'Could not capture photo');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openPhoneCamera() async {
    try {
      final preview = _camera;
      _camera = null;
      if (mounted) setState(() => _status = 'Opening phone camera');
      await preview?.dispose();
      await _cameraChannel.invokeMethod<void>('openCamera');
    } on PlatformException {
      if (mounted) setState(() => _status = 'Could not open the phone camera');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _keys?.cancel();
    _connectionEvents?.cancel();
    _camera?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    final ready = camera?.value.isInitialized ?? false;
    final connected = _earbudsConnected == true;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Image.asset('assets/klik-logo.png', fit: BoxFit.contain),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Klik', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
                      SizedBox(height: 1),
                      Text('CAMERA REMOTE', style: TextStyle(fontSize: 10, letterSpacing: 1.8, color: Color(0xFF9A9E91))),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                    decoration: BoxDecoration(
                      color: _checkingConnection ? Colors.white.withValues(alpha: 0.07) : connected ? _lime.withValues(alpha: 0.12) : const Color(0xFF30271E),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Row(
                      children: [
                        Container(width: 7, height: 7, decoration: BoxDecoration(color: _checkingConnection ? const Color(0xFF92958C) : connected ? _lime : const Color(0xFFFFB45E), shape: BoxShape.circle)),
                        const SizedBox(width: 7),
                        Text(_checkingConnection ? 'CHECKING' : connected ? 'CONNECTED' : 'NOT CONNECTED', style: TextStyle(color: _checkingConnection ? const Color(0xFFC3C5BD) : connected ? _lime : const Color(0xFFFFB45E), fontSize: 10, letterSpacing: 0.7, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _connectionCard(connected),
              const SizedBox(height: 14),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(25),
                  child: Container(
                    width: double.infinity,
                    color: const Color(0xFF242720),
                    child: camera == null
                        ? Center(child: Text(_status, style: const TextStyle(color: Color(0xFFA6AA9E))))
                        : SizedBox.expand(
                            child: ClipRect(
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final previewSize = camera.value.previewSize!;
                                  final portrait = constraints.maxHeight >= constraints.maxWidth;
                                  return FittedBox(
                                    fit: BoxFit.cover,
                                    child: SizedBox(
                                      width: portrait ? previewSize.height : previewSize.width,
                                      height: portrait ? previewSize.width : previewSize.height,
                                      child: CameraPreview(camera),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(Icons.bluetooth, size: 17, color: _lime),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_lastKey, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: Color(0xFFD0D2CB)))),
                  Text(_status.toUpperCase(), style: const TextStyle(fontSize: 9, letterSpacing: 1, color: Color(0xFF969A8F))),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton.icon(
                  onPressed: _openPhoneCamera,
                  icon: const Icon(Icons.open_in_new_rounded, size: 19),
                  label: const Text('Open phone camera', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  style: FilledButton.styleFrom(
                    backgroundColor: _lime,
                    foregroundColor: const Color(0xFF171A12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton.icon(
                  onPressed: ready && !_busy ? _takePhotoHere : null,
                  icon: Icon(_busy ? Icons.hourglass_top_rounded : Icons.camera_alt_outlined, size: 18),
                  label: Text(_busy ? 'Capturing' : 'Take photo in Klik'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFE2E4DC),
                    side: const BorderSide(color: Color(0xFF3A3E34)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Center(child: Text('Earbuds need to send standard media controls', style: TextStyle(fontSize: 11, color: Color(0xFF898D82)))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _connectionCard(bool connected) {
    final checking = _checkingConnection || _earbudsConnected == null;
    final accent = connected ? _lime : const Color(0xFFFFB45E);
    final title = checking
        ? 'Checking earbud connection'
        : connected
            ? 'Bluetooth audio connected'
            : 'Earbuds not connected';
    final message = checking
        ? 'Checking available Bluetooth audio devices…'
        : connected
            ? 'Earbud media controls are ready to use.'
            : 'Connect your earbuds in Bluetooth settings, then refresh.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(15, 13, 8, 13),
      decoration: BoxDecoration(
        color: connected ? const Color(0xFF20291A) : const Color(0xFF30271E),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: accent.withValues(alpha: 0.13), shape: BoxShape.circle),
            child: Icon(checking ? Icons.bluetooth_searching : connected ? Icons.bluetooth_connected : Icons.bluetooth_disabled, color: accent, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: connected ? const Color(0xFFF4F6EE) : accent)),
                const SizedBox(height: 4),
                Text(message, maxLines: 2, style: const TextStyle(fontSize: 12, height: 1.25, color: Color(0xFFB8BAAF))),
              ],
            ),
          ),
          const SizedBox(width: 3),
          if (!connected && !checking)
            IconButton(
              tooltip: 'Open Bluetooth settings',
              onPressed: _openBluetoothSettings,
              icon: const Icon(Icons.settings_bluetooth_rounded),
              color: const Color(0xFFE8E9E1),
              visualDensity: VisualDensity.compact,
            ),
          IconButton(
            tooltip: 'Refresh connection',
            onPressed: _checkingConnection ? null : _refreshConnection,
            icon: _checkingConnection
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.refresh_rounded),
            color: accent,
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}
