class AppConstants {
  static const baseUrl = 'https://ahira.onrender.com';
  static const cookieName = 'ahira_session';
  static const localUserKey = 'local_user';
  static const localRemindersKey = 'local_reminders';
  static const localReminderSeedKey = 'local_reminder_seed';
  static const openRouterUrl = 'https://openrouter.ai/api/v1/chat/completions';
  static const openRouterApiKey =
      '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';
  static const onlineChatModels = [
    'meta-llama/llama-3.1-8b-instruct:free',
    'mistralai/mistral-7b-instruct:free',
    'qwen/qwen3-4b:free',
    'google/gemma-3n-e4b-it:free',
  ];

  static const quotes = [
    "You have survived every hard day so far. That's a 100% success rate.",
    "You are not behind. You are on your own beautiful timeline.",
    "The fact that you're still here, still trying, that's extraordinary.",
    "Be as kind to yourself as you are to the people you love most.",
    "You don't need to earn rest. You are not a machine.",
    "Healing is not linear. Some days you'll go backwards, and that's still healing.",
    "Small consistent steps beat occasional giant leaps every time.",
    "You are allowed to feel joy, even when life is hard.",
    "Rest is a mental health strategy. Not a reward.",
    "You are not broken. You are human, and humans have hard seasons.",
    "Your feelings are valid even when they're inconvenient.",
    "Start before you're ready. The perfect time is a myth.",
    "Happiness is not a destination. It's sprinkled in ordinary moments.",
    "You are allowed to take up space in rooms, in conversations, and in life.",
    "Breathe. You don't have to solve everything today.",
    "Something good is coming, even if you can't see it yet.",
    "Your story is not over. Not even close.",
    "Like the moon, you go through phases. All of them are natural.",
    "After every winter, spring finds a way through. So will you.",
    "You, exactly as you are, are enough. Always.",
  ];

  static const welcomeLines = [
    "Welcome back I missed you",
    "Hey you so glad you're here",
    "You showed up today. That matters.",
    "I'm here for you, always",
    "Let's take this day one breath at a time",
    "Good to see you again",
    "Your safe space is open",
    "Ahira is ready when you are",
    "You are not alone not today, not ever",
    "Hello, beautiful soul",
    "Ready to take on today together?",
    "I've been thinking about you",
    "Soft landing, right here",
    "Your feelings are safe here",
    "New day, new energy let's go",
    "Showing up for yourself is brave",
    "This is your space. Welcome home",
    "Whatever today holds, I'm with you",
    "Take a breath. You've got this.",
    "Every day with you is a good day",
    "You are seen. You are valued. You are here.",
    "Come in, sit down Ahira's listening",
    "Today is a fresh page. Write something kind",
    "You woke up and chose yourself. That's everything",
    "No judgment here just warmth and care",
    "Glad you're back. Let's make today count",
    "Your journey continues and I'm walking with you",
    "Even on hard days, you belong here",
    "Small steps still move you forward. Keep going",
    "You are enough. You always were.",
  ];

  static final List<String> periodTips = _generatePeriodTips();
  static final List<String> cycleInsights = _generateCycleInsights();
  static final List<String> waterTips = _generateWaterTips();

  static List<String> _generatePeriodTips() {
    const habits = [
      'Use a heating pad on your lower abdomen',
      'Take short walks when cramps feel heavy',
      'Choose iron-rich meals during bleeding days',
      'Keep a steady sleep routine through PMS week',
      'Hydrate more on days when bloating rises',
      'Limit very salty packaged foods before your period',
      'Add magnesium-rich snacks like nuts or dark chocolate',
      'Track mood shifts along with physical symptoms',
      'Stretch your hips and lower back for a few minutes',
      'Keep an easy comfort kit ready before your cycle starts',
      'Sip ginger tea when cramps begin',
      'Choose gentle yoga instead of intense workouts on painful days',
      'Plan low-pressure evenings during your luteal phase',
      'Keep pain medicine accessible if it is part of your routine',
      'Notice how stress affects your cycle timing',
      'Protect your energy on the first two days if flow is heavy',
      'Eat consistent meals to reduce dizziness and fatigue',
      'Wear loose clothing on bloated days',
      'Warm soups can feel easier when appetite drops',
      'Write down recurring symptoms each month',
    ];
    const benefits = [
      'because it can ease cramping naturally.',
      'to help your muscles relax.',
      'so your body recovers more gently.',
      'which can make PMS symptoms feel less intense.',
      'to reduce that heavy, sluggish feeling.',
      'so your body keeps a steadier rhythm.',
      'because small routines often reduce discomfort.',
      'and you may notice clearer cycle patterns.',
      'which supports better energy through each phase.',
      'so you can plan around real patterns instead of guessing.',
    ];

    return List<String>.generate(
      200,
      (index) =>
          '${habits[index % habits.length]} ${benefits[(index ~/ habits.length) % benefits.length]}',
      growable: false,
    );
  }

  static List<String> _generateCycleInsights() {
    const starters = [
      'Menstrual days often call for more rest and warmth',
      'Follicular phase energy can feel lighter and more social',
      'Ovulation often brings sharper energy and confidence',
      'Luteal days can increase sensitivity, cravings, or fatigue',
      'Cycle tracking helps you notice your real baseline',
      'Mood patterns across the month are useful data',
      'Your energy is not meant to feel identical every week',
      'Hormone shifts can change sleep, appetite, and focus',
      'Planning with your cycle can make self-care feel easier',
      'Body awareness matters more than perfect tracking',
    ];
    const endings = [
      'so softer plans can be a strength, not a failure.',
      'which makes it a good time for harder tasks.',
      'so scheduling important conversations there may feel easier.',
      'and that does not mean you are doing anything wrong.',
      'so you can build routines that actually fit you.',
      'because they help you prepare instead of react.',
      'and giving yourself permission to shift pace is healthy.',
      'which is why cycle phases can feel so different.',
      'especially when you honor your high- and low-energy windows.',
      'and even simple notes can reveal strong patterns over time.',
    ];
    return List<String>.generate(
      120,
      (index) =>
          '${starters[index % starters.length]} ${endings[(index ~/ starters.length) % endings.length]}',
      growable: false,
    );
  }

  static List<String> _generateWaterTips() {
    const actions = [
      'Start your morning with one full glass of water',
      'Keep a bottle within arm’s reach while working',
      'Drink a glass before each meal',
      'Take a few sips every hour instead of waiting until you feel thirsty',
      'Add lemon, mint, or cucumber if plain water feels boring',
      'Refill your bottle as soon as it gets low',
      'Use hydration breaks as mini reset moments',
      'Have water after coffee or tea',
      'Keep extra water nearby during hot weather',
      'Hydrate before long calls, travel, or errands',
      'Pair water with your medicine routine',
      'Take a glass with breakfast to build consistency',
      'Choose water first when energy feels flat',
      'Track glasses visually if you forget easily',
      'Use a smaller bottle if a big one feels overwhelming',
      'Sip steadily during workouts and walks',
      'Choose hydrating foods when you are tired of drinking',
      'Notice headache and fatigue as hydration signals',
      'Keep evening hydration gentle so sleep stays comfortable',
      'Celebrate consistency instead of perfection',
    ];
    const reasons = [
      'because hydration supports focus, mood, and energy.',
      'so your body does not need to catch up later.',
      'which can make daily habits much easier to maintain.',
      'because even mild dehydration can affect concentration.',
      'and it often helps water feel more inviting.',
      'so you naturally drink more without thinking hard about it.',
      'which turns hydration into a gentle self-care routine.',
      'to balance out dehydrating drinks through the day.',
      'because your needs rise when your body loses more fluid.',
      'so you stay ahead instead of reacting late.',
    ];
    return List<String>.generate(
      200,
      (index) =>
          '${actions[index % actions.length]} ${reasons[(index ~/ actions.length) % reasons.length]}',
      growable: false,
    );
  }
}
