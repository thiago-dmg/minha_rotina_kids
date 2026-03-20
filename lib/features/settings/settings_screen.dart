import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../core/constants/app_routes.dart';
import '../../features/auth/login/login_screen.dart';
import '../../core/config/env.dart';
import '../../core/data/api/api_dtos.dart';
import '../../core/di/repositories.dart';
import '../../core/navigation/app_router.dart';
import '../../core/network/api_client.dart';
import '../../core/network/auth_storage.dart';
import '../../core/state/current_child.dart';
import '../../core/state/parent_mode.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decorations.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with RouteAware, WidgetsBindingObserver {
  final _nameController = TextEditingController();
  final _birthDateController = TextEditingController();
  List<ChildDto> _children = [];
  ChildDto? _selectedChild;
  bool _loading = true;
  bool _saving = false;
  List<int>? _pickedImageBytes;
  String? _pickedImageFilename;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _redirectToLoginIfNotAuthenticated());
    _loadChildren();
  }

  /// Configurações só podem ser acessadas logado. Se não houver token, manda para Login.
  Future<void> _redirectToLoginIfNotAuthenticated() async {
    final token = await AuthStorage.getToken();
    if (token == null || token.isEmpty) {
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (route) => false);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) {
      AppRouter.routeObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AppRouter.routeObserver.unsubscribe(this);
    _nameController.dispose();
    _birthDateController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _loadChildren();
  }

  @override
  void didPopNext() {
    _loadChildren();
  }

  Future<void> _loadChildren() async {
    setState(() => _loading = true);
    List<ChildDto> list = [];
    ChildDto? selected;
    try {
      list = await childrenRepository.getChildren();
      final selectedId = await AuthStorage.getSelectedChildId();
      if (list.isNotEmpty) {
        selected = selectedId != null &&
                selectedId.isNotEmpty &&
                list.any((c) => c.id == selectedId)
            ? list.firstWhere((c) => c.id == selectedId)
            : list.first;
        await AuthStorage.setSelectedChildId(selected.id);
        await AuthStorage.setCachedChild(selected);
      } else {
        final cached = await AuthStorage.getCachedChild();
        if (cached != null) {
          list = [cached];
          selected = cached;
          await AuthStorage.setSelectedChildId(cached.id);
        }
      }
    } catch (_) {
      final cached = await AuthStorage.getCachedChild();
      if (cached != null) {
        list = [cached];
        selected = cached;
      }
    }
    if (!mounted) return;
    if (selected != null) {
      setCurrentChild(selected);
    } else {
      clearCurrentChild();
    }
    setState(() {
      _children = list;
      _selectedChild = selected;
      if (selected != null) {
        _nameController.text = selected.name;
        _birthDateController.text = _birthDateApiToDisplay(selected.birthDate);
      } else {
        _nameController.clear();
        _birthDateController.clear();
      }
      _loading = false;
    });
  }

  Future<void> _applyChildToUi(ChildDto child, {required bool isUpdate}) async {
    await AuthStorage.setSelectedChildId(child.id);
    await AuthStorage.setCachedChild(child);
    setCurrentChild(child);
    if (!mounted) return;
    setState(() {
      _selectedChild = child;
      _children = [child];
      _nameController.text = child.name;
      _birthDateController.text = _birthDateApiToDisplay(child.birthDate);
      _pickedImageBytes = null;
      _pickedImageFilename = null;
    });
  }

  /// Converte data da API (yyyy-MM-dd) para exibição (dd/MM/yyyy).
  String _birthDateApiToDisplay(String? apiDate) {
    if (apiDate == null || apiDate.isEmpty) return '';
    final parts = apiDate.split('-');
    if (parts.length != 3) return apiDate;
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }

  /// Converte texto digitado (dd/MM/yyyy) para API (yyyy-MM-dd). Retorna vazio se inválido.
  String _birthDateDisplayToApi(String input) {
    final t = input.trim();
    if (t.isEmpty) return '';
    final parts = t.contains('/') ? t.split('/') : t.split('-');
    if (parts.length != 3) return '';
    int day, month, year;
    final a = int.tryParse(parts[0]);
    final b = int.tryParse(parts[1]);
    final c = int.tryParse(parts[2]);
    if (a == null || b == null || c == null) return '';
    if (a > 31 && b <= 12 && c <= 31) {
      year = a;
      month = b;
      day = c;
    } else {
      day = a;
      month = b;
      year = c;
    }
    if (year < 1900 || year > DateTime.now().year) return '';
    if (month < 1 || month > 12 || day < 1 || day > 31) return '';
    return '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
  }

  Future<void> _pickBirthDate() async {
    final current = _birthDateController.text.trim();
    DateTime initial = DateTime.now().subtract(const Duration(days: 365 * 5));
    if (current.isNotEmpty) {
      final api = _birthDateDisplayToApi(current);
      if (api.isNotEmpty) {
        final d = DateTime.tryParse(api);
        if (d != null) initial = d;
      }
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      _birthDateController.text = '${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}';
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final xFile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (xFile == null || !mounted) return;
    final bytes = await xFile.readAsBytes();
    setState(() {
      _pickedImageBytes = bytes;
      _pickedImageFilename = xFile.name;
    });
  }

  Future<void> _saveOrCreateChild() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Informe o nome da criança')));
      return;
    }
    String birthDate = _birthDateDisplayToApi(_birthDateController.text.trim());

    setState(() => _saving = true);
    try {
      final bool isUpdate = _selectedChild != null;
      final child = isUpdate
          ? await childrenRepository.updateChildWithAvatar(
              name,
              birthDate,
              imageBytes: _pickedImageBytes,
              imageFilename: _pickedImageFilename,
            )
          : await childrenRepository.createChildWithAvatar(
              name,
              birthDate,
              imageBytes: _pickedImageBytes,
              imageFilename: _pickedImageFilename,
            );
      if (!mounted) return;
      final hadPhoto = _pickedImageBytes != null && _pickedImageBytes!.isNotEmpty;
      if (child != null) {
        if (!isUpdate) await AuthStorage.setSelectedChildId(child.id);
        await _applyChildToUi(child, isUpdate: isUpdate);
        // Se enviou foto e a resposta não trouxe avatarUrl, o backend pode estar processando; refetch após delay
        if (isUpdate && hadPhoto && (child.avatarUrl == null || child.avatarUrl!.isEmpty)) {
          await Future<void>.delayed(const Duration(milliseconds: 1500));
          if (!mounted) return;
          final list = await childrenRepository.getChildren();
          if (mounted && list.isNotEmpty) {
            final c = list.first;
            await AuthStorage.setSelectedChildId(c.id);
            await _applyChildToUi(c, isUpdate: true);
          }
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(isUpdate ? 'Perfil atualizado!' : 'Perfil da criança criado e salvo!'),
          ));
          // Após criar a criança, redireciona para a tela de Tarefas (não faz sentido ficar em Configurações).
          if (!isUpdate) {
            Navigator.of(context).pop();
            if (context.mounted) {
              Navigator.pushNamed(context, AppRoutes.tasks);
            }
          }
        }
      } else {
        // API pode ter retornado 200 sem corpo; atualiza a lista e o selecionado (e refetch com delay se enviou foto)
        if (hadPhoto && isUpdate) await Future<void>.delayed(const Duration(milliseconds: 1500));
        if (!mounted) return;
        final list = await childrenRepository.getChildren();
        if (!mounted) return;
        if (list.isNotEmpty) {
          final c = list.first;
          await AuthStorage.setSelectedChildId(c.id);
          await _applyChildToUi(c, isUpdate: isUpdate);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(isUpdate ? 'Perfil atualizado!' : 'Perfil da criança criado e salvo!'),
            ));
            if (!isUpdate) {
              Navigator.of(context).pop();
              if (context.mounted) Navigator.pushNamed(context, AppRoutes.tasks);
            }
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Não foi possível salvar. Tente novamente.')));
        }
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
        if (e.message.toLowerCase().contains('já possui') || e.message.toLowerCase().contains('já tem')) {
          await _loadChildren();
        }
      }
    } catch (e) {
      if (mounted) {
        final msg = e.toString().toLowerCase();
        final isPhotoError = msg.contains('avatar') || msg.contains('foto') || msg.contains('image') || msg.contains('multipart');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            isPhotoError
                ? 'Erro ao enviar a foto. Tente outra imagem ou salve sem foto.'
                : 'Erro ao salvar: ${e is ApiException ? (e as ApiException).message : e.toString()}',
          ),
          duration: const Duration(seconds: 4),
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

Widget _buildAvatarContent() {
  if (_pickedImageBytes != null && _pickedImageBytes!.isNotEmpty) {
    return Image.memory(
      Uint8List.fromList(_pickedImageBytes!),
      fit: BoxFit.cover,
      width: 100,
      height: 100,
    );
  }

  final avatarUrl = _selectedChild?.avatarUrl;

  if (avatarUrl != null && avatarUrl.isNotEmpty) {
    return AvatarNetworkImage(avatarUrl: avatarUrl, size: 100);
  }

  return Icon(Icons.face, size: 52, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7));
}

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final overlayStyle = SystemUiOverlayStyle(
      statusBarColor: colorScheme.surface,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
    );
    final hasNoChild = _selectedChild == null && _children.isEmpty;
    Future<void> onBackPressed() async {
      if (!hasNoChild) {
        Navigator.of(context).pop();
        return;
      }
      final leave = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Perfil da criança'),
          content: const Text(
            'Para usar o app, crie o perfil da criança. Deseja sair sem criar?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Ficar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Sair'),
            ),
          ],
        ),
      );
      if (leave == true && context.mounted) Navigator.of(context).pop();
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: PopScope(
        canPop: !hasNoChild,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;
          await onBackPressed();
        },
        child: Scaffold(
        backgroundColor: colorScheme.surface,
        appBar: AppBar(
        systemOverlayStyle: overlayStyle,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : colorScheme.onSurface,
          ),
          onPressed: onBackPressed,
        ),
        title: Text(
          'Configurações',
          style: AppTextStyles.screenTitleCursive.copyWith(color: colorScheme.primary),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: AppDecorations.card(
              color: colorScheme.surfaceContainerHighest,
              border: Border.all(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : AppColors.borderLight,
                width: 1,
              ),
            ),
            child: _loading
                ? const SizedBox(
                    height: 360,
                    child: RoutineLoading(
                      title: 'Carregando...',
                      subtitle: 'Buscando perfil',
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.person_outline_rounded, color: colorScheme.primary, size: 28),
                          const SizedBox(width: 10),
                          Text(
                            'Perfil da Criança',
                            style: AppTextStyles.sectionTitle.copyWith(color: colorScheme.onSurface),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Center(
                        child: GestureDetector(
                          onTap: _pickImage,
                          child: Stack(
                            children: [
                              Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: colorScheme.primary.withValues(alpha: 0.6), width: 3),
                                  color: colorScheme.surface,
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: _buildAvatarContent(),
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: colorScheme.primary,
                                    shape: BoxShape.circle,
                                    boxShadow: AppDecorations.cardShadow,
                                  ),
                                  child: Icon(Icons.camera_alt, color: colorScheme.onPrimary, size: 18),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Center(
                        child: Text(
                          _selectedChild == null
                              ? 'Clique na câmera para adicionar a foto da criança'
                              : 'Toque na câmera para trocar a foto',
                          style: AppTextStyles.caption.copyWith(color: colorScheme.onSurface.withValues(alpha: 0.8)),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Nome da criança',
                        style: AppTextStyles.label.copyWith(color: colorScheme.onSurface),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: colorScheme.surface,
                          border: OutlineInputBorder(borderRadius: AppDecorations.borderRadiusMd),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: AppDecorations.borderRadiusMd,
                            borderSide: BorderSide(color: colorScheme.outline),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Data de nascimento (opcional)',
                        style: AppTextStyles.label.copyWith(color: colorScheme.onSurface),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _birthDateController,
                        decoration: InputDecoration(
                          hintText: 'dd/mm/aaaa (ex: 10/03/2018)',
                          filled: true,
                          fillColor: colorScheme.surface,
                          border: OutlineInputBorder(borderRadius: AppDecorations.borderRadiusMd),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: AppDecorations.borderRadiusMd,
                            borderSide: BorderSide(color: colorScheme.outline),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.calendar_today_outlined, size: 20),
                            onPressed: _pickBirthDate,
                          ),
                        ),
                        keyboardType: TextInputType.datetime,
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: AppButton(
                          label: _saving
                              ? 'Salvando...'
                              : (_selectedChild == null ? 'Criar perfil da criança' : 'Atualizar perfil'),
                          onPressed: _saving ? null : _saveOrCreateChild,
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 16),
          ValueListenableBuilder<bool>(
            valueListenable: isParentModeNotifier,
            builder: (context, isParentMode, _) => Container(
              padding: const EdgeInsets.all(20),
              decoration: AppDecorations.card(
              color: colorScheme.surfaceContainerHighest,
              border: Border.all(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : AppColors.borderLight,
                width: 1,
              ),
            ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.family_restroom, color: colorScheme.primary, size: 26),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Área dos pais',
                          style: AppTextStyles.sectionTitle.copyWith(color: colorScheme.onSurface),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ative para editar tarefas e recompensas, excluir e adicionar novas. No modo criança a tela fica mais simples.',
                    style: AppTextStyles.caption.copyWith(color: colorScheme.onSurface.withValues(alpha: 0.7)),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Modo pai (editar tarefas e recompensas)',
                      style: AppTextStyles.body.copyWith(color: colorScheme.onSurface),
                    ),
                    value: isParentMode,
                    onChanged: (value) => setParentMode(value),
                    activeColor: AppColors.green,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _ResumoSemanalCard(),
          const SizedBox(height: 16),
          _ExtratoCard(),
          const SizedBox(height: 16),
          _AccountActionsCard(),
        ],
      ),
    ),
    ),
    );
  }
}

/// Retorna segunda 00:00 e domingo 23:59 da semana atual (semana começa na segunda).
(DateTime start, DateTime end) _currentWeekBounds() {
  final now = DateTime.now();
  final weekday = now.weekday;
  final startOfWeek = DateTime(now.year, now.month, now.day).subtract(Duration(days: weekday - 1));
  final endOfWeek = startOfWeek.add(const Duration(days: 6));
  return (startOfWeek, endOfWeek);
}

class _ResumoSemanalCard extends StatefulWidget {
  @override
  State<_ResumoSemanalCard> createState() => _ResumoSemanalCardState();
}

class _ResumoSemanalCardState extends State<_ResumoSemanalCard> {
  RewardStatementDto? _statement;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    if (Env.useApi) _load();
    else setState(() => _loading = false);
  }

  Future<void> _load() async {
    final (start, end) = _currentWeekBounds();
    final s = await rewardsRepository.getStatement(start, end);
    if (!mounted) return;
    setState(() {
      _statement = s;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tasksCompleted = _statement?.tasksCompleted ?? 0;
    final rewardsRedeemed = _statement?.rewardsRedeemed ?? 0;

    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: AppDecorations.borderRadiusLg,
        boxShadow: AppDecorations.cardShadow,
        border: Border.all(color: isDark ? Colors.white : AppColors.borderLight, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.bar_chart_rounded, color: colorScheme.primary, size: 26),
              const SizedBox(width: 10),
              Text(
                'Resumo Semanal',
                style: AppTextStyles.sectionTitle.copyWith(color: colorScheme.onSurface),
              ),
            ],
          ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))),
            )
          else ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: AppDecorations.borderRadiusMd,
                      boxShadow: AppDecorations.cardShadow,
                      border: Border.all(color: isDark ? Colors.white : AppColors.borderLight, width: 1),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Tarefas completadas',
                          style: AppTextStyles.caption.copyWith(color: colorScheme.onSurface.withValues(alpha: 0.7)),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$tasksCompleted',
                          style: AppTextStyles.sectionTitle.copyWith(
                            color: colorScheme.primary,
                            fontSize: 28,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: AppDecorations.borderRadiusMd,
                      boxShadow: AppDecorations.cardShadow,
                      border: Border.all(color: isDark ? Colors.white : AppColors.borderLight, width: 1),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Recompensas resgatadas',
                          style: AppTextStyles.caption.copyWith(color: colorScheme.onSurface.withValues(alpha: 0.7)),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$rewardsRedeemed',
                          style: AppTextStyles.sectionTitle.copyWith(
                            color: colorScheme.primary,
                            fontSize: 28,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (_statement != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildMiniChip(context, 'Pontos ganhos', '${_statement!.pointsEarned}'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildMiniChip(context, 'Pontos gastos', '${_statement!.pointsSpent}'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildMiniChip(context, 'Saldo', '${(_statement!.balance).clamp(0, 999999)}'),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildMiniChip(BuildContext context, String label, String value) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: AppDecorations.borderRadiusSm,
        boxShadow: AppDecorations.cardShadow,
        border: Border.all(color: isDark ? Colors.white : AppColors.borderLight, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            label,
            style: AppTextStyles.caption.copyWith(color: colorScheme.onSurface.withValues(alpha: 0.7), fontSize: 11),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTextStyles.body.copyWith(color: colorScheme.primary, fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

String _formatDateBr(DateTime d) {
  return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

class _ExtratoCard extends StatefulWidget {
  @override
  State<_ExtratoCard> createState() => _ExtratoCardState();
}

class _ExtratoCardState extends State<_ExtratoCard> {
  DateTime? _startDate;
  DateTime? _endDate;
  bool _generating = false;

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _startDate = picked);
  }

  Future<void> _pickEndDate() async {
    final initial = _endDate ?? _startDate ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: _startDate ?? DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _endDate = picked);
  }

  Future<void> _downloadPdf() async {
    final start = _startDate;
    final end = _endDate ?? start;
    if (start == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione pelo menos a data inicial.'), behavior: SnackBarBehavior.floating),
      );
      return;
    }
    final startDate = DateTime(start.year, start.month, start.day);
    final endDate = end != null ? DateTime(end.year, end.month, end.day) : startDate;
    if (endDate.isBefore(startDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data final deve ser igual ou posterior à inicial.'), behavior: SnackBarBehavior.floating),
      );
      return;
    }

    setState(() => _generating = true);
    try {
      RewardStatementDto? statement;
      if (Env.useApi) {
        statement = await rewardsRepository.getStatement(startDate, endDate);
      }
      if (!mounted) return;
      final pdfBytes = await _buildStatementPdf(statement, startDate, endDate);
      if (!mounted) return;
      final dir = await getTemporaryDirectory();
      final filename = 'extrato-atividades-${_formatDateBr(startDate)}-${_formatDateBr(endDate)}.pdf'.replaceAll('/', '-');
      final file = File('${dir.path}/$filename');
      await file.writeAsBytes(pdfBytes);
      if (!mounted) return;
      await Share.shareXFiles([XFile(file.path)], subject: 'Extrato de Atividades');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao gerar PDF: $e'), behavior: SnackBarBehavior.floating),
        );
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<Uint8List> _buildStatementPdf(RewardStatementDto? data, DateTime start, DateTime end) async {
    final pdf = pw.Document();
    final byDay = data?.byDay;
    final useByDay = byDay != null && byDay.isNotEmpty;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Text('Extrato de Atividades', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          pw.Text('Período: ${_formatDateBr(start)} a ${_formatDateBr(end)}', style: const pw.TextStyle(fontSize: 12)),
          pw.SizedBox(height: 16),
          if (useByDay) ..._buildByDayTable(byDay!) else _buildConsolidatedTable(data),
        ],
      ),
    );
    return pdf.save();
  }

  List<pw.Widget> _buildByDayTable(List<RewardStatementDayDto> byDay) {
    return [
      pw.Table(
        border: pw.TableBorder.all(width: 0.5),
        columnWidths: {
          0: const pw.FlexColumnWidth(2.2),
          1: const pw.FlexColumnWidth(1.3),
          2: const pw.FlexColumnWidth(1.3),
          3: const pw.FlexColumnWidth(1.4),
          4: const pw.FlexColumnWidth(1.4),
          5: const pw.FlexColumnWidth(1.2),
          6: const pw.FlexColumnWidth(1.5),
        },
        children: [
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.grey300),
            children: [
              _cell('Data', bold: true, fontSize: 10),
              _cell('Taref.', bold: true, fontSize: 10),
              _cell('Recomp.', bold: true, fontSize: 10),
              _cell('Ganhos', bold: true, fontSize: 10),
              _cell('Gastos', bold: true, fontSize: 10),
              _cell('Saldo', bold: true, fontSize: 10),
              _cell('Humor', bold: true, fontSize: 10),
            ],
          ),
          ...byDay.map((d) {
            final dateStr = d.date != null ? _formatDateBr(d.date!) : '-';
            final moodStr = d.mood != null ? moodIndexToLabel(d.mood) : '-';
            return pw.TableRow(
              children: [
                _cell(dateStr),
                _cell('${d.tasksCompleted}'),
                _cell('${d.rewardsRedeemed}'),
                _cell('${d.pointsEarned}'),
                _cell('${d.pointsSpent}'),
                _cell('${(d.balance).clamp(0, 999999)}'),
                _cell(moodStr),
              ],
            );
          }),
        ],
      ),
    ];
  }

  pw.Widget _buildConsolidatedTable(RewardStatementDto? data) {
    return pw.Table(
      border: pw.TableBorder.all(width: 0.5),
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey300),
          children: [
            _cell('Indicador', bold: true),
            _cell('Valor', bold: true),
          ],
        ),
        _row('Tarefas completadas', '${data?.tasksCompleted ?? 0}'),
        _row('Recompensas resgatadas', '${data?.rewardsRedeemed ?? 0}'),
        _row('Pontos ganhos', '${data?.pointsEarned ?? 0}'),
        _row('Pontos gastos', '${data?.pointsSpent ?? 0}'),
        _row('Saldo', '${((data?.balance ?? 0).clamp(0, 999999))}'),
      ],
    );
  }

  pw.Padding _cell(String text, {bool bold = false, double? fontSize}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontWeight: bold ? pw.FontWeight.bold : null,
          fontSize: fontSize ?? 11,
        ),
        maxLines: 1,
        overflow: pw.TextOverflow.clip,
      ),
    );
  }

  pw.TableRow _row(String label, String value) {
    return pw.TableRow(
      children: [
        pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text(label)),
        pw.Padding(padding: const pw.EdgeInsets.all(6), child: pw.Text(value)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppDecorations.card(
              color: colorScheme.surfaceContainerHighest,
              border: Border.all(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : AppColors.borderLight,
                width: 1,
              ),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.description_outlined, color: colorScheme.primary, size: 26),
              const SizedBox(width: 10),
              Text(
                'Extrato de Atividades',
                style: AppTextStyles.sectionTitle.copyWith(color: colorScheme.onSurface),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Selecione um período para gerar um relatório em PDF com o progresso da criança.',
            style: AppTextStyles.bodySecondary.copyWith(color: colorScheme.onSurface.withValues(alpha: 0.7)),
          ),
          const SizedBox(height: 16),
          Text(
            'Data Inicial',
            style: AppTextStyles.label.copyWith(color: colorScheme.onSurface),
          ),
          const SizedBox(height: 6),
          InkWell(
            onTap: _pickStartDate,
            borderRadius: AppDecorations.borderRadiusSm,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: AppDecorations.borderRadiusSm,
                border: Border.all(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white
                      : AppColors.borderLight,
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_today_outlined, size: 20, color: colorScheme.onSurface.withValues(alpha: 0.6)),
                  const SizedBox(width: 10),
                  Text(
                    _startDate != null ? _formatDateBr(_startDate!) : 'Selecione a data',
                    style: AppTextStyles.hint.copyWith(color: _startDate != null ? colorScheme.onSurface : colorScheme.onSurface.withValues(alpha: 0.5)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Data Final',
            style: AppTextStyles.label.copyWith(color: colorScheme.onSurface),
          ),
          const SizedBox(height: 6),
          InkWell(
            onTap: _pickEndDate,
            borderRadius: AppDecorations.borderRadiusSm,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: AppDecorations.borderRadiusSm,
                border: Border.all(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white
                      : AppColors.borderLight,
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_today_outlined, size: 20, color: colorScheme.onSurface.withValues(alpha: 0.6)),
                  const SizedBox(width: 10),
                  Text(
                    _endDate != null ? _formatDateBr(_endDate!) : 'Selecione a data',
                    style: AppTextStyles.hint.copyWith(color: _endDate != null ? colorScheme.onSurface : colorScheme.onSurface.withValues(alpha: 0.5)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: AppButton(
              label: _generating ? 'Gerando...' : 'Baixar Relatório em PDF',
              icon: _generating ? null : const Icon(Icons.download_rounded, color: Colors.white, size: 20),
              onPressed: _generating ? null : _downloadPdf,
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountActionsCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return _buildContent(context, colorScheme);
  }

  Widget _buildContent(BuildContext context, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppDecorations.card(
              color: colorScheme.surfaceContainerHighest,
              border: Border.all(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : AppColors.borderLight,
                width: 1,
              ),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: const Color(0xFFE57373),
            borderRadius: AppDecorations.borderRadiusMd,
            child: InkWell(
              onTap: () => _onExcluirConta(context),
              borderRadius: AppDecorations.borderRadiusMd,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.delete_outline, color: Colors.white, size: 22),
                    const SizedBox(width: 10),
                    Text(
                      'Excluir Conta',
                      style: AppTextStyles.sectionTitle.copyWith(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _onSair(context),
            icon: Icon(Icons.logout_rounded, color: colorScheme.primary, size: 22),
            label: Text(
              'Sair',
              style: AppTextStyles.sectionTitle.copyWith(color: colorScheme.primary, fontSize: 16),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: colorScheme.primary,
              side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.6)),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: AppDecorations.borderRadiusMd),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: () => Navigator.pushNamed(context, AppRoutes.privacyPolicy),
                child: Text(
                  'Política de Privacidade',
                  style: AppTextStyles.caption.copyWith(
                    color: colorScheme.primary,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
              Text(
                ' • ',
                style: AppTextStyles.caption.copyWith(color: colorScheme.primary),
              ),
              TextButton(
                onPressed: () => Navigator.pushNamed(context, AppRoutes.support),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.support_agent_outlined, size: 16, color: colorScheme.primary),
                    const SizedBox(width: 4),
                    Text(
                      'Suporte',
                      style: AppTextStyles.caption.copyWith(
                        color: colorScheme.primary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _onSair(BuildContext context) async {
    await authRepository.logout();
    if (context.mounted) {
      Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (route) => false);
    }
  }

  void _onExcluirConta(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir conta'),
        content: const Text(
          'Você perderá todo o progresso, recompensas e dados da conta. Esta ação não pode ser desfeita.\n\nTem certeza que deseja excluir sua conta?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final parentId = await _getParentIdFromToken();
              if (parentId == null || parentId.isEmpty) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Não foi possível identificar sua conta para exclusão. Tente sair e entrar novamente.'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
                return;
              }
              try {
                final res = await ApiClient.instance.delete('/parents/$parentId');
                if (res.statusCode >= 200 && res.statusCode < 300) {
                  await authRepository.logout();
                  if (!context.mounted) return;
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const LoginScreen(),
                      settings: const RouteSettings(name: AppRoutes.login, arguments: 'accountDeleted'),
                    ),
                    (route) => false,
                  );
                } else {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Não foi possível excluir a conta. Código ${res.statusCode}.'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erro ao excluir conta: $e'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }
            },
            child: Text('Excluir', style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
          ),
        ],
      ),
    );
  }
}

Future<String?> _getParentIdFromToken() async {
  final token = await AuthStorage.getToken();
  if (token == null || token.isEmpty) return null;
  final parts = token.split('.');
  if (parts.length < 2) return null;
  var payload = parts[1];
  final mod = payload.length % 4;
  if (mod > 0) {
    payload += '=' * (4 - mod);
  }
  try {
    final decoded = utf8.decode(base64Url.decode(payload));
    final map = jsonDecode(decoded) as Map<String, dynamic>?;
    if (map == null) return null;
    final id = map['ParentId'] ?? map['parentId'] ?? map['id'] ?? map['Id'];
    if (id == null) return null;
    return id.toString();
  } catch (_) {
    return null;
  }
}