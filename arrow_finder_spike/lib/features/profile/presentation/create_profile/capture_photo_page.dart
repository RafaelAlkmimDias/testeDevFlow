import 'package:flutter/material.dart';
import 'package:camera/camera.dart';

/// Configuracoes da camera para captura de perfil (AC2 da US-002)
class ProfileCameraConfig {
  /// Preset de resolucao (minimo 1080p)
  static const resolutionPreset = ResolutionPreset.high;

  /// Flash SEMPRE desligado (AC2)
  static const flashMode = FlashMode.off;

  /// Usar camera traseira
  static const lensDirection = CameraLensDirection.back;

  /// Desabilitar audio (nao necessario para foto)
  static const enableAudio = false;
}

/// Tela de captura de foto para extracao de cor (AC2-3 da US-002)
class CapturePhotoPage extends StatefulWidget {
  final Function(XFile photo) onPhotoCaptured;
  final VoidCallback onBack;

  const CapturePhotoPage({
    super.key,
    required this.onPhotoCaptured,
    required this.onBack,
  });

  @override
  State<CapturePhotoPage> createState() => _CapturePhotoPageState();
}

class _CapturePhotoPageState extends State<CapturePhotoPage>
    with WidgetsBindingObserver {
  CameraController? _controller;
  bool _isInitialized = false;
  bool _isCapturing = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Gerenciar camera quando app vai para background/foreground
    if (_controller == null || !_controller!.value.isInitialized) {
      return;
    }

    if (state == AppLifecycleState.inactive) {
      _controller?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _errorMessage = 'Nenhuma camera disponivel';
        });
        return;
      }

      // Encontrar camera traseira
      final backCamera = cameras.firstWhere(
        (c) => c.lensDirection == ProfileCameraConfig.lensDirection,
        orElse: () => cameras.first,
      );

      _controller = CameraController(
        backCamera,
        ProfileCameraConfig.resolutionPreset,
        enableAudio: ProfileCameraConfig.enableAudio,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await _controller!.initialize();

      // Forcar flash OFF (AC2)
      await _controller!.setFlashMode(ProfileCameraConfig.flashMode);

      if (mounted) {
        setState(() {
          _isInitialized = true;
          _errorMessage = null;
        });
      }
    } catch (e) {
      debugPrint('Camera init error: $e');
      if (mounted) {
        setState(() {
          _errorMessage = 'Erro ao inicializar camera';
        });
      }
    }
  }

  Future<void> _capturePhoto() async {
    if (_isCapturing || _controller == null || !_controller!.value.isInitialized) {
      return;
    }

    setState(() => _isCapturing = true);

    try {
      // Garantir flash OFF antes de capturar
      await _controller!.setFlashMode(FlashMode.off);
      final photo = await _controller!.takePicture();
      widget.onPhotoCaptured(photo);
    } catch (e) {
      debugPrint('Capture error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erro ao capturar foto')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCapturing = false);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          'Capturar Pena',
          style: TextStyle(color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: widget.onBack,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      extendBodyBehindAppBar: true,
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_errorMessage != null) {
      return _buildErrorView();
    }

    if (!_isInitialized || _controller == null) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // Camera preview
        _buildCameraPreview(),

        // Guide overlay
        const _CaptureGuideOverlay(),

        // Instructions
        _buildInstructions(),

        // Flash OFF indicator
        _buildFlashIndicator(),

        // Capture button
        _buildCaptureButton(),
      ],
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.camera_alt_outlined,
              size: 64,
              color: Colors.white54,
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: const TextStyle(color: Colors.white70, fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: _initCamera,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white54),
              ),
              child: const Text('Tentar Novamente'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraPreview() {
    return Center(
      child: AspectRatio(
        aspectRatio: 1 / _controller!.value.aspectRatio,
        child: CameraPreview(_controller!),
      ),
    );
  }

  Widget _buildInstructions() {
    return Positioned(
      top: MediaQuery.of(context).padding.top + kToolbarHeight + 16,
      left: 16,
      right: 16,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text(
          'Posicione a pena da flecha no centro',
          style: TextStyle(color: Colors.white),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildFlashIndicator() {
    return Positioned(
      top: MediaQuery.of(context).padding.top + kToolbarHeight + 80,
      right: 16,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.flash_off, color: Colors.white, size: 16),
            SizedBox(width: 4),
            Text(
              'Flash OFF',
              style: TextStyle(color: Colors.white, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCaptureButton() {
    return Positioned(
      bottom: 32 + MediaQuery.of(context).padding.bottom,
      left: 0,
      right: 0,
      child: Center(
        child: _CaptureButton(
          onPressed: _capturePhoto,
          isCapturing: _isCapturing,
        ),
      ),
    );
  }
}

/// Overlay com guia visual para enquadramento da pena
class _CaptureGuideOverlay extends StatelessWidget {
  const _CaptureGuideOverlay();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 200,
        height: 200,
        decoration: BoxDecoration(
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.7),
            width: 2,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          children: [
            // Corner indicators
            ..._buildCorners(),
            // Center crosshair
            Center(
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.5),
                    width: 1,
                  ),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildCorners() {
    const cornerSize = 24.0;
    const cornerWidth = 3.0;
    const color = Colors.white;

    return [
      // Top-left
      Positioned(
        top: 0,
        left: 0,
        child: _CornerDecoration(
          width: cornerSize,
          height: cornerWidth,
          color: color,
          isHorizontal: true,
        ),
      ),
      Positioned(
        top: 0,
        left: 0,
        child: _CornerDecoration(
          width: cornerWidth,
          height: cornerSize,
          color: color,
          isHorizontal: false,
        ),
      ),
      // Top-right
      Positioned(
        top: 0,
        right: 0,
        child: _CornerDecoration(
          width: cornerSize,
          height: cornerWidth,
          color: color,
          isHorizontal: true,
        ),
      ),
      Positioned(
        top: 0,
        right: 0,
        child: _CornerDecoration(
          width: cornerWidth,
          height: cornerSize,
          color: color,
          isHorizontal: false,
        ),
      ),
      // Bottom-left
      Positioned(
        bottom: 0,
        left: 0,
        child: _CornerDecoration(
          width: cornerSize,
          height: cornerWidth,
          color: color,
          isHorizontal: true,
        ),
      ),
      Positioned(
        bottom: 0,
        left: 0,
        child: _CornerDecoration(
          width: cornerWidth,
          height: cornerSize,
          color: color,
          isHorizontal: false,
        ),
      ),
      // Bottom-right
      Positioned(
        bottom: 0,
        right: 0,
        child: _CornerDecoration(
          width: cornerSize,
          height: cornerWidth,
          color: color,
          isHorizontal: true,
        ),
      ),
      Positioned(
        bottom: 0,
        right: 0,
        child: _CornerDecoration(
          width: cornerWidth,
          height: cornerSize,
          color: color,
          isHorizontal: false,
        ),
      ),
    ];
  }
}

class _CornerDecoration extends StatelessWidget {
  final double width;
  final double height;
  final Color color;
  final bool isHorizontal;

  const _CornerDecoration({
    required this.width,
    required this.height,
    required this.color,
    required this.isHorizontal,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      color: color,
    );
  }
}

/// Botao circular de captura de foto
class _CaptureButton extends StatelessWidget {
  final VoidCallback onPressed;
  final bool isCapturing;

  const _CaptureButton({
    required this.onPressed,
    required this.isCapturing,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Capturar foto',
      child: GestureDetector(
        onTap: isCapturing ? null : onPressed,
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 4),
          ),
          child: Center(
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCapturing ? Colors.grey : Colors.white,
              ),
              child: isCapturing
                  ? const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
