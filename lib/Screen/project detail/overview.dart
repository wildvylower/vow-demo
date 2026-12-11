import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/services.dart';
import 'package:vow_web/widgets/add_team_to_project_dialog.dart';

class Overview extends StatefulWidget {
  final String? projectId;
  const Overview({super.key, this.projectId});

  @override
  State<Overview> createState() => _OverviewState();
}

class _OverviewState extends State<Overview> {
  final supabase = Supabase.instance.client;
  String _userRole = 'TIM_INTERNAL_WO';
  late Stream<List<Map<String, dynamic>>> _projectStream;

  @override
  void initState() {
    super.initState();
    _fetchUserRole();
    _initProjectStream();
  }

  void _initProjectStream() {
    _projectStream = supabase
        .from('projects')
        .stream(primaryKey: ['id'])
        .eq('id', widget.projectId ?? '');
  }

  Future<void> _refreshProjectData() async {
    if (mounted) {
      setState(() {
        _initProjectStream();
      });
    }
    _initProjectStream();
  }

 

  Future<void> _fetchUserRole() async {
    final user = supabase.auth.currentUser;
    if (user != null) {
      final data =
          await supabase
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

  Future<List<Map<String, dynamic>>> _fetchActiveTeam(String projectId) async {
    try {
      final response = await supabase
          .from('project_members')
          .select('team_members(name, role, photo_url)')
          .eq('project_id', projectId);

      List<Map<String, dynamic>> teamList = [];

      for (var item in response) {
        final memberData = item['team_members'];
        if (memberData != null) {
          teamList.add({
            'name': memberData['name'],
            'role': memberData['role'] ?? 'Staff',
            'photo_url': memberData['photo_url'],
          });
        }
      }

      teamList.sort(
        (a, b) => (a['name'] as String).compareTo(b['name'] as String),
      );

      return teamList;
    } catch (e) {
      debugPrint('Error fetching team: $e');
      return [];
    }
  }

  Widget _legendItem(Color color, String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final bool canEdit = _userRole == 'MANAJEMEN_WO';

    if (widget.projectId == null) {
      return const Center(child: Text("No project selected"));
    }

    return StreamBuilder(
      stream: _projectStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        if (snapshot.data!.isEmpty)
          return const Center(child: Text("Data not found"));

        final project = snapshot.data!.first;

        return LayoutBuilder(
          builder: (context, constraints) {
            final availableWidth = constraints.maxWidth;
            final scaleFactor =
                isMobile ? 1.0 : (availableWidth / 1200).clamp(0.75, 1.0);

            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IntrinsicHeight(
                    child: ResponsiveRowColumn(
                      layout:
                          isMobile
                              ? ResponsiveRowColumnType.COLUMN
                              : ResponsiveRowColumnType.ROW,
                      rowCrossAxisAlignment: CrossAxisAlignment.start,
                      columnSpacing: 10,
                      rowSpacing: 20,
                      children: [
                        ResponsiveRowColumnItem(
                          rowFlex: 1,
                          child: _buildCard(
                            title: 'Event Details',
                            scaleFactor: scaleFactor,
                            isMobile: isMobile,
                            onEdit:
                                canEdit
                                    ? () => showDialog(
                                      context: context,
                                      builder:
                                          (_) => editEvent(
                                            projectData: project,
                                            scale: scaleFactor,
                                            isMobile: isMobile,
                                            onSaveSuccess: _refreshProjectData,
                                          ),
                                    )
                                    : null,
                            content: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildInfoRow(
                                  "Ceremony",
                                  "${project['ceremony_venue'] ?? '-'} \n${project['ceremony_time'] ?? '-'}",
                                  scaleFactor,
                                ),
                                const SizedBox(height: 10),
                                _buildInfoRow(
                                  "Reception",
                                  "${project['reception_venue'] ?? '-'} \n${project['reception_time'] ?? '-'}",
                                  scaleFactor,
                                ),
                              ],
                            ),
                          ),
                        ),
                        ResponsiveRowColumnItem(
                          rowFlex: 1,
                          child: _buildCard(
                            title: 'Client Information',
                            scaleFactor: scaleFactor,
                            isMobile: isMobile,
                            onEdit:
                                canEdit
                                    ? () => showDialog(
                                      context: context,
                                      builder:
                                          (_) => clientInfo(
                                            projectData: project,
                                            scale: scaleFactor,
                                            isMobile: isMobile,
                                            onSaveSuccess: _refreshProjectData,
                                          ),
                                    )
                                    : null,
                            content: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildInfoRow(
                                  "Groom",
                                  "${project['groom_name'] ?? '-'} \nParents: ${project['groom_parents'] ?? '-'}",
                                  scaleFactor,
                                ),
                                const SizedBox(height: 10),
                                _buildInfoRow(
                                  "Bride",
                                  "${project['bride_name'] ?? '-'} \nParents: ${project['bride_parents'] ?? '-'}",
                                  scaleFactor,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  IntrinsicHeight(
                    child: ResponsiveRowColumn(
                      layout:
                          isMobile
                              ? ResponsiveRowColumnType.COLUMN
                              : ResponsiveRowColumnType.ROW,
                      rowCrossAxisAlignment: CrossAxisAlignment.start,
                      columnSpacing: 10,
                      rowSpacing: 20,
                      children: [
                        ResponsiveRowColumnItem(
                          rowFlex: 1,
                          child: _buildCard(
                            title: 'Progress Summary',
                            scaleFactor: scaleFactor,
                            isMobile: isMobile,
                            content: StreamBuilder(
                              stream: supabase
                                  .from('tasks')
                                  .stream(primaryKey: ['id'])
                                  .eq('project_id', widget.projectId!),
                              builder: (context, taskSnapshot) {
                                if (taskSnapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return const SizedBox(
                                    height: 250,
                                    child: Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  );
                                }

                                final tasks = taskSnapshot.data ?? [];
                                int total = tasks.length;
                                int completed = 0;
                                int progress = 0;
                                int todo = 0;

                                for (var t in tasks) {
                                  String status = (t['status'] ?? '')
                                      .toString()
                                      .toLowerCase()
                                      .trim()
                                      .replaceAll(' ', '_');
                                  if (status == 'completed' || status == 'done')
                                    completed++;
                                  else if (status == 'in_progress' ||
                                      status == 'ongoing')
                                    progress++;
                                  else
                                    todo++;
                                }

                                double completedPercent =
                                    total == 0 ? 0 : (completed / total) * 100;
                                double onProgressPercent =
                                    total == 0 ? 0 : (progress / total) * 100;
                                double todoPercent =
                                    total == 0 ? 100 : (todo / total) * 100;

                                return Column(
                                  children: [
                                    SizedBox(
                                      height: 200,
                                      child:
                                          total == 0
                                              ? Center(
                                                child: Text(
                                                  "No Data",
                                                  style: TextStyle(
                                                    color: Colors.grey,
                                                    fontSize: 12 * scaleFactor,
                                                  ),
                                                ),
                                              )
                                              : PieChart(
                                                PieChartData(
                                                  sectionsSpace: 0,
                                                  centerSpaceRadius: 40,
                                                  sections: [
                                                    PieChartSectionData(
                                                      color: const Color(
                                                        0xffE673B2,
                                                      ),
                                                      value:
                                                          total == 0
                                                              ? 0
                                                              : completedPercent,
                                                      title:
                                                          "${completedPercent.toStringAsFixed(0)}%",
                                                      titleStyle:
                                                          const TextStyle(
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color: Colors.white,
                                                          ),
                                                      radius: 45,
                                                    ),
                                                    PieChartSectionData(
                                                      color: const Color(
                                                        0xffAF9FC1,
                                                      ),
                                                      value:
                                                          total == 0
                                                              ? 0
                                                              : onProgressPercent,
                                                      title:
                                                          "${onProgressPercent.toStringAsFixed(0)}%",
                                                      titleStyle:
                                                          const TextStyle(
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color: Colors.white,
                                                          ),
                                                      radius: 45,
                                                    ),
                                                    PieChartSectionData(
                                                      color: const Color(
                                                        0xffDDC1C1,
                                                      ),
                                                      value:
                                                          total == 0
                                                              ? 1
                                                              : todoPercent,
                                                      title:
                                                          "${todoPercent.toStringAsFixed(0)}%",
                                                      titleStyle:
                                                          const TextStyle(
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color: Colors.white,
                                                          ),
                                                      radius: 45,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                    ),
                                    const SizedBox(height: 20),
                                    Wrap(
                                      spacing: 16,
                                      runSpacing: 10,
                                      alignment: WrapAlignment.center,
                                      children: [
                                        _legendItem(
                                          const Color(0xffE673B2),
                                          "Completed",
                                          "$completed",
                                        ),
                                        _legendItem(
                                          const Color(0xffAF9FC1),
                                          "On Progress",
                                          "$progress",
                                        ),
                                        _legendItem(
                                          const Color(0xffDDC1C1),
                                          "To Do",
                                          "$todo",
                                        ),
                                      ],
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),

                        ResponsiveRowColumnItem(
                          rowFlex: 1,
                          child: _buildCard(
                            title: 'Payment Status',
                            scaleFactor: scaleFactor,
                            isMobile: isMobile,
                            onEdit:
                                canEdit
                                    ? () => showDialog(
                                      context: context,
                                      builder:
                                          (_) => EditPaymentDialog(
                                            projectData: project,
                                            scale: scaleFactor,
                                            isMobile: isMobile,
                                            onSaveSuccess: _refreshProjectData,
                                          ),
                                    )
                                    : null,
                            content: Builder(
                              builder: (context) {
                                double totalPayment =
                                    (project['total_payment'] ?? 0).toDouble();
                                double paidAmount =
                                    (project['paid_amount'] ?? 0).toDouble();
                                String status =
                                    project['payment_status'] ?? 'unpaid';

                                double percentage =
                                    totalPayment == 0
                                        ? 0
                                        : (paidAmount / totalPayment).clamp(
                                          0.0,
                                          1.0,
                                        );

                                String statusLabel =
                                    "${(percentage * 100).toStringAsFixed(0)}% Paid";
                                Color statusColor = const Color(0xffF799BB);

                                if (status == 'paid' || percentage >= 1.0) {
                                  statusLabel = "Fully Paid";
                                  statusColor = const Color(0xff68B3A2);
                                  percentage = 1.0;
                                } else if (paidAmount > 0) {
                                  statusLabel = "Partially Paid";
                                  statusColor = const Color(0xffE673B2);
                                }

                                final formatter = NumberFormat.currency(
                                  locale: 'id_ID',
                                  symbol: 'Rp ',
                                  decimalDigits: 0,
                                );

                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 40,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "${formatter.format(paidAmount)} / ${formatter.format(totalPayment)}",
                                        style: GoogleFonts.montserrat(
                                          fontSize: 18 * scaleFactor,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black87,
                                        ),
                                      ),
                                      const SizedBox(height: 15),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: LinearProgressIndicator(
                                          value: percentage,
                                          minHeight: 15,
                                          backgroundColor: Colors.grey[200],
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                statusColor,
                                              ),
                                        ),
                                      ),
                                      const SizedBox(height: 15),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: statusColor.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        child: Text(
                                          statusLabel,
                                          style: GoogleFonts.montserrat(
                                            color: statusColor,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12 * scaleFactor,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      if (totalPayment > 0 &&
                                          paidAmount < totalPayment)
                                        Text(
                                          "Remaining: ${formatter.format(totalPayment - paidAmount)}",
                                          style: GoogleFonts.montserrat(
                                            fontSize: 12 * scaleFactor,
                                            color: Colors.grey,
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  _buildLatestActivitySection(
                    widget.projectId!,
                    isMobile,
                    scaleFactor,
                  ),

                  const SizedBox(height: 20),

                  _buildActiveTeamSection(
                    widget.projectId!,
                    isMobile,
                    scaleFactor,
                    canEdit,
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }


  Widget _buildLatestActivitySection(
    String projectId,
    bool isMobile,
    double scale,
  ) {
    return StreamBuilder(
      stream: supabase
          .from('tasks')
          .stream(primaryKey: ['id'])
          .eq('project_id', projectId)
          .order('updated_at')
          .limit(5),
      builder: (context, snapshot) {
        List<Widget> activityWidgets = [];
        if (snapshot.hasData && snapshot.data!.isNotEmpty) {
          final tasks = snapshot.data!;
          tasks.sort(
            (a, b) => (b['updated_at'] ?? '').compareTo(a['updated_at'] ?? ''),
          );
          for (var task in tasks) {
            final dateStr =
                task['updated_at'] != null
                    ? DateFormat(
                      'dd MMM HH:mm',
                    ).format(DateTime.parse(task['updated_at']))
                    : '-';

            String rawStatus = (task['status'] ?? '').toString();
            String displayStatus;

            if (rawStatus.toLowerCase() == 'todo') {
              displayStatus = 'TO DO';
            } else {
              displayStatus = rawStatus.replaceAll('_', ' ').toUpperCase();
            }

            activityWidgets.add(
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Text(
                  "• Task ${task['title']} status is updated to $displayStatus ($dateStr)",
                  style: TextStyle(fontSize: 14 * scale, color: Colors.black87),
                ),
              ),
            );
          }
        } else {
          activityWidgets.add(
            Text(
              "No recent activity.",
              style: TextStyle(color: Colors.grey, fontSize: 14 * scale),
            ),
          );
        }
        return _buildCard(
          title: "Latest Activity",
          scaleFactor: scale,
          isMobile: isMobile,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: activityWidgets,
          ),
        );
      },
    );
  }

  Widget _buildActiveTeamSection(
    String projectId,
    bool isMobile,
    double scale,
    bool canEdit,
  ) {
    return StreamBuilder(
      stream: supabase
          .from('project_members')
          .stream(primaryKey: ['id'])
          .eq('project_id', projectId),
      builder: (context, snapshot) {
        return FutureBuilder<List<Map<String, dynamic>>>(
          future: _fetchActiveTeam(projectId),
          builder: (context, teamSnapshot) {
            final teamMembers = teamSnapshot.data ?? [];

            return _buildCard(
              title: "Active Team",
              scaleFactor: scale,
              isMobile: isMobile,
              extraAction:
                  canEdit
                      ? IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        tooltip: "Add Team Member",
                        onPressed: () async {
                          await showDialog(
                            context: context,
                            builder:
                                (_) => AddTeamToProjectDialog(
                                  projectId: projectId,
                                ),
                          );
                          setState(() {});
                        },
                      )
                      : null,
              content:
                  (teamSnapshot.connectionState == ConnectionState.waiting &&
                          !teamSnapshot.hasData)
                      ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(10),
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                      : teamMembers.isEmpty
                      ? Text(
                        "- No team members yet -",
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 14 * scale,
                        ),
                      )
                      : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children:
                            teamMembers.map((member) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4.0,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "• ",
                                      style: TextStyle(
                                        fontSize: 16 * scale,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xff2B3674),
                                      ),
                                    ),
                                    Expanded(
                                      child: RichText(
                                        text: TextSpan(
                                          children: [
                                            TextSpan(
                                              text: "${member['name']} ",
                                              style: TextStyle(
                                                fontSize: 14 * scale,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.black87,
                                                fontFamily:
                                                    GoogleFonts.montserrat()
                                                        .fontFamily,
                                              ),
                                            ),
                                            TextSpan(
                                              text: "(${member['role']})",
                                              style: TextStyle(
                                                fontSize: 12 * scale,
                                                color: Colors.grey,
                                                fontFamily:
                                                    GoogleFonts.montserrat()
                                                        .fontFamily,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                      ),
            );
          },
        );
      },
    );
  }

  Widget _buildCard({
    required String title,
    required double scaleFactor,
    required bool isMobile,
    required Widget content,
    VoidCallback? onEdit,
    Widget? extraAction,
  }) {
    return Container(
      padding: EdgeInsets.all(20 * scaleFactor),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xffA0A0A0), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16 * scaleFactor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                children: [
                  if (extraAction != null) extraAction,
                  if (onEdit != null)
                    IconButton(
                      tooltip: "Edit $title",
                      icon: const Icon(
                        Icons.edit,
                        size: 18,
                        color: Colors.grey,
                      ),
                      onPressed: onEdit,
                    ),
                ],
              ),
            ],
          ),
          const Divider(height: 20, color: Colors.grey),
          content,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, double scale) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.grey,
            fontSize: 12 * scale,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(fontSize: 14 * scale, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}

class EditPaymentDialog extends StatefulWidget {
  final Map<String, dynamic> projectData;
  final double scale;
  final bool isMobile;
  final VoidCallback? onSaveSuccess;

  const EditPaymentDialog({
    super.key,
    required this.projectData,
    required this.scale,
    required this.isMobile,
    this.onSaveSuccess,
  });

  @override
  State<EditPaymentDialog> createState() => _EditPaymentDialogState();
}

class _EditPaymentDialogState extends State<EditPaymentDialog> {
  late TextEditingController _totalCtrl;
  late TextEditingController _paidCtrl;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _totalCtrl = TextEditingController(
      text: (widget.projectData['total_payment'] ?? 0).toInt().toString(),
    );
    _paidCtrl = TextEditingController(
      text: (widget.projectData['paid_amount'] ?? 0).toInt().toString(),
    );
  }

  Future<void> _save(bool markFullyPaid) async {
    setState(() => _isLoading = true);
    try {
      double total =
          double.tryParse(_totalCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
          0;
      double paid =
          double.tryParse(_paidCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
          0;

      String status = 'partial';

      if (markFullyPaid) {
        paid = total;
        status = 'paid';
      } else {
        if (paid >= total && total > 0)
          status = 'paid';
        else if (paid == 0)
          status = 'unpaid';
      }

      await Supabase.instance.client
          .from('projects')
          .update({
            'total_payment': total,
            'paid_amount': paid,
            'payment_status': status,
          })
          .eq('id', widget.projectData['id']);

      await Future.delayed(const Duration(milliseconds: 300));

      if (mounted) {
        widget.onSaveSuccess?.call();
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Payment updated successfully!"),
            duration: Duration(seconds: 1),
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveScale = widget.isMobile ? 1.0 : widget.scale;

    return Dialog(
      insetPadding:
          widget.isMobile
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: Container(
        padding: EdgeInsets.all(20 * effectiveScale),
        width: widget.isMobile ? double.infinity : 500 * widget.scale,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: _labelText('Update Payment', effectiveScale)),
              SizedBox(height: 30),

              _labelText('TOTAL BILL (Rp)', effectiveScale),
              SizedBox(height: 5),
              _inputText(_totalCtrl, 'Enter total amount', effectiveScale),

              SizedBox(height: 20),

              _labelText('PAID AMOUNT (Rp)', effectiveScale),
              SizedBox(height: 5),
              _inputText(_paidCtrl, 'Enter paid amount', effectiveScale),

              SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _isLoading ? null : () => _save(true),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.green),
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.check_circle, color: Colors.green),
                      const SizedBox(width: 8),
                      Text(
                        "MARK AS FULLY PAID",
                        style: GoogleFonts.montserrat(
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xffD5D4DF),
                      padding: EdgeInsets.symmetric(
                        vertical: 20 * effectiveScale,
                        horizontal: 16 * effectiveScale,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    child: Text(
                      'CANCEL',
                      style: TextStyle(
                        fontSize: 12 * effectiveScale,
                        color: Color(0xff5E5757),
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _isLoading ? null : () => _save(false),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xffE673B2),
                      padding: EdgeInsets.symmetric(
                        vertical: 20 * effectiveScale,
                        horizontal: 16 * effectiveScale,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    child: Text(
                      'SAVE CHANGES',
                      style: TextStyle(
                        fontSize: 12 * effectiveScale,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _labelText(String text, double scale) {
    return Text(
      text,
      style: TextStyle(fontSize: 14 * scale, color: Colors.black),
    );
  }

  Widget _inputText(
    TextEditingController controller,
    String hintText,
    double scale,
  ) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.grey, fontSize: 14 * scale),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        filled: true,
        fillColor: Color(0xffEFE8F3),
      ),
    );
  }
}

class editEvent extends StatefulWidget {
  final Map<String, dynamic> projectData;
  final double scale;
  final bool isMobile;
  final VoidCallback? onSaveSuccess;

  const editEvent({
    super.key,
    required this.projectData,
    required this.scale,
    required this.isMobile,
    this.onSaveSuccess,
  });

  @override
  State<editEvent> createState() => _editEventState();
}

class _editEventState extends State<editEvent> {
  final _ceremonyVenue = TextEditingController();
  final _ceremonyTime = TextEditingController();
  final _receptionVenue = TextEditingController();
  final _receptionTime = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _ceremonyVenue.text =
        widget.projectData['ceremony_venue'] ??
        widget.projectData['venue_location'] ??
        '';
    _ceremonyTime.text = widget.projectData['ceremony_time'] ?? '';
    _receptionVenue.text = widget.projectData['reception_venue'] ?? '';
    _receptionTime.text = widget.projectData['reception_time'] ?? '';
  }

  Future<void> _save() async {
    setState(() => _isLoading = true);
    try {
      await Supabase.instance.client
          .from('projects')
          .update({
            'ceremony_venue': _ceremonyVenue.text,
            'ceremony_time': _ceremonyTime.text,
            'reception_venue': _receptionVenue.text,
            'reception_time': _receptionTime.text,
          })
          .eq('id', widget.projectData['id']);

      await Future.delayed(const Duration(milliseconds: 300));

      if (mounted) {
        widget.onSaveSuccess?.call();
        Navigator.pop(context, true);
      }
      await Future.delayed(const Duration(milliseconds: 300));

      if (mounted) {
        widget.onSaveSuccess?.call();
        Navigator.pop(context, true);
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveScale = widget.isMobile ? 1.0 : widget.scale;

    return Dialog(
      insetPadding:
          widget.isMobile
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: Container(
        padding: EdgeInsets.all(20 * effectiveScale),
        width: widget.isMobile ? double.infinity : 600 * widget.scale,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: _labelText('Edit Project Details', effectiveScale)),
              SizedBox(height: 30),
              _labelText('HOLY MATRIMONY / AKAD', effectiveScale),
              SizedBox(height: 5),
              _inputText(_ceremonyVenue, 'Venue', effectiveScale),
              SizedBox(height: 10),
              _inputText(
                _ceremonyTime,
                'Time (e.g. 08:00 - 10:00)',
                effectiveScale,
              ),
              SizedBox(height: 20),
              _labelText('RECEPTION', effectiveScale),
              SizedBox(height: 5),
              _inputText(_receptionVenue, 'Venue', effectiveScale),
              SizedBox(height: 10),
              _inputText(
                _receptionTime,
                'Time (e.g. 11:00 - 13:00)',
                effectiveScale,
              ),
              SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xffD5D4DF),
                      padding: EdgeInsets.symmetric(
                        vertical: 20 * effectiveScale,
                        horizontal: 16 * effectiveScale,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    child: Text(
                      'CANCEL',
                      style: TextStyle(
                        fontSize: 12 * effectiveScale,
                        color: Color(0xff5E5757),
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xffE673B2),
                      padding: EdgeInsets.symmetric(
                        vertical: 20 * effectiveScale,
                        horizontal: 16 * effectiveScale,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    child: Text(
                      'SAVE CHANGES',
                      style: TextStyle(
                        fontSize: 12 * effectiveScale,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _labelText(String text, double scale) {
    return Text(
      text,
      style: TextStyle(fontSize: 14 * scale, color: Colors.black),
    );
  }

  Widget _inputText(
    TextEditingController controller,
    String hintText,
    double scale,
  ) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.grey, fontSize: 14 * scale),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        filled: true,
        fillColor: Color(0xffEFE8F3),
      ),
    );
  }
}

class clientInfo extends StatefulWidget {
  final Map<String, dynamic> projectData;
  final double scale;
  final bool isMobile;
  final VoidCallback? onSaveSuccess;

  const clientInfo({
    super.key,
    required this.projectData,
    required this.scale,
    required this.isMobile,
    this.onSaveSuccess,
  });

  @override
  State<clientInfo> createState() => _clientInfoState();
}

class _clientInfoState extends State<clientInfo> {
  final _groomName = TextEditingController();
  final _brideName = TextEditingController();
  final _groomParents = TextEditingController();
  final _brideParents = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _groomName.text = widget.projectData['groom_name'] ?? '';
    _brideName.text = widget.projectData['bride_name'] ?? '';
    _groomParents.text = widget.projectData['groom_parents'] ?? '';
    _brideParents.text = widget.projectData['bride_parents'] ?? '';
  }

  Future<void> _save() async {
    setState(() => _isLoading = true);
    try {
      await Supabase.instance.client
          .from('projects')
          .update({
            'groom_name': _groomName.text,
            'bride_name': _brideName.text,
            'groom_parents': _groomParents.text,
            'bride_parents': _brideParents.text,
          })
          .eq('id', widget.projectData['id']);
      
      await Future.delayed(const Duration(milliseconds: 300));
      
      if (mounted) {
        widget.onSaveSuccess?.call();
        Navigator.pop(context, true);
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveScale = widget.isMobile ? 1.0 : widget.scale;

    return Dialog(
      insetPadding:
          widget.isMobile
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: Container(
        padding: EdgeInsets.all(20 * effectiveScale),
        width: widget.isMobile ? double.infinity : 600 * widget.scale,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: _labelText('Edit Client Information', effectiveScale),
              ),
              SizedBox(height: 30),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _labelText('Groom Name', effectiveScale),
                        _inputText(_groomName, 'Groom Name', effectiveScale),
                      ],
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _labelText('Bride Name', effectiveScale),
                        _inputText(_brideName, 'Bride Name', effectiveScale),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 30),
              _labelText('GROOM PARENTS', effectiveScale),
              SizedBox(height: 5),
              _inputText(_groomParents, 'Groom Parents', effectiveScale),
              SizedBox(height: 30),
              _labelText('BRIDE PARENTS', effectiveScale),
              SizedBox(height: 5),
              _inputText(_brideParents, 'Bride Parents', effectiveScale),
              SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xffD5D4DF),
                      padding: EdgeInsets.symmetric(
                        vertical: 20 * effectiveScale,
                        horizontal: 16 * effectiveScale,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    child: Text(
                      'CANCEL',
                      style: TextStyle(
                        fontSize: 12 * effectiveScale,
                        color: Color(0xff5E5757),
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xffE673B2),
                      padding: EdgeInsets.symmetric(
                        vertical: 20 * effectiveScale,
                        horizontal: 16 * effectiveScale,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    child: Text(
                      'SAVE CHANGES',
                      style: TextStyle(
                        fontSize: 12 * effectiveScale,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _labelText(String text, double scale) {
    return Text(
      text,
      style: TextStyle(fontSize: 14 * scale, color: Colors.black),
    );
  }

  Widget _inputText(
    TextEditingController controller,
    String hintText,
    double scale,
  ) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.grey, fontSize: 14 * scale),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        filled: true,
        fillColor: Color(0xffEFE8F3),
      ),
    );
  }
}
