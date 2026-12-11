import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:vow_web/Screen/login.dart';
import 'package:vow_web/Screen/super_admin/woDetails.dart';

class SuperAdminDashboard extends StatefulWidget {
  const SuperAdminDashboard({super.key});

  @override
  State<SuperAdminDashboard> createState() => _SuperAdminDashboardState();
}

class _SuperAdminDashboardState extends State<SuperAdminDashboard> {
  static const Color _primaryPink = Color(0xffE673B2);

  final _supabase = Supabase.instance.client;
  late final Stream<List<Map<String, dynamic>>> _profilesStream;

  @override
  void initState() {
    super.initState();
    _profilesStream = _supabase
        .from('profiles')
        .stream(primaryKey: ['id'])
        .eq('role', 'MANAJEMEN_WO')
        .order('created_at');
  }

  Future<void> _logout() async {
    await _supabase.auth.signOut();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const Login()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final horizontalPadding = isMobile ? 20.0 : 40.0;
    final scaleFactor = isMobile ? 1.0 : 0.9;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Colors.grey.shade200, height: 1),
        ),
        title: Text(
          "SUPER ADMIN PANEL",
          style: GoogleFonts.montserrat(
            fontWeight: FontWeight.bold,
            color: _primaryPink,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout, color: Colors.grey),
            tooltip: "Logout",
          ),
          const SizedBox(width: 20),
        ],
      ),
      body: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: 28,
              ),
              child: ResponsiveRowColumn(
                layout: isMobile
                    ? ResponsiveRowColumnType.COLUMN
                    : ResponsiveRowColumnType.ROW,
                rowMainAxisAlignment: MainAxisAlignment.spaceBetween,
                rowCrossAxisAlignment: CrossAxisAlignment.center,
                columnCrossAxisAlignment: CrossAxisAlignment.start,
                columnSpacing: 16,
                rowSpacing: 16,
                children: [
                  ResponsiveRowColumnItem(
                    rowFlex: 1,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'WO Management',
                          style: GoogleFonts.montserrat(
                            fontSize: 28 * scaleFactor,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Manage all registered Wedding Organizers',
                          style: GoogleFonts.montserrat(
                            fontSize: 14 * scaleFactor,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ResponsiveRowColumnItem(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => const AddWOModal(),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryPink,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: const Icon(FontAwesomeIcons.plus, size: 14),
                      label: Text(
                        "ADD NEW WO",
                        style: GoogleFonts.montserrat(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: _profilesStream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }
                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: _primaryPink),
                    );
                  }

                  final profiles = snapshot.data!;
                  if (profiles.isEmpty) {
                    return const Center(
                      child: Text("No Wedding Organizers found."),
                    );
                  }

                  return SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                      vertical: 8,
                    ),
                    child: ResponsiveGridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const ResponsiveGridDelegate(
                        minCrossAxisExtent: 320,
                        maxCrossAxisExtent: 420,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        childAspectRatio: 1.5,
                      ),
                      shrinkWrap: true,
                      itemCount: profiles.length,
                      itemBuilder: (context, index) {
                        return WOCard(profile: profiles[index]);
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WOCard extends StatelessWidget {
  static const Color _primaryPink = Color(0xffE673B2);

  final Map<String, dynamic> profile;
  const WOCard({super.key, required this.profile});

  Future<Map<String, dynamic>?> _fetchWODetails() async {
    return await Supabase.instance.client
        .from('wo_analytics_view')
        .select()
        .eq('wo_id', profile['id'])
        .maybeSingle();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _fetchWODetails(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: const Center(
              child: CircularProgressIndicator(
                color: _primaryPink,
                strokeWidth: 2.5,
              ),
            ),
          );
        }

        final woData = snapshot.data ??
            {
              'wo_id': profile['id'],
              'company_name': profile['full_name'] ?? 'Unset Name',
              'owner_name': profile['full_name'] ?? 'Unknown',
              'email': profile['email'] ?? '-',
              'logo_url': null,
              'total_projects': 0,
              'total_team_members': 0,
            };

        return GestureDetector(
          onTap: () => showDialog(
            context: context,
            builder: (context) => WODetailDialog(woData: woData),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade200),
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xffFFF5F9),
                        borderRadius: BorderRadius.circular(8),
                        image: woData['logo_url'] != null
                            ? DecorationImage(
                                image: NetworkImage(woData['logo_url']),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: woData['logo_url'] == null
                          ? const Icon(
                              FontAwesomeIcons.building,
                              color: _primaryPink,
                              size: 20,
                            )
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            woData['company_name'] ?? 'Unset Name',
                            style: GoogleFonts.montserrat(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.black,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            woData['owner_name'] ?? 'Unknown',
                            style: GoogleFonts.montserrat(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => showDialog(
                      context: context,
                      builder: (context) => WODetailDialog(woData: woData),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _primaryPink,
                      side: const BorderSide(color: _primaryPink),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      "View Summary",
                      style: GoogleFonts.montserrat(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class WODetailDialog extends StatelessWidget {
  static const Color _primaryPink = Color(0xffE673B2);
  static const Color _plum = Color(0xff917492);

  final Map<String, dynamic> woData;
  const WODetailDialog({super.key, required this.woData});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        padding: const EdgeInsets.all(28),
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              woData['company_name'] ?? "Details",
              style: GoogleFonts.montserrat(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              woData['email'] ?? '-',
              style: GoogleFonts.montserrat(
                fontSize: 13,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: _statItem(
                    "Projects",
                    (woData['total_projects'] ?? 0).toString(),
                    _plum,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _statItem(
                    "Teams",
                    (woData['total_team_members'] ?? 0).toString(),
                    _primaryPink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => WODetailsScreen(woData: woData),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryPink,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: Text(
                  "GO TO WO DETAILS",
                  style: GoogleFonts.montserrat(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statItem(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.montserrat(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.montserrat(
              fontSize: 12,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class AddWOModal extends StatefulWidget {
  const AddWOModal({super.key});
  @override
  State<AddWOModal> createState() => _AddWOModalState();
}

class _AddWOModalState extends State<AddWOModal> {
  static const Color _primaryPink = Color(0xffE673B2);

  final _formKey = GlobalKey<FormState>();
  final _companyNameController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _companyNameController.dispose();
    _ownerNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _registerWO() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    const String mySupabaseUrl = 'https://khlfonsyuishrddqwvwp.supabase.co';
    const String mySupabaseKey = 'sb_publishable_XkU3eOF8kefa7qJwngUJJw_GqcnLLrl';

    try {
      final url = Uri.parse('$mySupabaseUrl/auth/v1/signup');
      final response = await http.post(
        url,
        headers: {'apikey': mySupabaseKey, 'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': _emailController.text.trim(),
          'password': _passwordController.text.trim(),
        }),
      );

      if (response.statusCode != 200) {
        throw jsonDecode(response.body)['msg'] ?? "Failed to create account";
      }

      final responseData = jsonDecode(response.body);
      final newUserId = responseData['id'] ?? responseData['user']['id'];
      final newUserToken = responseData['access_token'];

      final tempRestClient = PostgrestClient(
        '$mySupabaseUrl/rest/v1',
        headers: {
          'apikey': mySupabaseKey,
          'Authorization': 'Bearer $newUserToken',
        },
      );

      await tempRestClient.from('profiles').upsert({
        'id': newUserId,
        'full_name': _ownerNameController.text.trim(),
        'role': 'MANAJEMEN_WO',
        'is_active': true,
        'email': _emailController.text.trim(),
      });
      await tempRestClient.from('company_settings').insert({
        'owner_id': newUserId,
        'company_name': _companyNameController.text.trim(),
      });

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Account Created Successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        padding: const EdgeInsets.all(24),
        width: 480,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Register New WO",
                style: GoogleFonts.montserrat(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 20),
              _buildField(_companyNameController, "Company Name"),
              _buildField(_ownerNameController, "Owner Name"),
              _buildField(_emailController, "Email"),
              _buildField(_passwordController, "Password", obscure: true),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.grey.shade700,
                    ),
                    child: const Text("CANCEL"),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _registerWO,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryPink,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text("REGISTER"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(
    TextEditingController controller,
    String label, {
    bool obscure = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: _primaryPink, width: 1.5),
          ),
        ),
        validator: (v) => (v == null || v.isEmpty) ? "Required" : null,
      ),
    );
  }
}
