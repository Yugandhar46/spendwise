# SpendWise 💰

**A smart expense tracker for Android and the web**, built with Flutter and Firebase.

Founded and designed by **Yugandhar C**.

> Add a screenshot or two here once you have them, for example:
> `![Home screen](screenshots/home.png)`

## Features

- **Accounts:** sign up and log in with email and password, with password reset (Firebase Authentication)
- **Personal greeting:** the home screen greets each user by the name they signed up with
- **Expenses:** add, edit, delete (with undo), with a category and a date on every expense
- **Saved online:** every user's expenses are stored in Cloud Firestore, so they are kept after closing the app and appear on any device they log in from
- **Private by design:** Firestore security rules let each user read and write only their own data
- **Search and filters:** search by title, filter by category, and switch between Today, This month and All
- **Monthly budget:** set a budget and see a progress bar that turns orange near the limit and red when over it
- **Charts:** spending by category (donut chart), daily average, and the last six months
- **Polished look:** custom splash screen, finance-themed backgrounds, and an app icon

## Built with

- Flutter and Dart
- Firebase Authentication
- Cloud Firestore
- `google_fonts`

## Project structure

```
lib/
├── main.dart                 App start, splash screen, login check
├── login_screen.dart         Log in and sign up
├── home_screen.dart          Expenses, search, filters, budget
├── insights_screen.dart      Charts and monthly insights
├── models.dart               Expense, categories, helpers
└── finance_background.dart   Pattern and coin backgrounds
firestore.rules               Firestore security rules
```

## Run it locally

1. Install [Flutter](https://docs.flutter.dev/get-started/install) and Android Studio (for the Android SDK and emulator).
2. Clone this repository and open the folder.
3. Install the packages:
   ```
   flutter pub get
   ```
4. Create your own Firebase project (the free Spark plan is enough):
   - Turn on **Authentication** with the **Email/Password** sign-in method.
   - Create a **Firestore** database.
   - Publish the rules from `firestore.rules` in **Firestore, Rules**.
5. Connect the app to your Firebase project:
   ```
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   This creates `lib/firebase_options.dart` for your project.
6. Run it:
   ```
   flutter run
   ```

## Build an Android APK

```
flutter build apk --release
```

The file is created at `build/app/outputs/flutter-apk/app-release.apk`.

## Ideas for later

- Bundled fonts for offline use
- Dark mode
- Export to CSV
- Google Play release

## Author

**Yugandhar C**

---

## 📱 Application Screenshots

### Splash Screen
![SpendWise Splash Screen](screenshots/01-splash-screen.png)

### Login
![SpendWise Login Screen](screenshots/02-login-screen.png)

### Sign Up
![SpendWise Sign Up Screen](screenshots/03-sign-up-screen.png)

### Dashboard
![SpendWise Dashboard](screenshots/04-dashboard-overview.png)

### Expense List
![SpendWise Expense List](screenshots/05-expense-list.png)

### Add Expense
![SpendWise Add Expense](screenshots/06-add-expense.png)

### Monthly Budget
![SpendWise Monthly Budget](screenshots/07-monthly-budget.png)

### Spending Insights
![SpendWise Spending Insights](screenshots/08-spending-insights.png)

### Monthly Spending Chart
![SpendWise Monthly Spending Chart](screenshots/09-monthly-spending-chart.png)
