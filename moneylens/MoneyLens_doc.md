# MoneyLens — AI-Powered Financial Coach

## Overview

MoneyLens is a cross-platform Flutter application that serves as a personal finance manager and AI-powered financial coach. It helps users track expenses, manage income, set savings goals, monitor investments, plan trips with groups, manage family finances, and get AI-driven financial insights — all with a modern dark/light themed UI.

---

## 1. Authentication & User Management

| Screen | File | Description |
|--------|------|-------------|
| **Login** | `lib/screens/auth/login_screen.dart` | Email/password and Google Sign-In options |
| **Register** | `lib/screens/auth/register_screen.dart` | New user registration with optional custom user ID |
| **Profile** | `lib/screens/settings/profile_screen.dart` | View/edit profile, manage account settings |
| **Settings** | `lib/screens/settings/settings_screen.dart` | Theme toggle, notification prefs, account management |
| **About** | `lib/screens/settings/about_screen.dart` | App info screen |

**Provider:** `AuthProvider` (`lib/providers/auth_provider.dart`)
**Service:** `AuthService` (`lib/services/auth_service.dart`)

**Capabilities:**
- Email/password registration and login
- Google Sign-In integration (`google_sign_in` package)
- JWT token-based session management persisted via `SharedPreferences`
- Automatic session restoration on app restart (`checkAuth`)
- User profile CRUD (name, email, phone, bio, profile picture, preferences)
- Account deletion with password confirmation
- Custom user ID uniqueness check during registration
- Auth gate routing: Splash → Login → Onboarding → Dashboard
- Automatic logout on 401 unauthorized responses

---

## 2. Onboarding

| Screen | File |
|--------|------|
| **Onboarding Wizard** | `lib/screens/onboarding/onboarding_screen.dart` |

**Provider:** `AuthProvider`

A 5-step onboarding wizard for first-time users:
1. **Welcome** — App intro
2. **Income Type Selection** — Choose income type: Monthly Salary, Daily Wages, Weekly Income, Freelancing, Business Income, Farming Income, Multiple Sources, or Custom
3. **Income Details** — Context-aware fields based on income type (salary amount, daily earnings, project details, business revenue, etc.)
4. **Goal Selection** — Pick a primary financial goal (emergency fund, vacation, gadget, debt payoff, investing, spending tracking)
5. **Done** — Confirmation and navigation to dashboard

---

## 3. Dashboard

| Screen | File |
|--------|------|
| **Home Dashboard** | `lib/screens/home/dashboard_screen.dart` |

**Providers:** `ExpenseProvider`, `GoalProvider`, `InvestmentProvider`, `TripProvider`, `FamilyProvider`, `AuthProvider`, `IncomeProvider`

The central hub featuring:
- **Bottom navigation** with tabs: Dashboard, Insights (multiple sub-tabs), more
- **Income summary cards** — Today's earnings, weekly, monthly, yearly totals (from `IncomeProvider`)
- **Recent expenses** list with category icons and amounts
- **Goal progress** cards with health indicators
- **Investment overview** with portfolio allocation
- **AI insight card** — AI-generated spending analysis
- **AI orb** — Animated floating action button that opens the AI assistant panel
- **Glass morphism design** throughout with frosted-glass-style cards (`GlassCard` widget)

---

## 4. Expense Tracking

| Screen | File |
|--------|------|
| **Add Expense** | `lib/screens/expenses/add_expense_screen.dart` |

**Provider:** `ExpenseProvider` (`lib/providers/expense_provider.dart`)
**Service:** `ExpenseService` (`lib/services/expense_service.dart`)

**Features:**
- Record expenses with amount, category (12 categories), date, notes, and beneficiary
- Categories: Food, Travel, Shopping, Bills, Entertainment, Healthcare, Education, Rent, Salary, Investment, Transfer, Other
- Beneficiary tracking — expenses can be tagged to individuals (for family/group expense tracking)
- AI-assisted categorization via `AiService.categorizeExpense()`
- Expense CRUD (create, read, update, delete)
- Spending analytics:
  - By category (`spendingByCategory`)
  - By beneficiary individual (`spendingByIndividual`)
  - By date range
  - Per-day breakdown
  - Monthly trends
  - Month-over-month comparison
- Calendar-based expense viewing (`getCalendarData`)
- Category analytics per month
- Top insights per month
- Expense search with query parameters

---

## 5. Goal Management

| Screen | File |
|--------|------|
| **Goals List** | `lib/screens/goals/goals_screen.dart` |
| **Add Goal** | `lib/screens/goals/add_goal_screen.dart` |
| **Goal Detail** | `lib/screens/goals/goal_detail_screen.dart` |

**Provider:** `GoalProvider` (`lib/providers/goal_provider.dart`)
**Model:** `Goal` (`lib/models/goal.dart`), `GoalContribution` (`lib/models/goal_contribution.dart`)

**Features:**
- Set financial goals with title, emoji icon, target amount, deadline with timezone
- Goal health tracking with 4 states: **Excellent**, **On Track**, **Risk**, **Critical**
  - Health is computed by comparing progress ratio vs. time ratio
- Automatic computation of: progress %, remaining amount, daily/weekly/monthly savings targets
- Contribution tracking — add contributions to goals with optional notes
- AI-generated goal insights via `AiService.getGoalInsight()`
- Deadline-aware notifications via `NotificationService.checkGoalDeadlines()`
- Goal CRUD
- Visual progress tracking

---

## 6. Investment Tracking

| Screen | File |
|--------|------|
| **Investments** | `lib/screens/investments/investments_screen.dart` |

**Provider:** `InvestmentProvider` (`lib/providers/investment_provider.dart`)
**Service:** `InvestmentService` (`lib/services/investment_service.dart`)
**Model:** `Investment` (`lib/models/investment.dart`)

**Features:**
- Track investments across 7 types: Stocks, Mutual Funds, Fixed Deposit, Gold, Crypto, Real Estate, Other
- Record invested amount and current returns
- Automatic ROI percentage calculation
- Portfolio allocation breakdown by type
- Total invested, total returns, total profit/loss tracking
- Investment CRUD

---

## 7. Income Management

| Screen | File |
|--------|------|
| **Income Management** | `lib/screens/insights/income_management_screen.dart` |
| **Income History** | `lib/screens/insights/income_history_screen.dart` |

**Provider:** `IncomeProvider` (`lib/providers/income_provider.dart`)
**Model:** `IncomeSource` (`lib/models/income_source.dart`), `IncomeTransactionRecord` (`lib/models/income_transaction_record.dart`), `SalaryHistoryRecord` (`lib/models/salary_history_record.dart`), `IncomeDashboardData` (`lib/models/income_dashboard_data.dart`), `DailyProfit` (`lib/models/daily_profit.dart`)

**Features:**
- **Dashboard Tab** — Income overview with daily, weekly, monthly, yearly earnings; highest/lowest earning days; average daily earnings
- **Salary Tab** — Salary management with salary history, current salary, employer info, credit day tracking, salary history timeline
- **Daily Wage Tab** — Daily earnings tracking with per-day breakdown, working days management
- **Freelance Tab** — Freelance income management with project/client tracking
- **Business Tab** — Business income tracking with revenue management
- **Sources Tab** — Multi-source income tracking with ability to add/remove income sources
- Income transactions list with filtering
- Income by date range queries
- Income PDF report generation (client-side with `pdf` package)

---

## 8. AI-Powered Features

| Component | File | Description |
|-----------|------|-------------|
| **AI Chat** | `lib/screens/insights/ai_chat_screen.dart` | Full-screen chat with "Money" AI assistant |
| **AI Chat Mini Sheet** | `lib/widgets/ai_chat_mini_sheet.dart` | Bottom sheet chat for quick access |
| **AI Assistant Panel** | `lib/widgets/ai_assistant_panel.dart` | Sliding panel with AI chat |
| **AI Insight Card** | `lib/widgets/ai_insight_card.dart` | Dashboard card showing AI spending insights |
| **AI Orb** | `lib/widgets/ai_orb.dart` | Animated floating orb to trigger AI assistant |
| **AI Mascot** | `lib/widgets/ai_mascot.dart` | Animated mascot widget |

**Service:** `AiService` (`lib/services/ai_service.dart`)
**Provider:** `ChatProvider` (`lib/providers/chat_provider.dart`)

**AI Capabilities:**
- **Expense categorization** — AI suggests category for expenses based on note and amount
- **Spending analysis** — AI analyzes expense patterns and provides insights
- **Goal insights** — AI generates personalized goal progress insights
- **Receipt text analysis** — AI extracts structured data from receipt OCR text
- **Chat with Money** — Conversational AI assistant for financial questions
- **Chat sessions** — Persistent chat history with session management

---

## 9. Trip & Group Expense Management

| Screen | File |
|--------|------|
| **Trips List** | `lib/screens/trips/trips_list_screen.dart` |
| **Create Trip** | `lib/screens/trips/create_trip_screen.dart` |
| **Trip Detail** | `lib/screens/trips/trip_detail_screen.dart` |
| **Add Members** | `lib/screens/trips/add_members_screen.dart` |
| **Invitations** | `lib/screens/trips/invitations_screen.dart` |
| **Trip PDF Preview** | `lib/screens/trips/pdf_preview_screen.dart` |

**Provider:** `TripProvider` (`lib/providers/trip_provider.dart`)
**Service:** `TripService` (`lib/services/trip_service.dart`)
**Models:** `Trip`, `TripMember`, `TripExpense`, `TripContribution`, `TripShare`, `TripInvitation` (`lib/models/trip.dart`)
**Settlement Engine:** `SettlementService` (`lib/services/settlement_service.dart`)

**Features:**
- Trip creation with name, destination, dates, budget
- **Two trip modes:**
  - **Shared Fund** — Members contribute to a common fund; a fund receiver manages the pool
  - **Expense Split** — Members pay individually and expenses are split equally
- Member management with search and invitation system
- **Invitation system:**
  - Send invitations to registered users
  - Accept/reject invitations
  - View pending invitations count on dashboard
- Expense tracking per trip with:
  - Title, amount, place, notes
  - Payer tracking (`paidByMemberId`, `paidByName`)
  - Optional sharing among specific members (`sharedAmongMemberIds`)
- Contribution tracking (fund contributions between members)
- **Smart Settlement Engine** (`SettlementService`):
  - Calculates per-head expense
  - Determines creditor/debtor balances
  - Generates optimized settlement transactions (minimum transfers)
  - Validates settlement readiness (enough members, expenses, fund receiver)
- Fund receiver system for shared fund mode
- User search for adding members
- Trip PDF report generation

---

## 10. Family Finance Management

| Screen | File |
|--------|------|
| **Family Management** | `lib/screens/family/family_management_screen.dart` |
| **Family Member Detail** | `lib/screens/family/family_member_detail_screen.dart` |
| **Family Group Detail** | `lib/screens/family/family_group_detail_screen.dart` |

**Provider:** `FamilyProvider` (`lib/providers/family_provider.dart`)
**Service:** `GroupService` (`lib/services/group_service.dart`)
**Models:** `FamilyMember` (`lib/models/family_member.dart`), `FamilyGroup` (`lib/models/family_group.dart`)
**Analytics Engine:** `FamilyAnalyticsEngine` (`lib/services/family_analytics_engine.dart`)

**Features:**
- **Family members CRUD** — Add members with name, relationship (Father, Mother, Brother, Sister, Spouse, Child, Grandmother, Grandfather, Friend, Other), profile picture, birthday, notes
- **Group system** — Create groups of family members for shared expense tracking
  - Automatic group creation and deduplication by member combinations
  - Group persistence via `SharedPreferences`
  - Migration system to upgrade legacy name-based groups to ID-based
- **Analytics Engine** (`FamilyAnalyticsEngine.compute()`):
  - Individual spending per member
  - Group spending totals
  - Monthly per-member breakdown with percentages
  - Top spending categories
  - Top spending member/group identification
  - Recent transactions
  - Orphan expense detection (expenses with beneficiary names not in family members)
- **Expense-Group mapping** — Map expenses to specific groups with persistent mappings
- **Spending by group** — Total spending per family group

---

## 11. Insights & Analytics

| Screen | File |
|--------|------|
| **Insights Dashboard** | `lib/screens/insights/insights_screen.dart` |
| **Calendar Analytics** | `lib/screens/insights/calendar_analytics_screen.dart` |
| **Transaction History** | `lib/screens/insights/transaction_history_screen.dart` |
| **Emergency Fund** | `lib/screens/insights/emergency_fund_screen.dart` |

**Providers:** `ExpenseProvider`, `FamilyProvider`

**Insights Dashboard Tabs:**
- **Overview** — Spending summary with category breakdown, month-over-month trends, AI spending insights
- **Categories** — Category-wise spending analysis with bar/visual charts using `fl_chart`
- **Family** — Family analytics: individual spending, group spending, monthly breakdown, top categories
- Calendar analytics with expense heat-map view
- Transaction history with search and filters (by category, beneficiary, date range)
- Emergency fund tracker with target amount, current savings, monthly contribution, progress percentage

---

## 12. PDF Reports

| Screen | File |
|--------|------|
| **Monthly Report Preview** | `lib/screens/pdf_reports/monthly_report_preview_screen.dart` |
| **Transaction History Preview** | `lib/screens/pdf_reports/transaction_history_preview_screen.dart` |
| **Income History Preview** | `lib/screens/pdf_reports/income_history_preview_screen.dart` |
| **Investment Report Preview** | `lib/screens/pdf_reports/investment_report_preview_screen.dart` |
| **Goal Report Preview** | `lib/screens/pdf_reports/goal_report_preview_screen.dart` |
| **Family Report Preview** | `lib/screens/pdf_reports/family_report_preview_screen.dart` |
| **Group Report Preview** | `lib/screens/pdf_reports/group_report_preview_screen.dart` |
| **Custom Report** | `lib/screens/pdf_reports/custom_report_screen.dart` |

**Service:** `PdfExportService` (`lib/services/pdf_service.dart`)
**Client-Side Generator:** `IncomePdfGenerator` (`lib/services/income_pdf_generator.dart`)

**Report Types:**
- **Monthly Report** — Full monthly financial summary (year/month parameterized)
- **Transaction History** — Filtered by date, category, beneficiary
- **Income History** — Income-specific transactions report
- **Investment Report** — Portfolio performance summary
- **Goal Report** — Goal progress per individual goal
- **Family Report** — Per-family-member spending (by ID, year/month)
- **Trip Report** — Trip expense and settlement summary
- **Custom Report** — Date-range based custom report
- **Income Analytics Report** (client-generated via `IncomePdfGenerator`):
  - Cover page with income summary (year, month, week, today earnings)
  - Executive summary with averages and extremes
  - Income distribution with bar charts and percentage breakdowns
  - Income transaction history (grouped by date)
  - AI-generated key insights
  - Performance metrics (total transactions, top source, consistency, active day)
  - Future modules section

Reports can be downloaded as PDF files and shared via the system share dialog.

---

## 13. Theme System

| File | Description |
|------|-------------|
| `lib/config/theme.dart` | Full light/dark theme definition |
| `lib/providers/theme_provider.dart` | Theme state management |

**Features:**
- **Dark theme** — Background `#0F1117`, frosted glass cards, electric blue accents
- **Light theme** — Clean white/light gray background, same accent colors
- **Three modes** — Light, Dark, System (follows device setting)
- Preference persisted via `SharedPreferences`
- Adaptive `AppTheme.of(context)` API returns proper color set based on current brightness

**Design System:**
- **Gradient accent** — Electric blue to purple gradients used in key UI elements
- **Glass Card** widget — Frosted-glass effect with semi-transparent backgrounds and rounded corners
- **Premium Donut Chart** widget — Animated donut charts with center labels
- **Circular Progress** widget — Gradient circular progress indicators for goals

---

## 14. Notifications

| File | Description |
|------|-------------|
| `lib/services/notification_service.dart` | Local notification management |

**Features:**
- **Goal deadline reminders** — Automatic notifications for goals within 30 days of deadline
- **Monthly report notifications** — Prompts user when monthly financial report is ready
- Permission handling for Android 13+
- Notification channel management (Goal Deadlines, Monthly Reports)
- Opt-out via SharedPreferences (`notifications_enabled`)
- Singleton pattern with lazy initialization

---

## 15. Platform Utilities

| File | Description |
|------|-------------|
| `lib/utils/mobile_utils.dart` | Conditional export for mobile-specific code |
| `lib/utils/web_utils.dart` | Conditional export for web-specific code |

These use Dart's conditional imports to handle platform-specific functionality (e.g., file handling on mobile vs web).

---

## 16. Architecture Summary

### Data Flow

```
UI Screens → Providers (ChangeNotifier) → Services → ApiService → Backend API
                                                 ↓
                                           Models (immutable data classes)
```

### State Management

**Provider** with `ChangeNotifier` — 9 global providers registered in `MultiProvider`:
1. `ThemeProvider` — Theme mode (light/dark/system)
2. `AuthProvider` — Authentication state, user profile
3. `ExpenseProvider` — Expenses, spending analytics, AI insights
4. `GoalProvider` — Financial goals, contributions, AI insights
5. `InvestmentProvider` — Investments, portfolio allocation
6. `TripProvider` — Trips, members, expenses, contributions, settlements, invitations
7. `FamilyProvider` — Family members, groups, analytics
8. `ChatProvider` — AI chat sessions, messages
9. `IncomeProvider` — Income dashboard data, daily profit, transactions

### API Layer

- **Base URL:** `http://localhost:3000/api` (configurable in `AppConstants`)
- **Singleton** `ApiService` handles all HTTP operations (GET, POST, PUT, DELETE)
- Automatic JWT token management (persisted to `SharedPreferences`)
- Automatic 401 unauthorized handling with global callback
- Smart `getList()` handles multiple response shapes (raw arrays, wrapped objects)

### Third-Party Dependencies

| Package | Purpose |
|---------|---------|
| `provider` | State management |
| `http` | API communication |
| `intl` | Date/number formatting |
| `fl_chart` | Charts and graphs |
| `image_picker` | Profile picture selection |
| `shared_preferences` | Local persistence |
| `flutter_animate` | UI animations |
| `shimmer` | Loading skeletons |
| `lottie` | Lottie animation playback |
| `camera` | Camera access (receipt capture) |
| `local_auth` | Biometric authentication |
| `flutter_local_notifications` | Local push notifications |
| `google_sign_in` | Google authentication |
| `url_launcher` | Opening external links |
| `share_plus` | File/content sharing |
| `path_provider` | File system paths |
| `flutter_tts` | Text-to-speech (AI responses) |
| `pdf` | Client-side PDF generation |

---

## 17. Data Models

| Model | File | Key Fields |
|-------|------|------------|
| `AppUser` | `lib/models/user.dart` | id, name, email, userId, monthlyIncome, hasOnboarded, incomeType, theme, profileVisibility, analyticsSharing, notificationsEnabled, totalSaved, totalGoals, goalsCompleted, tripsCreated, tripsJoined, totalSharedExpenses |
| `Expense` | `lib/models/expense.dart` | id, userId, amount, category, date, note, beneficiary, beneficiaryName |
| `Goal` | `lib/models/goal.dart` | id, userId, title, emoji, targetAmount, currentAmount, deadline, deadlineTime, health tracking, progress computation |
| `GoalContribution` | `lib/models/goal_contribution.dart` | id, goalId, amount, note |
| `Investment` | `lib/models/investment.dart` | id, userId, type, name, amount, returns, returnsPercentage |
| `Trip` | `lib/models/trip.dart` | id, userId, name, destination, startDate, endDate, budget, tripMode, personalExpenseMode, fundReceiverId |
| `TripMember` | `lib/models/trip.dart` | id, tripId, name, email, phone, contribution |
| `TripExpense` | `lib/models/trip.dart` | id, tripId, paidByMemberId, paidByName, title, place, amount, sharedAmongMemberIds |
| `TripContribution` | `lib/models/trip.dart` | id, tripId, fromMemberId, toMemberId, amount |
| `TripInvitation` | `lib/models/trip.dart` | id, tripId, senderId, receiverId, status, tripName, senderName, receiverName |
| `TripShare` | `lib/models/trip.dart` | id, tripId, sharedWithUserId, permission |
| `IncomeSource` | `lib/models/income_source.dart` | id, userId, name, type, amount, frequency, isActive |
| `IncomeTransactionRecord` | `lib/models/income_transaction_record.dart` | id, userId, sourceId, amount, type, sourceName, date, status, isRecurring |
| `SalaryHistoryRecord` | `lib/models/salary_history_record.dart` | id, userId, amount, employer, effectiveFrom, effectiveTo, isCurrent, salaryCreditDay, frequency |
| `IncomeDashboardData` | `lib/models/income_dashboard_data.dart` | todayEarnings, weeklyEarnings, monthlyEarnings, yearlyEarnings, avgDailyEarnings, highestDay, lowestDay |
| `DailyProfit` | `lib/models/daily_profit.dart` | date, totalIncome, totalExpenses, netProfit, status |
| `EmergencyFund` | `lib/models/emergency_fund.dart` | id, userId, targetAmount, currentAmount, monthlyContribution |
| `FamilyMember` | `lib/models/family_member.dart` | id, userId, name, relationship, profilePicture, birthday, notes |
| `FamilyGroup` | `lib/models/family_group.dart` | id, name, groupKey, memberIds |
| `ChatSession` | `lib/models/chat_session.dart` | id, userId, title, createdAt, updatedAt |
| `ChatMessage` | `lib/models/chat_message.dart` | id, sessionId, role, content, createdAt |
| `FamilyAnalyticsSnapshot` | `lib/services/family_analytics_engine.dart` | individualSpending, groupSpending, monthlyBreakdown, topCategories, recentTransactions, totalFamilySpending |
| `SettlementResult` | `lib/services/settlement_service.dart` | mode, balances, settlements, totalExpenses, totalContributions, remainingFund, perHead |

---

## 18. App Flow

```
App Launch
    ↓
Splash Screen (checking auth)
    ↓
┌─ Authenticated? ──→ Login Screen ──→ Register Screen
↓                         ↓                  ↓
No                     Success             Success
                         ↓                   ↓
                    Onboarding (first-time users only)
                         ↓
                    Dashboard
                         ↓
            ┌────────────┼────────────┬──────────────┬──────────────┐
            ↓            ↓            ↓              ↓              ↓
      Expenses      Goals      Investments      Trips       Family
      (CRUD)      (CRUD +     (CRUD +        (CRUD +      (Members +
                 Progress)    Portfolio)     Settlements)   Groups)
            ↓            ↓            ↓              ↓              ↓
         Insights & Analytics ───── AI Chat ──── PDF Reports
```
