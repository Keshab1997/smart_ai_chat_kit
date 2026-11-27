import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ai_chat_controller.dart';
import 'ai_chat_strings.dart';
import 'ai_quota_controller.dart';

class AiQuotaBanner extends StatelessWidget {
  final AiQuotaController quota;
  final AiChatStrings strings;
  final VoidCallback? onWatchRewardedAd;
  final VoidCallback? onUpgradePro;

  const AiQuotaBanner({
    super.key,
    required this.quota,
    this.strings = const AiChatStrings(),
    this.onWatchRewardedAd,
    this.onUpgradePro,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: quota,
      builder: (context, _) {
        final exhausted = !quota.canMakeRequest;
        final bg =
            exhausted ? scheme.errorContainer : scheme.surfaceContainerHighest;
        final fg =
            exhausted ? scheme.onErrorContainer : scheme.onSurfaceVariant;
        final label = quota.isUnlimited
            ? strings.quotaUnlimitedLabel
            : exhausted
                ? strings.quotaExhaustedLabel
                : strings.remainingCreditsFormatter(
                    quota.remainingRequests,
                    quota.dailyFreeLimit,
                  );
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    quota.isUnlimited
                        ? Icons.workspace_premium_rounded
                        : Icons.bolt_rounded,
                    size: 18,
                    color: fg,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: fg,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ),
              if (!quota.isUnlimited &&
                  (onWatchRewardedAd != null || onUpgradePro != null))
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (onWatchRewardedAd != null)
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.play_circle_outline, size: 16),
                        label: Text(strings.watchAdBoostLabel),
                        onPressed: onWatchRewardedAd,
                      ),
                    if (onUpgradePro != null)
                      FilledButton.tonal(
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: onUpgradePro,
                        child: Text(strings.upgradeProLabel),
                      ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

class AiChatBubble extends StatelessWidget {
  final AiChatMessage message;
  final AiChatStrings strings;
  final ValueChanged<String>? onSpeak;
  final ValueChanged<AiChatMessage>? onFlag;
  final VoidCallback? onRetry;

  const AiChatBubble({
    super.key,
    required this.message,
    this.strings = const AiChatStrings(),
    this.onSpeak,
    this.onFlag,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isUser = message.role == AiMessageRole.user;
    final bg = isUser
        ? scheme.primaryContainer
        : message.isError
            ? scheme.errorContainer
            : scheme.surfaceContainerHigh;
    final fg = isUser
        ? scheme.onPrimaryContainer
        : message.isError
            ? scheme.onErrorContainer
            : scheme.onSurface;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 5),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (message.fromCache)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.flash_on_rounded,
                          size: 14, color: scheme.primary),
                      const SizedBox(width: 4),
                      Text(
                        strings.cachedBadgeLabel,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                ),
              SelectableText(
                message.text,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: fg,
                      height: 1.4,
                    ),
              ),
              if (!isUser)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: strings.copyTooltip,
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      visualDensity: VisualDensity.compact,
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: message.text),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(strings.copiedToast)),
                          );
                        }
                      },
                    ),
                    if (onSpeak != null && !message.isError)
                      IconButton(
                        tooltip: strings.speakTooltip,
                        icon: const Icon(Icons.volume_up_outlined, size: 16),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => onSpeak!(message.text),
                      ),
                    if (onFlag != null && !message.isError)
                      IconButton(
                        tooltip: strings.flagTooltip,
                        icon: const Icon(Icons.flag_outlined, size: 16),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => onFlag!(message),
                      ),
                    if (message.isError && onRetry != null)
                      TextButton.icon(
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: Text(strings.retryLabel),
                        onPressed: onRetry,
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

class AiChatView extends StatefulWidget {
  final AiChatController controller;
  final AiChatStrings strings;
  final VoidCallback? onWatchRewardedAd;
  final VoidCallback? onUpgradePro;
  final ValueChanged<String>? onSpeak;
  final ValueChanged<AiChatMessage>? onFlag;

  const AiChatView({
    super.key,
    required this.controller,
    this.strings = const AiChatStrings(),
    this.onWatchRewardedAd,
    this.onUpgradePro,
    this.onSpeak,
    this.onFlag,
  });

  @override
  State<AiChatView> createState() => _AiChatViewState();
}

class _AiChatViewState extends State<AiChatView> {
  final TextEditingController _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    await widget.controller.sendMessage(text);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    return ListenableBuilder(
      listenable:
          Listenable.merge([widget.controller, widget.controller.quota]),
      builder: (context, _) {
        final msgs = widget.controller.messages;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AiQuotaBanner(
              quota: widget.controller.quota,
              strings: s,
              onWatchRewardedAd: widget.onWatchRewardedAd,
              onUpgradePro: widget.onUpgradePro,
            ),
            const SizedBox(height: 8),
            Expanded(
              child: msgs.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.auto_awesome_rounded, size: 36),
                            const SizedBox(height: 10),
                            Text(
                              s.emptyStateTitle,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              s.emptyStateSubtitle,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: msgs.length +
                          (widget.controller.isGenerating ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index >= msgs.length) {
                          return Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(s.thinkingLabel),
                          );
                        }
                        return AiChatBubble(
                          message: msgs[index],
                          strings: s,
                          onSpeak: widget.onSpeak,
                          onFlag: widget.onFlag,
                          onRetry: widget.controller.retryLast,
                        );
                      },
                    ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      hintText: s.inputHint,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: s.sendTooltip,
                  icon: const Icon(Icons.send_rounded),
                  onPressed: widget.controller.isGenerating ? null : _submit,
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
