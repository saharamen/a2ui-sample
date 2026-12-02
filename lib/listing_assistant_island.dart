import 'dart:ui';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'listing_agent.dart';

class ListingAssistantIsland extends StatefulWidget {
  const ListingAssistantIsland({
    super.key,
    required this.enabled,
    required this.onSubmit,
    required this.onPickExample,
  });

  final bool enabled;
  final ValueChanged<String> onSubmit;
  final ValueChanged<String> onPickExample;

  @override
  State<ListingAssistantIsland> createState() => _ListingAssistantIslandState();
}

class _ListingAssistantIslandState extends State<ListingAssistantIsland> {
  final _prompt = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _prompt.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _prompt.text.trim();
    if (text.isEmpty || !widget.enabled) return;
    widget.onSubmit(text);
    _prompt.clear();
    FocusScope.of(context).unfocus();
  }

  void _showExamples() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text('相談の例', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ListTile(
              title: const Text('自転車で運べるかな'),
              subtitle: const Text('分解と部材寸法を確認して搬入案をまとめる'),
              onTap: () {
                Navigator.pop(context);
                widget.onPickExample('自転車で運べるかな');
              },
            ),
            for (final scenario in HandoverScenario.values)
              ListTile(
                title: Text(scenario.label),
                onTap: () {
                  Navigator.pop(context);
                  widget.onPickExample(scenario.label);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.black.withValues(alpha: 0.07)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TapRegion(
                  onTapOutside: (_) => _focus.unfocus(),
                  child: TextField(
                    key: const ValueKey('assistant_island_input'),
                    controller: _prompt,
                    focusNode: _focus,
                    enabled: widget.enabled,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: widget.enabled ? (_) => _submit() : null,
                    decoration: InputDecoration(
                      hintText: '受け渡しについて相談してみましょう…',
                      hintStyle: TextStyle(
                        color: scheme.onSurface.withValues(alpha: 0.45),
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    IconButton(
                      tooltip: '相談の例',
                      onPressed: widget.enabled ? _showExamples : null,
                      icon: const Icon(Icons.add),
                      visualDensity: VisualDensity.compact,
                    ),
                    const Spacer(),
                    Material(
                      color: scheme.primary,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: IconButton(
                        key: const ValueKey('assistant_island_send'),
                        tooltip: '送信',
                        onPressed: widget.enabled ? _submit : null,
                        icon: Icon(
                          Icons.graphic_eq_rounded,
                          color: scheme.onPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}