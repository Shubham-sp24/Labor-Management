import 'package:flutter/material.dart';
import '../screens/labor/add_edit_labor_screen.dart';
import '../screens/site/add_edit_site_screen.dart';
import '../screens/attendance/attendance_screen.dart';
import '../screens/expense/expense_list_screen.dart';
import '../screens/advance/advance_screen.dart';
import '../screens/payment/payment_screen.dart';
import '../screens/assignment/assignment_screen.dart';
import '../screens/site/completed_site_history_screen.dart';
import '../screens/reports/reports_screen.dart';
import '../screens/user_management/user_management_screen.dart';

/// Named routes reachable from Quick Actions / the drawer. The 5
/// primary modules live in bottom-nav tabs (see MainNavigationScreen)
/// and aren't duplicated here — this covers everything else, plus the
/// "add" shortcuts used by Dashboard quick-action buttons.
class AppRoutes {
  AppRoutes._();

  static Map<String, WidgetBuilder> get routes => {
        '/labor/add': (_) => const AddEditLaborScreen(),
        '/site/add': (_) => const AddEditSiteScreen(),
        '/attendance': (_) => const AttendanceScreen(),
        '/expense/add': (_) => const AddExpenseScreen(),
        '/advances': (_) => const AdvanceScreen(),
        '/payments': (_) => const PaymentScreen(),
        '/assignments': (_) => const AssignmentScreen(),
        '/completed-sites': (_) => const CompletedSiteHistoryScreen(),
        '/reports': (_) => const ReportsScreen(),
        '/user-management': (_) => const UserManagementScreen(),
      };
}
