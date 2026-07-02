# PROJECT AUDIT — MoneyLens

_Audit Date: June 8, 2026_
_Git HEAD: 96e25d5_

---

## 1. Project Structure Overview

```
E:\PROJECTS\Money_tracker_app\
├── backend/          # Node.js/Express REST API
├── moneylens/        # Flutter mobile app (primary)
└── website/          # Next.js marketing + dashboard website
```

---

## 2. Flutter App — lib/ Inventory

### 2.1 Config (2 files)
| File | Purpose |
|------|---------|
| `lib/config/constants.dart` | API base URL (`https://moneylens-web.onrender.com/api`), expense categories, investment types, category emojis |
| `lib/config/theme.dart` | Dark theme definition (`AppTheme` class with 10 color constants, full `ThemeData`) |

### 2.2 Models (10 files)
| File | Purpose |
|------|---------|
| `lib/models/user.dart` | `AppUser` — id, name, email, monthlyIncome, hasOnboarded, incomeType, incomeDetails |
| `lib/models/expense.dart` | `Expense` — id, userId, amount, category, date, note |
| `lib/models/goal.dart` | `Goal` — id, userId, title, emoji, targetAmount, currentAmount, deadline, deadlineTime, timezone, progress computation |
| `lib/models/investment.dart` | `Investment` — id, userId, type, name, amount, returns, returnsPercentage |
| `lib/models/trip.dart` | `Trip`, `TripMember`, `TripExpense`, `TripShare` — trip, members, expenses, sharing |
| `lib/models/chat_message.dart` | `ChatMessage` — id, sessionId, role, content, createdAt |
| `lib/models/chat_session.dart` | `ChatSession` — id, userId, title, createdAt, updatedAt |
| `lib/models/emergency_fund.dart` | `EmergencyFund` — id, userId, targetAmount, currentAmount, monthlyContribution, progress |
| `lib/models/family_member.dart` | `FamilyMember` — id, userId, name, relationship, profilePicture, birthday, notes |
| `lib/models/family_group.dart` | `FamilyGroup` — id, name, groupKey, memberIds |

### 2.3 Providers (9 files)
| File | State Managed |
|------|---------------|
| `lib/providers/theme_provider.dart` | Theme mode (light/dark/system) |
| `lib/providers/auth_provider.dart` | Auth state, user profile, login/register/logout/delete account |
| `lib/providers/expense_provider.dart` | Expenses list, AI categorization, spending analysis, spendingByCategory |
| `lib/providers/goal_provider.dart` | Goals list, AI insights per goal |
| `lib/providers/investment_provider.dart` | Investments list, portfolio allocation |
| `lib/providers/trip_provider.dart` | Trips, members, expenses, settlements |
| `lib/providers/family_provider.dart` | Family members, groups, analytics |
| `lib/providers/chat_provider.dart` | Chat sessions, messages, AI chat |
| `lib/providers/income_provider.dart` | Dashboard data, daily profits, transactions, income sources |

### 2.4 Services (12 files)
| File | API Endpoints |
|------|---------------|
| `lib/services/api_service.dart` | HTTP singleton (GET/POST/PUT/DELETE), JWT token management, ApiException |
| `lib/services/auth_service.dart` | `/auth/*` — login, register, Google Sign-In, profile, delete account |
| `lib/services/expense_service.dart` | `/expenses/*` — CRUD, monthly queries |
| `lib/services/goal_service.dart` | `/goals/*` — CRUD, contributions |
| `lib/services/investment_service.dart` | `/investments/*` — CRUD |
| `lib/services/trip_service.dart` | `/trips/*` — trips, members, expenses, settlements, sharing |
| `lib/services/ai_service.dart` | `/ai/*` — categorize, analyze, chat, receipt, goal insight |
| `lib/services/chat_service.dart` | `/chat/*` — sessions, messages |
| `lib/services/income_service.dart` | `/income/*` — dashboard, transactions, daily profits, sources |
| `lib/services/group_service.dart` | `/family/*` — members, groups CRUD |
| `lib/services/family_analytics_engine.dart` | Computes per-member/group spending, monthly breakdown, top categories, orphan detection |
| `lib/services/notification_service.dart` | Local notifications, goal deadline reminders, monthly report prompts |

### 2.5 Screens (22 files)

#### Auth (2)
| Screen | File |
|--------|------|
| Login | `lib/screens/auth/login_screen.dart` |
| Register | `lib/screens/auth/register_screen.dart` |

#### Onboarding (1)
| Screen | File |
|--------|------|
| Onboarding Wizard | `lib/screens/onboarding/onboarding_screen.dart` |

#### Home/Dashboard (1)
| Screen | File |
|--------|------|
| Dashboard (with bottom nav: Home, Insights, Add, Goals, Trips) | `lib/screens/home/dashboard_screen.dart` |

#### Expenses (1)
| Screen | File |
|--------|------|
| Add Expense | `lib/screens/expenses/add_expense_screen.dart` |

#### Goals (3)
| Screen | File |
|--------|------|
| Goals List | `lib/screens/goals/goals_screen.dart` |
| Add/Edit Goal | `lib/screens/goals/add_goal_screen.dart` |
| Goal Detail | `lib/screens/goals/goal_detail_screen.dart` |

#### Insights (6)
| Screen | File |
|--------|------|
| Insights Dashboard (Overview, Categories, Family tabs) | `lib/screens/insights/insights_screen.dart` |
| AI Chat | `lib/screens/insights/ai_chat_screen.dart` |
| Income Management (6 tabs) | `lib/screens/insights/income_management_screen.dart` |
| Income History | `lib/screens/insights/income_history_screen.dart` |
| Emergency Fund | `lib/screens/insights/emergency_fund_screen.dart` |
| Transaction History | `lib/screens/insights/transaction_history_screen.dart` |

#### Investments (1)
| Screen | File |
|--------|------|
| Investments (list + portfolio) | `lib/screens/investments/investments_screen.dart` |

#### Trips (3)
| Screen | File |
|--------|------|
| Trips List | `lib/screens/trips/trips_list_screen.dart` |
| Create Trip | `lib/screens/trips/create_trip_screen.dart` |
| Trip Detail (4 tabs: Expenses, Members, Contributions, Settlements) | `lib/screens/trips/trip_detail_screen.dart` |

#### Family (3)
| Screen | File |
|--------|------|
| Family Management (Members/Groups/Analytics tabs) | `lib/screens/family/family_management_screen.dart` |
| Family Member Detail | `lib/screens/family/family_member_detail_screen.dart` |
| Family Group Detail | `lib/screens/family/family_group_detail_screen.dart` |

#### Settings (3)
| Screen | File |
|--------|------|
| Settings | `lib/screens/settings/settings_screen.dart` |
| Profile | `lib/screens/settings/profile_screen.dart` |
| About | `lib/screens/settings/about_screen.dart` |

### 2.6 Widgets (9 files)
| File | Purpose |
|------|---------|
| `lib/widgets/glass_card.dart` | `GlassCard` + `GlassCardTappable` — frosted glass container |
| `lib/widgets/expense_tile.dart` | Expense list tile with category icon/color |
| `lib/widgets/circular_progress.dart` | Gradient circular progress indicator |
| `lib/widgets/money_flow.dart` | Animated money flow visualization |
| `lib/widgets/ai_orb.dart` | 3D animated floating orb (AI trigger) |
| `lib/widgets/ai_assistant_panel.dart` | Slide-up AI chat panel |
| `lib/widgets/ai_chat_mini_sheet.dart` | Compact AI chat bottom sheet |
| `lib/widgets/ai_insight_card.dart` | Dashboard AI spending insight card |
| `lib/widgets/ai_mascot.dart` | Animated AI mascot widget |

### 2.7 Entry Points (2 files)
| File | Purpose |
|------|---------|
| `lib/main.dart` | App entry, MultiProvider setup, NotificationService init |
| `lib/app.dart` | MaterialApp, AuthGate (Splash → Login → Onboarding → Dashboard) |

---

## 3. Backend — Node.js/Express API Inventory

### 3.1 Configuration
| File | Purpose |
|------|---------|
| `backend/server.js` | Express app setup, routes, CORS, static serving |
| `backend/config/database.js` | PostgreSQL connection + schema initialization (21 tables) |
| `backend/.env` | Local env vars (DATABASE_URL, JWT_SECRET, API keys) |
| `backend/firebase-service-account.json` | Firebase Admin SDK credentials |
| `backend/package.json` | Dependencies |
| `backend/middleware/auth.js` | JWT verification middleware |

### 3.2 Controllers (11 files)
| Controller | API Group | Key Capabilities |
|------------|-----------|------------------|
| `authController.js` | `/api/auth/*` | Register, login, Google auth, profile CRUD, delete account, income details |
| `expenseController.js` | `/api/expenses/*` | CRUD, monthly queries |
| `incomeController.js` | `/api/income/*` | Dashboard data, transactions CRUD, daily profits, sources CRUD (34KB — largest) |
| `goalController.js` | `/api/goals/*` | CRUD, contributions, goal insight |
| `investmentController.js` | `/api/investments/*` | CRUD |
| `tripController.js` | `/api/trips/*` | CRUD, members, expenses, contributions, settlements, invitations, sharing (29KB) |
| `aiController.js` | `/api/ai/*` | Categorize, analyze, chat, receipt, goal insight |
| `chatController.js` | `/api/chat/*` | Sessions, messages CRUD |
| `familyController.js` | `/api/family/*` | Members CRUD, groups CRUD |
| `emergencyFundController.js` | `/api/emergency-fund/*` | Get/create fund, contribute |
| `analyticsController.js` | `/api/analytics/*` | Monthly report, category breakdown, trends |
| `notificationsController.js` | `/api/notifications/*` | Notification preferences |

### 3.3 Routes (11 files)
| File | Purpose |
|------|---------|
| `routes/auth.js` | Auth routes |
| `routes/expenses.js` | Expense routes |
| `routes/income.js` | Income routes (largest — 2KB) |
| `routes/goals.js` | Goal routes |
| `routes/investments.js` | Investment routes |
| `routes/trips.js` | Trip routes (2.3KB) |
| `routes/ai.js` | AI routes |
| `routes/chat.js` | Chat routes |
| `routes/family.js` | Family routes |
| `routes/emergencyFund.js` | Emergency fund routes |
| `routes/analytics.js` | Analytics routes |
| `routes/notifications.js` | Notification routes |
| `routes/pdf.js` | PDF generation routes (18KB) |

### 3.4 Services (1 file)
| File | Purpose |
|------|---------|
| `backend/services/pdfService.js` | PDF generation service (36KB — 8 report types) |

### 3.5 Database Tables (21 tables, defined in `database.js`)
1. users
2. expenses
3. goals
4. goal_contributions
5. investments
6. trips
7. trip_members
8. trip_expenses
9. trip_contributions
10. trip_invitations
11. trip_shares
12. income_sources
13. income_transactions
14. income_profiles
15. salary_history
16. daily_wages
17. emergency_funds
18. family_members
19. family_groups
20. chat_sessions
21. chat_messages

---

## 4. Website — Next.js App Inventory

### 4.1 Source (`website/src/`)
| Directory | Purpose |
|-----------|---------|
| `src/app/` | App pages (globals.css, layout, pages) |
| `src/components/` | React components |
| `src/lib/` | Utility functions |
| `src/styles/` | CSS/styling |
| `src/types/` | TypeScript definitions |

### 4.2 Configuration
| File | Purpose |
|------|---------|
| `website/package.json` | Next.js + Three.js + Tailwind + React |
| `website/tsconfig.json` | TypeScript config |
| `website/README.md` | Website documentation |

---

## 5. Assets Inventory

| File | Purpose |
|------|---------|
| `assets/icon/logo.png` | App icon |
| `assets/images/google_logo.png` | Google Sign-In button logo |

---

## 6. Platform Configuration

| File | Purpose |
|------|---------|
| `android/app/build.gradle.kts` | Android build config (minSdk 23, compileSdk 34) |
| `android/app/google-services.json` | Firebase project `moneylens-sahil-c4167` |
| `android/app/src/main/AndroidManifest.xml` | App permissions, internet, camera, biometric |
| `android/settings.gradle.kts` | Android project settings |
| `android/gradle.properties` | Gradle properties |
| `pubspec.yaml` | Flutter dependencies (23 packages) |
| `analysis_options.yaml` | Dart lint rules |

---

## 7. Documentation

| File | Purpose |
|------|---------|
| `MoneyLens_doc.md` | Full feature documentation (482 lines) |
| `README.md` | Basic project description |
| `../website_development_roadmap.md` | Website roadmap (418 lines) |

---

## 8. Key Metrics

| Metric | Value |
|--------|-------|
| Total Dart source files | 52 |
| Total lines of Dart code | ~15,000+ |
| Total JavaScript files | 23 (backend + website) |
| Total backend JS lines | ~7,000+ |
| Database tables | 21 |
| API endpoint groups | 12 |
| AI features | 6 (categorize, analyze, chat, receipt, goal, TTS) |
| Third-party packages | 23 Flutter + 15+ npm |
