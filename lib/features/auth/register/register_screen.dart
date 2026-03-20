import 'package:flutter/material.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/di/repositories.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_decorations.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/widgets.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _onRegister() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmController.text;
    if (name.isEmpty || email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Preencha nome e e-mail')));
      return;
    }
    if (password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Senha com pelo menos 6 caracteres')));
      return;
    }
    if (password != confirm) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Senhas não conferem')));
      return;
    }
    setState(() => _loading = true);
    try {
      final result = await authRepository.register(name, email, password);
      if (!mounted) return;
      if (result.success) {
        Navigator.pushReplacementNamed(
          context,
          AppRoutes.confirmEmail,
          arguments: {'email': email, 'verified': false},
        );
      } else {
        String msg = result.message ?? '';
        if (msg.isEmpty && result.statusCode == 307) {
          msg = 'A API redirecionou (307). No backend, confira a URL do endpoint (com ou sem barra no final).';
        } else if (msg.isEmpty) {
          msg = result.statusCode != null
              ? 'A API retornou erro ${result.statusCode}. Verifique o e-mail ou tente novamente.'
              : 'Não foi possível criar a conta. Tente outro e-mail.';
        }
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (e, _) {
      if (!mounted) return;
      String message;
      if (e.toString().contains('Connection refused') || e.toString().contains('SocketException')) {
        message = 'Não foi possível conectar ao servidor. Verifique sua conexão ou a URL da API (em dev: API_BASE_URL ou 10.0.2.2 no emulador).';
      } else if (e.toString().contains('HandshakeException') || e.toString().contains('CERTIFICATE_VERIFY_FAILED')) {
        message = 'Erro de certificado HTTPS. Em desenvolvimento o app aceita certificados não confiáveis; faça um full restart (parar e rodar de novo).';
      } else {
        message = 'Erro: $e';
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inputTheme = Theme.of(context).inputDecorationTheme;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text('Criar conta', style: TextStyle(color: isDark ? Colors.white : AppColors.blueDark)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: isDark ? Colors.white : AppColors.blueDark),
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.lg),
              TextField(
                controller: _nameController,
                style: AppTextStyles.body.copyWith(color: colorScheme.onSurface),
                decoration: InputDecoration(
                  labelText: 'Nome',
                  hintText: 'Nome',
                  filled: inputTheme.filled,
                  fillColor: inputTheme.fillColor,
                  border: inputTheme.border,
                  enabledBorder: inputTheme.enabledBorder,
                  focusedBorder: inputTheme.focusedBorder,
                  labelStyle: inputTheme.labelStyle,
                  hintStyle: inputTheme.hintStyle,
                  contentPadding: inputTheme.contentPadding,
                ),
                enabled: !_loading,
              ),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                controller: _emailController,
                style: AppTextStyles.body.copyWith(color: colorScheme.onSurface),
                decoration: InputDecoration(
                  labelText: 'E-mail',
                  hintText: 'seu@email.com',
                  filled: inputTheme.filled,
                  fillColor: inputTheme.fillColor,
                  border: inputTheme.border,
                  enabledBorder: inputTheme.enabledBorder,
                  focusedBorder: inputTheme.focusedBorder,
                  labelStyle: inputTheme.labelStyle,
                  hintStyle: inputTheme.hintStyle,
                  contentPadding: inputTheme.contentPadding,
                ),
                keyboardType: TextInputType.emailAddress,
                enabled: !_loading,
              ),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                controller: _passwordController,
                style: AppTextStyles.body.copyWith(color: colorScheme.onSurface),
                decoration: InputDecoration(
                  labelText: 'Senha',
                  hintText: '••••••••',
                  filled: inputTheme.filled,
                  fillColor: inputTheme.fillColor,
                  border: inputTheme.border,
                  enabledBorder: inputTheme.enabledBorder,
                  focusedBorder: inputTheme.focusedBorder,
                  labelStyle: inputTheme.labelStyle,
                  hintStyle: inputTheme.hintStyle,
                  contentPadding: inputTheme.contentPadding,
                ),
                obscureText: true,
                enabled: !_loading,
              ),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                controller: _confirmController,
                style: AppTextStyles.body.copyWith(color: colorScheme.onSurface),
                decoration: InputDecoration(
                  labelText: 'Confirmar senha',
                  hintText: '••••••••',
                  filled: inputTheme.filled,
                  fillColor: inputTheme.fillColor,
                  border: inputTheme.border,
                  enabledBorder: inputTheme.enabledBorder,
                  focusedBorder: inputTheme.focusedBorder,
                  labelStyle: inputTheme.labelStyle,
                  hintStyle: inputTheme.hintStyle,
                  contentPadding: inputTheme.contentPadding,
                ),
                obscureText: true,
                enabled: !_loading,
              ),
              const SizedBox(height: AppSpacing.xxl),
              AppButton(
                label: _loading ? 'Cadastrando...' : 'Cadastrar',
                onPressed: _loading ? null : _onRegister,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Já tenho conta', style: TextStyle(color: colorScheme.onSurface.withValues(alpha: 0.7))),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
