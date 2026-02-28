import 'package:flutter/material.dart';

import '../../core/constants/app_routes.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Início')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _NavCard(
            icon: Icons.people,
            title: 'Crianças',
            subtitle: 'Gerenciar perfis das crianças',
            onTap: () => Navigator.pushNamed(context, AppRoutes.childrenList),
          ),
          const SizedBox(height: 12),
          _NavCard(
            icon: Icons.check_circle_outline,
            title: 'Tarefas',
            subtitle: 'Ver e gerenciar tarefas',
            onTap: () => Navigator.pushNamed(context, AppRoutes.tasks),
          ),
          const SizedBox(height: 12),
          _NavCard(
            icon: Icons.star_outline,
            title: 'Recompensas',
            subtitle: 'Sistema de recompensas',
            onTap: () => Navigator.pushNamed(context, AppRoutes.rewards),
          ),
          const SizedBox(height: 12),
          _NavCard(
            icon: Icons.settings,
            title: 'Configurações',
            subtitle: 'Preferências do app',
            onTap: () => Navigator.pushNamed(context, AppRoutes.settings),
          ),
        ],
      ),
    );
  }
}

class _NavCard extends StatelessWidget {
  const _NavCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
