import 'package:flutter/material.dart';

/// Single source of truth for all categories and transaction types in MoneyWise.
class AppCategories {
  // 12 Official Approved Expense Categories
  static const String friendsAndFamily = 'Friends & Family';
  static const String groceriesAndDailyNeeds = 'Groceries & Daily Needs';
  static const String foodAndRestaurants = 'Food & Restaurants';
  static const String entertainmentAndGames = 'Entertainment & Games';
  static const String shopping = 'Shopping';
  static const String transportAndTravel = 'Transport & Travel';
  static const String billsAndUtilities = 'Bills & Utilities';
  static const String healthAndPersonalCare = 'Health & Personal Care';
  static const String rentAndAccommodation = 'Rent & Accommodation';
  static const String educationAndLearning = 'Education & Learning';
  static const String loans = 'Loans';
  static const String otherExpenses = 'Other Expenses';

  static const List<String> expenseCategories = [
    friendsAndFamily,
    groceriesAndDailyNeeds,
    foodAndRestaurants,
    entertainmentAndGames,
    shopping,
    transportAndTravel,
    billsAndUtilities,
    healthAndPersonalCare,
    rentAndAccommodation,
    educationAndLearning,
    loans,
    otherExpenses,
  ];

  // Official Approved Subcategories for all 12 Categories
  static const Map<String, List<String>> categorySubcategories = {
    friendsAndFamily: [
      'Gifts',
      'Family Support',
      'Personal Transfers',
      'Shared Bills',
      'Lending Money',
      'Donations',
    ],
    groceriesAndDailyNeeds: [
      'Groceries',
      'Vegetables & Fruits',
      'Milk & Dairy',
      'Household Items',
      'Kirana Stores',
      'Daily Essentials',
    ],
    foodAndRestaurants: [
      'Restaurants',
      'Cafes',
      'Food Delivery',
      'Snacks',
      'Tea & Coffee',
      'Fast Food',
    ],
    entertainmentAndGames: [
      'Movies',
      'Gaming',
      'Game Purchases',
      'Events & Shows',
      'Music Subscriptions',
      'Entertainment Subscriptions',
      'Outings',
    ],
    shopping: [
      'Clothing',
      'Footwear',
      'Electronics',
      'Accessories',
      'Online Shopping',
      'Personal Shopping',
    ],
    transportAndTravel: [
      'Petrol & Diesel',
      'Public Transport',
      'Auto & Taxi',
      'Cab Services',
      'Train & Bus Tickets',
      'Flight Tickets',
      'Parking & Tolls',
    ],
    billsAndUtilities: [
      'Electricity',
      'Mobile Recharge',
      'Internet & Wi-Fi',
      'Water Bills',
      'Gas Bills',
      'DTH & Cable',
      'Other Utilities',
    ],
    healthAndPersonalCare: [
      'Medicines',
      'Doctor & Hospital',
      'Medical Tests',
      'Personal Care',
      'Grooming',
      'Fitness',
    ],
    rentAndAccommodation: [
      'House Rent',
      'PG Rent',
      'Hostel Fees',
      'Maintenance',
      'Accommodation',
    ],
    educationAndLearning: [
      'Books',
      'Stationery',
      'Courses',
      'Exam Fees',
      'Online Learning',
      'Training',
    ],
    loans: [
      'Loan EMI',
      'Personal Loan Payment',
      'Home Loan',
      'Vehicle Loan',
      'Education Loan',
      'Loan Interest',
      'Loan Processing Fees',
      'Loan Given',
      'Loan Repayment Received',
    ],
    otherExpenses: [
      'Miscellaneous',
      'Emergency Expenses',
      'Other Payments',
    ],
  };

  /// Returns approved subcategories for the given main category
  static List<String> getSubcategories(String? category) {
    final cat = normalize(category);
    return categorySubcategories[cat] ?? ['Miscellaneous'];
  }

  // Special Financial Transaction Types (Personal Financial Activities)
  static const List<String> specialTransactionTypes = [
    'Personal Transfer',
    'Internal Bank Transfer',
    'Savings Deposit',
    'Savings Withdrawal',
    'Loan Given',
    'Loan Repaid / Recovery',
    'Refund',
    'Cash Withdrawal',
    'Cash Deposit',
    'Investment',
  ];

  /// Normalizes any raw/legacy category into one of the official 12 categories.
  static String normalize(String? raw) {
    if (raw == null || raw.trim().isEmpty) return otherExpenses;
    final c = raw.trim();

    // Exact matches
    for (final cat in expenseCategories) {
      if (c.toLowerCase() == cat.toLowerCase()) return cat;
    }

    final lower = c.toLowerCase();

    // Keyword heuristics
    if (lower.contains('loan') || lower.contains('emi') || lower.contains('kreditbee') || lower.contains('kbyesb') || lower.contains('debt') || lower.contains('repayment') || lower.contains('borrow')) {
      return loans;
    }
    if (lower.contains('friend') || lower.contains('family') || lower.contains('relative') || lower.contains('personal transfer')) {
      return friendsAndFamily;
    }
    if (lower.contains('grocer') || lower.contains('daily need') || lower.contains('dmart') || lower.contains('kirana') || lower.contains('vegetable') || lower.contains('fruit') || lower.contains('milk') || lower.contains('flower') || lower.contains('sabzi')) {
      return groceriesAndDailyNeeds;
    }
    if (lower.contains('food') || lower.contains('restaurant') || lower.contains('dining') || lower.contains('cafe') || lower.contains('swiggy') || lower.contains('zomato') || lower.contains('bakery') || lower.contains('snack') || lower.contains('tiffin') || lower.contains('chicken') || lower.contains('fast food')) {
      return foodAndRestaurants;
    }
    if (lower.contains('entertain') || lower.contains('game') || lower.contains('gaming') || lower.contains('movie') || lower.contains('ott') || lower.contains('netflix') || lower.contains('spotify') || lower.contains('hotstar') || lower.contains('cinema')) {
      return entertainmentAndGames;
    }
    if (lower.contains('shop') || lower.contains('cloth') || lower.contains('mall') || lower.contains('amazon') || lower.contains('flipkart') || lower.contains('myntra') || lower.contains('ajio') || lower.contains('footwear') || lower.contains('apparel') || lower.contains('croma')) {
      return shopping;
    }
    if (lower.contains('transport') || lower.contains('travel') || lower.contains('fuel') || lower.contains('petrol') || lower.contains('diesel') || lower.contains('uber') || lower.contains('ola') || lower.contains('rapido') || lower.contains('irctc') || lower.contains('ixigo') || lower.contains('flight') || lower.contains('toll')) {
      return transportAndTravel;
    }
    if (lower.contains('bill') || lower.contains('utilit') || lower.contains('electric') || lower.contains('recharge') || lower.contains('wifi') || lower.contains('gas') || lower.contains('water') || lower.contains('jio') || lower.contains('airtel') || lower.contains('bbps')) {
      return billsAndUtilities;
    }
    if (lower.contains('health') || lower.contains('medic') || lower.contains('doctor') || lower.contains('hospital') || lower.contains('pharmacy') || lower.contains('care') || lower.contains('groom') || lower.contains('fitness') || lower.contains('gym') || lower.contains('naturals') || lower.contains('salon')) {
      return healthAndPersonalCare;
    }
    if (lower.contains('rent') || lower.contains('accommodat') || lower.contains('pg') || lower.contains('hostel') || lower.contains('maintenance')) {
      return rentAndAccommodation;
    }
    if (lower.contains('educat') || lower.contains('learn') || lower.contains('coaching') || lower.contains('aiccc') || lower.contains('college') || lower.contains('school') || lower.contains('course') || lower.contains('book') || lower.contains('tuition')) {
      return educationAndLearning;
    }

    return otherExpenses;
  }

  /// Returns an appropriate icon for any category.
  static IconData getIcon(String? category) {
    final cat = normalize(category);
    switch (cat) {
      case friendsAndFamily:
        return Icons.people_alt_rounded;
      case groceriesAndDailyNeeds:
        return Icons.shopping_cart_rounded;
      case foodAndRestaurants:
        return Icons.restaurant_rounded;
      case entertainmentAndGames:
        return Icons.sports_esports_rounded;
      case shopping:
        return Icons.shopping_bag_rounded;
      case transportAndTravel:
        return Icons.directions_car_rounded;
      case billsAndUtilities:
        return Icons.receipt_long_rounded;
      case healthAndPersonalCare:
        return Icons.medical_services_rounded;
      case rentAndAccommodation:
        return Icons.apartment_rounded;
      case educationAndLearning:
        return Icons.school_rounded;
      case loans:
        return Icons.account_balance_wallet_rounded;
      case otherExpenses:
      default:
        return Icons.category_rounded;
    }
  }

  /// Returns an appealing theme color for any category.
  static Color getColor(String? category) {
    final cat = normalize(category);
    switch (cat) {
      case friendsAndFamily:
        return const Color(0xFF0EA5E9); // Sky Blue
      case groceriesAndDailyNeeds:
        return const Color(0xFF10B981); // Emerald Green
      case foodAndRestaurants:
        return const Color(0xFFEF4444); // Crimson / Coral Red
      case entertainmentAndGames:
        return const Color(0xFFA855F7); // Purple
      case shopping:
        return const Color(0xFFEC4899); // Pink
      case transportAndTravel:
        return const Color(0xFF0284C7); // Royal Blue
      case billsAndUtilities:
        return const Color(0xFFF59E0B); // Amber / Gold
      case healthAndPersonalCare:
        return const Color(0xFF14B8A6); // Teal
      case rentAndAccommodation:
        return const Color(0xFF6366F1); // Indigo
      case educationAndLearning:
        return const Color(0xFF8B5CF6); // Violet
      case loans:
        return const Color(0xFFEA580C); // Warm Rust Orange
      case otherExpenses:
      default:
        return const Color(0xFF64748B); // Slate
    }
  }
}
