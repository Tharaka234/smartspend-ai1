SmartSpend AI 💰
### AI-Powered Personal Finance Management Application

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



 🏗️ Project Structure


smart_spend/
│
├── lib/
│   ├── screens/
│   │   ├── finance_dashboard.dart
│   │   ├── transaction_history_screen.dart
│   │   ├── analytics_screen.dart
│   │   ├── category_budget_screen.dart
│   │   ├── budget_notification_screen.dart
│   │   ├── budget_notification_settings_screen.dart
│   │   ├── smart_insights_screen.dart
│   │   └── ai_insight_history_screen.dart
│   │
│   ├── services/
│   │   ├── ai_insight_service.dart
│   │   ├── ai_insight_history_service.dart
│   │   ├── budget_alert_service.dart
│   │   └── spending_insights_service.dart
│   │
│   ├── widgets/
│   │
│   └── main.dart
│
├── test/
│   ├── ai_insight_service_test.dart
│   └── widget_test.dart
│
├── pubspec.yaml
└── README.md
```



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
git clone YOUR_GITHUB_REPOSITORY_URL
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

Pass the API key through a Dart build-time environment variable:

```bash
flutter run -d chrome \
  --dart-define=GEMINI_API_KEY=YOUR_API_KEY \
  --dart-define=GEMINI_MODEL=gemini-2.5-flash
```

Replace `YOUR_API_KEY` with your own API key.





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
