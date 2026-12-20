import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Shared name dialog for creating or renaming a custom list.
///
/// Validation runs inside the dialog so a duplicate or empty name shows an
/// inline error instead of closing and silently doing nothing.
Future<String?> showListNameDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required String? Function(String name) validate,
  String initialName = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (BuildContext dialogContext) {
      return _ListNameDialog(
        title: title,
        confirmLabel: confirmLabel,
        validate: validate,
        initialName: initialName,
      );
    },
  );
}

class _ListNameDialog extends StatefulWidget {
  const _ListNameDialog({
    required this.title,
    required this.confirmLabel,
    required this.validate,
    required this.initialName,
  });

  final String title;
  final String confirmLabel;
  final String? Function(String name) validate;
  final String initialName;

  @override
  State<_ListNameDialog> createState() => _ListNameDialogState();
}

class _ListNameDialogState extends State<_ListNameDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialName);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final String name = _controller.text.trim();
    final String? error = widget.validate(name);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return AlertDialog(
      title: Text(widget.title, style: AppText.title),
      content: TextField(
        key: const ValueKey<String>('list-name-field'),
        controller: _controller,
        autofocus: true,
        maxLength: 32,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        decoration: InputDecoration(
          labelText: 'List name',
          errorText: _error,
          counterText: '',
          hintText: 'For example: Comfort rewatch',
          hintStyle: AppText.caption.copyWith(color: palette.textTertiary),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey<String>('list-name-confirm'),
          onPressed: _submit,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
