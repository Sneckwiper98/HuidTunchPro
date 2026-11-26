import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/customer_model.dart';
import '../models/lot_model.dart';
import '../models/lot_item_model.dart';
import '../models/app_settings_model.dart';
import '../repositories/local_customer_repository.dart';
import '../repositories/local_lot_repository.dart';
import '../repositories/local_lot_item_repository.dart';
import '../repositories/local_invoice_repository.dart';
import '../repositories/settings_repository.dart';
import '../models/invoice_model.dart';
export 'auth_provider.dart';

// Local Offline-First Repositories (Active by default)
final customerRepoProvider = Provider((ref) => LocalCustomerRepository());
final lotRepoProvider = Provider((ref) => LocalLotRepository());
final lotItemRepoProvider = Provider((ref) => LocalLotItemRepository());
final invoiceRepoProvider = Provider((ref) => LocalInvoiceRepository());
final settingsRepoProvider = Provider((ref) => SettingsRepository());

// Settings Providers
final userSettingsProvider = FutureProvider<UserCenterSettings>((ref) async {
  return ref.watch(settingsRepoProvider).getUserSettings();
});

final devSettingsProvider = FutureProvider<DeveloperLicenseSettings>((ref) async {
  return ref.watch(settingsRepoProvider).getDeveloperSettings();
});

// Customers List Provider
final customersListProvider = FutureProvider<List<Customer>>((ref) async {
  final repo = ref.watch(customerRepoProvider);
  return repo.getCustomers();
});

// Lots List Provider
final lotsListProvider = FutureProvider<List<Lot>>((ref) async {
  final repo = ref.watch(lotRepoProvider);
  return repo.getLots();
});

// Items Provider parameterized by lotId
final lotItemsFamilyProvider = FutureProvider.family<List<LotItem>, String>((ref, lotId) async {
  final repo = ref.watch(lotItemRepoProvider);
  return repo.getItemsByLot(lotId);
});

// Invoices List Provider (optionally filtered by customerId)
final invoicesListProvider = FutureProvider.family<List<Invoice>, String?>((ref, customerId) async {
  final repo = ref.watch(invoiceRepoProvider);
  return repo.getAllInvoices(customerId: customerId);
});

// Unbilled Lots Provider (optionally filtered by customerId)
final unbilledLotsProvider = FutureProvider.family<List<Lot>, String?>((ref, customerId) async {
  final repo = ref.watch(invoiceRepoProvider);
  return repo.getUnbilledLots(customerId: customerId);
});
