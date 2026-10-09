import '../../data/expense_model.dart';
import '../../data/financial_summary_model.dart'; // Ensure this path matches your structure

abstract class ExpenseState {}

class ExpenseInitial extends ExpenseState {}

class ExpenseLoading extends ExpenseState {}

class ExpensesLoaded extends ExpenseState {
  final List<ExpenseModel> expenses;
  final FinancialSummaryModel summary; // Added to hold the Profit & Loss data

  ExpensesLoaded(this.expenses, this.summary);
}

class ExpenseDetailLoaded extends ExpenseState {
  final ExpenseModel expense;
  ExpenseDetailLoaded(this.expense);
}

class ExpenseExportSuccess extends ExpenseState {
  final String downloadUrl;
  ExpenseExportSuccess(this.downloadUrl);
}

class ExpenseError extends ExpenseState {
  final String message;
  ExpenseError(this.message);
}
