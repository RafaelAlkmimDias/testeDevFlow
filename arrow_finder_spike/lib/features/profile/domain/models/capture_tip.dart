/// Modelo para uma dica de captura pré-foto
class CaptureTip {
  final String icon;
  final String title;
  final String description;

  const CaptureTip({
    required this.icon,
    required this.title,
    required this.description,
  });
}

/// Dicas estáticas de pré-captura conforme AC1 da US-002
const List<CaptureTip> preCaptureTips = [
  CaptureTip(
    icon: '\u2600\uFE0F', // ☀️
    title: 'Luz Natural',
    description:
        'Prefira fotografar com luz natural para melhor detecção de cores',
  ),
  CaptureTip(
    icon: '\uD83D\uDCCB', // 📋
    title: 'Fundo Neutro',
    description: 'Use um fundo claro ou neutro para contrastar com as penas',
  ),
  CaptureTip(
    icon: '\uD83C\uDFAF', // 🎯
    title: 'Uma Cor por Vez',
    description: 'Você vai adicionar cada cor das penas separadamente',
  ),
];
