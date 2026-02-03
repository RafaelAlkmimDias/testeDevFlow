import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../domain/models/profile_color.dart';
import '../../domain/services/color_extraction_service.dart';

/// Tela de seleção de cor com zoom/pan (AC3-AC6 da US-002)
///
/// O usuário pode fazer zoom e pan na foto para posicionar a região
/// de seleção fixa (80x80dp) sobre a cor desejada.
class SelectColorPage extends StatefulWidget {
  final XFile photo;
  final Function(ProfileColor color) onColorExtracted;
  final VoidCallback onRetakePhoto;
  final VoidCallback onBack;

  const SelectColorPage({
    super.key,
    required this.photo,
    required this.onColorExtracted,
    required this.onRetakePhoto,
    required this.onBack,
  });

  @override
  State<SelectColorPage> createState() => _SelectColorPageState();
}

class _SelectColorPageState extends State<SelectColorPage> {
  final TransformationController _transformController =
      TransformationController();
  final ColorExtractionService _extractionService = ColorExtractionService();

  ui.Image? _loadedImage;
  ProfileColor? _previewColor;
  bool _isExtracting = false;
  bool _isLoading = true;
  String? _errorMessage;
  Timer? _debounceTimer;

  // Tamanhos para cálculo
  Size _viewportSize = Size.zero;

  @override
  void initState() {
    super.initState();
    _loadImage();
    _transformController.addListener(_onTransformChanged);
  }

  Future<void> _loadImage() async {
    try {
      final bytes = await File(widget.photo.path).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();

      if (mounted) {
        setState(() {
          _loadedImage = frame.image;
          _isLoading = false;
        });

        // Extrair cor inicial após frame ser renderizado
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _extractColorAtCenter();
        });
      }
    } catch (e) {
      debugPrint('Error loading image: $e');
      if (mounted) {
        setState(() {
          _errorMessage = 'Erro ao carregar imagem';
          _isLoading = false;
        });
      }
    }
  }

  void _onTransformChanged() {
    // Debounce para evitar extrações excessivas durante zoom/pan
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 150), () {
      _extractColorAtCenter();
    });
  }

  Future<void> _extractColorAtCenter() async {
    if (_loadedImage == null || _viewportSize == Size.zero) return;

    final matrix = _transformController.value;
    final scale = matrix.getMaxScaleOnAxis();
    final translation = matrix.getTranslation();

    final result = await _extractionService.extractFromImageFile(
      imagePath: widget.photo.path,
      viewportCenter: const Offset(0.5, 0.5),
      scale: scale,
      offset: Offset(translation.x, translation.y),
      viewportSize: _viewportSize,
    );

    if (result.isSuccess && mounted) {
      setState(() => _previewColor = result.color);
    }
  }

  Future<void> _confirmExtraction() async {
    if (_previewColor == null) return;

    setState(() => _isExtracting = true);

    // Pequeno delay para feedback visual
    await Future.delayed(const Duration(milliseconds: 300));

    if (mounted) {
      widget.onColorExtracted(_previewColor!);
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _transformController.removeListener(_onTransformChanged);
    _transformController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Selecionar Cor',
          style: TextStyle(color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: widget.onBack,
        ),
      ),
      extendBodyBehindAppBar: true,
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    if (_errorMessage != null) {
      return _buildErrorView();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        _viewportSize = Size(constraints.maxWidth, constraints.maxHeight);

        return Stack(
          fit: StackFit.expand,
          children: [
            // Imagem com zoom/pan
            _buildInteractiveImage(),

            // Região fixa de seleção (sempre centralizada)
            const Center(child: _FixedSelectionRegion()),

            // Instruções
            _buildInstructions(),

            // Preview da cor extraída
            _buildColorPreview(),

            // Botões de ação
            _buildActionButtons(),
          ],
        );
      },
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
              Icons.error_outline,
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
              onPressed: widget.onRetakePhoto,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white54),
              ),
              child: const Text('Tirar Outra Foto'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInteractiveImage() {
    return InteractiveViewer(
      transformationController: _transformController,
      minScale: 1.0,
      maxScale: 5.0,
      boundaryMargin: const EdgeInsets.all(double.infinity),
      child: Image.file(
        File(widget.photo.path),
        fit: BoxFit.contain,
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
          'Mova e amplie a foto para encaixar a cor no alvo',
          style: TextStyle(color: Colors.white),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildColorPreview() {
    return Positioned(
      bottom: 140 + MediaQuery.of(context).padding.bottom,
      left: 16,
      right: 16,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            // Color chip
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _previewColor?.toColor() ?? Colors.grey,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white30),
              ),
            ),
            const SizedBox(width: 16),

            // Color info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _previewColor != null
                        ? _previewColor!.colorName
                        : 'Analisando...',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  if (_previewColor != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'H: ${_previewColor!.h.toStringAsFixed(0)}° '
                      'S: ${(_previewColor!.s * 100).toStringAsFixed(0)}% '
                      'V: ${(_previewColor!.v * 100).toStringAsFixed(0)}%',
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),

            // Indicators
            if (_previewColor != null) ...[
              if (_previewColor!.wasCompensated)
                _buildIndicatorChip('Ajustado', Icons.brightness_6),
              if (_previewColor!.isAchromatic)
                _buildIndicatorChip('P/B', Icons.contrast),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildIndicatorChip(String label, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(left: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.white70),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Positioned(
      bottom: 32 + MediaQuery.of(context).padding.bottom,
      left: 16,
      right: 16,
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: widget.onRetakePhoto,
              icon: const Icon(Icons.camera_alt),
              label: const Text('TIRAR OUTRA'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white54),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed:
                  _previewColor != null && !_isExtracting ? _confirmExtraction : null,
              icon: _isExtracting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check),
              label: const Text('EXTRAIR COR'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Região fixa de seleção (80x80dp, sempre centralizada)
///
/// Não responde a toques - o usuário manipula a imagem por baixo.
class _FixedSelectionRegion extends StatelessWidget {
  const _FixedSelectionRegion();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: ColorExtractionService.selectionSizeDp,
        height: ColorExtractionService.selectionSizeDp,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white, width: 2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Stack(
          children: [
            // Corner indicators
            ..._buildCorners(),
            // Center crosshair
            Center(
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white54, width: 1),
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
    const size = 16.0;
    const width = 3.0;
    const color = Colors.white;

    return [
      // Top-left
      Positioned(
        top: 0,
        left: 0,
        child: Container(width: size, height: width, color: color),
      ),
      Positioned(
        top: 0,
        left: 0,
        child: Container(width: width, height: size, color: color),
      ),
      // Top-right
      Positioned(
        top: 0,
        right: 0,
        child: Container(width: size, height: width, color: color),
      ),
      Positioned(
        top: 0,
        right: 0,
        child: Container(width: width, height: size, color: color),
      ),
      // Bottom-left
      Positioned(
        bottom: 0,
        left: 0,
        child: Container(width: size, height: width, color: color),
      ),
      Positioned(
        bottom: 0,
        left: 0,
        child: Container(width: width, height: size, color: color),
      ),
      // Bottom-right
      Positioned(
        bottom: 0,
        right: 0,
        child: Container(width: size, height: width, color: color),
      ),
      Positioned(
        bottom: 0,
        right: 0,
        child: Container(width: width, height: size, color: color),
      ),
    ];
  }
}
