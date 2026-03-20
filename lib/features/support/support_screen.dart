import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/config/env.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import '../../core/constants/app_routes.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decorations.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/widgets.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final _childNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _messageController = TextEditingController();
  bool _loading = false;
  static const int _maxMessageLength = 1000;

  @override
  void dispose() {
    _childNameController.dispose();
    _emailController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final childName = _childNameController.text.trim();
    final email = _emailController.text.trim();
    final message = _messageController.text.trim();

    if (childName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe o nome da criança'), behavior: SnackBarBehavior.floating),
      );
      return;
    }
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe seu e-mail'), behavior: SnackBarBehavior.floating),
      );
      return;
    }
    if (message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe a mensagem'), behavior: SnackBarBehavior.floating),
      );
      return;
    }
    if (message.length > _maxMessageLength) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('A mensagem deve ter no máximo $_maxMessageLength caracteres'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      if (Env.useApi) {
        // Backend C#: camelCase é aceito por padrão (PropertyNameCaseInsensitive). Se der 400, o backend pode estar com PropertyNamingPolicy = null → use PascalCase no ViewModel.
        final res = await ApiClient.instance.post(
          '/support',
          body: {'childName': childName, 'email': email, 'message': message},
          withAuth: false,
        );
        if (!mounted) return;
        if (res.statusCode >= 200 && res.statusCode < 300) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Mensagem enviada com sucesso'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.green,
            ),
          );
          Navigator.pop(context);
          return;
        }
        String msg = _extractSupportError(res.statusCode, res.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
        );
      } else {
        await Future.delayed(const Duration(milliseconds: 800));
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Mensagem enviada com sucesso (mock)'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao enviar: $e'), behavior: SnackBarBehavior.floating),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  static String _extractSupportError(int statusCode, String body) {
    if (body.trim().isNotEmpty) {
      try {
        final json = jsonDecode(body) as Map<String, dynamic>?;
        if (json != null) {
          final errors = json['errors'] ?? json['Errors'];
          if (errors is List && errors.isNotEmpty) {
            final first = errors.first;
            if (first is String) return first;
          }
          final msg = json['message'] ?? json['Message'] ?? json['title'] ?? json['Title'] ?? json['detail'];
          if (msg is String && msg.isNotEmpty) return msg;
        }
      } catch (_) {}
    }
    if (statusCode == 400) return 'Dados inválidos. Verifique os campos.';
    if (statusCode == 500) return 'Erro no servidor ao enviar e-mail. Tente mais tarde.';
    if (kDebugMode) return 'Erro $statusCode. ${body.length > 100 ? body.substring(0, 100) : body}';
    return 'Não foi possível enviar (erro $statusCode). Tente novamente.';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? colorScheme.surface : AppColors.screenBackgroundAlt,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
          color: AppColors.blueAccent,
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            Icon(Icons.chat_bubble_outline, color: AppColors.blueAccent, size: 24),
            const SizedBox(width: 8),
            Text('Suporte', style: AppTextStyles.screenTitle.copyWith(color: AppColors.blueAccent)),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: AppDecorations.card(
            color: isDark ? colorScheme.surfaceContainerHighest : Colors.white,
            border: isDark ? Border.all(color: Colors.white24) : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Entre em contato conosco',
                style: AppTextStyles.bodySecondary.copyWith(
                  color: isDark ? colorScheme.onSurface.withValues(alpha: 0.8) : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _childNameController,
                style: AppTextStyles.body.copyWith(color: colorScheme.onSurface),
                decoration: AppDecorations.input(
                  label: 'Nome da criança *',
                  hint: 'Nome da criança',
                ).copyWith(
                  filled: true,
                  fillColor: isDark ? colorScheme.surfaceContainerHigh : AppColors.inputBackground,
                ),
                enabled: !_loading,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _emailController,
                style: AppTextStyles.body.copyWith(color: colorScheme.onSurface),
                decoration: AppDecorations.input(
                  label: 'E-mail *',
                  hint: 'E-mail',
                ).copyWith(
                  filled: true,
                  fillColor: isDark ? colorScheme.surfaceContainerHigh : AppColors.inputBackground,
                ),
                keyboardType: TextInputType.emailAddress,
                enabled: !_loading,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _messageController,
                style: AppTextStyles.body.copyWith(color: colorScheme.onSurface),
                decoration: AppDecorations.input(
                  label: 'Mensagem *',
                  hint: 'Mensagem',
                ).copyWith(
                  filled: true,
                  fillColor: isDark ? colorScheme.surfaceContainerHigh : AppColors.inputBackground,
                  counterText: '',
                ),
                maxLines: 5,
                maxLength: _maxMessageLength,
                enabled: !_loading,
                onChanged: (_) => setState(() {}),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '${_messageController.text.length}/$_maxMessageLength',
                  style: AppTextStyles.caption.copyWith(
                    color: isDark ? colorScheme.onSurface.withValues(alpha: 0.6) : AppColors.textHint,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: _loading ? 'Enviando...' : 'Enviar',
                      onPressed: _loading ? null : _send,
                      backgroundColor: AppColors.blueAccent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _loading ? null : () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.blueAccent,
                        side: BorderSide(color: AppColors.blueAccent),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: AppDecorations.borderRadiusMd),
                      ),
                      child: const Text('Cancelar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
