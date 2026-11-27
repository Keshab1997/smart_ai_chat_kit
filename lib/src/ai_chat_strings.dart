class AiChatStrings {
  final String inputHint;
  final String sendTooltip;
  final String thinkingLabel;
  final String cachedBadgeLabel;
  final String copyTooltip;
  final String copiedToast;
  final String speakTooltip;
  final String flagTooltip;
  final String retryLabel;
  final String quotaUnlimitedLabel;
  final String quotaExhaustedLabel;
  final String watchAdBoostLabel;
  final String upgradeProLabel;
  final String emptyStateTitle;
  final String emptyStateSubtitle;
  final String Function(int remaining, int dailyLimit)
      remainingCreditsFormatter;

  const AiChatStrings({
    this.inputHint = 'Ask anything...',
    this.sendTooltip = 'Send',
    this.thinkingLabel = 'Thinking…',
    this.cachedBadgeLabel = 'Instant cache',
    this.copyTooltip = 'Copy response',
    this.copiedToast = 'Copied to clipboard',
    this.speakTooltip = 'Read aloud',
    this.flagTooltip = 'Report response',
    this.retryLabel = 'Retry',
    this.quotaUnlimitedLabel = 'Pro Unlimited AI active',
    this.quotaExhaustedLabel =
        'Daily free AI limit reached. Watch a short ad or upgrade to Pro.',
    this.watchAdBoostLabel = '+3 Free Credits',
    this.upgradeProLabel = 'Go Pro',
    this.emptyStateTitle = 'How can AI help you today?',
    this.emptyStateSubtitle =
        'Ask a question in English or বাংলা — repeated queries are answered instantly from cache.',
    this.remainingCreditsFormatter = _defaultEnCredits,
  });

  const AiChatStrings.bn({
    this.inputHint = 'আপনার প্রশ্ন লিখুন...',
    this.sendTooltip = 'পাঠান',
    this.thinkingLabel = 'উত্তর তৈরি হচ্ছে…',
    this.cachedBadgeLabel = 'ক্যাশ থেকে তাৎক্ষণিক',
    this.copyTooltip = 'কপি করুন',
    this.copiedToast = 'কপি করা হয়েছে',
    this.speakTooltip = 'শুনুন',
    this.flagTooltip = 'রিপোর্ট করুন',
    this.retryLabel = 'আবার চেষ্টা করুন',
    this.quotaUnlimitedLabel = 'প্রো আনলিমিটেড AI চালু আছে',
    this.quotaExhaustedLabel =
        'আজকের ফ্রি AI লিমিট শেষ। ছোট বিজ্ঞাপন দেখে ক্রেডিট নিন বা প্রো-তে যান।',
    this.watchAdBoostLabel = '+৩ ফ্রি ক্রেডিট',
    this.upgradeProLabel = 'প্রো নিন',
    this.emptyStateTitle = 'আজ কীভাবে সাহায্য করতে পারি?',
    this.emptyStateSubtitle =
        'বাংলা বা ইংরেজিতে প্রশ্ন করুন — একই প্রশ্ন আবার করলে ক্যাশ থেকে সাথে সাথে উত্তর পাবেন।',
    this.remainingCreditsFormatter = _defaultBnCredits,
  });

  static String _defaultEnCredits(int remaining, int dailyLimit) =>
      '$remaining of $dailyLimit free AI replies left today';

  static String _defaultBnCredits(int remaining, int dailyLimit) {
    final rem = _toBnDigits(remaining);
    final lim = _toBnDigits(dailyLimit);
    return 'আজ ফ্রি AI বাকি আছে $rem/$limটি';
  }

  static String _toBnDigits(int value) {
    const map = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    return value
        .toString()
        .split('')
        .map((ch) => (ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57)
            ? map[ch.codeUnitAt(0) - 48]
            : ch)
        .join();
  }
}
