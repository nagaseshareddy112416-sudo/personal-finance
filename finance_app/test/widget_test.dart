import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:finance_app/providers/auth_provider.dart';
import 'package:finance_app/providers/finance_provider.dart';
import 'package:finance_app/providers/theme_provider.dart';
import 'package:finance_app/screens/splash_screen.dart';
import 'package:finance_app/screens/login_screen.dart';
import 'package:finance_app/screens/register_screen.dart';
import 'package:finance_app/screens/notifications_screen.dart';
import 'package:finance_app/screens/settings_screen.dart';
import 'package:finance_app/screens/savings_screen.dart';
import 'package:finance_app/screens/profile_screen.dart';
import 'package:finance_app/screens/main_screen.dart';
import 'package:finance_app/screens/add_expense_screen.dart';
import 'package:finance_app/screens/add_income_screen.dart';
import 'package:finance_app/screens/budget_screen.dart';
import 'package:finance_app/utils/theme.dart';

Widget createTestApp({
  required Widget home,
  AuthProvider? authProvider,
  FinanceProvider? financeProvider,
  ThemeProvider? themeProvider,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ThemeProvider>(
        create: (_) => themeProvider ?? ThemeProvider(),
      ),
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => authProvider ?? AuthProvider(),
      ),
      ChangeNotifierProvider<FinanceProvider>(
        create: (_) => financeProvider ?? FinanceProvider(),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      home: home,
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  // Scenario 1: Fresh application launch -> Splash screen
  testWidgets('Scenario 1: Fresh launch displays Splash screen with MoneyWise branding', (tester) async {
    await tester.pumpWidget(createTestApp(
      home: const SplashScreen(minDuration: Duration.zero),
    ));

    expect(find.text('MoneyWise'), findsOneWidget);
    expect(find.text('Plan  •  Track  •  Grow'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  // Scenario 2: Username & Password Login Screen matching Reference Design
  testWidgets('Scenario 2: Displays MoneyWise Login screen with Wave Header and Form', (tester) async {
    await tester.pumpWidget(createTestApp(home: const LoginScreen()));

    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.text('Sign in to continue'), findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Remember Me'), findsOneWidget);
    expect(find.text('Forgot Password?'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Login'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Your Financial Partner'), findsOneWidget);
  });

  // Scenario 3: Registration Screen matching Reference Design
  testWidgets('Scenario 3: Displays User Registration screen with full name, username, password', (tester) async {
    await tester.pumpWidget(createTestApp(home: const RegisterScreen()));

    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Start your financial journey'), findsOneWidget);
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Email Address (Optional)'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Confirm Password'), findsOneWidget);
    expect(find.textContaining('Terms & Privacy Policy'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Register'), findsOneWidget);
  });

  // Scenario 4: Dashboard displays key metrics and 5 navigation tabs
  testWidgets('Scenario 4: Dashboard displays Total Balance card, stat cards, and 5 navigation tabs', (tester) async {
    await tester.pumpWidget(createTestApp(home: const MainScreen()));
    await tester.pumpAndSettle();

    // MoneyWise Dashboard elements
    expect(find.text('Total Balance'), findsOneWidget);
    expect(find.text('Income'), findsWidgets);
    expect(find.text('Expenses'), findsWidgets);
    expect(find.text('Savings'), findsWidgets);
    expect(find.text('Budget'), findsWidgets);
    expect(find.text('This Month - Income vs Expenses'), findsOneWidget);

    // 5 Bottom Navigation items
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Transactions'), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });

  // Scenario 5: Add Expense screen
  testWidgets('Scenario 5: Add Expense screen captures expense details', (tester) async {
    await tester.pumpWidget(createTestApp(home: const AddExpenseScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Expense Details'), findsOneWidget);
    expect(find.text('Track your spending'), findsOneWidget);
    expect(find.text('Expense Name'), findsOneWidget);
    expect(find.text('Category'), findsOneWidget);
    expect(find.text('Amount'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Add Expense'), findsOneWidget);
  });

  // Scenario 6: Add Income screen
  testWidgets('Scenario 6: Add Income screen captures income details', (tester) async {
    await tester.pumpWidget(createTestApp(home: const AddIncomeScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Income Details'), findsOneWidget);
    expect(find.text('Income Source'), findsOneWidget);
    expect(find.text('Income Amount'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Add Income'), findsOneWidget);
  });

  // Scenario 7: Sub-screen back navigation: Home -> Add Expense -> Back -> Home
  testWidgets('Scenario 7: Pressing Back on Add Expense sub-screen returns to parent screen', (tester) async {
    final navKey = GlobalKey<NavigatorState>();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => FinanceProvider()),
        ],
        child: MaterialApp(
          navigatorKey: navKey,
          home: const MainScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Total Balance'), findsOneWidget);

    navKey.currentState!.push(
      MaterialPageRoute(builder: (_) => const AddExpenseScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Expense Details'), findsOneWidget);

    // Press Back (IconButton with arrow_back_rounded)
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Total Balance'), findsOneWidget);
    expect(find.text('Expense Details'), findsNothing);
  });

  // Scenario 8: Module tab back navigation: Transactions (tab 1) -> Back -> Home (tab 0)
  testWidgets('Scenario 8: Inside a module tab (Transactions), Back returns to Home', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => FinanceProvider()),
        ],
        child: const MaterialApp(
          home: MainScreen(initialTab: 1),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Transactions'), findsOneWidget);

    final popScopeFinder = find.byWidgetPredicate((w) => w is PopScope);
    final dynamic popScope = tester.widget(popScopeFinder);
    popScope.onPopInvokedWithResult(false, null);
    await tester.pumpAndSettle();

    expect(find.text('Total Balance'), findsOneWidget);
  });

  // Scenario 9: Home exit confirmation & refresh on back press
  testWidgets('Scenario 9: Pressing Back on Home refreshes dashboard and shows notification', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => FinanceProvider()),
        ],
        child: const MaterialApp(
          home: MainScreen(initialTab: 0),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final popScopeFinder = find.byWidgetPredicate((w) => w is PopScope);
    expect(popScopeFinder, findsOneWidget);
    final dynamic popScope = tester.widget(popScopeFinder);

    popScope.onPopInvokedWithResult(false, null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Dashboard refreshed. Press back again to exit.'), findsOneWidget);
  });

  // Scenario 10: Home back twice closes application
  testWidgets('Scenario 10: Pressing Back on Home twice within 2 seconds closes application', (tester) async {
    bool popCalled = false;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (methodCall) async {
        if (methodCall.method == 'SystemNavigator.pop') {
          popCalled = true;
        }
        return null;
      },
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => FinanceProvider()),
        ],
        child: const MaterialApp(
          home: MainScreen(initialTab: 0),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final popScopeFinder = find.byWidgetPredicate((w) => w is PopScope);
    final dynamic popScope = tester.widget(popScopeFinder);

    popScope.onPopInvokedWithResult(false, null);
    await tester.pump();

    popScope.onPopInvokedWithResult(false, null);
    await tester.pump();

    expect(popCalled, isTrue);
  });

  // Scenario 11: Budget screen displays Overall Budget and Category Budgets
  testWidgets('Scenario 11: Budget screen displays period filter, overall budget, and category budgets', (tester) async {
    await tester.pumpWidget(createTestApp(home: const BudgetScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Budget'), findsWidgets);
    expect(find.text('Monthly'), findsOneWidget);
    expect(find.text('Weekly'), findsOneWidget);
    expect(find.text('Yearly'), findsOneWidget);
    expect(find.text('Overall Budget'), findsOneWidget);
    expect(find.text('Category Budgets'), findsOneWidget);
  });

  // Scenario 12: Savings Screen matching Reference Design
  testWidgets('Scenario 12: Savings Screen displays Current Savings, Savings Goal, and History', (tester) async {
    await tester.pumpWidget(createTestApp(home: const SavingsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Savings'), findsWidgets);
    expect(find.text('Current Savings'), findsOneWidget);
    expect(find.text('Savings Goal'), findsOneWidget);
    expect(find.text('Buy a Laptop'), findsOneWidget);
    expect(find.text('Savings History'), findsOneWidget);
    expect(find.text('View All >'), findsOneWidget);
  });

  // Scenario 13: Notifications Screen matching Reference Design
  testWidgets('Scenario 13: Notifications Screen displays cards with Budget Alert, Bill Reminder', (tester) async {
    await tester.pumpWidget(createTestApp(home: const NotificationsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Mark all as read'), findsOneWidget);
    expect(find.text('Budget Alert'), findsOneWidget);
    expect(find.text('Bill Reminder'), findsOneWidget);
    expect(find.text('Savings Goal'), findsOneWidget);
    expect(find.text('Expense Added'), findsOneWidget);
  });

  // Scenario 14: Profile Screen matching Reference Design
  testWidgets('Scenario 14: Profile Screen displays 3 Stat counters, menus, and trophy banner', (tester) async {
    await tester.pumpWidget(createTestApp(home: const ProfileScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Months'), findsOneWidget);
    expect(find.text('Transactions'), findsOneWidget);
    expect(find.text('Saved'), findsOneWidget);
    expect(find.text('My Goals'), findsOneWidget);
    expect(find.text('Financial Report'), findsOneWidget);
    expect(find.text('Achievements'), findsOneWidget);
    expect(find.text('Help & Support'), findsOneWidget);
    expect(find.text('Live Better with MoneyWise'), findsOneWidget);
    expect(find.text('Track · Plan · Achieve'), findsOneWidget);
  });

  // Scenario 15: Settings Screen matching Reference Design
  testWidgets('Scenario 15: Settings Screen displays preferences and prominent Sign Out button', (tester) async {
    await tester.pumpWidget(createTestApp(home: const SettingsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Profile Details'), findsOneWidget);
    expect(find.text('Notification Settings'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Privacy & Security'), findsOneWidget);
    expect(find.text('Help & Support'), findsOneWidget);
    expect(find.text('About App'), findsOneWidget);
    expect(find.text('Sign Out'), findsOneWidget);
  });
}
