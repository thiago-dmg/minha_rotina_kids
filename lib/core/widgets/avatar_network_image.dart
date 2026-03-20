import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../network/api_client.dart';

/// Carrega avatar por URL usando o mesmo client HTTP da API (aceita cert não confiável em dev).
/// Quando a imagem falha, mostra [fallbackInitial] (letra) se fornecido; senão ícone padrão.
class AvatarNetworkImage extends StatefulWidget {
  const AvatarNetworkImage({
    super.key,
    required this.avatarUrl,
    this.size = 100,
    this.fallbackInitial,
  });

  final String avatarUrl;
  final double size;
  /// Letra inicial (ex.: "L" para Lucas) quando a imagem não carrega.
  final String? fallbackInitial;

  @override
  State<AvatarNetworkImage> createState() => _AvatarNetworkImageState();
}

class _AvatarNetworkImageState extends State<AvatarNetworkImage> {
  Uint8List? _bytes;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant AvatarNetworkImage oldWidget) {
    if (oldWidget.avatarUrl != widget.avatarUrl) {
      _bytes = null;
      _failed = false;
      _load();
    }
    super.didUpdateWidget(oldWidget);
  }

  Future<void> _load() async {
    final bytes = await ApiClient.getImageBytes(widget.avatarUrl);
    if (!mounted) return;
    setState(() {
      _bytes = bytes;
      _failed = bytes == null || bytes.isEmpty;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_bytes != null && _bytes!.isNotEmpty) {
      return Image.memory(
        _bytes!,
        fit: BoxFit.cover,
        width: widget.size,
        height: widget.size,
      );
    }
    if (_failed) {
      final initial = widget.fallbackInitial?.trim().toUpperCase();
      if (initial != null && initial.isNotEmpty) {
        return Center(
          child: Text(
            initial.substring(0, 1),
            style: TextStyle(
              fontSize: widget.size * 0.42,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.primary,
              letterSpacing: 0,
            ),
          ),
        );
      }
      return Icon(
        Icons.person_rounded,
        size: widget.size * 0.5,
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4),
      );
    }
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}
