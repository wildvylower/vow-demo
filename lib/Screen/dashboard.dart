import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vow_web/widgets/header.dart';
import 'package:super_bullet_list/bullet_list.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:vow_web/widgets/projectNavigator.dart';
import 'package:gap/gap.dart';
import 'package:vow_web/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Dashboard extends StatefulWidget {
  final Function(Widget, {int? menuIndex})? onNavigate;
  final String userRole;

  const Dashboard({super.key, this.onNavigate, this.userRole = 'MANAJEMEN_WO'});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  String? dropdownValue;
  List<Map<String, dynamic>> projectList = [];
  Map<String, dynamic>? currentProjectData;
  bool _isLoadingProjects = true;

  String _userFullName = '';

  @override
  void initState() {
    super.initState();
    _fetchUserProfile();
    _fetchProjects();
  }

  Future<void> _fetchUserProfile() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final data =
            await Supabase.instance.client
                .from('profiles')
                .select('full_name')
                .eq('id', user.id)
                .maybeSingle();

        if (data != null && mounted) {
          setState(() {
            _userFullName = data['full_name'] ?? '';
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching profile name: $e");
    }
  }

  Future<void> _fetchProjects() async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;

    if (user == null) {
      if (mounted) setState(() => _isLoadingProjects = false);
      return;
    }

    try {
      dynamic data;

      if (widget.userRole.toLowerCase() == 'client') {
        data = await supabase
            .from('projects')
            .select('id, project_name, event_date')
            .eq('linked_client_id', user.id)
            .order('created_at');
      } else {
        final managerId = await getActiveManagerId();
        if (managerId.isEmpty) {
          if (mounted) setState(() => _isLoadingProjects = false);
          return;
        }

        data = await supabase
            .from('projects')
            .select('id, project_name, event_date')
            .eq('owner_id', managerId)
            .eq('status', 'on_going')
            .order('created_at');
      }

      final prefs = await SharedPreferences.getInstance();
      final lastSelectedId = prefs.getString('last_selected_project_id');

      if (mounted) {
        setState(() {
          projectList = List<Map<String, dynamic>>.from(data);

          if (projectList.isNotEmpty) {
            bool isLastIdValid = projectList.any(
              (p) => p['id'] == lastSelectedId,
            );

            if (isLastIdValid && lastSelectedId != null) {
              dropdownValue = lastSelectedId;
              currentProjectData = projectList.firstWhere(
                (p) => p['id'] == lastSelectedId,
              );
            } else {
              dropdownValue = projectList[0]['id'];
              currentProjectData = projectList[0];
            }
          } else {
            dropdownValue = null;
            currentProjectData = null;
          }
          _isLoadingProjects = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetching projects: $e");
      if (mounted) setState(() => _isLoadingProjects = false);
    }
  }

  Future<void> _onProjectChanged(String? newValue) async {
    if (newValue == null) return;

    setState(() {
      dropdownValue = newValue;
      currentProjectData = projectList.firstWhere(
        (element) => element['id'] == newValue,
      );
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_selected_project_id', newValue);
  }

  String _calculateDDay(String? eventDateString) {
    if (eventDateString == null) return '-';
    final DateTime eventDate = DateTime.parse(eventDateString);
    final now = DateTime.now();
    final difference = eventDate.difference(now).inDays;

    if (difference < 0)
      return 'Done';
    else if (difference == 0)
      return 'Today';

    return "$difference Days";
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final isTablet = ResponsiveBreakpoints.of(context).isTablet;
    final horizontalPadding = isMobile ? 20.0 : (isTablet ? 70.0 : 90.0);

    bool isClient = widget.userRole.toLowerCase() == 'client';

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Header(scaffoldKey: _scaffoldKey),
            const SizedBox(height: 20),

            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final availableWidth = constraints.maxWidth;
                    final scaleFactor =
                        isMobile
                            ? 1.0
                            : (availableWidth / 1200).clamp(0.75, 1.0);
                    final mobileContainerWidth =
                        isMobile ? constraints.maxWidth : null;

                    return SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ResponsiveRowColumn(
                            layout:
                                isMobile
                                    ? ResponsiveRowColumnType.COLUMN
                                    : ResponsiveRowColumnType.ROW,
                            rowMainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            columnSpacing: 20,
                            rowSpacing: 10,
                            children: [
                              ResponsiveRowColumnItem(
                                rowFlex: 1,
                                child: SizedBox(
                                  width: double.infinity,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Dashboard",
                                        style: TextStyle(
                                          fontSize: 28 * scaleFactor,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black,
                                        ),
                                      ),
                                      SizedBox(height: 10 * scaleFactor),
                                      Text(
                                        "Welcome back, ${_userFullName.isNotEmpty ? _userFullName : (isClient ? 'Client' : 'Manager')}!",
                                        style: TextStyle(
                                          fontSize: 16 * scaleFactor,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.black,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              ResponsiveRowColumnItem(
                                child: SizedBox(
                                  width: isMobile ? mobileContainerWidth : 250,
                                  height: 45 * scaleFactor,
                                  child: InputDecorator(
                                    decoration: InputDecoration(
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 10 * scaleFactor,
                                        vertical: 5 * scaleFactor,
                                      ),
                                      labelText: 'Select Event',
                                      labelStyle: TextStyle(
                                        fontSize: 16 * scaleFactor,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: const BorderSide(
                                          color: Colors.grey,
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(5),
                                        borderSide: const BorderSide(
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ),
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<String>(
                                        value: dropdownValue,
                                        isExpanded: true,
                                        hint: Text(
                                          _isLoadingProjects
                                              ? "Loading..."
                                              : (projectList.isEmpty
                                                  ? "Tidak ada data"
                                                  : "Select Event"),
                                        ),
                                        icon: FaIcon(
                                          FontAwesomeIcons.chevronDown,
                                          size: 14 * scaleFactor,
                                          color: Colors.grey,
                                        ),
                                        style: TextStyle(
                                          fontSize: 13 * scaleFactor,
                                          color: Colors.black,
                                        ),
                                        elevation: 2,
                                        dropdownColor: Colors.white,
                                        items:
                                            projectList.map<
                                              DropdownMenuItem<String>
                                            >((project) {
                                              return DropdownMenuItem<String>(
                                                value: project['id'],
                                                child: Text(
                                                  project['project_name'] ??
                                                      'Untitled',
                                                ),
                                              );
                                            }).toList(),
                                        onChanged: _onProjectChanged,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 20 * scaleFactor),

                          _isLoadingProjects
                              ? const Center(
                                child: CircularProgressIndicator(),
                              )
                              : dropdownValue == null
                              ? Center(
                                child: Text(
                                  projectList.isEmpty
                                      ? "Tidak ada data project"
                                      : "No project selected",
                                ),
                              )
                              : StreamBuilder<List<Map<String, dynamic>>>(
                                stream: Supabase.instance.client
                                    .from('tasks')
                                    .stream(primaryKey: ['id'])
                                    .eq('project_id', dropdownValue!),
                                builder: (context, snapshot) {
                                  if (!snapshot.hasData) {
                                    return const Center(
                                      child: CircularProgressIndicator(),
                                    );
                                  }

                                  final tasks = snapshot.data!;
                                  final now = DateTime.now();

                                  final totalTaskCount = tasks.length;

                                  final overdueCount =
                                      tasks.where((t) {
                                        if (t['due_date'] == null) return false;
                                        final due = DateTime.parse(
                                          t['due_date'],
                                        );
                                        final status =
                                            (t['status'] ?? '')
                                                .toString()
                                                .toLowerCase();

                                        return status != 'completed' &&
                                            due.isBefore(
                                              now.subtract(
                                                const Duration(days: 1),
                                              ),
                                            );
                                      }).length;

                                  final dDay = _calculateDDay(
                                    currentProjectData?['event_date'],
                                  );

                                  final pendingTasks =
                                      tasks.where((t) {
                                          final status =
                                              (t['status'] ?? '')
                                                  .toString()
                                                  .toLowerCase();
                                          return status != 'completed' &&
                                              t['due_date'] != null;
                                        }).toList()
                                        ..sort(
                                          (a, b) => DateTime.parse(
                                            a['due_date'],
                                          ).compareTo(
                                            DateTime.parse(b['due_date']),
                                          ),
                                        );

                                  final attentionList =
                                      pendingTasks.take(2).toList();

                                  final recentTasks =
                                      List<Map<String, dynamic>>.from(
                                        tasks,
                                      )..sort((a, b) {
                                        final dateA =
                                            a['updated_at'] ?? a['created_at'];
                                        final dateB =
                                            b['updated_at'] ?? b['created_at'];
                                        return DateTime.parse(
                                          dateB,
                                        ).compareTo(DateTime.parse(dateA));
                                      });
                                  final activityList =
                                      recentTasks.take(3).toList();

                                  return IntrinsicHeight(
                                    child: ResponsiveRowColumn(
                                      layout:
                                          isMobile
                                              ? ResponsiveRowColumnType.COLUMN
                                              : ResponsiveRowColumnType.ROW,
                                      rowMainAxisAlignment:
                                          MainAxisAlignment.start,
                                      rowCrossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      columnSpacing: 10,
                                      rowSpacing: 10,
                                      children: [
                                        ResponsiveRowColumnItem(
                                          rowFlex: 3,
                                          child: Column(
                                            children: [
                                              ResponsiveRowColumn(
                                                layout:
                                                    isMobile
                                                        ? ResponsiveRowColumnType
                                                            .COLUMN
                                                        : ResponsiveRowColumnType
                                                            .ROW,
                                                rowMainAxisAlignment:
                                                    MainAxisAlignment.start,
                                                rowCrossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                columnSpacing: 10,
                                                rowSpacing: 10,
                                                children: [
                                                  ResponsiveRowColumnItem(
                                                    rowFlex: 1,
                                                    child: Task(
                                                      scaleFactor,
                                                      isMobile,
                                                      totalTaskCount.toString(),
                                                      isClient,
                                                    ),
                                                  ),
                                                  ResponsiveRowColumnItem(
                                                    rowFlex: 2,
                                                    child: TaskList(
                                                      scaleFactor,
                                                      isMobile,
                                                      pendingTasks,
                                                      isClient,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              SizedBox(height: 8 * scaleFactor),

                                              ResponsiveRowColumn(
                                                layout:
                                                    isMobile
                                                        ? ResponsiveRowColumnType
                                                            .COLUMN
                                                        : ResponsiveRowColumnType
                                                            .ROW,
                                                rowMainAxisAlignment:
                                                    MainAxisAlignment.start,
                                                rowCrossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                columnSpacing: 10,
                                                rowSpacing: 10,
                                                children: [
                                                  ResponsiveRowColumnItem(
                                                    rowFlex: 1,
                                                    child: Overdue(
                                                      scaleFactor,
                                                      isMobile,
                                                      overdueCount.toString(),
                                                      isClient,
                                                    ),
                                                  ),
                                                  ResponsiveRowColumnItem(
                                                    rowFlex: 1,
                                                    child: Dday(
                                                      scaleFactor,
                                                      isMobile,
                                                      dDay,
                                                      isClient,
                                                    ),
                                                  ),
                                                  ResponsiveRowColumnItem(
                                                    rowFlex: 1,
                                                    child: Details(
                                                      scaleFactor,
                                                      isMobile,
                                                      isClient,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              SizedBox(height: 8 * scaleFactor),

                                              if (!isClient)
                                                ResponsiveRowColumn(
                                                  layout:
                                                      ResponsiveRowColumnType
                                                          .ROW,
                                                  children: [
                                                    ResponsiveRowColumnItem(
                                                      rowFlex: 1,
                                                      child: Attention(
                                                        scaleFactor,
                                                        isMobile,
                                                        attentionList,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                            ],
                                          ),
                                        ),

                                        ResponsiveRowColumnItem(
                                          rowFlex: 1,
                                          child: LatestActivity(
                                            scaleFactor,
                                            isMobile,
                                            activityList,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                          const SizedBox(height: 20),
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
    );
  }


  Widget Task(double scale, bool isMobile, String count, bool isClient) {
    final effectiveScale = isMobile ? 1.0 : scale;
    return Container(
      padding: EdgeInsets.all(14 * effectiveScale),
      constraints:
          !isMobile && isClient
              ? BoxConstraints(minHeight: 300 * effectiveScale)
              : BoxConstraints(minHeight: 150 * effectiveScale),
      decoration: BoxDecoration(
        color: const Color(0xff917492),
        borderRadius: BorderRadius.circular(8),
      ),
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'images/task.png',
            width: 24 * scale,
            height: 24 * scale,
            color: Colors.white,
          ),
          SizedBox(height: 3 * scale),
          Text(
            count,
            style: TextStyle(
              fontSize: 32 * scale,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Text(
            "Project's Tasks",
            style: TextStyle(
              fontSize: 16 * scale,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget Details(double scale, bool isMobile, bool isClient) {
    final effectiveScale = isMobile ? 1.0 : scale;
    return GestureDetector(
      onTap: () {
        if (dropdownValue != null) {
          widget.onNavigate?.call(
            Projectnavigator(
              selectedEvent: dropdownValue!,
              onNavigate: widget.onNavigate,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please select project first')),
          );
        }
      },
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(16 * effectiveScale),
        constraints:
            !isMobile && isClient
                ? BoxConstraints(minHeight: 170 * effectiveScale)
                : BoxConstraints(minHeight: 150 * effectiveScale),
        decoration: BoxDecoration(
          color: const Color(0xffE673B2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Go To Project Details',
            style: TextStyle(
              fontSize: 24 * scale,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
            textAlign: TextAlign.left,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  Widget TaskList(
    double scale,
    bool isMobile,
    List<Map<String, dynamic>> tasks,
    bool isClient,
  ) {
    final effectiveScale = isMobile ? 1.0 : scale;
    return Container(
      padding: EdgeInsets.all(14 * effectiveScale),
      constraints:
          !isMobile && isClient
              ? BoxConstraints(minHeight: 300 * effectiveScale)
              : BoxConstraints(minHeight: 150 * effectiveScale),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xffA0A0A0), width: 1),
      ),
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Pending Tasks',
            style: TextStyle(
              fontSize: 16 * scale,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const Divider(),
          if (tasks.isEmpty)
            Text(
              "No pending tasks",
              style: TextStyle(fontSize: 14 * scale, color: Colors.grey),
            )
          else
            ...tasks
                .take(3)
                .map(
                  (t) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: Text(
                      "• ${t['title'] ?? 'Untitled'}",
                      style: TextStyle(
                        fontSize: 14 * scale,
                        color: Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget Overdue(double scale, bool isMobile, String count, bool isClient) {
    final effectiveScale = isMobile ? 1.0 : scale;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14 * effectiveScale),
      constraints:
          !isMobile && isClient
              ? BoxConstraints(minHeight: 170 * effectiveScale)
              : BoxConstraints(minHeight: 150 * effectiveScale),
      decoration: BoxDecoration(
        color: const Color(0xffDB6978),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '!',
            style: TextStyle(
              fontSize: 24 * scale,
              fontWeight: FontWeight.bold,
              color: const Color(0xffA40000),
            ),
          ),
          Text(
            count,
            style: TextStyle(
              fontSize: 32 * scale,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Text(
            "Deadline Overdue",
            style: TextStyle(
              fontSize: 16 * scale,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget Dday(double scale, bool isMobile, String dayLeft, bool isClient) {
    final effectiveScale = isMobile ? 1.0 : scale;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14 * effectiveScale),
      constraints:
          !isMobile && isClient
              ? BoxConstraints(minHeight: 170 * effectiveScale)
              : BoxConstraints(minHeight: 150 * effectiveScale),
      decoration: BoxDecoration(
        color: const Color(0xffAF9FC1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'images/calendar.png',
            width: 24 * scale,
            height: 24 * scale,
            color: Colors.white,
          ),
          SizedBox(height: 3 * scale),
          Text(
            dayLeft,
            style: TextStyle(
              fontSize: dayLeft.length > 3 ? 20 * scale : 32 * scale,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Text(
            "D-Day",
            style: TextStyle(
              fontSize: 16 * scale,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget Attention(
    double scale,
    bool isMobile,
    List<Map<String, dynamic>> tasks,
  ) {
    final effectiveScale = isMobile ? 1.0 : scale;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14 * effectiveScale),
      constraints: BoxConstraints(minHeight: 150 * effectiveScale),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xffA0A0A0), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Need Your Attention!',
            style: TextStyle(
              fontSize: 16 * scale,
              fontWeight: FontWeight.w500,
              color: Colors.black,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const Divider(color: Colors.grey, thickness: 1),
          Flexible(
            child: SingleChildScrollView(
              child:
                  tasks.isEmpty
                      ? Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Text(
                          "No urgent tasks",
                          style: TextStyle(fontSize: 14 * scale),
                        ),
                      )
                      : SuperBulletList(
                        isOrdered: false,
                        separator: Gap(8 * scale),
                        items:
                            tasks.map((t) {
                              final due = DateTime.parse(t['due_date']);
                              final dateStr = "${due.day}/${due.month}";
                              return Text(
                                '${t['title']} - Due: $dateStr',
                                style: TextStyle(
                                  fontSize: 14 * scale,
                                  color: Colors.black,
                                ),
                              );
                            }).toList(),
                        iconColor: Colors.black,
                        iconSize: 6 * scale,
                      ),
            ),
          ),
        ],
      ),
    );
  }

  Widget LatestActivity(
    double scale,
    bool isMobile,
    List<Map<String, dynamic>> activities,
  ) {
    final effectiveScale = isMobile ? 1.0 : scale;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14 * effectiveScale),
      constraints: BoxConstraints(
        minHeight: isMobile ? 350 * scale : 480 * effectiveScale,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xffA0A0A0), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Latest Activity',
            style: TextStyle(
              fontSize: 16 * scale,
              fontWeight: FontWeight.w500,
              color: Colors.black,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const Divider(color: Colors.grey, thickness: 1),
          Flexible(
            child: SingleChildScrollView(
              child:
                  activities.isEmpty
                      ? Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Text(
                          "No activity yet",
                          style: TextStyle(fontSize: 14 * scale),
                        ),
                      )
                      : SuperBulletList(
                        isOrdered: false,
                        separator: Gap(8 * scale),
                        items:
                            activities.map((t) {
                              String rawStatus =
                                  (t['status'] ?? 'unknown').toString();
                              String displayStatus;

                              if (rawStatus.toLowerCase() == 'todo') {
                                displayStatus = 'TO DO';
                              } else {
                                displayStatus =
                                    rawStatus
                                        .replaceAll('_', ' ')
                                        .toUpperCase();
                              }

                              return Text(
                                'Task ${t['title']} status is updated to $displayStatus',
                                style: TextStyle(
                                  fontSize: 14 * scale,
                                  color: Colors.black,
                                ),
                              );
                            }).toList(),
                        iconColor: Colors.black,
                        iconSize: 6 * scale,
                      ),
            ),
          ),
        ],
      ),
    );
  }
}
