# smart_ai_chat_kit

Daily free AI quota limiter + rewarded-ad credit top-ups + prompt cache + drop-in chat UI for Flutter AI apps (EN + বাংলা):

- **`AiQuotaController`** — N free AI requests per day, persisted and auto-rolled-over at midnight; `grantRewardedCredits()` adds bonus credits after a rewarded ad; `setUnlimited(true)` for Pro users
- **`AiChatController`** — chat session over any LLM: send/retry/clear, generating state, and automatic *blocked-by-quota* signalling for your paywall/ad prompt
- **Backend-agnostic** — implement `AiCompletionBackend.complete()` or pass one closure via `CallbackAiBackend`; `FakeAiBackend` ships for widget tests (no network, no key)
- **`AiPromptCache`** — SHA-256-keyed response cache (`crypto`) with TTL: the same question never burns quota or API cost twice
- **UI included** — `AiChatView` (full chat screen), `AiChatBubble`, `AiQuotaBanner` ("3 free requests left · watch ad for more"); EN / বাংলা via `AiChatStrings.bn()`

## Install

```yaml
dependencies:
  smart_ai_chat_kit:
    git:
      url: https://github.com/Keshab1997/smart_ai_chat_kit.git
      ref: main
```

## Quick Start

```dart
import 'package:smart_ai_chat_kit/smart_ai_chat_kit.dart';

// 1) Quota: 5 free requests/day
final quota = await AiQuotaController.create(dailyFreeLimit: 5);

// 2) Chat controller over your API:
final chat = AiChatController(
  backend: CallbackAiBackend(
    (prompt, history, systemPrompt) =>
        myApi.generate(prompt),        // Gemini / OpenAI / your proxy
  ),
  quota: quota,
  systemPrompt: 'You are a helpful Bangla-English assistant.',
);

// 3) Full chat screen in one widget:
AiChatView(controller: chat, strings: const AiChatStrings.bn());

// 4) When quota runs out, offer a rewarded ad:
if (chat.lastBlockedByQuota) {
  final ok = await myAds.showRewarded();
  if (ok) {
    await quota.grantRewardedCredits(3);
    await chat.retryLast();
  }
}

// Pro purchase? -> await quota.setUnlimited(true);
```

In tests: `AiChatController(backend: FakeAiBackend(), quota: quota)` — deterministic replies, zero network.

## API

| Symbol | What it does |
|---|---|
| `AiQuotaController.create({dailyFreeLimit})` | `canMakeRequest`, `remainingRequests`, `usedToday`, `consumeOne`, `grantRewardedCredits`, `setUnlimited` |
| `AiChatController` | `sendMessage`, `retryLast`, `clearConversation`, `messages`, `isGenerating`, `lastBlockedByQuota` |
| `AiCompletionBackend` / `CallbackAiBackend` / `FakeAiBackend` | LLM port + test fake |
| `AiPromptCache` | `computeKey`, `lookup`, `store`, `clear` — TTL'd persisted cache |
| `AiChatView` / `AiChatBubble` / `AiQuotaBanner` | Material 3 chat UI |
| `AiChatStrings` / `AiChatStrings.bn()` | all labels, English / বাংলা |
