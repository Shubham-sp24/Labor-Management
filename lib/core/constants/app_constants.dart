import 'package:flutter/material.dart';

/// Central place for colors so theme stays consistent across the app.


class AppColors {
  AppColors._();

  // ==========================================================
  // LIGHT THEME
  // ==========================================================

  /// Primary Orange
  static const Color primary = Color(0xFFF57C00);

  /// Light Orange
  static const Color accent = Color(0xFFFFA726);

  /// White Background
  static const Color background = Color(0xFFFFFFFF);

  /// White Cards
  static const Color surface = Color(0xFFFFFFFF);

  /// Primary Text
  static const Color textPrimary = Color(0xFF212121);

  /// Secondary Text
  static const Color textSecondary = Color(0xFF757575);

  /// Borders
  static const Color divider = Color(0xFFE0E0E0);

  /// Status Colors
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFFFA726);
  static const Color error = Color(0xFFD32F2F);

  /// Extra
  static const Color shadow = Color(0x14000000);
  static const Color disabled = Color(0xFFBDBDBD);

  // ==========================================================
  // DARK THEME
  // ==========================================================

  /// Background
  static const Color backgroundDark = Color(0xFF121212);

  /// Card
  static const Color surfaceDark = Color(0xFF1E1E1E);

  /// Dark AppBar
  static const Color primaryDark = Color(0xFFE65100);

  /// Main Text
  static const Color textPrimaryDark = Colors.white;

  /// Secondary Text
  static const Color textSecondaryDark = Color(0xFFB0B0B0);

  /// Borders
  static const Color dividerDark = Color(0xFF3A3A3A);

  /// Bottom Navigation
  static const Color bottomNavDark = Color(0xFF1A1A1A);

  /// Selected Navigation
  static const Color selectedItemDark = Color(0xFFFFA726);

  /// Unselected Navigation
  static const Color unselectedItemDark = Color(0xFF9E9E9E);

  /// Icons
  static const Color iconDark = Color(0xFFFFA726);

  /// Card Shadow
  static const Color shadowDark = Color(0x55000000);

  // ==========================================================
  // DASHBOARD CARD COLORS
  // ==========================================================

  static const Color siteCard = Color(0xFFE8F5E9);
  static const Color laborCard = Color(0xFFFFF3E0);
  static const Color paymentCard = Color(0xFFE8F5E9);
  static const Color expenseCard = Color(0xFFFFEBEE);

  static const Color siteIcon = Color(0xFF2E7D32);
  static const Color laborIcon = Color(0xFFEF6C00);
  static const Color paymentIcon = Color(0xFF2E7D32);
  static const Color expenseIcon = Color(0xFFC62828);
}

class AppStrings {
  AppStrings._();

  static const String appName = 'Labor Manager';
  static const String companyName = 'Hatwar Constructions';
}

/// Firestore collection names — keep these centralized so a rename
/// only ever happens in one place.
class FirestoreCollections {
  FirestoreCollections._();

  static const String users = 'Users';
  static const String labors = 'Labors';
  static const String roles = 'Roles';
  static const String sites = 'Sites';
  static const String assignments = 'Assignments';
  static const String attendance = 'Attendance';
  static const String expenses = 'Expenses';
  static const String laborAdvances = 'LaborAdvances';
  static const String siteAdvances = 'SiteAdvances';
  static const String payments = 'Payments';
  static const String reports = 'Reports';
  static const String completedSites = 'CompletedSites';
  static const String activities = 'Activities'; // for dashboard recent activity feed
  static const String supervisors = 'Supervisors'; // PIN-login supervisors, doc id = mobile number
}

/// Firebase Storage folder paths
class StoragePaths {
  StoragePaths._();

  static const String laborPhotos = 'labor_photos';
  static const String siteImages = 'site_images';
  static const String expenseBills = 'expense_bills';
  static const String generatedPdfs = 'generated_pdfs';
}

enum UserRole { admin, supervisor, labor, accountant }

extension UserRoleX on UserRole {
  String get label {
    switch (this) {
      case UserRole.admin:
        return 'Admin';
      case UserRole.supervisor:
        return 'Supervisor';
      case UserRole.labor:
        return 'Labor';
      case UserRole.accountant:
        return 'Accountant';
    }
  }

  static UserRole fromString(String value) {
    return UserRole.values.firstWhere(
      (e) => e.name == value,
      orElse: () => UserRole.supervisor,
    );
  }
}

enum SiteStatus { active, onHold, completed }

extension SiteStatusX on SiteStatus {
  String get label {
    switch (this) {
      case SiteStatus.active:
        return 'Active';
      case SiteStatus.onHold:
        return 'On Hold';
      case SiteStatus.completed:
        return 'Completed';
    }
  }

  static SiteStatus fromString(String value) {
    return SiteStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => SiteStatus.active,
    );
  }
}

enum LaborStatus { active, inactive }

enum AttendanceStatus { present, halfDay, absent }

extension AttendanceStatusX on AttendanceStatus {
  String get label {
    switch (this) {
      case AttendanceStatus.present:
        return 'Present';
      case AttendanceStatus.halfDay:
        return 'Half Day';
      case AttendanceStatus.absent:
        return 'Absent';
    }
  }

  /// Wage multiplier used when calculating gross payment.
  double get wageFactor {
    switch (this) {
      case AttendanceStatus.present:
        return 1.0;
      case AttendanceStatus.halfDay:
        return 0.5;
      case AttendanceStatus.absent:
        return 0.0;
    }
  }

  static AttendanceStatus fromString(String value) {
    return AttendanceStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AttendanceStatus.present,
    );
  }
}

const List<String> kDefaultLaborRoles = [
  'Mason-Mistri',
  'Helper',
  'Carpenter',
  'Painter',
  'Electrician',
  'Plumber',
  'Steel Fixer',
  'Welder',
  'Tiles Worker',
  'Other',
];

const List<String> kExpenseCategories = [
  'Cement',
  'Sand',
  'Steel',
  'Transport',
  'Machinery',
  'Diesel',
  'Food',
  'Miscellaneous',
];

const List<String> kPaymentModes = ['Cash', 'Bank Transfer', 'UPI', 'Cheque'];
