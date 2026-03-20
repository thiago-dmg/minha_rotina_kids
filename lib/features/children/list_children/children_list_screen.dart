import 'package:flutter/material.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/data/api/api_dtos.dart';
import '../../../core/di/repositories.dart';
import '../../../core/network/auth_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/widgets.dart';

class ChildrenListScreen extends StatefulWidget {
  const ChildrenListScreen({super.key});

  @override
  State<ChildrenListScreen> createState() => _ChildrenListScreenState();
}

class _ChildrenListScreenState extends State<ChildrenListScreen> {
  List<ChildDto> _children = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await childrenRepository.getChildren();
      if (!mounted) return;
      setState(() {
        _children = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _selectChild(ChildDto child) async {
    await AuthStorage.setSelectedChildId(child.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${child.name} selecionado(a)')));
  }

  /// Aceita data da API em yyyy-MM-dd (ISO).
  static int _ageFromBirthDate(String? birthDate) {
    if (birthDate == null || birthDate.isEmpty) return 0;
    try {
      final d = DateTime.tryParse(birthDate.trim());
      if (d == null) return 0;
      final today = DateTime.now();
      int age = today.year - d.year;
      if (today.month < d.month || (today.month == d.month && today.day < d.day)) age--;
      return age;
    } catch (_) {
      return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.screenBackground,
      appBar: AppBar(
        title: Text('Crianças', style: AppTextStyles.screenTitle.copyWith(color: AppColors.blueDark)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => Navigator.pushNamed(context, AppRoutes.createChild).then((_) => _load()),
          ),
        ],
      ),
      body: _loading
          ? const RoutineLoading(
              title: 'Carregando...',
              subtitle: 'Buscando crianças',
            )
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_error!, style: AppTextStyles.bodySecondary, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      TextButton(onPressed: _load, child: const Text('Tentar de novo')),
                    ],
                  ),
                )
              : _children.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.people_outline, size: 64, color: AppColors.textHint),
                          const SizedBox(height: 16),
                          Text(
                            'Nenhuma criança cadastrada',
                            style: AppTextStyles.body,
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: AppButton(
                              label: 'Adicionar',
                              onPressed: () => Navigator.pushNamed(context, AppRoutes.createChild).then((_) => _load()),
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _children.length,
                      itemBuilder: (context, index) {
                        final child = _children[index];
                        final age = _ageFromBirthDate(child.birthDate);
                        return AppCard(
                          onTap: () => _selectChild(child),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: AppColors.bluePastel,
                                child: Text(
                                  child.name.substring(0, 1).toUpperCase(),
                                  style: AppTextStyles.cardTitle.copyWith(color: AppColors.blue),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(child.name, style: AppTextStyles.cardTitle),
                                    Text(age > 0 ? '$age anos' : 'Idade não informada', style: AppTextStyles.bodySecondary),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right, color: AppColors.textHint),
                            ],
                          ),
                        );
                      },
                    ),
    );
  }
}
