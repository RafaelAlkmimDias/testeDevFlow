# Design Técnico: US-002 - Criar Perfil de Cores via Foto

**Status:** Accepted
**Date:** 2026-01-31
**Updated:** 2026-01-31
**Author:** Architect Agent
**Related Story:** US-002 v2.0
**Phases:** AC1-AC15 (Complete Flow)
**Related ADR:** ADR-004

---

## 1. Visão Geral

### Objetivo
Implementar o fluxo completo de criação de perfil de cores, desde as orientações iniciais até o salvamento do perfil. O usuário captura fotos das penas das flechas e extrai cores usando uma região fixa com zoom/pan.

### Escopo Completo (Todas as Fases)

| Fase | ACs | Descrição | Status |
|------|-----|-----------|--------|
| **Phase 1** | AC1-AC2 | Orientações + Câmera | ✅ DONE |
| **Phase 2** | AC3-AC6 | Zoom/Pan + Extração + Compensação | ✅ DONE |
| **Phase 3** | AC7-AC11 | Avisos + Cores Especiais + Loop | ⏳ PENDING |
| **Phase 4** | AC12-AC15 | Nome + Validações + Salvamento | ⏳ PENDING |

---

## 2. Arquitetura de Componentes

### 2.1 Estrutura de Pastas Proposta

```
lib/features/profile/
├── data/
│   └── profile_repository.dart        # CRUD de perfis (futuro)
├── domain/
│   ├── models/
│   │   ├── color_profile.dart         # Modelo de perfil
│   │   └── profile_color.dart         # Modelo de cor individual
│   └── profile_state.dart             # Estados do fluxo
├── presentation/
│   ├── create_profile/
│   │   ├── create_profile_screen.dart # Orquestrador do fluxo
│   │   ├── pre_capture_tips_page.dart # AC1: Orientações
│   │   ├── capture_photo_page.dart    # AC2-3: Câmera
│   │   ├── select_color_page.dart     # AC4-5: Zoom/Pan + Extração
│   │   ├── color_list_page.dart       # AC10-11: Lista de cores
│   │   └── name_profile_page.dart     # AC12-14: Nome + Salvar
│   └── widgets/
│       ├── tip_card.dart              # Card de dica individual
│       └── color_chip.dart            # Chip de cor extraída
```

### 2.2 Diagrama de Fluxo (AC1 → AC2)

```
┌──────────────────┐
│   Home Screen    │
│  (Lista Perfis)  │
└────────┬─────────┘
         │ tap "Novo Perfil"
         ▼
┌──────────────────────────────────────────────────────────────┐
│                    CreateProfileScreen                        │
│  (StatefulWidget - Orquestrador com PageView/Navigator)      │
├──────────────────────────────────────────────────────────────┤
│                                                               │
│   ┌─────────────────────┐                                    │
│   │ PreCaptureTipsPage  │ ◄── AC1: Orientações               │
│   │                     │                                    │
│   │  ☀️ Luz natural     │                                    │
│   │  📋 Fundo neutro    │                                    │
│   │  🎯 Uma cor/vez     │                                    │
│   │                     │                                    │
│   │ [ENTENDI, CAPTURAR] │                                    │
│   └──────────┬──────────┘                                    │
│              │                                                │
│              ▼                                                │
│   ┌─────────────────────┐                                    │
│   │  CapturePhotoPage   │ ◄── AC2-3: Câmera                  │
│   │                     │                                    │
│   │  - Flash = OFF      │                                    │
│   │  - Res >= 1080p     │                                    │
│   │  - [CAPTURAR]       │                                    │
│   └─────────────────────┘                                    │
│                                                               │
└──────────────────────────────────────────────────────────────┘
```

---

## 3. Design Detalhado: AC1 - Orientações Pré-Captura

### 3.1 Modelo de Dados

```dart
// lib/features/profile/domain/models/capture_tip.dart

/// Modelo para uma dica de captura
class CaptureTip {
  final String icon;      // Emoji ou IconData key
  final String title;     // Título curto
  final String description; // Descrição completa

  const CaptureTip({
    required this.icon,
    required this.title,
    required this.description,
  });
}

/// Dicas estáticas conforme AC1
const List<CaptureTip> preCaptureTips = [
  CaptureTip(
    icon: '☀️',
    title: 'Luz Natural',
    description: 'Prefira fotografar com luz natural para melhor detecção de cores',
  ),
  CaptureTip(
    icon: '📋',
    title: 'Fundo Neutro',
    description: 'Use um fundo claro ou neutro para contrastar com as penas',
  ),
  CaptureTip(
    icon: '🎯',
    title: 'Uma Cor por Vez',
    description: 'Você vai adicionar cada cor das penas separadamente',
  ),
];
```

### 3.2 Widget: PreCaptureTipsPage

```dart
// lib/features/profile/presentation/create_profile/pre_capture_tips_page.dart

/// Tela de orientações pré-captura (AC1)
///
/// Exibe dicas para o usuário antes de iniciar a captura de fotos.
/// Decisão: Usar lista simples em vez de PageView para as dicas,
/// pois são apenas 3 itens e o usuário deve ver todas de uma vez.
class PreCaptureTipsPage extends StatelessWidget {
  final VoidCallback onContinue;

  const PreCaptureTipsPage({
    super.key,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            const _TipsHeader(),

            const SizedBox(height: 32),

            // Tips List
            Expanded(
              child: ListView.separated(
                itemCount: preCaptureTips.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  return TipCard(tip: preCaptureTips[index]);
                },
              ),
            ),

            const SizedBox(height: 24),

            // CTA Button
            ElevatedButton(
              onPressed: onContinue,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('ENTENDI, CAPTURAR'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TipsHeader extends StatelessWidget {
  const _TipsHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(
          Icons.tips_and_updates_outlined,
          size: 64,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 16),
        Text(
          'Dicas para melhor detecção',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'Siga estas orientações para obter cores mais precisas',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
```

### 3.3 Widget: TipCard

```dart
// lib/features/profile/presentation/widgets/tip_card.dart

/// Card individual para exibir uma dica de captura
class TipCard extends StatelessWidget {
  final CaptureTip tip;

  const TipCard({super.key, required this.tip});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.5),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            // Emoji icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Text(
                tip.icon,
                style: const TextStyle(fontSize: 24),
              ),
            ),

            const SizedBox(width: 16),

            // Text content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tip.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tip.description,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

---

## 4. Design Detalhado: AC2 - Configuração da Câmera

### 4.1 Decisões Técnicas

| Decisão | Escolha | Justificativa |
|---------|---------|---------------|
| **Package de câmera** | `camera` (oficial) | Já em uso no projeto, bem mantido |
| **Flash** | `FlashMode.off` forçado | Evita reflexos/cores "lavadas" |
| **Resolução** | `ResolutionPreset.high` (1080p) | Balanceio entre qualidade e performance |
| **Formato** | JPEG para foto | Formato padrão, compressão boa |
| **Orientação** | Portrait only durante captura | UX consistente |

### 4.2 Configuração de Câmera

```dart
// lib/features/profile/presentation/create_profile/capture_photo_page.dart

/// Configurações da câmera para captura de perfil
class ProfileCameraConfig {
  /// Preset de resolução (mínimo 1080p)
  static const resolutionPreset = ResolutionPreset.high;

  /// Flash SEMPRE desligado (AC2)
  static const flashMode = FlashMode.off;

  /// Usar câmera traseira
  static const lensDirection = CameraLensDirection.back;

  /// Habilitar auto-focus
  static const enableAudio = false;
}

/// Inicialização da câmera com configurações de perfil
Future<CameraController> initializeProfileCamera(
  List<CameraDescription> cameras,
) async {
  // Encontrar câmera traseira
  final backCamera = cameras.firstWhere(
    (c) => c.lensDirection == ProfileCameraConfig.lensDirection,
    orElse: () => cameras.first,
  );

  final controller = CameraController(
    backCamera,
    ProfileCameraConfig.resolutionPreset,
    enableAudio: ProfileCameraConfig.enableAudio,
    imageFormatGroup: ImageFormatGroup.jpeg, // Para foto
  );

  await controller.initialize();

  // Forçar flash OFF (AC2)
  await controller.setFlashMode(ProfileCameraConfig.flashMode);

  return controller;
}
```

### 4.3 Widget: CapturePhotoPage (Estrutura)

```dart
// lib/features/profile/presentation/create_profile/capture_photo_page.dart

/// Tela de captura de foto para extração de cor (AC2-3)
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

class _CapturePhotoPageState extends State<CapturePhotoPage> {
  CameraController? _controller;
  bool _isInitialized = false;
  bool _isCapturing = false;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      // Handle no camera error
      return;
    }

    _controller = await initializeProfileCamera(cameras);

    if (mounted) {
      setState(() => _isInitialized = true);
    }
  }

  Future<void> _capturePhoto() async {
    if (_isCapturing || _controller == null) return;

    setState(() => _isCapturing = true);

    try {
      final photo = await _controller!.takePicture();
      widget.onPhotoCaptured(photo);
    } catch (e) {
      // Handle capture error
      debugPrint('Capture error: $e');
    } finally {
      if (mounted) {
        setState(() => _isCapturing = false);
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Capturar Pena'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: widget.onBack,
        ),
      ),
      body: _isInitialized
          ? _buildCameraView()
          : const Center(child: CircularProgressIndicator()),
    );
  }

  Widget _buildCameraView() {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Camera preview
        CameraPreview(_controller!),

        // Guide overlay (área sugerida de enquadramento)
        const _CaptureGuideOverlay(),

        // Instructions
        Positioned(
          top: 16,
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
        ),

        // Capture button
        Positioned(
          bottom: 32,
          left: 0,
          right: 0,
          child: Center(
            child: _CaptureButton(
              onPressed: _capturePhoto,
              isCapturing: _isCapturing,
            ),
          ),
        ),

        // Flash indicator (OFF)
        Positioned(
          top: 16,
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
                Text('Flash OFF', style: TextStyle(color: Colors.white, fontSize: 12)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
```

---

## 5. Integração: CreateProfileScreen (Orquestrador)

```dart
// lib/features/profile/presentation/create_profile/create_profile_screen.dart

/// Estados do fluxo de criação de perfil
enum CreateProfileStep {
  tips,       // AC1: Orientações
  capture,    // AC2-3: Câmera
  select,     // AC4-5: Selecionar cor
  colors,     // AC10-11: Lista de cores
  name,       // AC12-14: Nomear e salvar
}

/// Orquestrador do fluxo de criação de perfil
class CreateProfileScreen extends StatefulWidget {
  const CreateProfileScreen({super.key});

  @override
  State<CreateProfileScreen> createState() => _CreateProfileScreenState();
}

class _CreateProfileScreenState extends State<CreateProfileScreen> {
  CreateProfileStep _currentStep = CreateProfileStep.tips;

  XFile? _capturedPhoto;
  final List<ProfileColor> _colors = [];

  void _goToCapture() {
    setState(() => _currentStep = CreateProfileStep.capture);
  }

  void _onPhotoCaptured(XFile photo) {
    _capturedPhoto = photo;
    setState(() => _currentStep = CreateProfileStep.select);
  }

  void _goBackToTips() {
    setState(() => _currentStep = CreateProfileStep.tips);
  }

  // ... outros métodos de navegação

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        // Confirmar se deseja descartar
        if (_colors.isNotEmpty) {
          return await _showDiscardConfirmation();
        }
        return true;
      },
      child: switch (_currentStep) {
        CreateProfileStep.tips => PreCaptureTipsPage(
          onContinue: _goToCapture,
        ),
        CreateProfileStep.capture => CapturePhotoPage(
          onPhotoCaptured: _onPhotoCaptured,
          onBack: _goBackToTips,
        ),
        // ... outros steps
        _ => const Placeholder(),
      },
    );
  }

  Future<bool> _showDiscardConfirmation() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Descartar perfil?'),
        content: const Text('Você tem cores adicionadas que serão perdidas.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCELAR'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('DESCARTAR'),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}
```

---

## 6. Decisões de Design

### 6.1 Por que usar StatefulWidget ao invés de estado global?

| Opção | Prós | Contras |
|-------|------|---------|
| StatefulWidget local | Simples, scoped, fácil de entender | Estado perdido ao sair da tela |
| Riverpod/Provider | Persistência, testável, reativo | Overhead, mais código |
| GetX | Menos boilerplate | Menos controle, magic |

**Decisão**: Usar StatefulWidget para o fluxo de criação (self-contained). O estado não precisa persistir se o usuário sair - ele vai recomeçar. Para a lista de perfis salvos, usar persistência local (SharedPreferences/Hive).

### 6.2 Por que mostrar todas as dicas de uma vez?

- São apenas 3 dicas (não justifica carousel)
- Usuário deve ver todas antes de prosseguir
- Evita cliques desnecessários
- Padrão de UX comum para orientações curtas

### 6.3 Por que forçar portrait?

- Câmera de fotos funciona melhor em portrait
- UI de seleção de cor é otimizada para portrait
- Consistência com outras apps de câmera
- Simplifica desenvolvimento (menos estados)

---

## 7. Requisitos Não-Funcionais

### 7.1 Performance

| Métrica | Target | Como Medir |
|---------|--------|------------|
| Tempo de abertura da câmera | < 2s | DevTools timeline |
| Tempo de captura de foto | < 500ms | Timestamp no código |
| Transição entre páginas | < 300ms | AnimatedSwitcher duration |
| Memória durante fluxo | < 150MB | DevTools memory |

### 7.2 Acessibilidade

- TalkBack/VoiceOver: Labels em todos os botões
- Contraste: Mínimo 4.5:1 para textos
- Touch targets: Mínimo 48x48dp
- Motion: Respeitar preferências do sistema

---

## 8. Estimativa de Implementação

### AC1: Orientações Pré-Captura

| Componente | Complexidade | Estimativa |
|------------|--------------|------------|
| `CaptureTip` model | Trivial | 15min |
| `TipCard` widget | Simples | 30min |
| `PreCaptureTipsPage` | Simples | 45min |
| Integração no fluxo | Simples | 30min |
| Testes | Médio | 1h |
| **Total AC1** | - | **~3h** |

### AC2: Configuração da Câmera

| Componente | Complexidade | Estimativa |
|------------|--------------|------------|
| `ProfileCameraConfig` | Trivial | 15min |
| `CapturePhotoPage` base | Médio | 1.5h |
| Overlay de guia | Simples | 30min |
| Tratamento de erros | Médio | 45min |
| Testes | Médio | 1h |
| **Total AC2** | - | **~4h** |

**Total AC1 + AC2: ~7h**

---

## 9. Dependências

### Packages Necessários

```yaml
# Já no projeto
camera: ^0.10.x        # Captura de foto
permission_handler: ^11.x  # Permissões

# Não são necessários novos packages para AC1/AC2
```

### Dependências Internas

- `StorageService` (existente) - para salvar perfis
- `AppTheme` (existente) - para estilos consistentes

---

## 10. Testes Recomendados

### Widget Tests

```dart
// test/features/profile/presentation/pre_capture_tips_page_test.dart

void main() {
  group('PreCaptureTipsPage', () {
    testWidgets('should display all three tips', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: PreCaptureTipsPage(onContinue: () {}),
        ),
      );

      expect(find.text('Luz Natural'), findsOneWidget);
      expect(find.text('Fundo Neutro'), findsOneWidget);
      expect(find.text('Uma Cor por Vez'), findsOneWidget);
    });

    testWidgets('should call onContinue when button pressed', (tester) async {
      var called = false;

      await tester.pumpWidget(
        MaterialApp(
          home: PreCaptureTipsPage(onContinue: () => called = true),
        ),
      );

      await tester.tap(find.text('ENTENDI, CAPTURAR'));
      expect(called, isTrue);
    });
  });
}
```

### Integration Tests

```dart
// integration_test/create_profile_flow_test.dart

void main() {
  testWidgets('should navigate from tips to camera', (tester) async {
    await tester.pumpWidget(const ArrowFinderApp(...));

    // Navegar para criar perfil
    await tester.tap(find.text('Novo Perfil'));
    await tester.pumpAndSettle();

    // Verificar tela de tips
    expect(find.text('Dicas para melhor detecção'), findsOneWidget);

    // Prosseguir
    await tester.tap(find.text('ENTENDI, CAPTURAR'));
    await tester.pumpAndSettle();

    // Verificar tela de câmera
    expect(find.text('Capturar Pena'), findsOneWidget);
  });
}
```

---

## 11. Riscos e Mitigações

| Risco | Probabilidade | Impacto | Mitigação |
|-------|---------------|---------|-----------|
| Câmera não disponível | Baixa | Alto | Fallback com picker de galeria |
| Permissão negada | Média | Alto | Tela explicativa + botão para configurações |
| Foto muito escura | Média | Médio | Compensação de luz (AC6, próxima task) |
| Device sem câmera traseira | Baixa | Baixo | Usar câmera frontal como fallback |

---

# PHASE 2: Seleção de Cor com Zoom/Pan (AC3-AC6)

## 12. Design: SelectColorPage

### 12.1 Arquitetura de Zoom/Pan

```
┌─────────────────────────────────────────────────────────────┐
│                    SelectColorPage                           │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  ┌───────────────────────────────────────────────────────┐  │
│  │                InteractiveViewer                       │  │
│  │  ┌─────────────────────────────────────────────────┐  │  │
│  │  │                                                  │  │  │
│  │  │              Image (foto capturada)             │  │  │
│  │  │              - Pinch to zoom                    │  │  │
│  │  │              - Pan to move                      │  │  │
│  │  │                                                  │  │  │
│  │  └─────────────────────────────────────────────────┘  │  │
│  └───────────────────────────────────────────────────────┘  │
│                                                              │
│       ┌─────────────────────────────────────────────┐        │
│       │          REGIÃO FIXA (80x80dp)              │        │
│       │       - Sempre centralizada na tela         │        │
│       │       - Border com cor de feedback          │        │
│       │       - Crosshair no centro                 │        │
│       └─────────────────────────────────────────────┘        │
│                                                              │
│  ┌───────────────────────────────────────────────────────┐  │
│  │  Preview: [███] Vermelho (H: 0°, S: 85%, V: 90%)     │  │
│  └───────────────────────────────────────────────────────┘  │
│                                                              │
│         [ EXTRAIR ESTA COR ]    [ TIRAR OUTRA ]            │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

### 12.2 Estrutura de Dados Ampliada

```dart
// lib/features/profile/domain/models/profile_color.dart

/// Cor extraída do perfil com metadados
class ProfileColor {
  final String id;           // UUID único
  final int r, g, b;         // RGB (0-255)
  final double h, s, v;      // HSV (H: 0-360, S/V: 0-1)
  final double tolerance;    // Tolerância de detecção (0-1, default 0.15)
  final bool isAchromatic;   // true para preto/branco/cinza
  final bool wasCompensated; // true se passou por compensação de luz
  final DateTime createdAt;

  const ProfileColor({
    required this.id,
    required this.r,
    required this.g,
    required this.b,
    required this.h,
    required this.s,
    required this.v,
    this.tolerance = 0.15,
    this.isAchromatic = false,
    this.wasCompensated = false,
    required this.createdAt,
  });

  /// Verifica se é similar a outra cor (para evitar duplicatas)
  bool isSimilarTo(ProfileColor other) {
    if (isAchromatic && other.isAchromatic) {
      // Para cores acromáticas, comparar apenas V
      return (v - other.v).abs() < 0.15;
    }

    // Para cores cromáticas, comparar H, S, V
    final deltaH = _circularDistance(h, other.h, 360);
    final deltaS = (s - other.s).abs();
    final deltaV = (v - other.v).abs();

    return deltaH < 10 && deltaS < 0.15 && deltaV < 0.15;
  }

  static double _circularDistance(double a, double b, double max) {
    final diff = (a - b).abs();
    return diff > max / 2 ? max - diff : diff;
  }

  /// Converte para Color do Flutter
  Color toColor() => Color.fromRGBO(r, g, b, 1.0);

  /// Serialização JSON
  Map<String, dynamic> toJson() => {
    'id': id,
    'r': r, 'g': g, 'b': b,
    'h': h, 's': s, 'v': v,
    'tolerance': tolerance,
    'isAchromatic': isAchromatic,
    'wasCompensated': wasCompensated,
    'createdAt': createdAt.toIso8601String(),
  };

  factory ProfileColor.fromJson(Map<String, dynamic> json) => ProfileColor(
    id: json['id'],
    r: json['r'], g: json['g'], b: json['b'],
    h: json['h'].toDouble(),
    s: json['s'].toDouble(),
    v: json['v'].toDouble(),
    tolerance: json['tolerance']?.toDouble() ?? 0.15,
    isAchromatic: json['isAchromatic'] ?? false,
    wasCompensated: json['wasCompensated'] ?? false,
    createdAt: DateTime.parse(json['createdAt']),
  );
}

/// Perfil completo de cores
class ColorProfile {
  final String id;
  final String name;
  final List<ProfileColor> colors;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool isDefault;

  static const int maxColors = 5;

  const ColorProfile({
    required this.id,
    required this.name,
    required this.colors,
    required this.createdAt,
    this.updatedAt,
    this.isDefault = false,
  });

  bool get canAddMore => colors.length < maxColors;
  int get colorCount => colors.length;

  ColorProfile copyWith({
    String? name,
    List<ProfileColor>? colors,
    DateTime? updatedAt,
    bool? isDefault,
  }) => ColorProfile(
    id: id,
    name: name ?? this.name,
    colors: colors ?? this.colors,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    isDefault: isDefault ?? this.isDefault,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'colors': colors.map((c) => c.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
    'isDefault': isDefault,
  };

  factory ColorProfile.fromJson(Map<String, dynamic> json) => ColorProfile(
    id: json['id'],
    name: json['name'],
    colors: (json['colors'] as List)
        .map((c) => ProfileColor.fromJson(c))
        .toList(),
    createdAt: DateTime.parse(json['createdAt']),
    updatedAt: json['updatedAt'] != null
        ? DateTime.parse(json['updatedAt'])
        : null,
    isDefault: json['isDefault'] ?? false,
  );
}
```

### 12.3 Algoritmo de Extração de Cor

```dart
// lib/features/profile/domain/services/color_extraction_service.dart

import 'dart:ui' as ui;
import 'package:image/image.dart' as img;

/// Serviço de extração de cor de região da imagem
class ColorExtractionService {
  /// Tamanho da região de seleção em dp
  static const double selectionSizeDp = 80.0;

  /// Extrai a cor dominante de uma região da imagem
  ///
  /// [imageBytes] - bytes da imagem JPEG
  /// [centerX], [centerY] - centro da região em coordenadas da imagem
  /// [regionSize] - tamanho da região em pixels
  Future<ExtractionResult> extractDominantColor({
    required Uint8List imageBytes,
    required double centerX,
    required double centerY,
    required double regionSize,
    required double imageWidth,
    required double imageHeight,
  }) async {
    // Decodificar imagem
    final image = img.decodeImage(imageBytes);
    if (image == null) {
      return ExtractionResult.error('Falha ao decodificar imagem');
    }

    // Calcular região em coordenadas da imagem
    final halfSize = regionSize / 2;
    final x1 = (centerX - halfSize).clamp(0, image.width - 1).toInt();
    final y1 = (centerY - halfSize).clamp(0, image.height - 1).toInt();
    final x2 = (centerX + halfSize).clamp(0, image.width - 1).toInt();
    final y2 = (centerY + halfSize).clamp(0, image.height - 1).toInt();

    // Coletar pixels da região
    final pixels = <HSVColor>[];
    for (var y = y1; y <= y2; y++) {
      for (var x = x1; x <= x2; x++) {
        final pixel = image.getPixel(x, y);
        final r = pixel.r.toInt();
        final g = pixel.g.toInt();
        final b = pixel.b.toInt();
        pixels.add(_rgbToHsv(r, g, b));
      }
    }

    if (pixels.isEmpty) {
      return ExtractionResult.error('Região vazia');
    }

    // Calcular cor média (dominante para região pequena)
    final avgHsv = _calculateAverageHSV(pixels);

    // Aplicar compensação de iluminação
    final compensated = _compensateIllumination(avgHsv);
    final wasCompensated = compensated != avgHsv;

    // Detectar se é cor acromática
    final isAchromatic = _isAchromaticColor(compensated);

    // Converter de volta para RGB
    final rgb = _hsvToRgb(compensated);

    return ExtractionResult.success(
      color: ProfileColor(
        id: _generateUuid(),
        r: rgb.$1,
        g: rgb.$2,
        b: rgb.$3,
        h: compensated.h,
        s: compensated.s,
        v: compensated.v,
        isAchromatic: isAchromatic,
        wasCompensated: wasCompensated,
        createdAt: DateTime.now(),
      ),
    );
  }

  /// Compensa condições de iluminação (AC6)
  HSVColor _compensateIllumination(HSVColor original) {
    var h = original.h;
    var s = original.s;
    var v = original.v;

    // Sombra: V < 40% → aumentar brilho
    if (v < 0.40) {
      v = (v + 0.20).clamp(0.0, 1.0);
    }

    // Superexposição: V > 90% E S < 20% → aumentar saturação
    if (v > 0.90 && s < 0.20) {
      s = (s + 0.15).clamp(0.0, 1.0);
    }

    // H permanece inalterado (preservar matiz original)
    return HSVColor(h: h, s: s, v: v);
  }

  /// Detecta se a cor é acromática (preto/branco/cinza)
  bool _isAchromaticColor(HSVColor color) {
    // Preto: V < 20%
    if (color.v < 0.20) return true;

    // Branco: V > 85% AND S < 15%
    if (color.v > 0.85 && color.s < 0.15) return true;

    // Cinza: S < 15% AND 20% <= V <= 85%
    if (color.s < 0.15 && color.v >= 0.20 && color.v <= 0.85) return true;

    return false;
  }

  /// Calcula média HSV de uma lista de pixels
  /// Usa média circular para Hue
  HSVColor _calculateAverageHSV(List<HSVColor> pixels) {
    if (pixels.isEmpty) return const HSVColor(h: 0, s: 0, v: 0);

    // Média circular para Hue (evita problema de 0° vs 360°)
    double sinSum = 0, cosSum = 0;
    double sSum = 0, vSum = 0;

    for (final pixel in pixels) {
      final hRad = pixel.h * (3.14159265 / 180);
      sinSum += sin(hRad);
      cosSum += cos(hRad);
      sSum += pixel.s;
      vSum += pixel.v;
    }

    final avgH = atan2(sinSum, cosSum) * (180 / 3.14159265);
    final normalizedH = avgH < 0 ? avgH + 360 : avgH;

    return HSVColor(
      h: normalizedH,
      s: sSum / pixels.length,
      v: vSum / pixels.length,
    );
  }

  HSVColor _rgbToHsv(int r, int g, int b) {
    final rf = r / 255;
    final gf = g / 255;
    final bf = b / 255;

    final max = [rf, gf, bf].reduce((a, b) => a > b ? a : b);
    final min = [rf, gf, bf].reduce((a, b) => a < b ? a : b);
    final delta = max - min;

    double h = 0;
    if (delta != 0) {
      if (max == rf) {
        h = 60 * (((gf - bf) / delta) % 6);
      } else if (max == gf) {
        h = 60 * (((bf - rf) / delta) + 2);
      } else {
        h = 60 * (((rf - gf) / delta) + 4);
      }
    }
    if (h < 0) h += 360;

    final s = max == 0 ? 0.0 : delta / max;
    final v = max;

    return HSVColor(h: h, s: s, v: v);
  }

  (int, int, int) _hsvToRgb(HSVColor hsv) {
    final h = hsv.h;
    final s = hsv.s;
    final v = hsv.v;

    final c = v * s;
    final x = c * (1 - ((h / 60) % 2 - 1).abs());
    final m = v - c;

    double r1, g1, b1;
    if (h < 60) {
      r1 = c; g1 = x; b1 = 0;
    } else if (h < 120) {
      r1 = x; g1 = c; b1 = 0;
    } else if (h < 180) {
      r1 = 0; g1 = c; b1 = x;
    } else if (h < 240) {
      r1 = 0; g1 = x; b1 = c;
    } else if (h < 300) {
      r1 = x; g1 = 0; b1 = c;
    } else {
      r1 = c; g1 = 0; b1 = x;
    }

    return (
      ((r1 + m) * 255).round().clamp(0, 255),
      ((g1 + m) * 255).round().clamp(0, 255),
      ((b1 + m) * 255).round().clamp(0, 255),
    );
  }

  String _generateUuid() => DateTime.now().microsecondsSinceEpoch.toString();
}

class HSVColor {
  final double h; // 0-360
  final double s; // 0-1
  final double v; // 0-1

  const HSVColor({required this.h, required this.s, required this.v});

  @override
  bool operator ==(Object other) =>
      other is HSVColor && h == other.h && s == other.s && v == other.v;

  @override
  int get hashCode => Object.hash(h, s, v);
}

class ExtractionResult {
  final ProfileColor? color;
  final String? error;
  final bool isSuccess;

  const ExtractionResult.success({required this.color})
      : error = null,
        isSuccess = true;

  const ExtractionResult.error(this.error)
      : color = null,
        isSuccess = false;
}
```

### 12.4 Widget: SelectColorPage

```dart
// lib/features/profile/presentation/create_profile/select_color_page.dart

/// Tela de seleção de cor com zoom/pan (AC3-AC6)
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
  final TransformationController _transformController = TransformationController();
  final ColorExtractionService _extractionService = ColorExtractionService();

  ui.Image? _loadedImage;
  Uint8List? _imageBytes;
  ProfileColor? _previewColor;
  bool _isExtracting = false;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _loadImage();
    _transformController.addListener(_onTransformChanged);
  }

  Future<void> _loadImage() async {
    final bytes = await File(widget.photo.path).readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();

    setState(() {
      _imageBytes = bytes;
      _loadedImage = frame.image;
    });

    // Extrair cor inicial (centro da imagem)
    _extractColorAtCenter();
  }

  void _onTransformChanged() {
    // Debounce para evitar extrações excessivas durante zoom/pan
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 100), () {
      _extractColorAtCenter();
    });
  }

  Future<void> _extractColorAtCenter() async {
    if (_imageBytes == null || _loadedImage == null) return;

    // Calcular posição do centro da região fixa na imagem original
    final screenCenter = _getScreenCenter();
    final imageCoords = _screenToImageCoordinates(screenCenter);

    // Calcular tamanho da região em pixels da imagem
    final regionSizePixels = _getRegionSizeInImagePixels();

    final result = await _extractionService.extractDominantColor(
      imageBytes: _imageBytes!,
      centerX: imageCoords.dx,
      centerY: imageCoords.dy,
      regionSize: regionSizePixels,
      imageWidth: _loadedImage!.width.toDouble(),
      imageHeight: _loadedImage!.height.toDouble(),
    );

    if (result.isSuccess && mounted) {
      setState(() => _previewColor = result.color);
    }
  }

  Offset _getScreenCenter() {
    final size = MediaQuery.of(context).size;
    return Offset(size.width / 2, size.height / 2);
  }

  Offset _screenToImageCoordinates(Offset screenPos) {
    // Inverter transformação para obter coordenadas na imagem
    final matrix = _transformController.value;
    final inverted = Matrix4.inverted(matrix);

    // Aplicar transformação inversa
    final vector = inverted.transform3(Vector3(screenPos.dx, screenPos.dy, 0));

    return Offset(vector.x, vector.y);
  }

  double _getRegionSizeInImagePixels() {
    // Converter 80dp para pixels da imagem considerando zoom
    final scale = _transformController.value.getMaxScaleOnAxis();
    final devicePixelRatio = MediaQuery.of(context).devicePixelRatio;

    // 80dp * devicePixelRatio / zoom = tamanho em pixels da imagem
    return (ColorExtractionService.selectionSizeDp * devicePixelRatio) / scale;
  }

  Future<void> _confirmExtraction() async {
    if (_previewColor == null) return;

    setState(() => _isExtracting = true);

    // Pequeno delay para feedback visual
    await Future.delayed(const Duration(milliseconds: 300));

    widget.onColorExtracted(_previewColor!);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _transformController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Selecionar Cor', style: TextStyle(color: Colors.white)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: widget.onBack,
        ),
      ),
      extendBodyBehindAppBar: true,
      body: _loadedImage == null
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : _buildContent(),
    );
  }

  Widget _buildContent() {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Imagem com zoom/pan
        InteractiveViewer(
          transformationController: _transformController,
          minScale: 1.0,
          maxScale: 5.0,
          boundaryMargin: const EdgeInsets.all(100),
          child: Image.file(
            File(widget.photo.path),
            fit: BoxFit.contain,
          ),
        ),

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
                children: [
                  Text(
                    _previewColor != null
                        ? _getColorName(_previewColor!)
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
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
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
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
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
              onPressed: _previewColor != null && !_isExtracting
                  ? _confirmExtraction
                  : null,
              icon: _isExtracting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: const Text('EXTRAIR ESTA COR'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getColorName(ProfileColor color) {
    // Mapeamento simplificado de hue para nome de cor
    if (color.isAchromatic) {
      if (color.v < 0.20) return 'Preto';
      if (color.v > 0.85) return 'Branco';
      return 'Cinza';
    }

    final h = color.h;
    if (h < 15 || h >= 345) return 'Vermelho';
    if (h < 45) return 'Laranja';
    if (h < 75) return 'Amarelo';
    if (h < 150) return 'Verde';
    if (h < 210) return 'Ciano';
    if (h < 270) return 'Azul';
    if (h < 330) return 'Roxo';
    return 'Magenta';
  }
}

/// Região fixa de seleção (80x80dp, sempre centralizada)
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
    const width = 2.0;

    return [
      Positioned(top: 0, left: 0, child: Container(width: size, height: width, color: Colors.white)),
      Positioned(top: 0, left: 0, child: Container(width: width, height: size, color: Colors.white)),
      Positioned(top: 0, right: 0, child: Container(width: size, height: width, color: Colors.white)),
      Positioned(top: 0, right: 0, child: Container(width: width, height: size, color: Colors.white)),
      Positioned(bottom: 0, left: 0, child: Container(width: size, height: width, color: Colors.white)),
      Positioned(bottom: 0, left: 0, child: Container(width: width, height: size, color: Colors.white)),
      Positioned(bottom: 0, right: 0, child: Container(width: size, height: width, color: Colors.white)),
      Positioned(bottom: 0, right: 0, child: Container(width: width, height: size, color: Colors.white)),
    ];
  }
}
```

---

# PHASE 3: Avisos e Cores Especiais (AC7-AC11)

## 13. Design: Sistema de Avisos

### 13.0 Visão Geral do Sistema de Avisos

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           Color Warning Flow                                 │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                              │
│  ProfileColor ──▶ ColorWarningService.checkWarnings() ──▶ List<ColorWarning>│
│                              │                                              │
│          ┌───────────────────┼───────────────────┐                         │
│          ▼                   ▼                   ▼                         │
│    isSimilarTo?       isGreenRange?       isAchromatic?                    │
│    (priority: 1)      (priority: 2)       (priority: 4)                    │
│          │                   │                   │                         │
│          └───────────────────┴───────────────────┘                         │
│                              │                                              │
│                              ▼                                              │
│                    Sorted by priority                                       │
│                              │                                              │
│                              ▼                                              │
│               Sequential ColorWarningDialog                                 │
│                  (one at a time)                                           │
│                              │                                              │
│          ┌───────────────────┼───────────────────┐                         │
│          ▼                   ▼                   ▼                         │
│    chooseAnother        keep/keepBoth         replace                      │
│    (ABORT flow)      (continue to next)   (remove similar)                 │
│                                                                              │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 13.0.1 Warning Priority System

Warnings are processed in priority order (1 = highest):

| Priority | Type | Rationale |
|----------|------|-----------|
| 1 | `similarExists` | Duplicate prevention is most important |
| 2 | `problematicGreen` | Green/grass very common in outdoor use |
| 3 | `problematicBrown` | Brown/dirt also common outdoors |
| 4 | `achromatic` | Informational only, lowest impact |

### 13.0.2 Edge Cases Handled

| Edge Case | Behavior |
|-----------|----------|
| Color on boundary (H=60° exactly) | **Inclusive** - triggers warning (`>=` and `<=`) |
| Multiple warnings (green + similar) | **Sequential** dialogs, abort on "chooseAnother" |
| Cancel during warning sequence | **Abort entire sequence**, return to color selection |
| Achromatic warning | **Single "Entendi" button** (informational only) |

### 13.1 Detecção de Cores Problemáticas (AC7-AC9)

```dart
// lib/features/profile/domain/services/color_warning_service.dart

/// Tipos de aviso para cores (ordered by priority)
enum ColorWarningType {
  similarExists,      // Priority 1: Cor similar já existe no perfil
  problematicGreen,   // Priority 2: Verde próximo a grama/folhas
  problematicBrown,   // Priority 3: Marrom próximo a terra/madeira
  achromatic,         // Priority 4: Preto/branco/cinza (informational)

  /// Returns the priority (lower = higher priority)
  int get priority => index;
}

/// Aviso de cor
class ColorWarning {
  final ColorWarningType type;
  final String title;
  final String message;
  final bool isBlocking; // false = apenas informativo

  const ColorWarning({
    required this.type,
    required this.title,
    required this.message,
    this.isBlocking = false,
  });
}

/// Serviço de validação de cores
class ColorWarningService {
  /// Ranges HSV para cores problemáticas
  static const _greenRange = (
    hMin: 60.0, hMax: 150.0,
    sMin: 0.30, sMax: 1.0,
    vMin: 0.20, vMax: 0.80,
  );

  static const _brownRange = (
    hMin: 15.0, hMax: 40.0,
    sMin: 0.30, sMax: 0.70,
    vMin: 0.20, vMax: 0.60,
  );

  /// Verifica se a cor gera avisos
  /// Retorna lista de avisos ORDENADOS por prioridade (priority 1 primeiro)
  List<ColorWarning> checkWarnings(
    ProfileColor color,
    List<ProfileColor> existingColors,
  ) {
    final warnings = <ColorWarning>[];

    // 1. Verificar cor similar existente (AC7) - PRIORITY 1
    for (final existing in existingColors) {
      if (color.isSimilarTo(existing)) {
        warnings.add(ColorWarning(
          type: ColorWarningType.similarExists,
          title: 'Cor similar encontrada',
          message: 'Uma cor muito parecida já existe no perfil.\n\n'
              'Deseja manter ambas ou substituir a anterior?',
          isBlocking: false,
        ));
        break; // Only one similarity warning needed
      }
    }

    // 2. Verificar verde problemático (AC8) - PRIORITY 2
    if (_isInRange(color, _greenRange)) {
      warnings.add(const ColorWarning(
        type: ColorWarningType.problematicGreen,
        title: 'Atenção',
        message: 'Essa cor é parecida com tons encontrados na natureza '
            '(grama, folhas). A detecção pode ser menos precisa em alguns ambientes.\n\n'
            'Deseja manter essa cor mesmo assim?',
        isBlocking: false,
      ));
    }

    // 3. Verificar marrom problemático (AC8) - PRIORITY 3
    if (_isInRange(color, _brownRange)) {
      warnings.add(const ColorWarning(
        type: ColorWarningType.problematicBrown,
        title: 'Atenção',
        message: 'Essa cor é parecida com tons de terra ou madeira. '
            'A detecção pode ser menos precisa em alguns ambientes.\n\n'
            'Deseja manter essa cor mesmo assim?',
        isBlocking: false,
      ));
    }

    // 4. Verificar cor acromática (AC9) - PRIORITY 4 (informational)
    if (color.isAchromatic) {
      warnings.add(const ColorWarning(
        type: ColorWarningType.achromatic,
        title: 'Cor em tons neutros',
        message: 'Cores em tons de preto, branco ou cinza podem ter '
            'detecção menos precisa devido a variações de luz e sombra.',
        isBlocking: false,
      ));
    }

    // Sort by priority (already in order, but explicit for clarity)
    warnings.sort((a, b) => a.type.priority.compareTo(b.type.priority));

    return warnings;
  }

  /// Verifica se a cor está dentro de um range HSV
  /// Usa comparação INCLUSIVA (>= e <=) para boundaries
  bool _isInRange(
    ProfileColor color,
    ({double hMin, double hMax, double sMin, double sMax, double vMin, double vMax}) range,
  ) {
    // INCLUSIVE boundaries: H=60° exactly triggers green warning
    return color.h >= range.hMin && color.h <= range.hMax &&
           color.s >= range.sMin && color.s <= range.sMax &&
           color.v >= range.vMin && color.v <= range.vMax;
  }
}
```

### 13.2 Diálogos de Aviso

```dart
// lib/features/profile/presentation/widgets/color_warning_dialog.dart

/// Resultado do diálogo de aviso
enum WarningDialogResult {
  keep,           // Manter a cor
  chooseAnother,  // Escolher outra
  keepBoth,       // Manter ambas (para similarExists)
  replace,        // Substituir anterior (para similarExists)
}

/// Diálogo de aviso educado
class ColorWarningDialog extends StatelessWidget {
  final ColorWarning warning;

  const ColorWarningDialog({super.key, required this.warning});

  static Future<WarningDialogResult?> show(
    BuildContext context,
    ColorWarning warning,
  ) {
    return showDialog<WarningDialogResult>(
      context: context,
      barrierDismissible: false,
      builder: (context) => ColorWarningDialog(warning: warning),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Icon(
            _getIcon(),
            color: _getIconColor(),
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              warning.title,
              style: const TextStyle(fontSize: 18),
            ),
          ),
        ],
      ),
      content: Text(
        warning.message,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          height: 1.4,
        ),
      ),
      actions: _buildActions(context),
    );
  }

  IconData _getIcon() {
    switch (warning.type) {
      case ColorWarningType.problematicGreen:
      case ColorWarningType.problematicBrown:
        return Icons.info_outline;
      case ColorWarningType.achromatic:
        return Icons.contrast;
      case ColorWarningType.similarExists:
        return Icons.compare_arrows;
    }
  }

  Color _getIconColor() {
    switch (warning.type) {
      case ColorWarningType.problematicGreen:
      case ColorWarningType.problematicBrown:
        return Colors.orange;
      case ColorWarningType.achromatic:
        return Colors.grey;
      case ColorWarningType.similarExists:
        return Colors.blue;
    }
  }

  List<Widget> _buildActions(BuildContext context) {
    switch (warning.type) {
      case ColorWarningType.similarExists:
        // Different actions for similarity warning
        return [
          TextButton(
            onPressed: () => Navigator.pop(context, WarningDialogResult.replace),
            child: const Text('SUBSTITUIR ANTERIOR'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, WarningDialogResult.keepBoth),
            child: const Text('MANTER AMBAS'),
          ),
        ];

      case ColorWarningType.achromatic:
        // Achromatic is informational only - single "Entendi" button
        return [
          ElevatedButton(
            onPressed: () => Navigator.pop(context, WarningDialogResult.keep),
            child: const Text('ENTENDI'),
          ),
        ];

      case ColorWarningType.problematicGreen:
      case ColorWarningType.problematicBrown:
      default:
        // Green/Brown: standard keep/choose another
        return [
          TextButton(
            onPressed: () => Navigator.pop(context, WarningDialogResult.chooseAnother),
            child: const Text('ESCOLHER OUTRA'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, WarningDialogResult.keep),
            child: const Text('SIM, MANTER'),
          ),
        ];
    }
  }
}

// 13.2.1 Warning Processing in CreateProfileScreen
//
// Sequential processing of warnings:
//
// void _onColorExtracted(ProfileColor color) async {
//   final warnings = _warningService.checkWarnings(color, _colors);
//
//   for (final warning in warnings) {
//     final result = await ColorWarningDialog.show(context, warning);
//
//     switch (result) {
//       case WarningDialogResult.chooseAnother:
//         // Abort entire sequence, return to selection
//         return;
//
//       case WarningDialogResult.replace:
//         // Remove similar color, continue to add new
//         _colors.removeWhere((c) => color.isSimilarTo(c));
//         break;
//
//       case WarningDialogResult.keep:
//       case WarningDialogResult.keepBoth:
//       case null:
//         // Continue to next warning
//         break;
//     }
//   }
//
//   // All warnings processed, add color
//   _colors.add(color);
// }
```

### 13.3 Design: ColorListPage (AC10-AC11)

```dart
// lib/features/profile/presentation/create_profile/color_list_page.dart

/// Tela de lista de cores do perfil (AC10-AC11)
class ColorListPage extends StatelessWidget {
  final List<ProfileColor> colors;
  final Function(ProfileColor) onRemoveColor;
  final VoidCallback onAddMore;
  final VoidCallback onFinalize;
  final bool canAddMore;

  const ColorListPage({
    super.key,
    required this.colors,
    required this.onRemoveColor,
    required this.onAddMore,
    required this.onFinalize,
    required this.canAddMore,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Cores do Perfil (${colors.length}/5)'),
      ),
      body: Column(
        children: [
          // Lista de cores
          Expanded(
            child: colors.isEmpty
                ? const _EmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: colors.length,
                    itemBuilder: (context, index) {
                      return _ColorCard(
                        color: colors[index],
                        onRemove: () => _confirmRemove(context, colors[index]),
                      );
                    },
                  ),
          ),

          // Botões de ação
          _buildActions(context),
        ],
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (canAddMore && colors.length < 5) ...[
              Text(
                'Adicionar outra cor?',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
            ],

            if (!canAddMore)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text('Limite de 5 cores atingido'),
                    ),
                  ],
                ),
              ),

            Row(
              children: [
                if (canAddMore && colors.length < 5)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onAddMore,
                      child: const Text('SIM, MAIS UMA'),
                    ),
                  ),
                if (canAddMore && colors.length < 5)
                  const SizedBox(width: 16),
                Expanded(
                  flex: canAddMore && colors.length < 5 ? 1 : 2,
                  child: ElevatedButton(
                    onPressed: colors.isNotEmpty ? onFinalize : null,
                    child: const Text('FINALIZAR'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmRemove(BuildContext context, ProfileColor color) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remover cor?'),
        content: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.toColor(),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Text('Esta cor será removida do perfil.'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCELAR'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('REMOVER'),
          ),
        ],
      ),
    );

    if (result == true) {
      onRemoveColor(color);
    }
  }
}

class _ColorCard extends StatelessWidget {
  final ProfileColor color;
  final VoidCallback onRemove;

  const _ColorCard({
    required this.color,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(color.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        color: Colors.red,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) async => true,
      onDismissed: (_) => onRemove(),
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: ListTile(
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.toColor(),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.black12),
            ),
          ),
          title: Text(_getColorName(color)),
          subtitle: Text(
            'H: ${color.h.toStringAsFixed(0)}° '
            'S: ${(color.s * 100).toStringAsFixed(0)}% '
            'V: ${(color.v * 100).toStringAsFixed(0)}%',
          ),
          trailing: IconButton(
            icon: const Icon(Icons.close),
            onPressed: onRemove,
          ),
        ),
      ),
    );
  }

  String _getColorName(ProfileColor color) {
    if (color.isAchromatic) {
      if (color.v < 0.20) return 'Preto';
      if (color.v > 0.85) return 'Branco';
      return 'Cinza';
    }

    final h = color.h;
    if (h < 15 || h >= 345) return 'Vermelho';
    if (h < 45) return 'Laranja';
    if (h < 75) return 'Amarelo';
    if (h < 150) return 'Verde';
    if (h < 210) return 'Ciano';
    if (h < 270) return 'Azul';
    if (h < 330) return 'Roxo';
    return 'Magenta';
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.palette_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 16),
          Text(
            'Nenhuma cor adicionada',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.outline,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tire uma foto para extrair a primeira cor',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }
}
```

---

# PHASE 4: Nome, Validações e Salvamento (AC12-AC15)

## 14. Design: ProfileNameValidator (NOVO - 2026-02-01)

### Decisão ADR-004 D19: Regras de Validação de Nome

| Regra | Decisão |
|-------|---------|
| Emoji | **NÃO permitir** |
| Caracteres especiais | Apenas **# e -** permitidos |
| Acentos | **Permitir** (português) |
| Caracteres invisíveis | **Remover silenciosamente** |
| Validação | **Tempo real + submit** |

### Caracteres Permitidos
```
a-z A-Z 0-9         (alfanuméricos)
À-ÿ                 (acentos Latin-1)
' '                 (espaço, normalizado)
'-'                 (hífen)
'#'                 (hashtag)
```

### Caracteres Rejeitados
```
🏹🎯❤️              (emoji)
@ ! $ % & * ( ) etc (especiais)
\u200B \uFEFF etc   (invisíveis)
```

```dart
// lib/features/profile/domain/services/profile_name_validator.dart

/// Validador de nome de perfil
class ProfileNameValidator {
  static const int minLength = 1;
  static const int maxLength = 30;

  /// Caracteres permitidos: letras (com acentos), números, espaço, hífen, #
  static final _allowedPattern = RegExp(r'^[a-zA-ZÀ-ÿ0-9\s\-#]+$');

  /// Caracteres invisíveis a remover
  static final _invisibleChars = RegExp(
    r'[\u200B-\u200D\uFEFF\u00AD\u200E\u200F\u202A-\u202E]'
  );

  /// Espaços múltiplos
  static final _multipleSpaces = RegExp(r'\s{2,}');

  /// Resultado da validação
  ValidationResult validate(String? input) {
    if (input == null || input.isEmpty) {
      return ValidationResult.invalid(
        'Digite um nome para o perfil',
        ProfileNameError.empty,
      );
    }

    final sanitized = sanitize(input);

    if (sanitized.isEmpty) {
      return ValidationResult.invalid(
        'Digite um nome para o perfil',
        ProfileNameError.empty,
      );
    }

    if (sanitized.length > maxLength) {
      return ValidationResult.invalid(
        'Nome do perfil deve ter no máximo $maxLength caracteres',
        ProfileNameError.tooLong,
      );
    }

    if (!_allowedPattern.hasMatch(sanitized)) {
      return ValidationResult.invalid(
        'Nome contém caracteres não permitidos',
        ProfileNameError.invalidChars,
      );
    }

    return ValidationResult.valid(sanitized);
  }

  /// Sanitiza o nome
  String sanitize(String input) {
    return input
        .replaceAll(_invisibleChars, '')
        .trim()
        .replaceAll(_multipleSpaces, ' ');
  }

  /// Conta caracteres válidos
  int countValidChars(String input) => sanitize(input).length;
}

/// Resultado da validação
class ValidationResult {
  final bool isValid;
  final String? sanitizedValue;
  final String? errorMessage;
  final ProfileNameError? errorType;

  const ValidationResult.valid(this.sanitizedValue)
      : isValid = true,
        errorMessage = null,
        errorType = null;

  const ValidationResult.invalid(this.errorMessage, this.errorType)
      : isValid = false,
        sanitizedValue = null;
}

enum ProfileNameError { empty, tooLong, invalidChars }
```

## 14.1 Design: NameProfilePage (ATUALIZADO)

```dart
// lib/features/profile/presentation/create_profile/name_profile_page.dart

/// Tela de nomear perfil com validação em tempo real (AC12-AC14)
class NameProfilePage extends StatefulWidget {
  final List<ProfileColor> colors;
  final Function(String name) onSave;
  final VoidCallback onBack;

  const NameProfilePage({
    super.key,
    required this.colors,
    required this.onSave,
    required this.onBack,
  });

  @override
  State<NameProfilePage> createState() => _NameProfilePageState();
}

class _NameProfilePageState extends State<NameProfilePage> {
  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _validator = ProfileNameValidator();

  bool _isSaving = false;
  String? _inlineError;
  int _charCount = 0;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    final text = _nameController.text;
    final count = _validator.countValidChars(text);

    setState(() {
      _charCount = count;
      if (text.isNotEmpty) {
        final result = _validator.validate(text);
        _inlineError = result.isValid ? null : result.errorMessage;
      } else {
        _inlineError = null;
      }
    });
  }

  String? _validateOnSubmit(String? value) {
    final result = _validator.validate(value);
    return result.isValid ? null : result.errorMessage;
  }

  Future<void> _save() async {
    final sanitized = _validator.sanitize(_nameController.text);
    _nameController.text = sanitized;

    if (!_formKey.currentState!.validate()) return;
    if (widget.colors.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Adicione pelo menos uma cor ao perfil'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    await Future.delayed(const Duration(milliseconds: 300));
    widget.onSave(sanitized);
  }

  @override
  void dispose() {
    _nameController.removeListener(_onTextChanged);
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isOverLimit = _charCount > ProfileNameValidator.maxLength;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nomear Perfil'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: widget.onBack,
        ),
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildColorPreview(),
                    const SizedBox(height: 32),
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'Nome do Perfil',
                        hintText: 'Ex: Minhas Easton Carbon',
                        helperText: 'Letras, números, espaço, hífen e # permitidos',
                        errorText: _inlineError,
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.label_outline),
                        suffix: Text(
                          '$_charCount/${ProfileNameValidator.maxLength}',
                          style: TextStyle(
                            color: isOverLimit ? Colors.red : null,
                            fontWeight: isOverLimit ? FontWeight.bold : null,
                          ),
                        ),
                      ),
                      textCapitalization: TextCapitalization.words,
                      validator: _validateOnSubmit,
                      onFieldSubmitted: (_) => _save(),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Emoji e caracteres especiais (exceto # e -) não são permitidos',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton.icon(
                  onPressed: _isSaving || isOverLimit ? null : _save,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: const Text('SALVAR PERFIL'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildColorPreview() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cores do Perfil',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: widget.colors.map((color) {
                return Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: color.toColor(),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.black12),
                    boxShadow: [
                      BoxShadow(
                        color: color.toColor().withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            Text(
              '${widget.colors.length} ${widget.colors.length == 1 ? 'cor' : 'cores'}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

## 15. Design: ProfileRepository

```dart
// lib/features/profile/data/profile_repository.dart

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Repositório de perfis de cores
class ProfileRepository {
  static const _key = 'color_profiles';

  final SharedPreferences _prefs;

  ProfileRepository(this._prefs);

  /// Obtém todos os perfis salvos
  List<ColorProfile> getAll() {
    final json = _prefs.getString(_key);
    if (json == null) return [];

    final list = jsonDecode(json) as List;
    return list.map((e) => ColorProfile.fromJson(e)).toList();
  }

  /// Salva um novo perfil
  Future<ColorProfile> save(ColorProfile profile) async {
    final profiles = getAll();
    profiles.add(profile);
    await _persist(profiles);
    return profile;
  }

  /// Atualiza um perfil existente
  Future<ColorProfile> update(ColorProfile profile) async {
    final profiles = getAll();
    final index = profiles.indexWhere((p) => p.id == profile.id);
    if (index == -1) throw Exception('Profile not found');

    profiles[index] = profile;
    await _persist(profiles);
    return profile;
  }

  /// Remove um perfil
  Future<void> delete(String id) async {
    final profiles = getAll();
    profiles.removeWhere((p) => p.id == id);
    await _persist(profiles);
  }

  /// Define perfil como padrão
  Future<void> setDefault(String id) async {
    final profiles = getAll();
    for (var i = 0; i < profiles.length; i++) {
      profiles[i] = profiles[i].copyWith(
        isDefault: profiles[i].id == id,
      );
    }
    await _persist(profiles);
  }

  /// Obtém o perfil padrão (ou primeiro disponível)
  ColorProfile? getDefault() {
    final profiles = getAll();
    if (profiles.isEmpty) return null;
    return profiles.firstWhere(
      (p) => p.isDefault,
      orElse: () => profiles.first,
    );
  }

  Future<void> _persist(List<ColorProfile> profiles) async {
    final json = jsonEncode(profiles.map((p) => p.toJson()).toList());
    await _prefs.setString(_key, json);
  }
}
```

---

## 16. Atualização do CreateProfileScreen (Orquestrador Completo)

```dart
// lib/features/profile/presentation/create_profile/create_profile_screen.dart

/// Orquestrador completo do fluxo de criação de perfil
class _CreateProfileScreenState extends State<CreateProfileScreen> {
  CreateProfileStep _currentStep = CreateProfileStep.tips;

  XFile? _capturedPhoto;
  final List<ProfileColor> _colors = [];
  final ColorWarningService _warningService = ColorWarningService();

  // ... navigation methods ...

  void _onColorExtracted(ProfileColor color) async {
    // Verificar avisos
    final warnings = _warningService.checkWarnings(color, _colors);

    for (final warning in warnings) {
      final result = await ColorWarningDialog.show(context, warning);

      if (result == WarningDialogResult.chooseAnother) {
        // Voltar para seleção
        return;
      }

      if (result == WarningDialogResult.replace) {
        // Remover cor similar e adicionar nova
        _colors.removeWhere((c) => color.isSimilarTo(c));
        break;
      }

      // WarningDialogResult.keep ou keepBoth: continuar
    }

    // Adicionar cor
    _colors.add(color);

    // Verificar limite
    if (_colors.length >= ColorProfile.maxColors) {
      setState(() => _currentStep = CreateProfileStep.name);
    } else {
      setState(() => _currentStep = CreateProfileStep.colors);
    }
  }

  void _onSaveProfile(String name) async {
    final profile = ColorProfile(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      colors: _colors,
      createdAt: DateTime.now(),
    );

    final prefs = await SharedPreferences.getInstance();
    final repository = ProfileRepository(prefs);
    await repository.save(profile);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Perfil criado com sucesso!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop(profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentStep == CreateProfileStep.tips && _colors.isEmpty,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          final shouldPop = await _onWillPop();
          if (shouldPop && context.mounted) {
            Navigator.of(context).pop();
          }
        }
      },
      child: switch (_currentStep) {
        CreateProfileStep.tips => PreCaptureTipsPage(
            onContinue: _goToCapture,
          ),
        CreateProfileStep.capture => CapturePhotoPage(
            onPhotoCaptured: _onPhotoCaptured,
            onBack: _colors.isEmpty ? _goBackToTips : _goBackToColors,
          ),
        CreateProfileStep.select => SelectColorPage(
            photo: _capturedPhoto!,
            onColorExtracted: _onColorExtracted,
            onRetakePhoto: () => setState(() => _currentStep = CreateProfileStep.capture),
            onBack: () => setState(() => _currentStep = CreateProfileStep.capture),
          ),
        CreateProfileStep.colors => ColorListPage(
            colors: _colors,
            onRemoveColor: (c) => setState(() => _colors.remove(c)),
            onAddMore: _goToCapture,
            onFinalize: () => setState(() => _currentStep = CreateProfileStep.name),
            canAddMore: _colors.length < ColorProfile.maxColors,
          ),
        CreateProfileStep.name => NameProfilePage(
            colors: _colors,
            onSave: _onSaveProfile,
            onBack: () => setState(() => _currentStep = CreateProfileStep.colors),
          ),
      },
    );
  }
}
```

---

## 17. Resumo de Arquivos a Criar/Modificar

### Novos Arquivos (Phase 2-4)

| Arquivo | Descrição | Phase |
|---------|-----------|-------|
| `lib/features/profile/domain/models/profile_color.dart` | Modelos ProfileColor e ColorProfile | 2 |
| `lib/features/profile/domain/services/color_extraction_service.dart` | Extração e compensação de cor | 2 |
| `lib/features/profile/domain/services/color_warning_service.dart` | Validação e avisos de cores | 3 |
| `lib/features/profile/presentation/create_profile/select_color_page.dart` | Tela de zoom/pan e extração | 2 |
| `lib/features/profile/presentation/create_profile/color_list_page.dart` | Lista de cores do perfil | 3 |
| `lib/features/profile/presentation/create_profile/name_profile_page.dart` | Nomear e salvar perfil | 4 |
| `lib/features/profile/presentation/widgets/color_warning_dialog.dart` | Diálogos de aviso | 3 |
| `lib/features/profile/data/profile_repository.dart` | Persistência de perfis | 4 |

### Arquivos a Modificar

| Arquivo | Modificação | Phase |
|---------|-------------|-------|
| `create_profile_screen.dart` | Adicionar navigation para todas as fases | 2-4 |
| `lib/features/detection/domain/models.dart` | Integrar com novos modelos (se necessário) | 4 |

---

## 18. Próximos Passos

1. ✅ **Phase 1** - AC1/AC2 - DONE (2026-01-31)
2. ✅ **Phase 2** - AC3-AC6 - DONE (2026-01-31)
3. ⏳ **Phase 3** - AC7-AC11:
   - ✅ AC7-AC9 (Avisos de cores) - DONE (2026-01-31)
   - ⏳ AC10-AC11 (Loop de cores) - Design pronto, @builder implementar
4. ⏳ **Phase 4** - AC12-AC15 - @builder implementar
5. ⏳ **QA Review** - @guardian revisar cada fase

### Design AC10/AC11 (Decisões D15-D18)

| Decisão | Descrição |
|---------|-----------|
| D15 | Extrair `ColorListPage` como StatelessWidget |
| D16 | Usar `Dismissible` para swipe-to-delete |
| D17 | Usar `confirmDismiss` para confirmação |
| D18 | SnackBar + delay 800ms ao atingir 5 cores |

**Arquivos a criar:**
- `lib/features/profile/presentation/create_profile/color_list_page.dart`
- `test/profile/color_list_page_test.dart` (~13 testes)

---

## Related Stories

- **US-002**: Criar Perfil de Cores via Foto (v2.0)
- **US-001**: Onboarding (dependência)
- **US-003**: Detecção em Tempo Real (usa perfis criados aqui)
- **US-005**: Gerenciar Perfis (CRUD de perfis)

## Related ADRs

- **ADR-001**: Abordagem de Processamento de Imagem
- **ADR-002**: Arquitetura de Detecção em Tempo Real
- **ADR-004**: Arquitetura de Criação de Perfil ✅

---

*Design criado pelo Architect Agent - v2.0 (2026-01-31)*

---

# PHASE 5: Salvar Perfil (AC14-AC15) - Design Técnico

**Added:** 2026-02-01
**Author:** Architect Agent
**Status:** Ready for Implementation

---

## 19. Arquitetura de Persistência

### 19.1 Visão Geral

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                         Profile Persistence Layer                             │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                               │
│  ┌────────────────────────┐       ┌─────────────────────────────────────┐   │
│  │   CreateProfileScreen  │       │          HomeScreen                  │   │
│  │   - Salvar novo perfil │       │   - Listar perfis                   │   │
│  │   - Loading state      │       │   - Highlight novo perfil (2s)      │   │
│  └──────────┬─────────────┘       └─────────────────┬───────────────────┘   │
│             │                                        │                        │
│             │  saveProfile(profile)                  │  getAllProfiles()     │
│             │                                        │                        │
│             ▼                                        ▼                        │
│  ┌──────────────────────────────────────────────────────────────────────┐   │
│  │                       ProfileRepository (Interface)                    │   │
│  │                                                                        │   │
│  │   Future<List<ColorProfile>> getAllProfiles()                         │   │
│  │   Future<ColorProfile?> getProfileById(String id)                     │   │
│  │   Future<ColorProfile?> getDefaultProfile()                           │   │
│  │   Future<void> saveProfile(ColorProfile profile)                      │   │
│  │   Future<void> deleteProfile(String id)                               │   │
│  │   Future<void> setDefaultProfile(String id)                           │   │
│  │   Future<bool> isFirstProfile()                                       │   │
│  │   Future<int> getProfileCount()                                       │   │
│  └──────────────────────────────────────────────────────────────────────┘   │
│                                    │                                          │
│                                    │ implements                               │
│                                    ▼                                          │
│  ┌──────────────────────────────────────────────────────────────────────┐   │
│  │                    ProfileRepositoryImpl                               │   │
│  │                                                                        │   │
│  │   - Usa StorageService existente                                      │   │
│  │   - JSON serialization via ColorProfile.toJson/fromJson              │   │
│  │   - Armazena lista de perfis em única chave                          │   │
│  └──────────────────────────────────────────────────────────────────────┘   │
│                                    │                                          │
│                                    │ uses                                     │
│                                    ▼                                          │
│  ┌──────────────────────────────────────────────────────────────────────┐   │
│  │                       StorageService (existente)                       │   │
│  │                                                                        │   │
│  │   - SharedPreferences implementation                                  │   │
│  │   - Key: 'color_profiles'                                             │   │
│  │   - Value: JSON string                                                │   │
│  └──────────────────────────────────────────────────────────────────────┘   │
│                                                                               │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 19.2 Interface ProfileRepository

```dart
// lib/features/profile/data/profile_repository.dart

import '../domain/models/profile_color.dart';

/// Interface abstrata para persistência de perfis
///
/// Permite trocar implementação (SharedPreferences → Hive → SQLite)
/// sem impactar código consumidor.
abstract class ProfileRepository {
  /// Retorna todos os perfis salvos, ordenados por data de criação (mais recente primeiro)
  Future<List<ColorProfile>> getAllProfiles();

  /// Retorna perfil por ID, ou null se não encontrado
  Future<ColorProfile?> getProfileById(String id);

  /// Retorna o perfil marcado como default, ou null se nenhum
  Future<ColorProfile?> getDefaultProfile();

  /// Salva novo perfil ou atualiza existente (por ID)
  ///
  /// Se é o primeiro perfil, marca automaticamente como default.
  /// Throws [ProfileSaveException] em caso de erro de persistência.
  Future<void> saveProfile(ColorProfile profile);

  /// Remove perfil por ID
  ///
  /// Se o perfil removido era default, marca o próximo mais recente como default.
  /// Throws [ProfileNotFoundException] se ID não existir.
  Future<void> deleteProfile(String id);

  /// Define perfil como default (desmarca anterior)
  ///
  /// Throws [ProfileNotFoundException] se ID não existir.
  Future<void> setDefaultProfile(String id);

  /// Verifica se é o primeiro perfil do usuário
  Future<bool> isFirstProfile();

  /// Retorna quantidade de perfis salvos
  Future<int> getProfileCount();
}

/// Exceção para erros de salvamento
class ProfileSaveException implements Exception {
  final String message;
  final Object? cause;

  ProfileSaveException(this.message, [this.cause]);

  @override
  String toString() => 'ProfileSaveException: $message';
}

/// Exceção para perfil não encontrado
class ProfileNotFoundException implements Exception {
  final String profileId;

  ProfileNotFoundException(this.profileId);

  @override
  String toString() => 'ProfileNotFoundException: Profile $profileId not found';
}
```

### 19.3 Implementação ProfileRepositoryImpl

```dart
// lib/features/profile/data/profile_repository_impl.dart

import 'dart:convert';
import '../../../core/storage/storage_service.dart';
import '../domain/models/profile_color.dart';
import 'profile_repository.dart';

/// Implementação de ProfileRepository usando StorageService (SharedPreferences)
class ProfileRepositoryImpl implements ProfileRepository {
  final StorageService _storage;

  /// Chave para armazenar lista de perfis
  static const String _profilesKey = 'color_profiles';

  ProfileRepositoryImpl(this._storage);

  @override
  Future<List<ColorProfile>> getAllProfiles() async {
    final jsonString = await _storage.getString(_profilesKey);
    if (jsonString == null || jsonString.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> jsonList = json.decode(jsonString);
      final profiles = jsonList
          .map((j) => ColorProfile.fromJson(j as Map<String, dynamic>))
          .toList();

      // Ordenar por data de criação (mais recente primeiro)
      profiles.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return profiles;
    } catch (e) {
      // Log error, return empty list
      return [];
    }
  }

  @override
  Future<ColorProfile?> getProfileById(String id) async {
    final profiles = await getAllProfiles();
    try {
      return profiles.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<ColorProfile?> getDefaultProfile() async {
    final profiles = await getAllProfiles();
    try {
      return profiles.firstWhere((p) => p.isDefault);
    } catch (_) {
      // Se não há default, retorna o primeiro
      return profiles.isNotEmpty ? profiles.first : null;
    }
  }

  @override
  Future<void> saveProfile(ColorProfile profile) async {
    try {
      final profiles = await getAllProfiles();

      // Verificar se é update ou insert
      final existingIndex = profiles.indexWhere((p) => p.id == profile.id);

      ColorProfile profileToSave = profile;

      if (existingIndex >= 0) {
        // Update: substituir existente
        profiles[existingIndex] = profile;
      } else {
        // Insert: adicionar novo
        // Se é o primeiro perfil, marcar como default
        if (profiles.isEmpty) {
          profileToSave = profile.copyWith(isDefault: true);
        }
        profiles.insert(0, profileToSave); // Mais recente primeiro
      }

      await _saveProfiles(profiles);
    } catch (e) {
      throw ProfileSaveException('Erro ao salvar perfil', e);
    }
  }

  @override
  Future<void> deleteProfile(String id) async {
    final profiles = await getAllProfiles();
    final index = profiles.indexWhere((p) => p.id == id);

    if (index < 0) {
      throw ProfileNotFoundException(id);
    }

    final wasDefault = profiles[index].isDefault;
    profiles.removeAt(index);

    // Se removeu o default, marcar o primeiro como novo default
    if (wasDefault && profiles.isNotEmpty) {
      profiles[0] = profiles[0].copyWith(isDefault: true);
    }

    await _saveProfiles(profiles);
  }

  @override
  Future<void> setDefaultProfile(String id) async {
    final profiles = await getAllProfiles();
    final index = profiles.indexWhere((p) => p.id == id);

    if (index < 0) {
      throw ProfileNotFoundException(id);
    }

    // Desmarcar todos como default, marcar apenas o selecionado
    final updatedProfiles = profiles.map((p) {
      return p.copyWith(isDefault: p.id == id);
    }).toList();

    await _saveProfiles(updatedProfiles);
  }

  @override
  Future<bool> isFirstProfile() async {
    final profiles = await getAllProfiles();
    return profiles.isEmpty;
  }

  @override
  Future<int> getProfileCount() async {
    final profiles = await getAllProfiles();
    return profiles.length;
  }

  /// Persiste lista de perfis no storage
  Future<void> _saveProfiles(List<ColorProfile> profiles) async {
    final jsonList = profiles.map((p) => p.toJson()).toList();
    final jsonString = json.encode(jsonList);
    await _storage.setString(_profilesKey, jsonString);
  }
}
```

---

## 20. Fluxo de Salvamento

### 20.1 Diagrama de Sequência

```
┌─────────────┐     ┌──────────────────┐     ┌──────────────────┐     ┌───────────┐
│    User     │     │  NameProfilePage │     │ProfileRepository │     │ HomeScreen│
└──────┬──────┘     └────────┬─────────┘     └────────┬─────────┘     └─────┬─────┘
       │                      │                        │                     │
       │  tap "Salvar"        │                        │                     │
       │─────────────────────>│                        │                     │
       │                      │                        │                     │
       │                      │ setState(isSaving: true)                     │
       │                      │────────────────────────│                     │
       │                      │                        │                     │
       │                      │ isFirstProfile()       │                     │
       │                      │───────────────────────>│                     │
       │                      │                        │                     │
       │                      │<───────────────────────│                     │
       │                      │   true/false           │                     │
       │                      │                        │                     │
       │                      │ saveProfile(profile)   │                     │
       │                      │───────────────────────>│                     │
       │                      │                        │                     │
       │                      │                        │ _saveProfiles()     │
       │                      │                        │────────────────────│
       │                      │                        │                    │
       │                      │<───────────────────────│                     │
       │                      │   success/error        │                     │
       │                      │                        │                     │
       ├──────────────────────┼── If SUCCESS ──────────┼─────────────────────┤
       │                      │                        │                     │
       │                      │ showSnackBar("Sucesso")│                     │
       │                      │────────────────────────│                     │
       │                      │                        │                     │
       │                      │ Navigator.pop(profile) │                     │
       │                      │──────────────────────────────────────────────>│
       │                      │                        │                     │
       │                      │                        │                     │ highlight(2s)
       │                      │                        │                     │─────────────│
       │                      │                        │                     │             │
       ├──────────────────────┼── If ERROR ────────────┼─────────────────────┤             │
       │                      │                        │                     │             │
       │                      │ setState(isSaving:false)                     │             │
       │                      │────────────────────────│                     │             │
       │                      │                        │                     │             │
       │                      │ showSnackBar("Erro")   │                     │             │
       │                      │────────────────────────│                     │             │
       │                      │                        │                     │             │
```

### 20.2 Estados do Botão Salvar

```
Estados:
┌────────┐     tap      ┌─────────┐    success    ┌──────────┐
│  idle  │ ─────────────> loading │ ────────────────> navigate │
└────────┘              └─────────┘               └──────────┘
    ▲                        │
    │        error           │
    └────────────────────────┘

Regras:
- idle: botão habilitado, sem loading
- loading: botão desabilitado, mostra CircularProgressIndicator
- navigate: redireciona para HomeScreen
- error: volta para idle, mostra SnackBar de erro
```

### 20.3 Modificações no NameProfilePage

O `NameProfilePage` atual precisa ser modificado para:

1. Receber `ProfileRepository` como dependência
2. Implementar lógica de salvamento com loading state
3. Tratar erros de persistência
4. Navegar após sucesso

**Modificações necessárias:**

```dart
// Adicionar ao construtor:
final ProfileRepository repository;

// Modificar _save():
Future<void> _save() async {
  // 1. Sanitizar e validar (já existente)
  final sanitized = _validator.sanitize(_nameController.text);
  if (!_formKey.currentState!.validate()) return;
  if (widget.colors.isEmpty) {
    _showError('Adicione pelo menos uma cor ao perfil');
    return;
  }

  // 2. Iniciar loading
  setState(() => _isSaving = true);

  try {
    // 3. Verificar se é primeiro perfil
    final isFirst = await widget.repository.isFirstProfile();

    // 4. Criar perfil com UUID
    final profile = ColorProfile(
      id: const Uuid().v4(),
      name: sanitized,
      colors: List.from(widget.colors),
      createdAt: DateTime.now(),
      isDefault: isFirst,
    );

    // 5. Salvar
    await widget.repository.saveProfile(profile);

    // 6. Sucesso - mostrar toast e navegar
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil criado com sucesso!')),
      );
      Navigator.of(context).pop(profile);
    }
  } on ProfileSaveException {
    // 7. Erro de persistência
    if (mounted) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erro ao salvar. Tente novamente.')),
      );
    }
  }
}
```

---

## 21. HomeScreen com Lista de Perfis

### 21.1 Mockup da Lista

```
┌─────────────────────────────────────────┐
│  Arrow Finder           [⚙️]            │
├─────────────────────────────────────────┤
│                                         │
│  ┌─────────────────────────────────┐    │
│  │ ⭐ Minhas Easton Carbon         │    │ ← Default (star icon)
│  │    🔴 🟡 🔵                      │    │
│  │    3 cores • Criado há 2h       │    │
│  └─────────────────────────────────┘    │
│                                         │
│  ┌─────────────────────────────────┐    │ ← Highlight (novo perfil)
│  │ ✨ Flechas Competição ✨        │    │   Background primary
│  │    🔴 🟢 ⚪ 🟣                   │    │   Pulse animation 2s
│  │    4 cores • Criado agora       │    │
│  └─────────────────────────────────┘    │
│                                         │
│  ┌─────────────────────────────────┐    │
│  │    Treino Semanal               │    │
│  │    🔴                            │    │
│  │    1 cor • Criado há 3 dias     │    │
│  └─────────────────────────────────┘    │
│                                         │
│                    [+ Novo Perfil]      │
└─────────────────────────────────────────┘
```

### 21.2 ProfileCard com Highlight

```dart
// lib/features/profile/presentation/widgets/profile_card.dart

class ProfileCard extends StatefulWidget {
  final ColorProfile profile;
  final bool isHighlighted; // true para novo perfil
  final VoidCallback? onTap;
  final VoidCallback? onSetDefault;

  const ProfileCard({...});
}

class _ProfileCardState extends State<ProfileCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    if (widget.isHighlighted) {
      _setupHighlightAnimation();
    }
  }

  void _setupHighlightAnimation() {
    _controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.02).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    // Parar após 2 segundos
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) _controller.stop();
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget card = Card(
      elevation: widget.isHighlighted ? 4 : 1,
      color: widget.isHighlighted
          ? Theme.of(context).colorScheme.primaryContainer
          : null,
      child: ListTile(
        leading: _buildColorPreview(),
        title: _buildTitle(),
        subtitle: _buildSubtitle(),
        onTap: widget.onTap,
        trailing: _buildTrailing(),
      ),
    );

    if (widget.isHighlighted) {
      return AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (context, child) => Transform.scale(
          scale: _pulseAnimation.value,
          child: child,
        ),
        child: card,
      );
    }

    return card;
  }
}
```

---

## 22. Dependências

### 22.1 Package uuid

Adicionar ao `pubspec.yaml`:

```yaml
dependencies:
  # ... existentes ...
  uuid: ^4.2.2  # Geração de UUID v4
```

### 22.2 StorageKeys Update

Adicionar chave para perfis:

```dart
// lib/core/storage/storage_service.dart

abstract class StorageKeys {
  // Existentes
  static const String onboardingCompleted = 'onboarding_completed';
  static const String onboardingCompletedAt = 'onboarding_completed_at';
  static const String onboardingLastSlide = 'onboarding_last_slide';

  // NEW - Phase 5
  static const String colorProfiles = 'color_profiles';
}
```

---

## 23. Estimativa de Implementação

| # | Task | Complexidade | Estimativa |
|---|------|--------------|------------|
| T1 | ProfileRepository interface | Trivial | 15min |
| T2 | ProfileRepositoryImpl | Simples | 1h |
| T3 | Add uuid package | Trivial | 5min |
| T4 | Update NameProfilePage save logic | Médio | 1h |
| T5 | Update CreateProfileScreen integration | Simples | 30min |
| T6 | HomeScreen com lista de perfis | Médio | 1.5h |
| T7 | ProfileCard com highlight | Simples | 45min |
| T8 | Testes unitários repository | Médio | 1h |
| T9 | Testes de widget save flow | Médio | 1h |
| | **Total** | | **~7h** |

---

## 24. Testes Recomendados

### 24.1 Testes Unitários - ProfileRepository

```dart
// test/profile/profile_repository_test.dart

void main() {
  group('ProfileRepositoryImpl', () {
    test('getAllProfiles returns empty when no profiles', () async { ... });
    test('getAllProfiles returns sorted by createdAt desc', () async { ... });
    test('saveProfile marks first as default', () async { ... });
    test('saveProfile throws ProfileSaveException on error', () async { ... });
    test('isFirstProfile returns true when empty', () async { ... });
    test('setDefaultProfile unmarks previous default', () async { ... });
    test('deleteProfile updates default if deleted', () async { ... });
  });
}
```

### 24.2 Testes de Widget - Save Flow

```dart
// test/profile/save_profile_flow_test.dart

void main() {
  group('NameProfilePage save flow', () {
    testWidgets('shows loading when saving', (tester) async { ... });
    testWidgets('shows success snackbar on save', (tester) async { ... });
    testWidgets('shows error snackbar on failure', (tester) async { ... });
    testWidgets('button disabled when no colors', (tester) async { ... });
  });
}
```

---

## 25. Decisões de Design Finais (ADR-004 D20-D27)

| ID | Decisão | Rationale |
|----|---------|-----------|
| D20 | SnackBar para erro de persistência | Não-bloqueante, permite retry imediato |
| D21 | CircularProgressIndicator no botão | Padrão comum, feedback visual claro |
| D22 | Desabilitar botão durante save | Previne double-tap/submit |
| D23 | Pop com resultado (profile) | Permite HomeScreen fazer highlight |
| D24 | UUID v4 para ID | Unicidade garantida sem clock |
| D25 | Primeiro perfil como default | UX do onboarding funcional |
| D26 | Highlight animation 2s | Feedback visual de sucesso |
| D27 | ProfileRepository interface | Permite trocar implementação futura |

---

*Phase 5 Design - Architect Agent (2026-02-01)*
