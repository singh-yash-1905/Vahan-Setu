import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vahan_setu/core/repository/tax_repo/tax_repository.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'tax_event.dart';
import 'tax_state.dart';

class TaxBloc extends Bloc<TaxEvent, TaxState> {
  final TaxRepository _repository;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  TaxBloc(this._repository) : super(TaxInitial()) {
    on<FetchFleetTaxes>((event, emit) async {
      emit(TaxLoading());
      try {
        final taxes = await _repository.getFleetTaxes(
          vehicleId: event.vehicleId,
          taxType: event.taxType,
          state: event.state,
          status: event.status,
        );
        emit(TaxListLoaded(taxes));
      } catch (e) {
        emit(TaxError(e.toString()));
      }
    });

    on<FetchDueSoonTaxes>((event, emit) async {
      emit(TaxLoading());
      try {
        final taxes = await _repository.getDueSoonTaxes();
        emit(TaxListLoaded(taxes));
      } catch (e) {
        emit(TaxError(e.toString()));
      }
    });

    on<FetchOverdueTaxes>((event, emit) async {
      emit(TaxLoading());
      try {
        final taxes = await _repository.getOverdueTaxes();
        emit(TaxListLoaded(taxes));
      } catch (e) {
        emit(TaxError(e.toString()));
      }
    });

    on<FetchExpiredTaxes>((event, emit) async {
      emit(TaxLoading());
      try {
        final taxes = await _repository.getExpiredTaxes();
        emit(TaxListLoaded(taxes));
      } catch (e) {
        emit(TaxError(e.toString()));
      }
    });

    on<ExportTaxesEvent>((event, emit) async {
      emit(TaxLoading());
      try {
        final exportUrl = await _repository.exportTaxes(
          vehicleId: event.vehicleId,
          taxType: event.taxType,
          state: event.state,
          status: event.status,
        );
        emit(TaxExportSuccess(exportUrl));
      } catch (e) {
        emit(TaxError(e.toString()));
      }
    });
    on<OpenTaxReceiptEvent>((event, emit) async {
      // 3. Cache the current state so your list doesn't disappear
      final currentState = state;

      try {
        final token = await _storage.read(key: 'auth_token');

        if (token == null || token.isEmpty) {
          throw Exception('Authentication token missing. Please log in again.');
        }

        // 4. Pass the token to the API
        final url = await _repository.getTaxReceiptFile(
          event.filename,
          token: token,
        );

        // 5. Emit the ready state so the UI launches the URL
        emit(TaxReceiptReady(url));

        // 6. Immediately restore the cached list to the screen
        if (currentState is TaxListLoaded) {
          emit(currentState);
        }
      } catch (e) {
        emit(TaxError(e.toString().replaceAll('Exception: ', '')));

        // Restore the list on error so it doesn't get stuck on Initializing
        if (currentState is TaxListLoaded) {
          emit(currentState);
        }
      }
    });
  }
}
