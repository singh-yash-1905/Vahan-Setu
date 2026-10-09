import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vahan_setu/core/repository/expense_repo/expense_repository.dart';

import '../../data/expense_model.dart';
import '../../data/financial_summary_model.dart';

import 'expense_event.dart';
import 'expense_state.dart';

class ExpenseBloc extends Bloc<ExpenseEvent, ExpenseState> {
  final ExpenseRepository _repository;

  ExpenseBloc(this._repository) : super(ExpenseInitial()) {
    on<FetchExpenses>((event, emit) async {
      emit(ExpenseLoading());
      try {
        // Fetch the list and the financial summary concurrently
        final results = await Future.wait([
          _repository.getExpenses(
            skip: event.skip,
            limit: event.limit,
            vehicleId: event.vehicleId,
            category: event.category,
            tripId: event.tripId,
            dateFrom: event.dateFrom,
          ),
          _repository.getProfitAndLoss(
            dateFrom: event.dateFrom,
            dateTo: event.dateTo,
            vehicleId: event.vehicleId,
            firmId: event.firmId,
          ),
        ]);

        final expenses = results[0] as List<ExpenseModel>;
        final summary = results[1] as FinancialSummaryModel;

        emit(ExpensesLoaded(expenses, summary));
      } catch (e) {
        emit(ExpenseError(e.toString()));
      }
    });

    on<FetchExpenseDetails>((event, emit) async {
      emit(ExpenseLoading());
      try {
        final expense = await _repository.getExpenseById(event.expenseId);
        emit(ExpenseDetailLoaded(expense));
      } catch (e) {
        emit(ExpenseError(e.toString()));
      }
    });

    on<ExportFinancialsEvent>((event, emit) async {
      try {
        final downloadUrl = await _repository.exportFinancialLogBook(
          dateFrom: event.dateFrom,
          dateTo: event.dateTo,
          vehicleId: event.vehicleId,
          firmId: event.firmId,
        );
        emit(ExpenseExportSuccess(downloadUrl));
      } catch (e) {
        emit(ExpenseError(e.toString()));
      }
    });
  }
}
