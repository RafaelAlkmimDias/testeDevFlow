import 'package:flutter/material.dart';

import '../../../search/presentation/search_screen.dart';
import '../../data/profile_repository.dart';
import '../../domain/models/profile_color.dart';
import '../create_profile/create_profile_screen.dart';
import '../widgets/profile_card.dart';

/// Tela principal com lista de perfis de cores
///
/// Exibe:
/// - Lista de perfis existentes
/// - Estado vazio com CTA para criar primeiro perfil
/// - FAB para criar novo perfil
/// - Highlight do perfil recém-criado (D26)
class HomeScreen extends StatefulWidget {
  final ProfileRepository repository;

  const HomeScreen({
    super.key,
    required this.repository,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<ColorProfile> _profiles = [];
  bool _isLoading = true;
  String? _highlightedProfileId;

  @override
  void initState() {
    super.initState();
    _loadProfiles();
  }

  Future<void> _loadProfiles() async {
    setState(() => _isLoading = true);

    try {
      final profiles = await widget.repository.getAllProfiles();
      if (mounted) {
        setState(() {
          _profiles = profiles;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erro ao carregar perfis'),
          ),
        );
      }
    }
  }

  Future<void> _navigateToCreateProfile() async {
    final result = await Navigator.of(context).push<ColorProfile>(
      MaterialPageRoute(
        builder: (context) => CreateProfileScreen(
          repository: widget.repository,
        ),
      ),
    );

    // Se um perfil foi criado, recarregar lista e destacar o novo (D26)
    if (result != null && mounted) {
      await _loadProfiles();
      setState(() {
        _highlightedProfileId = result.id;
      });
      // Remover highlight após 2 segundos
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() {
            _highlightedProfileId = null;
          });
        }
      });
    }
  }

  Future<void> _setDefaultProfile(ColorProfile profile) async {
    try {
      await widget.repository.setDefaultProfile(profile.id);
      await _loadProfiles();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${profile.name} definido como padrão'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erro ao definir perfil padrão'),
          ),
        );
      }
    }
  }

  Future<void> _deleteProfile(ColorProfile profile) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir perfil?'),
        content: Text('Tem certeza que deseja excluir "${profile.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCELAR'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('EXCLUIR'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await widget.repository.deleteProfile(profile.id);
        await _loadProfiles();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${profile.name} excluído'),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Erro ao excluir perfil'),
            ),
          );
        }
      }
    }
  }

  /// Navega para a tela de busca com o perfil selecionado (AC1)
  Future<void> _navigateToSearch(ColorProfile profile) async {
    // Verificar se o perfil tem cores (AC2)
    if (profile.colors.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Este perfil nao tem cores. Adicione cores primeiro.'),
        ),
      );
      return;
    }

    final found = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => SearchScreen(profile: profile),
      ),
    );

    // Opcional: fazer algo quando a busca terminar
    if (found == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Busca com ${profile.name} finalizada com sucesso!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _showProfileOptions(ColorProfile profile) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.star_outline),
              title: const Text('Definir como padrão'),
              enabled: !profile.isDefault,
              onTap: () {
                Navigator.pop(context);
                _setDefaultProfile(profile);
              },
            ),
            ListTile(
              leading: Icon(
                Icons.delete_outline,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(
                'Excluir',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                _deleteProfile(profile);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meus Perfis'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _profiles.isEmpty
              ? _buildEmptyState()
              : _buildProfileList(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateToCreateProfile,
        icon: const Icon(Icons.add),
        label: const Text('Novo Perfil'),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.palette_outlined,
              size: 80,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 24),
            Text(
              'Nenhum perfil criado',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Crie seu primeiro perfil de cores para começar a detectar suas flechas',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.outline,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _navigateToCreateProfile,
              icon: const Icon(Icons.add),
              label: const Text('CRIAR PRIMEIRO PERFIL'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileList() {
    return RefreshIndicator(
      onRefresh: _loadProfiles,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _profiles.length,
        itemBuilder: (context, index) {
          final profile = _profiles[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ProfileCard(
              profile: profile,
              isHighlighted: profile.id == _highlightedProfileId,
              onTap: () => _navigateToSearch(profile),
              onLongPress: () => _showProfileOptions(profile),
            ),
          );
        },
      ),
    );
  }
}
