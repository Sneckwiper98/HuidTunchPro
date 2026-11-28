import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../repositories/providers.dart';
import 'upload_voucher_pdf_dialog.dart';

class CreateLotDialog extends ConsumerStatefulWidget {
  const CreateLotDialog({super.key});

  @override
  ConsumerState<CreateLotDialog> createState() => _CreateLotDialogState();
}

class _CreateLotDialogState extends ConsumerState<CreateLotDialog> {
  final _formKey = GlobalKey<FormState>();

  final _lotNumberController = TextEditingController();
  final _testedPurityController = TextEditingController();
  final _tunchReportController = TextEditingController();
  final _remarksController = TextEditingController();

  // New Customer Controllers
  final _newCustNameController = TextEditingController();
  final _newCustShopController = TextEditingController();
  final _newCustPhoneController = TextEditingController();
  final _newCustBisRegController = TextEditingController();

  String? _selectedCustomerId;
  bool _isCreatingNewCustomer = false;
  String _metalType = 'GOLD';
  String _declaredPurity = '22K (916)';
  bool _isSubmitting = false;

  final List<String> _goldPurityOptions = [
    '22K (916)',
    '20K (833)',
    '18K (750)',
    '14K (585)',
    '9K (375)',
  ];

  final List<String> _silverPurityOptions = [
    'Silver 999 (Fine)',
    'Silver 925 (Sterling)',
    'Silver 900',
    'Silver 800',
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _lotNumberController.text = 'LOT-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${now.minute}${now.second}';
  }

  @override
  void dispose() {
    _lotNumberController.dispose();
    _testedPurityController.dispose();
    _tunchReportController.dispose();
    _remarksController.dispose();
    _newCustNameController.dispose();
    _newCustShopController.dispose();
    _newCustPhoneController.dispose();
    _newCustBisRegController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      String finalCustomerId = _selectedCustomerId ?? '';

      // If creating new customer on the fly
      if (_isCreatingNewCustomer) {
        final custRepo = ref.read(customerRepoProvider);
        final newCust = await custRepo.createCustomer(
          name: _newCustNameController.text,
          shopName: _newCustShopController.text,
          phone: _newCustPhoneController.text,
          bisRegNo: _newCustBisRegController.text.isNotEmpty ? _newCustBisRegController.text : null,
        );
        finalCustomerId = newCust.id;
        ref.invalidate(customersListProvider);
      }

      if (finalCustomerId.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please select or create a Jeweller/Customer.')),
          );
        }
        setState(() => _isSubmitting = false);
        return;
      }

      final lotRepo = ref.read(lotRepoProvider);
      final double? testedPurity = double.tryParse(_testedPurityController.text.trim());

      final newLot = await lotRepo.createLot(
        lotNumber: _lotNumberController.text.trim(),
        customerId: finalCustomerId,
        metalType: _metalType,
        declaredPurity: _declaredPurity,
        testedPurity: testedPurity,
        tunchReportNo: _tunchReportController.text.trim().isNotEmpty ? _tunchReportController.text.trim() : null,
        remarks: _remarksController.text.trim().isNotEmpty ? _remarksController.text.trim() : null,
      );

      ref.invalidate(lotsListProvider);

      if (mounted) {
        Navigator.of(context).pop(newLot);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating lot: ${e.toString()}'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final customersAsync = ref.watch(customersListProvider);
    final screenWidth = MediaQuery.of(context).size.width;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primaryGold.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.inventory_2_outlined, color: AppColors.darkGold, size: 22),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'New Inward Lot Voucher',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: screenWidth > 600 ? 540 : screenWidth * 0.92,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Quick PDF Import Banner
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.picture_as_pdf, color: Colors.red, size: 28),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Have a BIS Delivery Voucher PDF?',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.bgDark),
                            ),
                            Text(
                              'Upload PDF to auto-fill Jeweler, Voucher No, HUIDs & weights instantly!',
                              style: TextStyle(fontSize: 11, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.upload_file, size: 16),
                        label: const Text('Upload PDF'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red.shade700,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          Navigator.of(context).pop();
                          showDialog(
                            context: context,
                            builder: (context) => const UploadVoucherPdfDialog(),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Lot Number Field
                TextFormField(
                  controller: _lotNumberController,
                  decoration: const InputDecoration(
                    labelText: 'Lot / Voucher Number *',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.tag),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 14),

                // Customer Selection or Creation
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Jeweller / Customer Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    TextButton.icon(
                      icon: Icon(_isCreatingNewCustomer ? Icons.list : Icons.person_add, size: 16),
                      label: Text(_isCreatingNewCustomer ? 'Select Existing' : '+ Add New Jeweller'),
                      onPressed: () => setState(() => _isCreatingNewCustomer = !_isCreatingNewCustomer),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                if (_isCreatingNewCustomer) ...[
                  TextFormField(
                    controller: _newCustShopController,
                    decoration: const InputDecoration(
                      labelText: 'Shop / Firm Name *',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.store),
                    ),
                    validator: (v) => _isCreatingNewCustomer && (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _newCustNameController,
                          decoration: const InputDecoration(
                            labelText: 'Owner / Contact Person *',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.person),
                          ),
                          validator: (v) => _isCreatingNewCustomer && (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          controller: _newCustPhoneController,
                          decoration: const InputDecoration(
                            labelText: 'Phone Number *',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.phone),
                          ),
                          validator: (v) => _isCreatingNewCustomer && (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _newCustBisRegController,
                    decoration: const InputDecoration(
                      labelText: 'BIS Registration No (Optional)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.verified),
                    ),
                  ),
                ] else ...[
                  customersAsync.when(
                    data: (customers) {
                      if (customers.isEmpty) {
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text('No customers found. Click "+ Add New Jeweller" above to create one.'),
                        );
                      }
                      return DropdownButtonFormField<String>(
                        initialValue: _selectedCustomerId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Select Registered Jeweller *',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.storefront),
                        ),
                        items: customers.map((c) {
                          return DropdownMenuItem(
                            value: c.id,
                            child: Text('${c.shopName} (${c.name})'),
                          );
                        }).toList(),
                        onChanged: (val) => setState(() => _selectedCustomerId = val),
                        validator: (v) => !_isCreatingNewCustomer && v == null ? 'Please select a customer' : null,
                      );
                    },
                    loading: () => const Center(child: LinearProgressIndicator()),
                    error: (err, _) => Text('Error loading customers: $err', style: const TextStyle(color: Colors.red)),
                  ),
                ],

                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),

                // Metal Type & Purity
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _metalType,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Metal Type',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'GOLD', child: Text('Gold (AU)')),
                          DropdownMenuItem(value: 'SILVER', child: Text('Silver (AG)')),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _metalType = val;
                              _declaredPurity = val == 'GOLD' ? _goldPurityOptions.first : _silverPurityOptions.first;
                            });
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _declaredPurity,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Declared Purity',
                          border: OutlineInputBorder(),
                        ),
                        items: (_metalType == 'GOLD' ? _goldPurityOptions : _silverPurityOptions)
                            .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                            .toList(),
                        onChanged: (val) => setState(() => _declaredPurity = val ?? _declaredPurity),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Tunch / Assaying Results
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _testedPurityController,
                        decoration: const InputDecoration(
                          labelText: 'Tested Purity % (XRF)',
                          border: OutlineInputBorder(),
                          hintText: 'e.g. 91.80',
                        ),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _tunchReportController,
                        decoration: const InputDecoration(
                          labelText: 'Tunch Voucher No',
                          border: OutlineInputBorder(),
                          hintText: 'e.g. TR-994',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _remarksController,
                  decoration: const InputDecoration(
                    labelText: 'Remarks / Instructions',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.darkGold,
            foregroundColor: Colors.white,
          ),
          child: _isSubmitting
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Create Lot & Enter Items'),
        ),
      ],
    );
  }
}
