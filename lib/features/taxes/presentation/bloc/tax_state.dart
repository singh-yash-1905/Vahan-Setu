import '../../data/tax_model.dart';

abstract class TaxState {}

class TaxInitial extends TaxState {}

class TaxLoading extends TaxState {}

class TaxListLoaded extends TaxState {
  final List<TaxModel> taxes;
  TaxListLoaded(this.taxes);
}

class TaxExportSuccess extends TaxState {
  final String downloadUrl;
  TaxExportSuccess(this.downloadUrl);
}

class TaxReceiptReady extends TaxState {
  final String url;
  TaxReceiptReady(this.url);
}

class TaxError extends TaxState {
  final String message;
  TaxError(this.message);
}
