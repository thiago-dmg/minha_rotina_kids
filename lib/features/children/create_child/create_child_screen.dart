import 'package:flutter/material.dart';

import '../../../core/di/repositories.dart';
import '../../../core/network/auth_storage.dart';
import '../../../core/theme/app_decorations.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';

class CreateChildScreen extends StatefulWidget {
  const CreateChildScreen({super.key});

  @override
  State<CreateChildScreen> createState() => _CreateChildScreenState();
}

class _CreateChildScreenState extends State<CreateChildScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _birthDateController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _birthDateController.dispose();
    super.dispose();
  }

  /// Data de nascimento no formato yyyy-MM-dd (ISO) para a API, ou vazio se não informada.
  /// Aceita campo no formato dd/MM/yyyy (exibido no date picker).
  String get _birthDateApi {
    final t = _birthDateController.text.trim();
    if (t.isEmpty) return '';
    final parts = t.split('/');
    if (parts.length != 3) return '';
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return '';
    if (month < 1 || month > 12 || day < 1 || day > 31) return '';
    return '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
  }

  Future<void> _onSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final name = _nameController.text.trim();
    final birthDate = _birthDateApi;
    setState(() => _loading = true);
    try {
      final child = await childrenRepository.createChildWithBirthDate(name, birthDate.isEmpty ? '' : birthDate);
      if (!mounted) return;
      if (child != null) {
        await AuthStorage.setSelectedChildId(child.id);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Criança cadastrada')));
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Não foi possível cadastrar. Tente novamente.')));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nova criança'),
        backgroundColor: Colors.transparent,
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: AppDecorations.input(label: 'Nome', hint: 'Nome da criança'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Obrigatório' : null,
                  enabled: !_loading,
                ),
                const SizedBox(height: AppSpacing.lg),
                TextFormField(
                  controller: _birthDateController,
                  readOnly: true,
                  decoration: AppDecorations.input(
                    label: 'Data de nascimento (opcional)',
                    hint: 'Toque para escolher ou deixe em branco',
                  ),
                  onTap: _loading
                      ? null
                      : () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now().subtract(const Duration(days: 365 * 5)),
                            firstDate: DateTime(2000),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null && mounted) {
                            _birthDateController.text =
                                '${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}';
                          }
                        },
                  enabled: !_loading,
                ),
                const SizedBox(height: AppSpacing.xxl),
                AppButton(
                  label: _loading ? 'Salvando...' : 'Salvar',
                  onPressed: _loading ? null : _onSave,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
