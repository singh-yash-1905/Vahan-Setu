abstract class ExpenseEvent {}

class FetchExpenses extends ExpenseEvent {
  final int skip;
  final int limit;
  final int? vehicleId;
  final String? category;
  final int? tripId;
  final String? dateFrom;
  final String? dateTo;
  final int? firmId;

  FetchExpenses({
    this.skip = 0,
    this.limit = 200,
    this.vehicleId,
    this.category,
    this.tripId,
    this.dateFrom,
    this.dateTo,
    this.firmId,
  });
}

class FetchExpenseDetails extends ExpenseEvent {
  final int expenseId;
  FetchExpenseDetails(this.expenseId);
}

class ExportFinancialsEvent extends ExpenseEvent {
  final String? dateFrom;
  final String? dateTo;
  final int? vehicleId;
  final int? firmId;

  ExportFinancialsEvent({
    this.dateFrom,
    this.dateTo,
    this.vehicleId,
    this.firmId,
  });
}
