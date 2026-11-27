import 'package:flutter/foundation.dart';

import 'ai_prompt_cache.dart';
import 'ai_quota_controller.dart';

enum AiMessageRole {
  user,
  assistant,
}

class AiChatMessage {
  final String id;
  final AiMessageRole role;
  final String text;
  final DateTime createdAt;
  final bool fromCache;
  final bool isError;

  const AiChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.createdAt,
    this.fromCache = false,
    this.isError = false,
  });
}

abstract class AiCompletionBackend {
  Future<String> complete({
    required String prompt,
    required List<AiChatMessage> history,
    String systemPrompt = '',
  });
}

class CallbackAiBackend implements AiCompletionBackend {
  final Future<String> Function(
    String prompt,
    List<AiChatMessage> history,
    String systemPrompt,
  ) onComplete;

  const CallbackAiBackend(this.onComplete);

  @override
  Future<String> complete({
    required String prompt,
    required List<AiChatMessage> history,
    String systemPrompt = '',
  }) =>
      onComplete(prompt, history, systemPrompt);
}

class FakeAiBackend implements AiCompletionBackend {
  int callCount = 0;
  final String Function(String prompt)? replyBuilder;
  final Object? errorToThrow;

  FakeAiBackend({this.replyBuilder, this.errorToThrow});

  @override
  Future<String> complete({
    required String prompt,
    required List<AiChatMessage> history,
    String systemPrompt = '',
  }) async {
    callCount += 1;
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return replyBuilder != null
        ? replyBuilder!(prompt)
        : 'AI reply for: $prompt';
  }
}

class AiChatController extends ChangeNotifier {
  final AiCompletionBackend backend;
  final AiQuotaController quota;
  final AiPromptCache? cache;
  final String systemPrompt;
  final String modelId;

  final List<AiChatMessage> _messages = <AiChatMessage>[];
  bool _isGenerating = false;
  bool _lastBlockedByQuota = false;
  String? _lastFailedPrompt;
  int _idCounter = 0;

  AiChatController({
    required this.backend,
    required this.quota,
    this.cache,
    this.systemPrompt = '',
    this.modelId = 'default',
  });

  List<AiChatMessage> get messages => List.unmodifiable(_messages);
  bool get isGenerating => _isGenerating;
  bool get lastBlockedByQuota => _lastBlockedByQuota;
  String? get lastFailedPrompt => _lastFailedPrompt;

  String _nextId() {
    _idCounter += 1;
    return 'msg_${DateTime.now().microsecondsSinceEpoch}_$_idCounter';
  }

  Future<bool> sendMessage(String rawPrompt) async {
    final prompt = rawPrompt.trim();
    if (prompt.isEmpty || _isGenerating) return false;

    final cachedReply = cache?.lookup(
      prompt: prompt,
      systemPrompt: systemPrompt,
      modelId: modelId,
    );

    if (cachedReply != null) {
      _lastBlockedByQuota = false;
      _lastFailedPrompt = null;
      final now = DateTime.now();
      _messages.add(
        AiChatMessage(
          id: _nextId(),
          role: AiMessageRole.user,
          text: prompt,
          createdAt: now,
        ),
      );
      _messages.add(
        AiChatMessage(
          id: _nextId(),
          role: AiMessageRole.assistant,
          text: cachedReply,
          createdAt: now,
          fromCache: true,
        ),
      );
      notifyListeners();
      return true;
    }

    final allowed = await quota.consumeOne();
    if (!allowed) {
      _lastBlockedByQuota = true;
      notifyListeners();
      return false;
    }

    _lastBlockedByQuota = false;
    _lastFailedPrompt = null;
    final historySnapshot = List<AiChatMessage>.unmodifiable(_messages);
    _messages.add(
      AiChatMessage(
        id: _nextId(),
        role: AiMessageRole.user,
        text: prompt,
        createdAt: DateTime.now(),
      ),
    );
    _isGenerating = true;
    notifyListeners();

    try {
      final answer = await backend.complete(
        prompt: prompt,
        history: historySnapshot,
        systemPrompt: systemPrompt,
      );
      await cache?.store(
        prompt: prompt,
        response: answer,
        systemPrompt: systemPrompt,
        modelId: modelId,
      );
      _messages.add(
        AiChatMessage(
          id: _nextId(),
          role: AiMessageRole.assistant,
          text: answer,
          createdAt: DateTime.now(),
        ),
      );
      _isGenerating = false;
      notifyListeners();
      return true;
    } catch (err) {
      _lastFailedPrompt = prompt;
      _messages.add(
        AiChatMessage(
          id: _nextId(),
          role: AiMessageRole.assistant,
          text: err.toString(),
          createdAt: DateTime.now(),
          isError: true,
        ),
      );
      _isGenerating = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> retryLast() async {
    final prompt = _lastFailedPrompt;
    if (prompt == null) return false;
    if (_messages.isNotEmpty && _messages.last.isError) {
      _messages.removeLast();
    }
    if (_messages.isNotEmpty &&
        _messages.last.role == AiMessageRole.user &&
        _messages.last.text == prompt) {
      _messages.removeLast();
    }
    notifyListeners();
    return sendMessage(prompt);
  }

  void clearConversation() {
    _messages.clear();
    _lastFailedPrompt = null;
    _lastBlockedByQuota = false;
    notifyListeners();
  }
}
