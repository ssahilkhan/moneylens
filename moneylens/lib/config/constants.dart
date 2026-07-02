class AppConstants {
  static const String appName = 'MoneyLens';
  static const String apiBaseUrl = 'https://moneylens-web.onrender.com/api';
  static const String geminiApiKey = 'YOUR_GEMINI_API_KEY';

  static const List<String> expenseCategories = [
    'Food',
    'Travel',
    'Shopping',
    'Bills',
    'Entertainment',
    'Healthcare',
    'Education',
    'Rent',
    'Salary',
    'Investment',
    'Transfer',
    'Other',
  ];

  static const Map<String, String> categoryEmojis = {
    'Food': '🍔',
    'Travel': '🚗',
    'Shopping': '🛍️',
    'Bills': '📄',
    'Entertainment': '🎬',
    'Healthcare': '🏥',
    'Education': '📚',
    'Rent': '🏠',
    'Salary': '💰',
    'Investment': '📈',
    'Transfer': '🔄',
    'Other': '📦',
  };

  static const List<Map<String, dynamic>> investmentTypes = [
    {'name': 'Stocks', 'icon': '📊'},
    {'name': 'Mutual Funds', 'icon': '📈'},
    {'name': 'Fixed Deposit', 'icon': '🏦'},
    {'name': 'Gold', 'icon': '🥇'},
    {'name': 'Crypto', 'icon': '₿'},
    {'name': 'Real Estate', 'icon': '🏘️'},
    {'name': 'Other', 'icon': '📦'},
  ];

  static const List<String> incomeSourceTypes = [
    'Salary', 'Business', 'Freelancing', 'Daily Wages', 'Rental Income',
    'Investment Returns', 'Commission', 'Pension', 'Scholarship', 'Side Hustle', 'Other',
  ];

  static const List<String> paymentMethods = [
    'Cash', 'Bank Transfer', 'UPI', 'Cheque', 'Card', 'Other',
  ];

  static const Map<String, String> sourceEmojis = {
    'Salary': '💼',
    'Business': '🏢',
    'Freelancing': '💻',
    'Daily Wages': '🔧',
    'Rental Income': '🏠',
    'Investment Returns': '📈',
    'Commission': '📋',
    'Pension': '👴',
    'Scholarship': '🎓',
    'Side Hustle': '🚀',
    'Other': '💰',
  };

  static const Map<String, String> paymentMethodIcons = {
    'Cash': '💵',
    'Bank Transfer': '🏦',
    'UPI': '📱',
    'Cheque': '📝',
    'Card': '💳',
    'Other': '🔄',
  };
}
