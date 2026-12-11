import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:date_field/date_field.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class TeamManagement extends StatefulWidget {
  const TeamManagement({super.key});

  @override
  State<TeamManagement> createState() => _TeamManagementState();
}

class _TeamManagementState extends State<TeamManagement> {
  final supabase = Supabase.instance.client;
  final dateFormat = DateFormat('dd MMM yyyy');

  String? currentOwnerId;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchOwnerId();
  }

  Future<void> _fetchOwnerId() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final userData = await supabase
          .from('profiles')
          .select('id, role, manager_id')
          .eq('id', user.id)
          .single();

      setState(() {
        if (userData['role'] == 'MANAJEMEN_WO') {
          currentOwnerId = userData['id'];
        } else {
          currentOwnerId = userData['manager_id'];
        }
        isLoading = false;
      });
    } catch (e) {
      debugPrint("Error fetching owner ID: $e");
      setState(() => isLoading = false);
    }
  }

  Future<void> _addSystemAccount({
    required String email,
    required String password,
    required String fullName,
    required String role,
  }) async {
    if (currentOwnerId == null) return;

    const String mySupabaseUrl = 'https://khlfonsyuishrddqwvwp.supabase.co';
    const String mySupabaseKey = 'sb_publishable_XkU3eOF8kefa7qJwngUJJw_GqcnLLrl';

    try {
      final url = Uri.parse('$mySupabaseUrl/auth/v1/signup');
      final response = await http.post(
        url,
        headers: {'apikey': mySupabaseKey, 'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      if (response.statusCode != 200) {
        final errorData = jsonDecode(response.body);
        throw errorData['msg'] ?? errorData['error_description'] ?? "Failed to create account";
      }

      final responseData = jsonDecode(response.body);
      final newUserId = responseData['id'] ?? responseData['user']?['id'];
      final newUserToken = responseData['access_token'];

      if (newUserId == null) throw "Failed to retrieve User ID.";
      if (newUserToken == null) {
        throw "Account created but verify email is required. Please disable 'Confirm Email' in Supabase Auth settings.";
      }

      final tempRestClient = PostgrestClient(
        '$mySupabaseUrl/rest/v1',
        headers: {
          'apikey': mySupabaseKey,
          'Authorization': 'Bearer $newUserToken',
        },
      );

      await tempRestClient.from('profiles').upsert({
        'id': newUserId,
        'full_name': fullName,
        'role': role,
        'manager_id': currentOwnerId,
        'is_active': true,
        'email': email,
      });

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Account created successfully!"), backgroundColor: Colors.green),
        );
      }
      setState(() {});
    } catch (e) {
      if (mounted) {
        String message = e.toString();
        if (message.contains("User already registered")) message = "Email is already registered!";
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $message")));
      }
    }
  }

  Future<void> _updateSystemAccount({
    required String id,
    required String email,
    String? password,
    required String fullName,
    required String role,
  }) async {
    try {
      await supabase.from('profiles').update({
        'full_name': fullName,
        'role': role,
        'email': email,
      }).eq('id', id);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Account updated successfully!"), backgroundColor: Colors.green),
        );
      }
      setState(() {});
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  Future<void> _deleteSystemAccount(String id, String name) async {
    try {
      await supabase.rpc('delete_team_user', params: {'target_user_id': id});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("$name account has been permanently deleted."), backgroundColor: Colors.green),
        );
      }
      setState(() {});
    } catch (e) {
      if (mounted) {
        String errorMessage = e.toString();
        if (errorMessage.contains("Unauthorized")) errorMessage = "You are not authorized to delete this user.";
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $errorMessage"), backgroundColor: Colors.red));
      }
    }
  }

  Future<void> _addOrUpdateMember({
    String? id,
    required String name,
    required String role,
    required String status,
    required DateTime joinedDate,
  }) async {
    if (currentOwnerId == null) return;
    try {
      final data = {
        'manager_id': currentOwnerId,
        'name': name,
        'role': role,
        'status': status,
        'joined_date': joinedDate.toIso8601String(),
      };
      if (id == null) {
        await supabase.from('team_members').insert(data);
      } else {
        await supabase.from('team_members').update(data).eq('id', id);
      }
      setState(() {});
      if (mounted) Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  Future<void> _deleteMember(String id) async {
    try {
      await supabase.from('team_members').delete().eq('id', id);
      setState(() {});
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final horizontalPadding = isMobile ? 20.0 : 40.0;

    if (isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Container(height: 80),
            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!isMobile) ...[
                        const Text("Team Management", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black)),
                        const SizedBox(height: 30),
                      ],
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: _buildSectionHeader("System Accounts", "Users with login access")),
                          _buildAddButton(
                            label: "Add Account",
                            onTap: () => showDialog(
                              context: context,
                              builder: (context) => SystemAccountDialog(isMobile: isMobile, onSave: _addSystemAccount),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 15),
                      _buildSystemAccountsTable(isMobile),
                      const SizedBox(height: 40),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: _buildSectionHeader("Team Profiles", "Staff members (Non-login)")),
                          _buildAddButton(
                            label: "Add Member",
                            onTap: () => showDialog(
                              context: context,
                              builder: (context) => MemberDialog(isMobile: isMobile, onSave: _addOrUpdateMember),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 15),
                      _buildTeamProfilesTable(isMobile),
                      if (isMobile) const SizedBox(height: 50),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black)),
        Text(subtitle, style: const TextStyle(fontSize: 14, color: Colors.grey)),
      ],
    );
  }

  Widget _buildAddButton({required String label, required VoidCallback onTap}) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.add, size: 18),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xffE673B2),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
    );
  }

  Widget _buildSystemAccountsTable(bool isMobile) {
    return StreamBuilder(
      stream: supabase.from('profiles').stream(primaryKey: ['id']).order('full_name', ascending: true),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final allUsers = snapshot.data as List<dynamic>;
        final users = allUsers.where((u) => u['id'] == currentOwnerId || u['manager_id'] == currentOwnerId).toList();
        if (users.isEmpty) return _emptyState("No system accounts found.");

        if (isMobile) {
          return Column(
            children: users.map((user) {
              final bool isManager = user['role'] == 'MANAJEMEN_WO';
              return _buildMobileCard(
                context: context,
                name: user['full_name'] ?? 'System User',
                subtitle: user['email'] ?? 'No Email',
                role: user['role'] ?? '-',
                status: (user['is_active'] ?? true) ? "Active" : "Inactive",
                isActive: user['is_active'] ?? true,
                roleBadgeBg: isManager ? const Color(0xffEFE8F3) : (user['role'] == 'CLIENT' ? const Color(0xffF9ECE8) : const Color(0xffE6F7ED)),
                roleBadgeTxt: isManager ? const Color(0xff917492) : (user['role'] == 'CLIENT' ? const Color(0xffD7ADAD) : const Color(0xff68B3A2)),
                isMe: user['id'] == supabase.auth.currentUser?.id,
                onEdit: isManager ? null : () => showDialog(
                  context: context,
                  builder: (context) => SystemAccountDialog(
                    isMobile: isMobile,
                    initialData: user,
                    onSave: ({required String email, required String fullName, required String role, String? password}) {
                      _updateSystemAccount(id: user['id'], email: email, fullName: fullName, role: role, password: password);
                    },
                  ),
                ),
                onDelete: isManager ? null : () => _showDeleteDialog(title: "Delete Account?", content: "Remove ${user['full_name']}?", onConfirm: () => _deleteSystemAccount(user['id'], user['full_name'] ?? 'User')),
              );
            }).toList(),
          );
        }

        return _tableContainer(
          child: DataTable(
            horizontalMargin: 24,
            columnSpacing: 40,
            columns: [_headerColumn("NAME / EMAIL"), _headerColumn("ROLE"), _headerColumn("STATUS"), const DataColumn(label: Text(""))],
            rows: users.map((user) {
              final role = user['role'] ?? '-';
              final bool isActive = user['is_active'] ?? true;
              final bool isManager = role == 'MANAJEMEN_WO';
              final bool isMe = user['id'] == supabase.auth.currentUser?.id;
              Color badgeBg = isManager ? const Color(0xffEFE8F3) : (role == 'CLIENT' ? const Color(0xffF9ECE8) : const Color(0xffE6F7ED));
              Color badgeTxt = isManager ? const Color(0xff917492) : (role == 'CLIENT' ? const Color(0xffD7ADAD) : const Color(0xff68B3A2));

              return DataRow(cells: [
                DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
                  const CircleAvatar(backgroundColor: Color(0xFFEEDAE5), child: Icon(Icons.person, color: Color(0xffE673B2))),
                  const SizedBox(width: 12),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(user['full_name'] ?? 'System User', style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(user['email'] ?? '-', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  ]),
                ])),
                DataCell(_statusBadge(role.toString(), badgeBg, badgeTxt)),
                DataCell(_statusBadge(isActive ? "Active" : "Inactive", isActive ? const Color(0xffE6F7ED) : const Color(0xffFEEBEB), isActive ? const Color(0xff68B3A2) : Colors.red)),
                DataCell(Row(children: [
                  if (!isManager) IconButton(
                    icon: const Icon(Icons.edit, color: Colors.grey),
                    onPressed: () => showDialog(
                      context: context,
                      builder: (context) => SystemAccountDialog(
                        isMobile: isMobile,
                        initialData: user,
                        onSave: ({required String email, required String fullName, required String role, String? password}) {
                          _updateSystemAccount(id: user['id'], email: email, fullName: fullName, role: role, password: password);
                        },
                      ),
                    ),
                  ),
                  if (!isManager && !isMe) IconButton(
                    icon: const Icon(Icons.delete, color: Color(0xffDE6060)),
                    onPressed: () => _showDeleteDialog(title: "Delete Account?", content: "Remove ${user['full_name']}?", onConfirm: () => _deleteSystemAccount(user['id'], user['full_name'] ?? 'User')),
                  ),
                ])),
              ]);
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildTeamProfilesTable(bool isMobile) {
    return StreamBuilder(
      stream: supabase.from('team_members').stream(primaryKey: ['id']).eq('manager_id', currentOwnerId!).order('created_at'),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final members = snapshot.data!;
        if (members.isEmpty) return _emptyState("No team profiles added yet.");
        if (isMobile) {
          return Column(
            children: members.map((member) {
              final bool isActive = (member['status'] ?? 'Active') == 'Active';
              return _buildMobileCard(
                context: context,
                name: member['name'],
                photoUrl: member['photo_url'],
                role: member['role'],
                status: isActive ? "Active" : "Inactive",
                isActive: isActive,
                subtitle: member['joined_date'] != null ? 'Joined: ${dateFormat.format(DateTime.parse(member['joined_date']))}' : '-',
                roleBadgeBg: Colors.grey[100]!,
                roleBadgeTxt: Colors.black87,
                isMe: false,
                onEdit: () => showDialog(context: context, builder: (context) => MemberDialog(isMobile: isMobile, initialData: member, onSave: _addOrUpdateMember)),
                onDelete: () => _showDeleteDialog(title: "Remove Profile?", content: "Remove ${member['name']}?", onConfirm: () => _deleteMember(member['id'])),
              );
            }).toList(),
          );
        }
        return _tableContainer(
          child: DataTable(
            horizontalMargin: 24,
            columnSpacing: 40,
            columns: [_headerColumn("NAME"), _headerColumn("ROLE"), _headerColumn("JOINED"), _headerColumn("STATUS"), const DataColumn(label: Text(""))],
            rows: members.map((member) {
              final bool isActive = (member['status'] ?? 'Active') == 'Active';
              return DataRow(cells: [
                DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
                  CircleAvatar(backgroundColor: Colors.grey[200], backgroundImage: member['photo_url'] != null ? NetworkImage(member['photo_url']) : null, child: member['photo_url'] == null ? Text((member['name'] as String)[0].toUpperCase(), style: const TextStyle(color: Colors.grey)) : null),
                  const SizedBox(width: 12),
                  Text(member['name'], style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF000000))),
                ])),
                DataCell(Text(member['role'], style: const TextStyle(color: Colors.black))),
                DataCell(Text(member['joined_date'] != null ? dateFormat.format(DateTime.parse(member['joined_date'])) : '-', style: const TextStyle(color: Colors.black))),
                DataCell(_statusBadge(isActive ? "Active" : "Inactive", isActive ? const Color(0xffE6F7ED) : const Color(0xffFEEBEB), isActive ? const Color(0xff68B3A2) : Colors.red)),
                DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(icon: const Icon(Icons.edit, color: Colors.grey), tooltip: "Edit Member", onPressed: () => showDialog(context: context, builder: (context) => MemberDialog(isMobile: isMobile, initialData: member, onSave: _addOrUpdateMember))),
                  IconButton(icon: const Icon(Icons.delete, color: Color(0xffDE6060)), tooltip: "Remove Member", onPressed: () => _showDeleteDialog(title: "Remove Profile?", content: "Remove ${member['name']}?", onConfirm: () => _deleteMember(member['id']))),
                ])),
              ]);
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildMobileCard({
    required BuildContext context,
    required String name,
    required String role,
    required String status,
    required bool isActive,
    required String subtitle,
    required Color roleBadgeBg,
    required Color roleBadgeTxt,
    required bool isMe,
    String? photoUrl,
    VoidCallback? onEdit,
    VoidCallback? onDelete,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 4))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            CircleAvatar(backgroundColor: photoUrl == null ? const Color(0xFFEEDAE5) : Colors.grey, backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null, child: photoUrl == null ? const Icon(Icons.person, color: Color(0xffE673B2)) : null),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16), overflow: TextOverflow.ellipsis), const SizedBox(height: 2), Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.grey), overflow: TextOverflow.ellipsis)])),
            _statusBadge(status, isActive ? const Color(0xffE6F7ED) : const Color(0xffFEEBEB), isActive ? const Color(0xff68B3A2) : Colors.red),
          ]),
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            _statusBadge(role, roleBadgeBg, roleBadgeTxt),
            Row(children: [
              if (onEdit != null) IconButton(icon: const Icon(Icons.edit, size: 20, color: Colors.grey), onPressed: onEdit, constraints: const BoxConstraints(), padding: const EdgeInsets.all(8)),
              if (onDelete != null && !isMe) IconButton(icon: const Icon(Icons.delete, size: 20, color: Color(0xffDE6060)), onPressed: onDelete, constraints: const BoxConstraints(), padding: const EdgeInsets.all(8)),
            ]),
          ]),
        ],
      ),
    );
  }

  Widget _tableContainer({required Widget child}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Color(0x12332C2C), blurRadius: 10, offset: Offset(0, 5))]),
      child: LayoutBuilder(builder: (context, constraints) => SingleChildScrollView(scrollDirection: Axis.horizontal, child: ConstrainedBox(constraints: BoxConstraints(minWidth: constraints.maxWidth), child: child))),
    );
  }

  DataColumn _headerColumn(String label) => DataColumn(label: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)));

  Widget _statusBadge(String text, Color bgColor, Color txtColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(20)),
      child: Text(text.toUpperCase().replaceAll('_', ' '), style: TextStyle(color: txtColor, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  Widget _emptyState(String message) => Container(padding: const EdgeInsets.all(40), width: double.infinity, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)), child: Center(child: Text(message, style: const TextStyle(color: Colors.grey))));

  Future<void> _showDeleteDialog({required String title, required String content, required VoidCallback onConfirm}) async {
    await showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          width: 400,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: GoogleFonts.montserrat(fontWeight: FontWeight.w600, fontSize: 16)),
              const SizedBox(height: 20),
              Text(content, textAlign: TextAlign.center, style: GoogleFonts.montserrat(fontSize: 14)),
              const SizedBox(height: 30),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                ElevatedButton(onPressed: () => Navigator.pop(context), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xffD5D4DF), elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5))), child: Text("CANCEL", style: GoogleFonts.montserrat(fontWeight: FontWeight.bold, color: const Color(0xff5E5757)))),
                const SizedBox(width: 10),
                ElevatedButton(onPressed: () { Navigator.pop(context); onConfirm(); }, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xffDE6060), elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5))), child: Text("DELETE", style: GoogleFonts.montserrat(fontWeight: FontWeight.bold, color: Colors.white))),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class SystemAccountDialog extends StatefulWidget {
  final bool isMobile;
  final Map<String, dynamic>? initialData;
  final Function({
    required String email,
    required String password,
    required String fullName,
    required String role,
  }) onSave;

  const SystemAccountDialog({
    super.key,
    required this.isMobile,
    this.initialData,
    required this.onSave,
  });

  @override
  State<SystemAccountDialog> createState() => _SystemAccountDialogState();
}

class _SystemAccountDialogState extends State<SystemAccountDialog> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String _selectedRole = 'TIM_INTERNAL_WO';

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null) {
      _nameController.text = widget.initialData!['full_name'] ?? '';
      _emailController.text = widget.initialData!['email'] ?? '';
      _selectedRole = widget.initialData!['role'] ?? 'TIM_INTERNAL_WO';
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isEdit = widget.initialData != null;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: widget.isMobile ? const EdgeInsets.symmetric(horizontal: 20, vertical: 24) : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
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
                Text(isEdit ? "Edit System Account" : "Add System Account", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 25),
                _buildLabel("ACCOUNT ROLE"),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: const Color(0xffEFE8F3), borderRadius: BorderRadius.circular(8)),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedRole,
                      isExpanded: true,
                      items: const [
                        DropdownMenuItem(value: 'TIM_INTERNAL_WO', child: Text("Internal Team")),
                        DropdownMenuItem(value: 'CLIENT', child: Text("Client")),
                      ],
                      onChanged: (v) => setState(() => _selectedRole = v!),
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                _buildLabel(_selectedRole == 'CLIENT' ? "CLIENT NAME" : "FULL NAME"),
                TextFormField(
                  controller: _nameController,
                  decoration: _inputDeco(_selectedRole == 'CLIENT' ? "e.g. John Doe" : "e.g. Staff Internal"),
                  validator: (v) => v!.isEmpty ? "Required" : null,
                ),
                const SizedBox(height: 15),
                _buildLabel("EMAIL"),
                TextFormField(
                  controller: _emailController,
                  decoration: _inputDeco("e.g. staff@company.com"),
                  validator: (v) => v!.isEmpty ? "Required" : null,
                ),
                const SizedBox(height: 15),
                _buildLabel(isEdit ? "NEW PASSWORD (OPTIONAL)" : "PASSWORD"),
                TextFormField(
                  controller: _passwordController,
                  decoration: _inputDeco("******"),
                  obscureText: true,
                  validator: (v) => (!isEdit && v!.isEmpty) ? "Required" : null,
                ),
                const SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _cancelButton(context),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: widget.isMobile ? 1 : 0,
                      child: ElevatedButton(
                        onPressed: () {
                          if (_formKey.currentState!.validate()) {
                            widget.onSave(
                              email: _emailController.text,
                              password: _passwordController.text,
                              fullName: _nameController.text,
                              role: _selectedRole,
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xffE673B2),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                        ),
                        child: Text(isEdit ? "SAVE CHANGES" : "CREATE", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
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
  Widget _cancelButton(BuildContext context) => ElevatedButton(onPressed: () => Navigator.pop(context), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xffD5D4DF), foregroundColor: const Color(0xff5E5757), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)), padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20)), child: const Text("CANCEL", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)));
}

class MemberDialog extends StatefulWidget {
  final bool isMobile;
  final Map<String, dynamic>? initialData;
  final Function({String? id, required String name, required String role, required String status, required DateTime joinedDate}) onSave;
  const MemberDialog({super.key, required this.isMobile, this.initialData, required this.onSave});
  @override
  State<MemberDialog> createState() => _MemberDialogState();
}

class _MemberDialogState extends State<MemberDialog> {
  late TextEditingController _nameController;
  late TextEditingController _roleController;
  String _status = 'Active';
  DateTime _joinedDate = DateTime.now();
  final _formKey = GlobalKey<FormState>();
  @override
  void initState() {
    super.initState();
    final data = widget.initialData;
    _nameController = TextEditingController(text: data?['name'] ?? '');
    _roleController = TextEditingController(text: data?['role'] ?? '');
    if (data != null) {
      _status = data['status'] ?? 'Active';
      if (data['joined_date'] != null) _joinedDate = DateTime.parse(data['joined_date']);
    }
  }
  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: widget.isMobile ? const EdgeInsets.symmetric(horizontal: 20, vertical: 24) : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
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
                const Text("Member Profile", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 25),
                _buildLabel("FULL NAME"),
                TextFormField(controller: _nameController, decoration: _inputDeco("e.g. Budi Santoso"), validator: (v) => v!.isEmpty ? "Required" : null),
                const SizedBox(height: 15),
                _buildLabel("ROLE / JOB TITLE"),
                TextFormField(controller: _roleController, decoration: _inputDeco("e.g. Photographer, Driver"), validator: (v) => v!.isEmpty ? "Required" : null),
                const SizedBox(height: 15),
                if (widget.isMobile) ...[
                  _buildLabel("JOINED DATE"),
                  _buildDateField(),
                  const SizedBox(height: 15),
                  _buildLabel("STATUS"),
                  _buildStatusDropdown(),
                ] else
                  Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_buildLabel("JOINED DATE"), _buildDateField()])),
                    const SizedBox(width: 15),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_buildLabel("STATUS"), _buildStatusDropdown()])),
                  ]),
                const SizedBox(height: 30),
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  _cancelButton(context),
                  const SizedBox(width: 10),
                  Expanded(flex: widget.isMobile ? 1 : 0, child: ElevatedButton(onPressed: () { if (_formKey.currentState!.validate()) { widget.onSave(id: widget.initialData?['id'], name: _nameController.text, role: _roleController.text, status: _status, joinedDate: _joinedDate); } }, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xffE673B2), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)), padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20)), child: const Text("SAVE", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)))),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
  Widget _buildDateField() => DateTimeFormField(initialValue: _joinedDate, decoration: _inputDeco("Select Date").copyWith(suffixIcon: const Icon(Icons.calendar_today, size: 18, color: Color(0xffE673B2))), mode: DateTimeFieldPickerMode.date, onChanged: (dt) { if (dt != null) setState(() => _joinedDate = dt); });
  Widget _buildStatusDropdown() => Container(padding: const EdgeInsets.symmetric(horizontal: 12), decoration: BoxDecoration(color: const Color(0xffEFE8F3), borderRadius: BorderRadius.circular(8)), child: DropdownButtonHideUnderline(child: DropdownButton<String>(value: _status, isExpanded: true, items: ['Active', 'Inactive'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(), onChanged: (v) => setState(() => _status = v!))));
  Widget _buildLabel(String label) => Padding(padding: const EdgeInsets.only(bottom: 5), child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)));
  InputDecoration _inputDeco(String hint) => InputDecoration(hintText: hint, filled: true, fillColor: const Color(0xffEFE8F3), border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14));
  Widget _cancelButton(BuildContext context) => ElevatedButton(onPressed: () => Navigator.pop(context), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xffD5D4DF), foregroundColor: const Color(0xff5E5757), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)), padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20)), child: const Text("CANCEL", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)));
}