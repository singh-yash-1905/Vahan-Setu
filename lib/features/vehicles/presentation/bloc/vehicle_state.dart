import 'package:vahan_setu/features/taxes/data/tax_model.dart';
import 'package:vahan_setu/features/vehicles/data/fast_tag_model.dart';
import 'package:vahan_setu/features/vehicles/data/vehicle_document_model.dart';

import '../../data/vehicle_model.dart';
import '../../data/challan_model.dart';
import '../../data/government_charge_model.dart';
import '../../data/firm_model.dart';

abstract class VehicleState {}

class VehicleInitial extends VehicleState {}

class VehicleLoading extends VehicleState {}

class VehiclesLoaded extends VehicleState {
  final List<VehicleModel> vehicles;
  VehiclesLoaded(this.vehicles);
}

class FirmsLoaded extends VehicleState {
  final List<FirmModel> firms;
  FirmsLoaded(this.firms);
}

class FirmDetailLoaded extends VehicleState {
  final FirmModel firm;
  FirmDetailLoaded(this.firm);
}

class FirmActionSuccess extends VehicleState {
  final String message;
  FirmActionSuccess(this.message);
}

class VehicleDetailLoaded extends VehicleState {
  final VehicleModel vehicleDetail;
  final List<ChallanModel>? challans;
  final bool isChallansLoading;
  final FastagModel? fastag;
  final bool isFastagLoading;
  final List<GovernmentChargeModel>? governmentCharges;
  final bool isGovChargesLoading;
  final List<VehicleDocumentModel>? documents;
  final bool isDocumentsLoading;
  final bool isSpecificTaxLoading;
  final TaxModel? specificTax;
  final bool isFastagUpdating;

  // New Fields for the Firms Tab
  final List<FirmModel>? firms;
  final bool isFirmsLoading;

  VehicleDetailLoaded({
    required this.vehicleDetail,
    this.challans,
    this.isChallansLoading = false,
    this.fastag,
    this.isFastagLoading = false,
    this.governmentCharges,
    this.isGovChargesLoading = false,
    this.documents,
    this.isDocumentsLoading = false,
    this.specificTax,
    this.isSpecificTaxLoading = false,
    this.isFastagUpdating = false,
    this.firms,
    this.isFirmsLoading = false,
  });

  VehicleDetailLoaded copyWith({
    VehicleModel? vehicleDetail,
    List<ChallanModel>? challans,
    bool? isChallansLoading,
    FastagModel? fastag,
    bool? isFastagLoading,
    List<GovernmentChargeModel>? governmentCharges,
    bool? isGovChargesLoading,
    List<VehicleDocumentModel>? documents,
    bool? isDocumentsLoading,
    TaxModel? specificTax,
    bool? isSpecificTaxLoading,
    bool? isFastagUpdating,
    List<FirmModel>? firms,
    bool? isFirmsLoading,
  }) {
    return VehicleDetailLoaded(
      vehicleDetail: vehicleDetail ?? this.vehicleDetail,
      challans: challans ?? this.challans,
      isChallansLoading: isChallansLoading ?? this.isChallansLoading,
      fastag: fastag ?? this.fastag,
      isFastagLoading: isFastagLoading ?? this.isFastagLoading,
      governmentCharges: governmentCharges ?? this.governmentCharges,
      isGovChargesLoading: isGovChargesLoading ?? this.isGovChargesLoading,
      documents: documents ?? this.documents,
      isDocumentsLoading: isDocumentsLoading ?? this.isDocumentsLoading,
      specificTax: specificTax ?? this.specificTax,
      isSpecificTaxLoading: isSpecificTaxLoading ?? this.isSpecificTaxLoading,
      isFastagUpdating: isFastagUpdating ?? this.isFastagUpdating,
      firms: firms ?? this.firms,
      isFirmsLoading: isFirmsLoading ?? this.isFirmsLoading,
    );
  }
}

class VehicleError extends VehicleState {
  final String message;
  VehicleError(this.message);
}
