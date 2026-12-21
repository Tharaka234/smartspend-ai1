SmartSpend AI 💰

AI-Powered Personal Finance Management Mobile Application

SmartSpend AI is a modern personal finance management application built with **Flutter and Dart**. It helps users track expenses, manage budgets, monitor spending habits, and gain insights into their financial activities.

By combining traditional expense tracking with AI-powered spending insights, SmartSpend AI aims to make personal financial management smarter, simpler, and more accessible.



 ✨ Key Features

 📊 Finance Dashboard
- View an overview of your financial activities.
- Monitor total expenses and spending summaries.
- Access important financial information from a centralized dashboard.

 💳 Expense & Transaction Management
- Add and manage daily expenses.
- View transaction history.
- Search and filter transactions.
- Sort transactions based on available criteria.
- Edit and delete existing transactions.

🎯 Budget Management
- Create and manage monthly budgets.
- Set budgets for individual spending categories.
- Monitor spending against budget limits.
- Receive budget alerts and notifications.

 🤖 AI-Powered Smart Insights
- Generate AI-powered spending insights using Google Gemini.
- Analyze spending patterns.
- Compare monthly spending.
- View spending forecasts and category breakdowns.
- Receive personalized spending recommendations.
- Access offline spending insights when AI is unavailable.

 📚 AI Insight History
- Save previously generated AI insights.
- Search saved insights.
- Filter insights by date.
- View previously generated insight details.
- Export insight reports as PDF or TXT.
- Delete saved history entries.

 📈 Analytics & Reports
- Visualize spending patterns.
- Review category-wise expenses.
- Analyze daily and monthly spending.
- Understand financial trends through charts and summaries.

 🔔 Notifications
- Receive budget-related alerts.
- Manage notification preferences.
- Access budget notification history.



🛠️ Technology Stack

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform application development |
| Dart | Application programming language |
| SQLite | Local transaction and financial data storage |
| SharedPreferences | Local preferences and AI insight history |
| Google Gemini API | AI-powered spending insights |
| REST API | Communication with the Gemini API |
| fl_chart | Financial charts and visualizations |
| PDF | PDF report generation |
| File Saver | Exporting generated reports |

 
 🛠️ Development Tools

- Android Studio – Flutter application development and Android testing.
- Git – Version control.
- GitHub – Source code hosting and repository management.
- Google Chrome – Flutter Web testing and debugging.
- Google AI Studio – Gemini API key configuration and AI integration.



## 🏗️ Project Structure

```text
smart_spend/
│
├── lib/
│   ├── database/
│   │   ├── database_initializer.dart
│   │   ├── database_initializer_io.dart
│   │   └── database_initializer_web.dart
│   │
│   ├── models/
│   │   └── transaction.dart
│   │
│   ├── screens/
│   │   ├── ai_insight_history_screen.dart
│   │   ├── analytics_screen.dart
│   │   ├── budget_notification_screen.dart
│   │   ├── budget_notification_settings_screen.dart
│   │   ├── category_budget_screen.dart
│   │   ├── finance_dashboard.dart
│   │   ├── smart_insights_screen.dart
│   │   └── transaction_history_screen.dart
│   │
│   ├── services/
│   │   ├── ai_insight_history_service.dart
│   │   ├── ai_insight_service.dart
│   │   ├── budget_alert_service.dart
│   │   ├── database_helper.dart
│   │   └── spending_insights_service.dart
│   │
│   ├── test/
│   │
│   ├── widgets/
│   │   ├── ai_insight_card.dart
│   │   ├── budget_card.dart
│   │   ├── monthly_report_card.dart
│   │   ├── new_transaction.dart
│   │   ├── spending_chart.dart
│   │   └── summary_cards.dart
│   │
│   └── main.dart
│
├── test/
│   ├── ai_insight_service_test.dart
│   └── widget_test.dart
│
├── pubspec.yaml
├── pubspec.lock
├── analysis_options.yaml
├── .gitignore
└── README.md
```

Folder Descriptions

| Folder | Description |
|---|---|
| `database/` | Database initialization for supported platforms |
| `models/` | Application data models |
| `screens/` | Main application screens |
| `services/` | Business logic, database operations and AI integration |
| `widgets/` | Reusable UI components |
| `test/` | Automated application tests |



🚀 Getting Started

 Prerequisites

Make sure you have installed:

- Flutter SDK
- Dart SDK (included with Flutter)
- Android Studio or Visual Studio Code
- Chrome (for running the web application)
- Git

 1. Clone the Repository

```bash
git clone:-https://github.com/Tharaka234/smartspend-ai1.git
```

 2. Navigate to the Project

```bash
cd smart_spend
```

 3. Install Dependencies

```bash
flutter pub get
```

 4. Run the Application

For Android:

```bash
flutter run
```

For Chrome:

```bash
flutter run -d chrome
```

 5. Configure Gemini AI (Optional)

To enable AI-powered spending insights, obtain a Gemini API key from Google AI Studio.

**Configure API Key in Android Studio:**

1. Open the project in Android Studio.
2. Navigate to **Run → Edit Configurations**.
3. Select your Flutter run configuration.
4. Find the **Additional Run Args** field.
5. Add the following arguments:

```text
--dart-define=GEMINI_API_KEY=YOUR_API_KEY
--dart-define=GEMINI_MODEL=gemini-2.5-flash
```

6. Replace `YOUR_API_KEY` with your Gemini API key.
7. Apply the changes and run the application.


🧪 Testing

Run Flutter static analysis:

```bash
flutter analyze
```

Run automated tests:

```bash
flutter test
```

---

💾 Data Storage

SmartSpend AI uses local storage technologies:

- SQLite: Stores financial transactions and related application data.
- SharedPreferences: Stores application preferences and saved AI insight history.

Data is stored locally rather than automatically synchronized between devices.


🎯 Project Goals

The main goal of SmartSpend AI is to improve everyday financial management by combining:

- Simple expense tracking.
- Effective budget planning.
- Meaningful financial analytics.
- AI-assisted spending insights.
- Convenient report generation.



🔮 Future Improvements

Potential future enhancements include:

- Secure cloud synchronization.
- User authentication and personalized profiles.
- Advanced financial analytics.
- More comprehensive financial reports.
- Secure backend-based AI integration.
- Cross-device data synchronization.


👨‍💻 Developer

Developed as a personal software development project to explore Flutter application development, local data management, financial analytics, and AI integration.



SmartSpend AI – Track Smarter. Spend Better.💚
