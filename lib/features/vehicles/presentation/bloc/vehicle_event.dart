abstract class VehicleEvent {}

class FetchVehicles extends VehicleEvent {}

class FetchVehicleDetails extends VehicleEvent {
  final int vehicleId;
  FetchVehicleDetails(this.vehicleId);
}

class FetchVehicleChallans extends VehicleEvent {
  final int vehicleId;
  FetchVehicleChallans(this.vehicleId);
}

class FetchVehicleFastag extends VehicleEvent {
  final int vehicleId;
  FetchVehicleFastag(this.vehicleId);
}

class FetchVehicleGovernmentCharges extends VehicleEvent {
  final int vehicleId;
  FetchVehicleGovernmentCharges(this.vehicleId);
}

class FetchVehicleDocuments extends VehicleEvent {
  final int vehicleId;
  FetchVehicleDocuments(this.vehicleId);
}

class FetchVehicleTax extends VehicleEvent {
  final int vehicleId;
  final int taxId;
  FetchVehicleTax(this.vehicleId, this.taxId);
}

class UpdateVehicleFastag extends VehicleEvent {
  final int vehicleId;
  final Map<String, dynamic> updateData;
  UpdateVehicleFastag(this.vehicleId, this.updateData);
}

class FetchFirms extends VehicleEvent {
  final int skip;
  final int limit;
  final bool? isActive;
  FetchFirms({this.skip = 0, this.limit = 100, this.isActive});
}

class FetchFirmDetails extends VehicleEvent {
  final int firmId;
  FetchFirmDetails(this.firmId);
}

class DeleteFirm extends VehicleEvent {
  final int firmId;
  DeleteFirm(this.firmId);
}

// Custom event to fetch firms cleanly into the VehicleDetailLoaded state
class FetchVehicleFirmsTab extends VehicleEvent {}
