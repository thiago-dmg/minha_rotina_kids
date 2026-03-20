import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? colorScheme.surface : AppColors.screenBackground,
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
            Text(
              'Voltar',
              style: AppTextStyles.body.copyWith(color: AppColors.blueAccent),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Política de Privacidade',
              style: AppTextStyles.screenTitle.copyWith(
                fontSize: 22,
                color: AppColors.blueAccent,
              ),
            ),
            const SizedBox(height: 24),
            _Section(
              number: 1,
              title: 'Introdução',
              isDark: isDark,
              colorScheme: colorScheme,
              child: Text(
                'O aplicativo "Minha Rotina Kids" foi desenvolvido para ajudar crianças a organizarem suas rotinas diárias de forma divertida e educativa. Esta política de privacidade explica como tratamos as informações no nosso aplicativo. Valorizamos sua privacidade e minimizamos a coleta de dados pessoais.',
                style: _bodyStyle(isDark, colorScheme),
              ),
            ),
            _Section(
              number: 2,
              title: 'Coleta de Dados',
              isDark: isDark,
              colorScheme: colorScheme,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _bold('Dados armazenados localmente: ', isDark, colorScheme),
                  Text(
                    'Nome da criança (limitado a 100 caracteres), tarefas personalizadas, recompensas, pontos e configurações são armazenadas localmente no dispositivo através do localStorage.',
                    style: _bodyStyle(isDark, colorScheme),
                  ),
                  const SizedBox(height: 12),
                  _bold('Foto de perfil: ', isDark, colorScheme),
                  Text(
                    'Se você optar por adicionar uma foto de perfil, ela será armazenada no Firebase Storage de forma segura e associada apenas ao seu dispositivo.',
                    style: _bodyStyle(isDark, colorScheme),
                  ),
                  const SizedBox(height: 12),
                  _bold('Narração de voz: ', isDark, colorScheme),
                  Text(
                    'As narrações de tarefas utilizam o serviço ElevenLabs para gerar áudio de alta qualidade. Em caso de indisponibilidade ou limite de uso, o app utiliza automaticamente o sistema de síntese de voz nativo do dispositivo (Text-to-Speech). Apenas o texto das tarefas é enviado ao serviço ElevenLabs - nenhum dado pessoal identificável é compartilhado.',
                    style: _bodyStyle(isDark, colorScheme),
                  ),
                ],
              ),
            ),
            _Section(
              number: 3,
              title: 'Armazenamento de Dados',
              isDark: isDark,
              colorScheme: colorScheme,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _bold('Armazenamento local: ', isDark, colorScheme),
                  Text(
                    'A maioria dos dados (tarefas, recompensas, pontos, configurações) são armazenados apenas no dispositivo do usuário através do localStorage.',
                    style: _bodyStyle(isDark, colorScheme),
                  ),
                  const SizedBox(height: 12),
                  _bold('Firebase Storage: ', isDark, colorScheme),
                  Text(
                    'Fotos de perfil são armazenadas no Firebase Storage com acesso restrito e seguro. As fotos podem ser excluídas a qualquer momento através das configurações do app.',
                    style: _bodyStyle(isDark, colorScheme),
                  ),
                ],
              ),
            ),
            _Section(
              number: 4,
              title: 'Uso de Dados',
              isDark: isDark,
              colorScheme: colorScheme,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'As informações armazenadas são utilizadas exclusivamente para:',
                    style: _bodyStyle(isDark, colorScheme),
                  ),
                  const SizedBox(height: 8),
                  _bullet('Exibir a rotina personalizada da criança', isDark, colorScheme),
                  _bullet('Gerenciar as tarefas e recompensas', isDark, colorScheme),
                  _bullet('Salvar as preferências e configurações do aplicativo', isDark, colorScheme),
                  _bullet('Exibir a foto de perfil selecionada', isDark, colorScheme),
                  _bullet('Gerar narrações de voz personalizadas para as tarefas', isDark, colorScheme),
                  const SizedBox(height: 12),
                  Text(
                    'Os dados locais nunca são transmitidos para servidores externos além do necessário para funcionalidades específicas (armazenamento de foto e geração de áudio).',
                    style: _bodyStyle(isDark, colorScheme),
                  ),
                ],
              ),
            ),
            _Section(
              number: 5,
              title: 'Segurança',
              isDark: isDark,
              colorScheme: colorScheme,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Implementamos medidas de segurança para proteger as informações dos usuários:',
                    style: _bodyStyle(isDark, colorScheme),
                  ),
                  const SizedBox(height: 8),
                  _bullet('Armazenamento local criptografado através do localStorage', isDark, colorScheme),
                  _bullet('Firebase Storage com regras de segurança que permitem acesso apenas a usuários autenticados', isDark, colorScheme),
                  _bullet('Fotos de perfil armazenadas com permissões restritas', isDark, colorScheme),
                  _bullet('Transmissão de dados via HTTPS quando necessário', isDark, colorScheme),
                ],
              ),
            ),
            _Section(
              number: 6,
              title: 'Conteúdo Infantil',
              isDark: isDark,
              colorScheme: colorScheme,
              child: Text(
                'O aplicativo é desenvolvido especificamente para uso infantil, com interface apropriada para crianças. Não há publicidade, compras integradas ou links externos que possam expor as crianças a conteúdo inadequado.',
                style: _bodyStyle(isDark, colorScheme),
              ),
            ),
            _Section(
              number: 7,
              title: 'Alterações na Política',
              isDark: isDark,
              colorScheme: colorScheme,
              child: Text(
                'Reservamo-nos o direito de atualizar esta política de privacidade a qualquer momento. Quaisquer alterações serão publicadas nesta página e na descrição do aplicativo na Google Play Store.',
                style: _bodyStyle(isDark, colorScheme),
              ),
            ),
            _Section(
              number: 8,
              title: 'Contato',
              isDark: isDark,
              colorScheme: colorScheme,
              child: Text(
                'Para dúvidas sobre esta política de privacidade, entre em contato através do e-mail: contato@bussoladev.com',
                style: _bodyStyle(isDark, colorScheme),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Última atualização: 09/03/2026',
              style: AppTextStyles.caption.copyWith(
                color: isDark ? colorScheme.onSurface.withValues(alpha: 0.7) : AppColors.textHint,
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  static TextStyle _bodyStyle(bool isDark, ColorScheme colorScheme) {
    return AppTextStyles.body.copyWith(
      color: isDark ? colorScheme.onSurface : AppColors.textPrimary,
      height: 1.5,
    );
  }

  static Widget _bold(String text, bool isDark, ColorScheme colorScheme) {
    return RichText(
      text: TextSpan(
        style: AppTextStyles.body.copyWith(
          color: isDark ? colorScheme.onSurface : AppColors.textPrimary,
          height: 1.5,
          fontWeight: FontWeight.w600,
        ),
        children: [
          TextSpan(text: text),
        ],
      ),
    );
  }

  static Widget _bullet(String text, bool isDark, ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '• ',
            style: AppTextStyles.body.copyWith(
              color: isDark ? colorScheme.onSurface : AppColors.textPrimary,
              height: 1.5,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: _bodyStyle(isDark, colorScheme),
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.number,
    required this.title,
    required this.isDark,
    required this.colorScheme,
    required this.child,
  });

  final int number;
  final String title;
  final bool isDark;
  final ColorScheme colorScheme;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$number. $title',
            style: AppTextStyles.sectionTitle.copyWith(
              color: isDark ? colorScheme.onSurface : AppColors.blueDark,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}
