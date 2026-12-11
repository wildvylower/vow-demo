import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:date_field/date_field.dart';
import 'package:phone_form_field/phone_form_field.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:vow_web/widgets/header.dart';
import 'package:vow_web/Screen/project detail/overview.dart';
import 'package:vow_web/Screen/project detail/task.dart';
import 'package:vow_web/widgets/budgetNavigator.dart';
import 'package:vow_web/widgets/vendorNavigator.dart';
import 'package:vow_web/Screen/project detail/guidebookpreview.dart';
import 'package:vow_web/Screen/myProjects.dart';
import 'package:vow_web/main.dart'; 

class Projectnavigator extends StatefulWidget {
  final String? selectedEvent;
  final Function(Widget, {int? menuIndex})? onNavigate;

  const Projectnavigator({
    super.key,
    required this.selectedEvent,
    required this.onNavigate,
  });

  @override
  State<Projectnavigator> createState() => ProjectState();
}

enum menuMore { edit_detail, delete }

class ProjectState extends State<Projectnavigator> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final supabase = Supabase.instance.client;
  int project_index = 0;
  String? _userRole;

  final List<Map<String, dynamic>> _navItems = [
    {'title': 'Overview', 'index': 0},
    {'title': 'Task', 'index': 1},
    {'title': 'Budgets', 'index': 2},
    {'title': 'Vendor & Documents', 'index': 3},
    {'title': 'Guidebook', 'index': 4},
  ];

  List<Map<String, dynamic>> get _visibleNavItems {
    if (_userRole == 'MANAJEMEN_WO') {
      return _navItems;
    } else {
      return _navItems.where((item) {
        return item['index'] != 2 && item['index'] != 4;
      }).toList();
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchUserRole();
  }

  Future<void> _fetchUserRole() async {
    final user = supabase.auth.currentUser;
    if (user != null) {
      final data = await supabase
          .from('profiles')
          .select('role')
          .eq('id', user.id)
          .maybeSingle();
      if (mounted && data != null) {
        setState(() {
          _userRole = data['role'];
        });
      }
    }
  }

  Widget _buildContent(int index) {
    final String projectId = widget.selectedEvent ?? '';
    switch (index) {
      case 0: return Overview(projectId: projectId);
      case 1: return TaskTab(projectId: projectId);
      case 2:
        if (_userRole != 'MANAJEMEN_WO') return Container();
        return Budgetnavigator(projectId: projectId);
      case 3: return Vendornavigator(projectId: projectId);
      case 4:
        if (_userRole != 'MANAJEMEN_WO') return Container();
        return GuidebookPreview(projectId: projectId, onNavigate: widget.onNavigate);
      default: return Container();
    }
  }

  Future<void> _deleteProject() async {
    try {
      await supabase.from('projects').delete().eq('id', widget.selectedEvent!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Project deleted successfully!")));
        if (widget.onNavigate != null) {
          widget.onNavigate!(Event(onNavigate: widget.onNavigate), menuIndex: 1);
        }
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error deleting project: $e")));
    }
  }

  Future<void> _updateProject(Map<String, dynamic> updatedData) async {
    try {
      await supabase.from('projects').update(updatedData).eq('id', widget.selectedEvent!);
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Project details updated!")));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error updating project: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final isTablet = ResponsiveBreakpoints.of(context).isTablet;
    final horizontalPadding = isMobile ? 20.0 : (isTablet ? 70.0 : 90.0);

    return StreamBuilder(
      stream: supabase.from('projects').stream(primaryKey: ['id']).eq('id', widget.selectedEvent!),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Scaffold(backgroundColor: Colors.white, body: Center(child: CircularProgressIndicator()));
        if (snapshot.data!.isEmpty) return const Scaffold(backgroundColor: Colors.white);

        final projectData = snapshot.data!.first;
        final String projectName = projectData['project_name'] ?? 'No Name';
        String clientInfoText = projectData['client_name'] ?? 'No Client';
        if (projectData['groom_name'] != null && projectData['bride_name'] != null) {
          clientInfoText = "${projectData['groom_name']} & ${projectData['bride_name']}";
        }

        String eventDateStr = '-';
        String daysLeft = '-';
        if (projectData['event_date'] != null) {
          final DateTime eventDate = DateTime.parse(projectData['event_date']);
          eventDateStr = DateFormat('dd MMMM yyyy').format(eventDate);
          final int diff = eventDate.difference(DateTime.now()).inDays;
          daysLeft = diff > 0 ? '$diff Days Left' : (diff == 0 ? 'Today' : 'Done');
        }

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: Colors.white,
          body: SafeArea(
            child: SizedBox(
              width: double.infinity,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final scaleFactor = isMobile ? 1.0 : (constraints.maxWidth / 1200).clamp(0.75, 1.0);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Header(scaffoldKey: _scaffoldKey),
                      const SizedBox(height: 20),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                        child: Row(
                          children: [
                            Expanded(child: Text(projectName, style: GoogleFonts.montserrat(fontSize: isMobile ? 20 : 28 * scaleFactor, fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis)),
                            if (_userRole == 'MANAJEMEN_WO') _buildPopupMenu(scaleFactor, isMobile, projectData),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                        child: Row(
                          children: [
                            Expanded(child: Text("Client : $clientInfoText | Date : $eventDateStr", style: GoogleFonts.montserrat(fontSize: isMobile ? 14 : 14 * scaleFactor, fontWeight: FontWeight.w500))),
                            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: const Color(0xffE673B2), borderRadius: BorderRadius.circular(8)), child: Text(daysLeft, style: GoogleFonts.montserrat(color: Colors.white, fontSize: 11 * scaleFactor, fontWeight: FontWeight.bold))),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SingleChildScrollView(scrollDirection: Axis.horizontal, child: _buildNavbarRow(scaleFactor, isMobile)),
                            const Divider(thickness: 3, height: 0, color: Color(0xffF799BB)),
                          ],
                        ),
                      ),
                      Expanded(child: Padding(padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 10), child: _buildContent(project_index))),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNavbarRow(double scaleFactor, bool isMobile) {
    return Row(
      children: _visibleNavItems.map((item) {
        bool isActive = project_index == item['index'];
        return GestureDetector(
          onTap: () => setState(() => project_index = item['index']),
          child: Container(
            width: 210 * scaleFactor,
            padding: EdgeInsets.symmetric(vertical: 8 * scaleFactor),
            decoration: BoxDecoration(color: isActive ? const Color(0xffF799BB) : Colors.transparent, borderRadius: const BorderRadius.vertical(top: Radius.circular(6))),
            child: Text(item['title'], style: GoogleFonts.montserrat(fontSize: isMobile ? 12 : 14 * scaleFactor, fontWeight: FontWeight.w500, color: isActive ? Colors.white : Colors.black), textAlign: TextAlign.center),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPopupMenu(double scale, bool isMobile, Map<String, dynamic> projectData) {
    final effectiveScale = isMobile ? 1.0 : scale;
    return PopupMenuButton<menuMore>(
      offset: const Offset(0, 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      icon: FaIcon(FontAwesomeIcons.ellipsis, size: 24 * effectiveScale),
      color: Colors.white,
      itemBuilder: (context) => [
        PopupMenuItem(value: menuMore.edit_detail, child: Row(children: [const Icon(Icons.edit, size: 16), const SizedBox(width: 10), Text("Edit Project Details", style: GoogleFonts.montserrat(fontSize: 12))])),
        PopupMenuItem(value: menuMore.delete, padding: EdgeInsets.zero, child: Container(color: const Color(0xffDB6978), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), child: Row(children: [const Icon(Icons.delete, size: 16, color: Colors.white), const SizedBox(width: 10), Text("Delete Project", style: GoogleFonts.montserrat(fontSize: 12, color: Colors.white))]))),
      ],
      onSelected: (val) {
        if (val == menuMore.edit_detail) {
          showDialog(context: context, builder: (c) => EditProjectDialog(scale: scale, isMobile: isMobile, projectData: projectData, onSave: _updateProject));
        } else {
          showDialog(context: context, builder: (c) => DeleteProjectDialog(scale: scale, isMobile: isMobile, projectName: projectData['project_name'], onConfirm: _deleteProject));
        }
      },
    );
  }
}



class EditProjectDialog extends StatefulWidget {
  final double scale;
  final bool isMobile;
  final Map<String, dynamic> projectData;
  final Function(Map<String, dynamic>) onSave;

  const EditProjectDialog({super.key, required this.scale, required this.isMobile, required this.projectData, required this.onSave});

  @override
  State<EditProjectDialog> createState() => _EditProjectDialogState();
}

class _EditProjectDialogState extends State<EditProjectDialog> {
  late TextEditingController _projectNameCtrl;
  late TextEditingController _groomNameCtrl;
  late TextEditingController _brideNameCtrl;
  late PhoneController _phoneCtrl;
  DateTime? _eventDate;
  String _selectedStatus = 'on_going';

  List<Map<String, dynamic>> _availableClients = [];
  String? _selectedClientId;
  bool _isLoadingClients = true;

  @override
  void initState() {
    super.initState();
    final data = widget.projectData;
    _projectNameCtrl = TextEditingController(text: data['project_name']);
    _groomNameCtrl = TextEditingController(text: data['groom_name'] ?? '');
    _brideNameCtrl = TextEditingController(text: data['bride_name'] ?? '');
    _selectedClientId = data['linked_client_id'];
    _phoneCtrl = PhoneController(initialValue: PhoneNumber(isoCode: IsoCode.ID, nsn: data['client_phone'] ?? ''));
    if (data['event_date'] != null) _eventDate = DateTime.parse(data['event_date']);
    _selectedStatus = data['status'] ?? 'on_going';
    _fetchAvailableClients();
  }

  Future<void> _fetchAvailableClients() async {
    try {
      final managerId = await getActiveManagerId();
      final clients = await Supabase.instance.client.from('profiles').select('id, full_name, email').eq('role', 'CLIENT').eq('manager_id', managerId);
      final projects = await Supabase.instance.client.from('projects').select('linked_client_id').eq('owner_id', managerId);
      final usedClientIds = projects.map((p) => p['linked_client_id']).toList();

      if (mounted) {
        setState(() {
          _availableClients = (clients as List).where((c) => !usedClientIds.contains(c['id']) || c['id'] == widget.projectData['linked_client_id']).toList().cast<Map<String, dynamic>>();
          _isLoadingClients = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingClients = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveScale = widget.isMobile ? 1.0 : widget.scale;
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: EdgeInsets.all(24 * effectiveScale),
        width: widget.isMobile ? double.infinity : 600 * widget.scale,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: _isLoadingClients 
          ? const Center(child: CircularProgressIndicator(color: Color(0xffE673B2)))
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(child: Text('Edit Project Details', style: GoogleFonts.montserrat(fontSize: 16 * effectiveScale, fontWeight: FontWeight.w600))),
                  const SizedBox(height: 30),
                  _buildLabel('PROJECT NAME', effectiveScale),
                  _buildInput(_projectNameCtrl, 'Project Name', effectiveScale),
                  const SizedBox(height: 20),
                  Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_buildLabel('GROOM NAME', effectiveScale), _buildInput(_groomNameCtrl, 'Groom', effectiveScale)])),
                    const SizedBox(width: 20),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_buildLabel('BRIDE NAME', effectiveScale), _buildInput(_brideNameCtrl, 'Bride', effectiveScale)])),
                  ]),
                  const SizedBox(height: 20),
                  _buildLabel('EVENT DATE', effectiveScale),
                  DateTimeFormField(initialValue: _eventDate, decoration: _inputDecoration(effectiveScale, icon: Icons.calendar_month_rounded), mode: DateTimeFieldPickerMode.date, onChanged: (dt) => _eventDate = dt, dateFormat: DateFormat('dd MMMM yyyy')),
                  const SizedBox(height: 20),
                  _buildLabel('CLIENT ACCOUNT (EMAIL)', effectiveScale),
                  DropdownButtonFormField<String>(
                    value: _selectedClientId,
                    decoration: _inputDecoration(effectiveScale, hint: "Select Client Email"),
                    items: _availableClients.map((c) => DropdownMenuItem(value: c['id'] as String, child: Text(c['email'] ?? 'No Email'))).toList(),
                    onChanged: (v) => setState(() => _selectedClientId = v),
                  ),
                  const SizedBox(height: 20),
                  _buildLabel('CLIENT PHONE', effectiveScale),
                  Container(decoration: BoxDecoration(color: const Color(0xffEFE8F3), borderRadius: BorderRadius.circular(8)), child: PhoneFormField(controller: _phoneCtrl, countrySelectorNavigator: const CountrySelectorNavigator.dialog(), decoration: const InputDecoration(border: InputBorder.none, contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14)))),
                  const SizedBox(height: 20),
                  Row(children: [
                    Expanded(child: _buildStatusRadio('On-Going', 'on_going', effectiveScale)),
                    Expanded(child: _buildStatusRadio('Done', 'completed', effectiveScale)),
                    Expanded(child: _buildStatusRadio('Canceled', 'cancelled', effectiveScale)),
                  ]),
                  const SizedBox(height: 30),
                  Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    ElevatedButton(onPressed: () => Navigator.pop(context), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xffD5D4DF), padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5))), child: Text('CANCEL', style: GoogleFonts.montserrat(color: const Color(0xff5E5757), fontWeight: FontWeight.bold))),
                    const SizedBox(width: 10),
                    ElevatedButton(onPressed: () {
                      final selectedClient = _availableClients.firstWhere((c) => c['id'] == _selectedClientId);
                      widget.onSave({
                        'project_name': _projectNameCtrl.text,
                        'groom_name': _groomNameCtrl.text,
                        'bride_name': _brideNameCtrl.text,
                        'client_name': "${_groomNameCtrl.text} & ${_brideNameCtrl.text}",
                        'client_email': selectedClient['email'],
                        'linked_client_id': _selectedClientId,
                        'client_phone': _phoneCtrl.value?.nsn ?? '',
                        'event_date': _eventDate?.toIso8601String(),
                        'status': _selectedStatus,
                      });
                      Navigator.pop(context);
                    }, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xffE673B2), padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5))), child: Text('SAVE CHANGES', style: GoogleFonts.montserrat(color: Colors.white, fontWeight: FontWeight.bold))),
                  ]),
                ],
              ),
            ),
      ),
    );
  }

  Widget _buildStatusRadio(String label, String val, double scale) {
    return RadioListTile<String>(value: val, groupValue: _selectedStatus, activeColor: const Color(0xffE673B2), title: Text(label, style: GoogleFonts.montserrat(fontSize: 12 * scale)), onChanged: (v) => setState(() => _selectedStatus = v!));
  }

  Widget _buildLabel(String text, double scale) => Padding(padding: const EdgeInsets.only(bottom: 5), child: Text(text, style: GoogleFonts.montserrat(fontSize: 12 * scale, fontWeight: FontWeight.w600)));

  Widget _buildInput(TextEditingController c, String h, double s) => TextFormField(controller: c, decoration: _inputDecoration(s, hint: h));

  InputDecoration _inputDecoration(double scale, {String? hint, IconData? icon}) {
    return InputDecoration(hintText: hint, filled: true, fillColor: const Color(0xffEFE8F3), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14), border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none), suffixIcon: icon != null ? Icon(icon, color: const Color(0xffE673B2)) : null);
  }
}

class DeleteProjectDialog extends StatelessWidget {
  final double scale;
  final bool isMobile;
  final String projectName;
  final VoidCallback onConfirm;
  const DeleteProjectDialog({super.key, required this.scale, required this.isMobile, required this.projectName, required this.onConfirm});

  @override
  Widget build(BuildContext context) {
    final effectiveScale = isMobile ? 1.0 : scale;
    return AlertDialog(
      title: Text("Delete Project?", style: GoogleFonts.montserrat(fontWeight: FontWeight.bold)),
      content: Text("Are you sure you want to delete $projectName?"),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCEL")),
        ElevatedButton(onPressed: () { Navigator.pop(context); onConfirm(); }, style: ElevatedButton.styleFrom(backgroundColor: Colors.red), child: const Text("DELETE", style: TextStyle(color: Colors.white))),
      ],
    );
  }
}