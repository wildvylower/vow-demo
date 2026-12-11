import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vow_web/main.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:responsive_framework/responsive_framework.dart';

class AddTeamToProjectDialog extends StatefulWidget {
  final String projectId;
  const AddTeamToProjectDialog({super.key, required this.projectId});

  @override
  State<AddTeamToProjectDialog> createState() => _AddTeamToProjectDialogState();
}

class _AddTeamToProjectDialogState extends State<AddTeamToProjectDialog> {
  String? selectedMemberId;
  List<Map<String, dynamic>> allTeamMembers = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchTeam();
  }

  Future<void> _fetchTeam() async {
    final managerId = await getActiveManagerId();
    if (managerId.isEmpty) {
      setState(() => isLoading = false);
      return;
    }

    final allStaffRes = await Supabase.instance.client
        .from('team_members')
        .select('id, name')
        .eq('manager_id', managerId)
        .eq('status', 'Active')
        .order('name');

    final existingRes = await Supabase.instance.client
        .from('project_members')
        .select('member_id')
        .eq('project_id', widget.projectId);

    final existingMemberIds =
        (existingRes as List).map((e) => e['member_id']).toSet();

    final availableStaff =
        (allStaffRes as List<Map<String, dynamic>>)
            .where((staff) => !existingMemberIds.contains(staff['id']))
            .toList();

    if (mounted) {
      setState(() {
        allTeamMembers = availableStaff;
        isLoading = false;
      });
    }
  }

  Future<void> _save() async {
    if (selectedMemberId == null) return;
    try {
      await Supabase.instance.client.from('project_members').insert({
        'project_id': widget.projectId,
        'member_id': selectedMemberId,
      });

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint("Error adding team: $e");
      if (mounted) Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return LayoutBuilder(
      builder: (context, constraints) {
        final scale =
            isMobile ? 1.0 : (constraints.maxWidth / 1200).clamp(0.75, 1.0);
        final effectiveScale = isMobile ? 1.0 : scale;

        return Dialog(
          insetPadding:
              isMobile
                  ? EdgeInsets.zero
                  : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          backgroundColor: Colors.transparent,
          child: Container(
            padding: EdgeInsets.all(24 * effectiveScale),
            width: isMobile ? double.infinity : 400 * scale,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Text(
                    "Add Team Member",
                    style: GoogleFonts.montserrat(
                      fontSize: 16 * effectiveScale,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                ),
                SizedBox(height: 30),

                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text(
                    "SELECT STAFF",
                    style: GoogleFonts.montserrat(
                      fontSize: 12 * effectiveScale,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : DropdownButtonFormField<String>(
                      hint: Text(
                        allTeamMembers.isEmpty
                            ? "All staff already added"
                            : "Select Crew / Staff",
                        style: GoogleFonts.montserrat(
                          fontSize: 14 * effectiveScale,
                          color: const Color(0xffCBC5CF),
                        ),
                      ),
                      value: selectedMemberId,
                      items:
                          allTeamMembers.isEmpty
                              ? [] 
                              : allTeamMembers.map((m) {
                                return DropdownMenuItem(
                                  value: m['id'] as String,
                                  child: Text(
                                    m['name'] ?? 'Unknown',
                                    style: GoogleFonts.montserrat(
                                      fontSize: 14 * effectiveScale,
                                      color: Colors.black,
                                    ),
                                  ),
                                );
                              }).toList(),
                      onChanged:
                          allTeamMembers.isEmpty
                              ? null 
                              : (val) => setState(() => selectedMemberId = val),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xffEFE8F3),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                      dropdownColor: Colors.white,
                    ),

                SizedBox(height: 30),

                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xffD5D4DF),
                        foregroundColor: const Color(0xff5E5757),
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
                        "CANCEL",
                        style: GoogleFonts.montserrat(
                          fontWeight: FontWeight.bold,
                          fontSize: 12 * effectiveScale,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: selectedMemberId == null ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xffE673B2),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: const Color(
                          0xffE673B2,
                        ).withOpacity(0.5),
                        disabledForegroundColor: Colors.white.withOpacity(0.7),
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
                        "ADD TO PROJECT",
                        style: GoogleFonts.montserrat(
                          fontWeight: FontWeight.bold,
                          fontSize: 12 * effectiveScale,
                        ),
                      ),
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
}
