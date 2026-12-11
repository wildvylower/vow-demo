import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:date_field/date_field.dart';
import 'package:intl/intl.dart';
import 'package:vow_web/Screen/project detail/vendor/vendor.dart';
import 'package:vow_web/Screen/project detail/vendor/documents.dart';
import 'package:vow_web/widgets/addButton.dart';
import 'package:vow_web/widgets/searchBar.dart';
import 'package:linear_progress_bar/linear_progress_bar.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class Vendornavigator extends StatefulWidget {
  final String projectId;
  const Vendornavigator({super.key, required this.projectId});

  @override
  State<Vendornavigator> createState() => VendorState();
}

enum VendorStatus { DP, paid, pending }

enum filterVendor { noFilter, venue, catering, decoration, others }

enum category { venue, catering, decoration, others }

class VendorState extends State<Vendornavigator> {
  String searchQuery = "";
  int Vendor_index = 0;
  String _userRole = 'TIM_INTERNAL_WO';

  int _refreshKey = 0;

  final List<Map<String, dynamic>> _navItems = [
    {'title': 'Project Documents', 'index': 0},
    {'title': 'Selected Vendors', 'index': 1},
  ];

  @override
  void initState() {
    super.initState();
    _fetchUserRole();
    _initDummyControllers();
  }

  Future<void> _fetchUserRole() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      final data =
          await Supabase.instance.client
              .from('profiles')
              .select('role')
              .eq('id', user.id)
              .maybeSingle();
      if (mounted && data != null) {
        setState(() {
          _userRole = data['role'] ?? 'TIM_INTERNAL_WO';
        });
      }
    }
  }

  Widget _buildContent() {
    switch (Vendor_index) {
      case 0:
        return DocumentsPage(projectId: widget.projectId);
      case 1:
        return VendorPage(
          key: ValueKey("vendor_$_refreshKey"),
          projectId: widget.projectId,
          searchQuery: searchQuery,
          filter: filterVendor.noFilter, 
        );
      default:
        return Container();
    }
  }

  late TextEditingController itemName;
  late TextEditingController estimatedCost;
  late TextEditingController actualCost;
  late TextEditingController recepient;
  late TextEditingController invoiceNumber;
  late TextEditingController amount;
  late TextEditingController subtotal;
  late TextEditingController tax;
  late TextEditingController itemDescription;

  void _initDummyControllers() {
    itemName = TextEditingController();
    estimatedCost = TextEditingController();
    actualCost = TextEditingController();
    recepient = TextEditingController();
    invoiceNumber = TextEditingController();
    amount = TextEditingController();
    subtotal = TextEditingController();
    tax = TextEditingController();
    itemDescription = TextEditingController();
  }

  @override
  void dispose() {
    itemName.dispose();
    estimatedCost.dispose();
    actualCost.dispose();
    recepient.dispose();
    invoiceNumber.dispose();
    amount.dispose();
    subtotal.dispose();
    tax.dispose();
    itemDescription.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth;
              final scaleFactor =
                  isMobile ? 1.0 : (availableWidth / 1200).clamp(0.75, 1.0);

              return Column(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildNavbarRow(scaleFactor, isMobile),
                      Divider(
                        thickness: 3,
                        height: 0,
                        color: Color(0xffF799BB),
                      ),
                    ],
                  ),
                  if (Vendor_index == 1) ...[
                    SizedBox(height: 20),
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 20 : 0,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (!isMobile)
                            Expanded(
                              child: searchBar(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(
                                    color: Color(0xffBCBCCB),
                                    width: 1,
                                  ),
                                ),
                                scaleFactor: scaleFactor,
                                width: 500 * scaleFactor,
                                onChanged: (value) {
                                  setState(() {
                                    searchQuery = value;
                                  });
                                },
                              ),
                            ),

                          if (_userRole == 'MANAJEMEN_WO') ...[
                            SizedBox(width: 10),
                            addButton(scaleFactor, isMobile, Vendor_index),
                          ],
                        ],
                      ),
                    ),
                  ],
                  SizedBox(height: 20),
                  Expanded(child: _buildContent()),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildNavbarRow(double scaleFactor, bool isMobile) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children:
          _navItems.map((item) {
            bool isActive = Vendor_index == item['index'];
            return GestureDetector(
              onTap: () => setState(() => Vendor_index = item['index']),
              child: Container(
                width: 150 * scaleFactor,
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 12 : 20 * scaleFactor,
                  vertical: 8 * scaleFactor,
                ),
                decoration: BoxDecoration(
                  color: isActive ? Color(0xffF799BB) : Colors.transparent,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(6)),
                ),
                child: Text(
                  item['title'],
                  style: TextStyle(
                    fontSize: isMobile ? 12 : 14 * scaleFactor,
                    fontWeight: FontWeight.w500,
                    color: isActive ? Colors.white : Colors.black,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }).toList(),
    );
  }

  Widget addButton(double scale, bool isMobile, int Vendor_index) {
    final effectiveScale = isMobile ? 1.0 : scale;
    final isDetailsPage = Vendor_index == 1;

    return CustomButton(
      label: 'Add New',
      icon: FontAwesomeIcons.plus,
      onPressed: () async {
        if (isDetailsPage) {
          final result = await showDialog(
            context: context,
            barrierDismissible: true,
            builder:
                (context) => addVendor(
                  scaleFactor: scale,
                  isMobile: isMobile,
                  projectId: widget.projectId,
                ),
          );

          if (result == true) {
            setState(() {
              _refreshKey++;
            });
          }
        }
      },
      scale: effectiveScale,
      isMobile: isMobile,
    );
  }
}

class addVendor extends StatefulWidget {
  final double scaleFactor;
  final bool isMobile;
  final String projectId;
  const addVendor({
    super.key,
    required this.isMobile,
    required this.scaleFactor,
    required this.projectId,
  });

  @override
  State<addVendor> createState() => _addVendorState();
}

class _addVendorState extends State<addVendor> {
  String? selectedVendorId;
  List<Map<String, dynamic>> availableVendors = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchGlobalVendors();
  }

  Future<void> _fetchGlobalVendors() async {
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) return;

      final profileData =
          await client
              .from('profiles')
              .select('id, role, manager_id')
              .eq('id', user.id)
              .single();

      final String managerId =
          (profileData['role'] == 'MANAJEMEN_WO')
              ? profileData['id']
              : profileData['manager_id'];

      final existingVendorsRes = await client
          .from('project_vendors')
          .select('vendor_id')
          .eq('project_id', widget.projectId);

      final Set<String> existingVendorIds =
          existingVendorsRes.map((e) => e['vendor_id'] as String).toSet();

      final allVendorsRes = await client
          .from('vendors')
          .select('id, name, category')
          .eq('owner_id', managerId)
          .order('name');

      final filteredVendors =
          List<Map<String, dynamic>>.from(allVendorsRes).where((v) {
            return !existingVendorIds.contains(v['id']);
          }).toList();

      if (mounted) {
        setState(() {
          availableVendors = filteredVendors;
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetching vendors: $e");
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _save() async {
    if (selectedVendorId == null) return;
    try {
      await Supabase.instance.client.from('project_vendors').insert({
        'project_id': widget.projectId,
        'vendor_id': selectedVendorId,
      });
      if (mounted) {
        Navigator.pop(context, true); 
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Vendor added!")));
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveScale = widget.isMobile ? 1.0 : widget.scaleFactor;
    return Dialog(
      child: Container(
        padding: EdgeInsets.all(20),
        width: 600,
        height: 500,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Text(
              "Add Vendor to Project",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 20),
            Expanded(
              child:
                  isLoading
                      ? Center(child: CircularProgressIndicator())
                      : availableVendors.isEmpty
                      ? Center(
                        child: Text(
                          "No available vendors to add.\n(All vendors are already in this project)",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                      : ListView.builder(
                        itemCount: availableVendors.length,
                        itemBuilder: (ctx, i) {
                          final v = availableVendors[i];
                          return ListTile(
                            title: Text(v['name']),
                            subtitle: Text(
                              (v['category'] ?? '-').toString().toUpperCase(),
                            ),
                            trailing: ElevatedButton(
                              onPressed: () {
                                setState(() => selectedVendorId = v['id']);
                                _save();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xffE673B2),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 20,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                              child: Text(
                                "ADD",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12 * effectiveScale,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xffD5D4DF),
                foregroundColor: const Color(0xff5E5757),
                elevation: 0,
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              child: Text(
                "CANCEL",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12 * effectiveScale,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
