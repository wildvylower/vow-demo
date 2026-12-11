import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class WODetailsScreen extends StatefulWidget {
  final Map<String, dynamic> woData;
  const WODetailsScreen({super.key, required this.woData});

  @override
  State<WODetailsScreen> createState() => _WODetailsScreenState();
}

class _WODetailsScreenState extends State<WODetailsScreen> {
  final supabase = Supabase.instance.client;
  late final Stream<List<Map<String, dynamic>>> _accountsStream;

  @override
  void initState() {
    super.initState();
    _accountsStream = supabase
        .from('profiles')
        .stream(primaryKey: ['id'])
        .eq('manager_id', widget.woData['wo_id'])
        .order('full_name', ascending: true);
  }

  Future<void> _upsertAccount({
    String? existingId,
    required String email,
    String? password,
    required String fullName,
    required String role,
  }) async {
    const String mySupabaseUrl = 'https://khlfonsyuishrddqwvwp.supabase.co';
    const String mySupabaseKey = 'sb_publishable_XkU3eOF8kefa7qJwngUJJw_GqcnLLrl';

    try {
      if (existingId == null) {
        final url = Uri.parse('$mySupabaseUrl/auth/v1/signup');
        final response = await http.post(
          url,
          headers: {'apikey': mySupabaseKey, 'Content-Type': 'application/json'},
          body: jsonEncode({'email': email, 'password': password}),
        );
        if (response.statusCode != 200) throw jsonDecode(response.body)['msg'] ?? "Failed";
        
        final resData = jsonDecode(response.body);
        final newId = resData['id'] ?? resData['user']['id'];

        await supabase.from('profiles').upsert({
          'id': newId,
          'full_name': fullName,
          'role': role,
          'manager_id': widget.woData['wo_id'],
          'is_active': true,
          'email': email,
        });
      } else {
        await supabase.from('profiles').update({
          'full_name': fullName,
          'email': email,
        }).eq('id', existingId);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  Future<void> _deleteAccount(String id, String name) async {
    try {
      await supabase.rpc('delete_user_complete', params: {'target_user_id': id});
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("$name deleted")));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final horizontalPadding = isMobile ? 20.0 : 50.0;

    return Scaffold(
      backgroundColor: const Color(0xffF9F9F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
        title: Text(
          widget.woData['company_name'] ?? "WO Details",
          style: GoogleFonts.montserrat(color: Colors.black, fontWeight: FontWeight.bold),
        ),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _accountsStream,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final teams = snapshot.data!.where((p) => p['role'] == 'TIM_INTERNAL_WO').toList();
          final clients = snapshot.data!.where((p) => p['role'] == 'CLIENT').toList();

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeaderSection("Internal Team Accounts", "TIM_INTERNAL_WO", isMobile),
                const SizedBox(height: 15),
                _buildTableContainer(teams, isMobile),
                const SizedBox(height: 50),
                _buildHeaderSection("Client Accounts", "CLIENT", isMobile),
                const SizedBox(height: 15),
                _buildTableContainer(clients, isMobile),
                const SizedBox(height: 60),
                _buildDangerZone(isMobile),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeaderSection(String title, String role, bool isMobile) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: GoogleFonts.montserrat(fontSize: 18, fontWeight: FontWeight.bold)),
        ElevatedButton.icon(
          onPressed: () => showDialog(
            context: context,
            builder: (context) => SystemAccountDialog(
              isMobile: isMobile,
              role: role,
              onSave: (email, pass, name, r) => _upsertAccount(email: email, password: pass, fullName: name, role: r),
            ),
          ),
          icon: const Icon(Icons.add, size: 16),
          label: const Text("Add"),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xffE673B2),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            elevation: 0,
          ),
        ),
      ],
    );
  }

  Widget _buildTableContainer(List<Map<String, dynamic>> data, bool isMobile) {
    if (data.isEmpty) return _emptyState("No accounts found.");

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 10, offset: Offset(0, 5))],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: DataTable(
                horizontalMargin: 24,
                columnSpacing: 20,
                columns: const [
                  DataColumn(label: Text("NAME / EMAIL", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey))),
                  DataColumn(label: Text("STATUS", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey))),
                  DataColumn(label: Text("ACTIONS", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey))),
                ],
                rows: data.map((acc) => DataRow(cells: [
                  DataCell(Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(acc['full_name'] ?? '-', style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(acc['email'] ?? '-', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  )),
                  DataCell(_statusBadge(acc['is_active'] ?? true ? "ACTIVE" : "INACTIVE")),
                  DataCell(Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.grey, size: 20),
                        onPressed: () => showDialog(
                          context: context,
                          builder: (context) => SystemAccountDialog(
                            isMobile: isMobile,
                            initialData: acc,
                            role: acc['role'],
                            onSave: (email, pass, name, r) => _upsertAccount(existingId: acc['id'], email: email, fullName: name, role: r),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Color(0xffDE6060), size: 20),
                        onPressed: () => _showDeleteConfirm(acc['id'], acc['full_name']),
                      ),
                    ],
                  )),
                ])).toList(),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _statusBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: const Color(0xffE6F7ED), borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: const TextStyle(color: Color(0xff68B3A2), fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  Widget _emptyState(String msg) => Center(child: Padding(padding: const EdgeInsets.all(20), child: Text(msg, style: const TextStyle(color: Colors.grey))));

  void _showDeleteConfirm(String id, String name) {
    showDialog(
      context: context,
      builder: (context) {
        final isMobile = ResponsiveBreakpoints.of(context).isMobile;
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(24),
            width: 400,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text("Delete Account?", style: GoogleFonts.montserrat(fontWeight: FontWeight.w600, fontSize: 16)),
                const SizedBox(height: 20),
                Text("Are you sure you want to remove $name? This action cannot be undone.", textAlign: TextAlign.center, style: GoogleFonts.montserrat(fontSize: 14)),
                const SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xffD5D4DF), elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5))),
                      child: Text("CANCEL", style: GoogleFonts.montserrat(fontWeight: FontWeight.bold, color: const Color(0xff5E5757))),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: () { Navigator.pop(context); _deleteAccount(id, name); },
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xffDE6060), elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5))),
                      child: Text("DELETE", style: GoogleFonts.montserrat(fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDangerZone(bool isMobile) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: const Color(0xffFEEBEB), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.red.withOpacity(0.2))),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.red),
          const SizedBox(width: 15),
          const Expanded(child: Text("Danger Zone: This will permanently delete the entire WO account and all its data.", style: TextStyle(color: Colors.red, fontWeight: FontWeight.w500))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => _showDeleteConfirm(widget.woData['wo_id'], widget.woData['company_name']),
            child: const Text("DELETE WO"),
          )
        ],
      ),
    );
  }
}

class SystemAccountDialog extends StatefulWidget {
  final bool isMobile;
  final String role;
  final Map<String, dynamic>? initialData;
  final Function(String email, String? password, String fullName, String role) onSave;

  const SystemAccountDialog({super.key, required this.isMobile, required this.role, this.initialData, required this.onSave});

  @override
  State<SystemAccountDialog> createState() => _SystemAccountDialogState();
}

class _SystemAccountDialogState extends State<SystemAccountDialog> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null) {
      _emailController.text = widget.initialData!['email'] ?? '';
      _nameController.text = widget.initialData!['full_name'] ?? '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initialData != null;
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        width: widget.isMobile ? double.infinity : 500,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isEdit ? "Edit Account" : "Add ${widget.role == 'CLIENT' ? 'Client' : 'Team'} Account", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 25),
                _buildLabel("FULL NAME"),
                TextFormField(controller: _nameController, decoration: _inputDeco("e.g. John Doe"), validator: (v) => v!.isEmpty ? "Required" : null),
                const SizedBox(height: 15),
                _buildLabel("EMAIL"),
                TextFormField(controller: _emailController, decoration: _inputDeco("e.g. user@email.com"), validator: (v) => v!.isEmpty ? "Required" : null),
                if (!isEdit) ...[
                  const SizedBox(height: 15),
                  _buildLabel("PASSWORD"),
                  TextFormField(controller: _passwordController, decoration: _inputDeco("******"), obscureText: true, validator: (v) => v!.isEmpty ? "Required" : null),
                ],
                const SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xffD5D4DF), foregroundColor: const Color(0xff5E5757), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)), padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20)),
                      child: const Text("CANCEL", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: () { if (_formKey.currentState!.validate()) { widget.onSave(_emailController.text, isEdit ? null : _passwordController.text, _nameController.text, widget.role); } },
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xffE673B2), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5))),
                      child: Text(isEdit ? "SAVE CHANGES" : "CREATE", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String label) => Padding(padding: const EdgeInsets.only(bottom: 5), child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)));
  InputDecoration _inputDeco(String hint) => InputDecoration(hintText: hint, filled: true, fillColor: const Color(0xffEFE8F3), border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14));
}