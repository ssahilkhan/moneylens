import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/expense_provider.dart';
import 'providers/goal_provider.dart';
import 'providers/investment_provider.dart';
import 'providers/trip_provider.dart';
import 'providers/family_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/chat_provider.dart';
import 'providers/income_provider.dart';
import 'providers/analytics_provider.dart';
import 'providers/ai_coach_provider.dart';
import 'providers/life_provider.dart';
import 'services/life_service.dart';
import 'services/notification_service.dart';
import 'config/constants.dart';
import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  NotificationService().init();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ExpenseProvider()),
        ChangeNotifierProvider(create: (_) => GoalProvider()),
        ChangeNotifierProvider(create: (_) => InvestmentProvider()),
        ChangeNotifierProvider(create: (_) => TripProvider()),
        ChangeNotifierProvider(create: (_) => FamilyProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => IncomeProvider()),
        ChangeNotifierProvider(create: (_) => AnalyticsProvider()),
        ChangeNotifierProvider(create: (_) => AiCoachProvider()),
        ChangeNotifierProvider(create: (_) => LifeProvider(LifeService(client: http.Client(), baseUrl: AppConstants.apiBaseUrl))),
      ],
      child: const MoneyLensApp(),
    ),
  );
}