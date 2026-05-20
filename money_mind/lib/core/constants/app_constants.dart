class AppConstants {
  AppConstants._();

  // Firestore collections
  static const String usersCollection = 'users';
  static const String transactionsCollection = 'transactions';
  static const String goalsCollection = 'goals';
  static const String journalsCollection = 'journals';

  // Storage paths
  static const String profileImagesPath = 'profile_images';
  static const String goalImagesPath = 'goal_images';

  // Pagination
  static const int journalPageSize = 20;
  static const int transactionPageSize = 30;

  // Firestore collections (bills)
  static const String billsCollection = 'bill_reminders';

  // Notification IDs
  static const int journalNotificationId = 1001;
  static const int goalNotificationId = 1002;
  static const int billNotificationId = 1003;

  // SharedPreferences keys
  static const String currencySymbolKey = 'currency_symbol';
  static const String reminderEnabledKey = 'reminder_enabled';
  static const String journalReminderHourKey = 'journal_reminder_hour';
  static const String journalReminderMinuteKey = 'journal_reminder_minute';

  // Image compression
  static const int imageQuality = 70;
  static const int imageMaxWidth = 800;
  static const int imageMaxHeight = 800;

  // Transaction types
  static const String income = 'income';
  static const String expense = 'expense';

  // Mood options
  static const List<String> moods = [
    '😄 Happy',
    '😌 Calm',
    '😐 Neutral',
    '😟 Worried',
    '😢 Sad',
    '😤 Frustrated',
  ];

  // Income categories
  static const List<String> incomeCategories = [
    'Salary',
    'Freelance',
    'Business',
    'Investment',
    'Gift',
    'Other',
  ];

  // Expense categories
  static const List<String> expenseCategories = [
    'Food',
    'Transport',
    'Shopping',
    'Bills',
    'Health',
    'Education',
    'Entertainment',
    'Savings',
    'Other',
  ];
}