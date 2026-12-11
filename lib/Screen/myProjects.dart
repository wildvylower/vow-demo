import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:vow_web/widgets/header.dart';
import 'package:linear_progress_bar/linear_progress_bar.dart';
import 'package:vow_web/widgets/filterDropdown.dart';
import 'package:vow_web/widgets/addButton.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:date_field/date_field.dart';
import 'package:vow_web/widgets/projectNavigator.dart';
import 'package:vow_web/main.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:phone_form_field/phone_form_field.dart';

class Event extends StatefulWidget {
  final Function(Widget, {int? menuIndex})? onNavigate;
  const Event({super.key, this.onNavigate});

  @override
  State<Event> createState() => _EventState();
}

enum filterOptions { all, ongoing, done, cancelled }

class _EventState extends State<Event> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  filterOptions selectedSort = filterOptions.all;
  Stream<List<Map<String, dynamic>>>? _projectStream;

  String? _userRole;
  bool _checkingRole = true;

  @override
  void initState() {
    super.initState();
    _checkUserRole();
  }

  Future<void> _checkUserRole() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final data =
            await Supabase.instance.client
                .from('profiles')
                .select('role')
                .eq('id', user.id)
                .maybeSingle();
        if (mounted) {
          setState(() {
            _userRole = data?['role'];
            _checkingRole = false;
          });
          if (_userRole != 'client') {
            _initStream();
          }
        }
      }
    } catch (e) {
      debugPrint("Error checking role: $e");
      if (mounted) setState(() => _checkingRole = false);
    }
  }

  Future<void> _initStream() async {
    final managerId = await getActiveManagerId();
    if (managerId.isEmpty) return;

    setState(() {
      _projectStream = Supabase.instance.client
          .from('projects')
          .stream(primaryKey: ['id'])
          .eq('owner_id', managerId)
          .order('created_at');
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingRole) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final isTablet = ResponsiveBreakpoints.of(context).isTablet;
    final horizontalPadding = isMobile ? 20.0 : (isTablet ? 70.0 : 90.0);

    final bool canAddProject = _userRole == 'MANAJEMEN_WO';

    return Scaffold(
      key: _scaffoldKey, 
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
                  Header(scaffoldKey: _scaffoldKey),
                  SizedBox(height: isMobile ? 20 : 20 * scaleFactor),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    child: Text(
                      'My Projects',
                      style: TextStyle(
                        fontSize: 28 * scaleFactor,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  SizedBox(height: isMobile ? 20 : 20 * scaleFactor),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: filterButton(scaleFactor, isMobile)),
                        if (canAddProject) ...[
                          const SizedBox(width: 10),
                          addProject(scaleFactor, isMobile),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(height: isMobile ? 20 : 20 * scaleFactor),

                  Expanded(
                    child: StreamBuilder<List<Map<String, dynamic>>>(
                      stream: _projectStream,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Center(child: Text('Error: ${snapshot.error}'));
                        }
                        if (!snapshot.hasData) {
                          return const Center(child: CircularProgressIndicator());
                        }

                        final projects = snapshot.data!;
                        final filteredProjects =
                            projects.where((project) {
                              final status = (project['status'] ?? '').toString().toLowerCase();
                              if (selectedSort == filterOptions.all) return true;
                              if (selectedSort == filterOptions.ongoing && status == 'on_going') return true;
                              if (selectedSort == filterOptions.done && status == 'completed') return true;
                              if (selectedSort == filterOptions.cancelled && status == 'cancelled') return true;
                              return false;
                            }).toList();

                        if (filteredProjects.isEmpty) {
                          return const Center(child: Text("No projects found."));
                        }
                        return SingleChildScrollView(
                          child: Padding(
                            padding: EdgeInsets.only(
                              left: horizontalPadding,
                              right: horizontalPadding,
                              bottom: 20,
                            ),
                            child: ResponsiveGridView.builder(
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate: ResponsiveGridDelegate(
                                minCrossAxisExtent: isMobile ? 600 : 280,
                                maxCrossAxisExtent: isMobile ? 600 : 500,
                                mainAxisSpacing: 15,
                                crossAxisSpacing: 15,
                                childAspectRatio: isMobile ? 1.6 : (isTablet ? 2.0 : 2.3),
                              ),
                              shrinkWrap: true,
                              itemCount: filteredProjects.length,
                              itemBuilder: (context, index) {
                                return GridItem(
                                  project: filteredProjects[index],
                                  onNavigate: widget.onNavigate,
                                );
                              },
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  String getFilterText(filterOptions option) {
    switch (option) {
      case filterOptions.all: return 'Filter : All Projects';
      case filterOptions.ongoing: return 'Filter : On-Going';
      case filterOptions.done: return 'Filter : Done';
      case filterOptions.cancelled: return 'Filter : Cancelled';
    }
  }

  Widget filterButton(double scale, bool isMobile) {
    return FilterDropdown<filterOptions>(
      selectedValue: selectedSort,
      scale: scale,
      isMobile: isMobile,
      getDisplayText: getFilterText,
      options: const [
        FilterOption(label: 'All Projects', value: filterOptions.all),
        FilterOption(label: 'On Going', value: filterOptions.ongoing),
        FilterOption(label: 'Done', value: filterOptions.done),
        FilterOption(label: 'Cancelled', value: filterOptions.cancelled),
      ],
      onChanged: (value) => setState(() => selectedSort = value),
    );
  }

  Widget addProject(double scale, bool isMobile) {
    return CustomButton(
      label: 'New Project',
      icon: FontAwesomeIcons.plus,
      onPressed: () async {
        final result = await showDialog<bool>(
          context: context,
          builder: (context) => const CreateProjectModal(),
        );
        if (result == true) _initStream();
      },
      scale: scale,
      isMobile: isMobile,
    );
  }
}

class GridItem extends StatelessWidget {
  final Map<String, dynamic> project;
  final Function(Widget, {int? menuIndex})? onNavigate;
  const GridItem({super.key, required this.project, required this.onNavigate});

  Color _getStatusBgColor(String status) {
    switch (status.toLowerCase()) {
      case 'on_going': return const Color(0xffE6F7ED);
      case 'completed':
      case 'done': return const Color(0xffE6F7FF);
      case 'cancelled': return const Color(0xffFEEBEB);
      default: return const Color(0xffEDEDED);
    }
  }

  Color _getStatusTextColor(String status) {
    switch (status.toLowerCase()) {
      case 'on_going': return Colors.green;
      case 'completed':
      case 'done': return const Color(0xff0095FF);
      case 'cancelled': return Colors.red;
      default: return const Color(0xff5E5757);
    }
  }

  double _calculateTimeProgress() {
    try {
      if (project['created_at'] == null || project['event_date'] == null) return 0.0;
      final created = DateTime.parse(project['created_at']);
      final event = DateTime.parse(project['event_date']);
      final now = DateTime.now();
      if (now.isAfter(event)) return 1.0;
      if (now.isBefore(created)) return 0.0;
      final totalDuration = event.difference(created).inSeconds;
      final elapsed = now.difference(created).inSeconds;
      if (totalDuration <= 0) return 0.0;
      return (elapsed / totalDuration).clamp(0.0, 1.0);
    } catch (e) {
      return 0.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final String projectId = project['id'];
    final String projectName = project['project_name'] ?? 'Untitled Project';
    final String rawStatus = project['status'] ?? 'Unknown';
    final String displayStatus = rawStatus.replaceAll('_', ' ').toUpperCase();
    final double progressValue = _calculateTimeProgress();

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final scaleFactor = (availableWidth / 350).clamp(0.7, 1.0);
        return GestureDetector(
          onTap: () {
            onNavigate?.call(
              Projectnavigator(
                selectedEvent: projectId,
                onNavigate: onNavigate,
              ),
            );
          },
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x10000000),
                  spreadRadius: 0.3,
                  blurRadius: 5,
                  offset: Offset(1, 4),
                ),
              ],
            ),
            padding: EdgeInsets.all(12 * scaleFactor),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: Image.asset(
                        'images/project.png',
                        width: 40 * scaleFactor,
                        height: 40 * scaleFactor,
                        fit: BoxFit.cover,
                      ),
                    ),
                    SizedBox(width: 10 * scaleFactor),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            projectName,
                            style: GoogleFonts.montserrat(
                              fontSize: 14 * scaleFactor,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 6 * scaleFactor),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8 * scaleFactor,
                              vertical: 4 * scaleFactor,
                            ),
                            decoration: BoxDecoration(
                              color: _getStatusBgColor(rawStatus),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              displayStatus,
                              style: GoogleFonts.montserrat(
                                fontSize: 10 * scaleFactor,
                                fontWeight: FontWeight.bold,
                                color: _getStatusTextColor(rawStatus),
                              ),
                              maxLines: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 15 * scaleFactor),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Timeline Elapsed',
                      style: GoogleFonts.montserrat(
                        fontSize: 11 * scaleFactor,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey,
                      ),
                    ),
                    Text(
                      "${(progressValue * 100).toInt()}%",
                      style: GoogleFonts.montserrat(
                        fontSize: 11 * scaleFactor,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xff917492),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6 * scaleFactor),
                LinearProgressBar(
                  maxSteps: 100,
                  currentStep: (progressValue * 100).toInt(),
                  progressType: LinearProgressBar.progressTypeLinear,
                  progressColor: progressValue > 0.9 ? const Color(0xffDE6060) : const Color(0xff917492),
                  backgroundColor: const Color(0xffEDEDED),
                  minHeight: 6 * scaleFactor,
                  borderRadius: BorderRadius.circular(10),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class CreateProjectModal extends StatefulWidget {
  const CreateProjectModal({super.key});
  @override
  State<CreateProjectModal> createState() => _CreateProjectModalState();
}

class _CreateProjectModalState extends State<CreateProjectModal> {
  final _formKey = GlobalKey<FormState>();
  final _projectNameController = TextEditingController();
  final _venueController = TextEditingController();
  final _dateController = TextEditingController();
  late PhoneController _phoneController;

  List<Map<String, dynamic>> _availableClients = [];
  String? _selectedClientId;
  bool _isLoading = false;
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    _phoneController = PhoneController(initialValue: const PhoneNumber(isoCode: IsoCode.ID, nsn: ''));
    _fetchAvailableClients();
  }

  Future<void> _fetchAvailableClients() async {
    try {
      final managerId = await getActiveManagerId();
      final clients = await Supabase.instance.client
          .from('profiles')
          .select('id, full_name')
          .eq('role', 'CLIENT')
          .eq('manager_id', managerId);

      final projects = await Supabase.instance.client
          .from('projects')
          .select('linked_client_id')
          .eq('owner_id', managerId);
      
      final linkedIds = projects.map((p) => p['linked_client_id']).toList();

      setState(() {
        _availableClients = (clients as List)
            .where((c) => !linkedIds.contains(c['id']))
            .toList()
            .cast<Map<String, dynamic>>();
      });
    } catch (e) {
      debugPrint("Error fetching clients: $e");
    }
  }

  bool get _isFormValid =>
      _projectNameController.text.isNotEmpty &&
      _venueController.text.isNotEmpty &&
      _selectedDate != null && 
      _selectedClientId != null &&
      _phoneController.value.nsn.isNotEmpty;

  Future<void> _saveProjectAndClient() async {
    if (!_formKey.currentState!.validate() || _selectedClientId == null) return;
    setState(() => _isLoading = true);

    try {
      final managerId = await getActiveManagerId();
      final client = _availableClients.firstWhere((c) => c['id'] == _selectedClientId);

      await Supabase.instance.client.from('projects').insert({
        'project_name': _projectNameController.text.trim(),
        'venue_location': _venueController.text.trim(),
        'event_date': _dateController.text.trim(),
        'client_name': client['full_name'],
        'client_phone': _phoneController.value.international,
        'linked_client_id': _selectedClientId,
        'owner_id': managerId,
        'created_by': Supabase.instance.client.auth.currentUser?.id,
        'status': 'on_going',
        'client_email' : client['email'] ?? '',
      });

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = ResponsiveBreakpoints.of(context).isMobile;
        final scaleFactor = (constraints.maxWidth / 1200).clamp(0.7, 1.0);
        return Dialog(
          insetPadding: isMobile ? EdgeInsets.zero : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          backgroundColor: Colors.transparent,
          child: Container(
            width: isMobile ? double.infinity : 600 * scaleFactor,
            decoration: BoxDecoration(color: Colors.white, borderRadius: isMobile ? BorderRadius.zero : BorderRadius.circular(20)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(padding: const EdgeInsets.all(20), child: Text('Create New Project', style: TextStyle(fontSize: 20 * scaleFactor, fontWeight: FontWeight.bold))),
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(horizontal: 20 * scaleFactor),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel("PROJECT NAME", scaleFactor, isMobile),
                          _buildTextField(_projectNameController, "Wedding - Adam & Eve", scaleFactor, isMobile),
                          _buildLabel("EVENT DATE", scaleFactor, isMobile),
                          DateTimeFormField(
                            decoration: _inputDecoration(scaleFactor, isMobile, icon: Icons.calendar_month_rounded),
                            mode: DateTimeFieldPickerMode.date,
                            dateFormat: DateFormat('dd MMMM yyyy'),
                            onChanged: (DateTime? date) {
                              if (date != null) {
                                setState(() {
                                  _selectedDate = date;
                                  _dateController.text = DateFormat('yyyy-MM-dd').format(date);
                                });
                              }
                            },
                          ),
                          _buildLabel("VENUE LOCATION", scaleFactor, isMobile),
                          _buildTextField(_venueController, "e.g.: Gedung Serbaguna...", scaleFactor, isMobile),
                          const SizedBox(height: 30),
                          const Divider(),
                          const SizedBox(height: 10),
                          _buildLabel("SELECT CLIENT ACCOUNT", scaleFactor, isMobile),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(color: const Color(0xffEFE8F3), borderRadius: BorderRadius.circular(8)),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedClientId,
                                isExpanded: true,
                                hint: const Text("Select Client"),
                                items: _availableClients.map((c) => DropdownMenuItem(value: c['id'].toString(), child: Text(c['full_name']))).toList(),
                                onChanged: (v) => setState(() => _selectedClientId = v),
                              ),
                            ),
                          ),
                          _buildLabel("PHONE NUMBER", scaleFactor, isMobile),
                          Container(
                            decoration: BoxDecoration(color: const Color(0xffEFE8F3), borderRadius: BorderRadius.circular(8)),
                            child: PhoneFormField(
                              controller: _phoneController,
                              onChanged: (_) => setState(() {}),
                              decoration: _inputDecoration(scaleFactor, isMobile, hint: "81234567890"),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      ElevatedButton(onPressed: () => Navigator.pop(context), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xffD5D4DF), foregroundColor: const Color(0xff5E5757), padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5))), child: const Text("CANCEL", style: TextStyle(fontWeight: FontWeight.bold))),
                      const SizedBox(width: 10),
                      ElevatedButton(onPressed: (_isLoading || !_isFormValid) ? null : _saveProjectAndClient, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xffE673B2), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5))), child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("CREATE PROJECT", style: TextStyle(fontWeight: FontWeight.bold))),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLabel(String text, double scaleFactor, bool isMobile) {
    return Padding(padding: const EdgeInsets.only(bottom: 5, top: 10), child: Text(text, style: TextStyle(color: Colors.black, fontSize: 12 * (isMobile ? 1.0 : scaleFactor))));
  }

  Widget _buildTextField(TextEditingController controller, String hint, double scaleFactor, bool isMobile) {
    return Container(decoration: BoxDecoration(color: const Color(0xffEFE8F3), borderRadius: BorderRadius.circular(8)), child: TextFormField(controller: controller, onChanged: (_) => setState(() {}), decoration: _inputDecoration(scaleFactor, isMobile, hint: hint)));
  }

  InputDecoration _inputDecoration(double scaleFactor, bool isMobile, {String? hint, IconData? icon}) {
    return InputDecoration(hintText: hint, suffixIcon: icon != null ? Icon(icon, color: const Color(0xffE673B2)) : null, border: InputBorder.none, filled: true, fillColor: const Color(0xffEFE8F3), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14));
  }
}