import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_ai_chat_kit/smart_ai_chat_kit.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test(
      'AiPromptCache serves repeated prompts with 0 backend calls & quota spend',
      () async {
    final prefs = await SharedPreferences.getInstance();
    final quota = await AiQuotaController.create(
      prefs: prefs,
      dailyFreeLimit: 1,
    );
    final cache = AiPromptCache(prefs: prefs);
    final backend = FakeAiBackend(replyBuilder: (p) => 'Answer: $p');
    final chat = AiChatController(
      backend: backend,
      quota: quota,
      cache: cache,
    );

    expect(await chat.sendMessage('What is WBCS?'), isTrue);
    expect(backend.callCount, 1);
    expect(quota.remainingRequests, 0);

    // Repeating the same prompt hits SHA-256 cache even when quota is 0!
    expect(await chat.sendMessage('  what is   wbcs? '), isTrue);
    expect(backend.callCount, 1);
    expect(chat.messages.last.fromCache, isTrue);

    // A brand-new prompt is blocked until rewarded credits or Pro are granted.
    expect(await chat.sendMessage('New uncached question'), isFalse);
    expect(chat.lastBlockedByQuota, isTrue);

    await quota.grantRewardedCredits(2);
    expect(await chat.sendMessage('New uncached question'), isTrue);
    expect(backend.callCount, 2);
    expect(quota.remainingRequests, 1);
  });

  testWidgets('AiChatView renders Bangla strings, messages, and ad boost hook',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final quota = await AiQuotaController.create(
      prefs: prefs,
      dailyFreeLimit: 2,
    );
    final backend = FakeAiBackend(replyBuilder: (p) => 'বাংলা উত্তর: $p');
    final chat = AiChatController(backend: backend, quota: quota);

    var rewardedTapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(12),
            child: AiChatView(
              controller: chat,
              strings: const AiChatStrings.bn(),
              onWatchRewardedAd: () => rewardedTapped = true,
            ),
          ),
        ),
      ),
    );

    expect(find.textContaining('আজ ফ্রি AI বাকি আছে ২/২টি'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'নমস্কার');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();

    expect(find.text('বাংলা উত্তর: নমস্কার'), findsOneWidget);
    await tester.tap(find.text('+৩ ফ্রি ক্রেডিট'));
    expect(rewardedTapped, isTrue);
  });
}
