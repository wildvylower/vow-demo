import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vow_web/widgets/filterDropdown.dart';
import 'package:vow_web/widgets/searchBar.dart';
import 'package:vow_web/widgets/addButton.dart';
import 'package:vow_web/models/projectTaskTable.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:date_field/date_field.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';

class TaskTab extends StatefulWidget {
  final String projectId;
  const TaskTab({super.key, required this.projectId});

  @override
  State<TaskTab> createState() => _TaskTabState();
}

enum filterOptions { all, todo, inProgress, completed, overdue }

enum priorityOptions { high, medium, low }

enum statusOptions { toDo, inProgress, completed, overdue }

class _TaskTabState extends State<TaskTab> {
  filterOptions selectedSort = filterOptions.all;
  String searchQuery = "";
  String currentUserRole = 'TIM_INTERNAL_WO'; // default role

  final supabase = Supabase.instance.client;

  // variabel stream untuk menyimpan state koneksi data
  Stream<List<Map<String, dynamic>>>? _taskStream;

  @override
  void initState() {
    super.initState();
    _fetchUserRole();
    _initStream(); // load stream pertama kali
  }

  // untuk refresh stream setiap ada perubahan data
  void _initStream() {
    setState(() {
      _taskStream = supabase
          .from('tasks')
          .stream(primaryKey: ['id'])
          .eq('project_id', widget.projectId)
          .order('created_at');
    });
  }

  //fetch user role dari tabel profiles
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
          currentUserRole = data['role'] ?? 'CLIENT';
        });
      }
    }
  }

  //function utk save task
  Future<void> _saveTask({
    String? id,
    required String title,
    required String description,
    required DateTime? dueDate,
    required String status,
    required String priority,
  }) async {
    try {
      final data = {
        'project_id': widget.projectId,
        'title': title,
        'description': description,
        'due_date': dueDate?.toIso8601String(),
        'status': _mapStatusToDb(status),
        'priority': _mapPriorityToDb(priority),
      };
      //kalo data blm ada insert, kalo ada update
      if (id == null) {
        await supabase.from('tasks').insert(data);
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text("Task added!")));
        }
      } else {
        await supabase.from('tasks').update(data).eq('id', id);
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text("Task updated!")));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  //function utk delete task
  Future<void> _deleteTask(String id) async {
    try {
      await supabase.from('tasks').delete().eq('id', id);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Task deleted!")));
      }
      // refresh setelah delete
      _initStream();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  //function utk duplicate task
  Future<void> _duplicateTask(Map<String, dynamic> item) async {
    try {
      await supabase.from('tasks').insert({
        'project_id': widget.projectId,
        'title': "${item['task']} (Copy)",
        'description': item['description'],
        'due_date': item['deadline_raw'],
        'status': 'todo',
      });
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Task duplicated!")));
      }
      //refresh setelah duplicate
      _initStream();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  //function utk start task
  Future<void> _startTask(String id, String picName) async {
    try {
      await supabase
          .from('tasks')
          .update({
            'status': 'in_progress',
            'completed_by': picName,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Task Started by $picName! Status: On Progress"),
            backgroundColor: Colors.blue,
          ),
        );
      }
      // refresh
      _initStream();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  //function utk complete task
  Future<void> _markAsCompleted(String id) async {
    try {
      await supabase
          .from('tasks')
          .update({
            'status': 'completed',
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Task Completed!"),
            backgroundColor: Colors.green,
          ),
        );
      }
      // refresh
      _initStream();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  //mapping status antara ui dan db
  String _mapStatusToDb(String uiStatus) {
    switch (uiStatus.toUpperCase()) {
      case 'TO DO':
        return 'todo';
      case 'IN PROGRESS':
        return 'in_progress';
      case 'COMPLETED':
        return 'completed';
      case 'OVERDUE':
        return 'overdue';
      default:
        return 'todo';
    }
  }

  //mapping status antara db dan ui
  String _mapStatusToUi(String? dbStatus) {
    final st = (dbStatus ?? 'todo').toLowerCase();
    switch (st) {
      case 'todo':
        return 'TO DO';
      case 'in_progress':
        return 'IN PROGRESS';
      case 'completed':
        return 'COMPLETED';
      case 'overdue':
        return 'OVERDUE';
      default:
        return 'TO DO';
    }
  }

  //mapping priority antara ui dan db
  String _mapPriorityToDb(String priorityUi) {
    switch (priorityUi.toUpperCase()) {
      case 'HIGH':
        return 'high';
      case 'MEDIUM':
        return 'medium';
      case 'LOW':
        return 'low';
      default:
        return 'high';
    }
  }

  //mapping priority antara db dan ui
  String _mapPriorityToUi(String priorityDb) {
    final pr = (priorityDb ?? 'high').toLowerCase();
    switch (pr) {
      case 'high':
        return 'HIGH';
      case 'medium':
        return 'MEDIUM';
      case 'low':
        return 'LOW';
      default:
        return 'HIGH';
    }
  }

  //build ui
  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final bool isManager = currentUserRole == 'MANAJEMEN_WO';

    return SizedBox(
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final availableWidth = constraints.maxWidth;
          final scaleFactor =
              isMobile ? 1.0 : (availableWidth / 1200).clamp(0.75, 1.0);

          return Column(
            children: [
              // header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  filterButton(scaleFactor, isMobile),
                  if (!isMobile) ...{
                    const SizedBox(width: 10),
                    Expanded(
                      child: searchBar(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: const Color(0xffBCBCCB),
                            width: 1,
                          ),
                        ),
                        scaleFactor: scaleFactor,
                        width: 500 * scaleFactor,
                        onChanged: (val) => setState(() => searchQuery = val),
                      ),
                    ),
                  },
                  // button new task hanya utk manager
                  if (isManager) ...[
                    const SizedBox(width: 10),
                    addButton(scaleFactor, isMobile),
                  ],
                ],
              ),
              const SizedBox(height: 20),

              //table content
              Expanded(
                child: StreamBuilder(
                  stream: _taskStream,
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final rawData = snapshot.data!;
                    final processedData =
                        rawData.map((t) {
                          String? dateRaw = t['due_date'];
                          String dateUi = '-';

                          String currentStatusDb = t['status'] ?? 'todo';
                          String statusUi = _mapStatusToUi(currentStatusDb);
                          String priorityUi = _mapPriorityToUi(
                            t['priority'] ?? 'high',
                          );

                          if (dateRaw != null) {
                            dateUi = DateFormat(
                              'dd MMM yyyy',
                            ).format(DateTime.parse(dateRaw));

                            // check overdue
                            if (currentStatusDb == 'todo') {
                              final due = DateTime.parse(dateRaw);
                              if (due.isBefore(
                                DateTime.now().subtract(
                                  const Duration(days: 1),
                                ),
                              )) {
                                statusUi = 'OVERDUE';
                              }
                            }
                          }

                          return {
                            'id': t['id'],
                            'task': t['title'] ?? '',
                            'description': t['description'] ?? '-',
                            'completed_by': t['completed_by'] ?? '-',
                            'deadline': dateUi,
                            'deadline_raw': dateRaw,
                            'priority': priorityUi,
                            'status': statusUi,
                          };
                        }).toList();

                    final filteredData =
                        processedData.where((item) {
                          final title = item['task'].toString().toLowerCase();
                          final desc =
                              item['description'].toString().toLowerCase();
                          final query = searchQuery.toLowerCase();
                          final matchSearch =
                              title.contains(query) || desc.contains(query);

                          bool matchFilter = true; //kl all tampilkan semua
                          final st = item['status'];
                          if (selectedSort == filterOptions.todo) {
                            matchFilter = st == 'TO DO';
                          }
                          if (selectedSort == filterOptions.inProgress) {
                            matchFilter = st == 'IN PROGRESS';
                          }
                          if (selectedSort == filterOptions.completed) {
                            matchFilter = st == 'COMPLETED';
                          }
                          if (selectedSort == filterOptions.overdue) {
                            matchFilter = st == 'OVERDUE';
                          }

                          return matchSearch && matchFilter;
                        }).toList();

                    if (filteredData.isEmpty) {
                      return const Center(child: Text("No tasks found."));
                    }

                    return taskTable(scaleFactor, isMobile, filteredData);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String getFilterText(filterOptions option) {
    switch (option) {
      case filterOptions.all:
        return 'Filter : ALL TASK';
      case filterOptions.todo:
        return 'Filter : TO DO';
      case filterOptions.inProgress:
        return 'Filter : IN PROGRESS';
      case filterOptions.completed:
        return 'Filter : COMPLETED';
      case filterOptions.overdue:
        return 'Filter : OVERDUE';
    }
  }

  Widget filterButton(double scale, bool isMobile) {
    return FilterDropdown<filterOptions>(
      selectedValue: selectedSort,
      scale: scale,
      isMobile: isMobile,
      getDisplayText: getFilterText,
      options: const [
        FilterOption(label: 'ALL TASK', value: filterOptions.all),
        FilterOption(label: 'TO DO', value: filterOptions.todo),
        FilterOption(label: 'IN PROGRESS', value: filterOptions.inProgress),
        FilterOption(label: 'COMPLETED', value: filterOptions.completed),
        FilterOption(label: 'OVERDUE', value: filterOptions.overdue),
      ],
      onChanged: (value) => setState(() => selectedSort = value),
    );
  }

  Widget addButton(double scale, bool isMobile) {
    return CustomButton(
      label: 'New Task',
      icon: FontAwesomeIcons.plus,
      onPressed: () {
        showDialog(
          context: context,
          builder:
              (context) => TaskDialog(
                scale: scale,
                isMobile: isMobile,
                onSave: _saveTask,
              ),
        );
      },
      scale: scale,
      isMobile: isMobile,
    );
  }

  //table task
  Widget taskTable(
    double scale,
    bool isMobile,
    List<Map<String, dynamic>> data,
  ) {
    final effectiveScale = isMobile ? 1.0 : scale;

    // pass current user role agar kolom action sesuai role
    final columnModel = getColumnList(
      context,
      effectiveScale,
      userRole: currentUserRole,
    );

    // pass current user role jg ke table datanya supaya tdk ada action data kl client
    final rowData = getTaskTableData(
      context: context,
      effectiveScale: effectiveScale,
      taskData: data,
      userRole: currentUserRole,
      onEdit: (item) {
        showDialog(
          context: context,
          builder:
              (context) => TaskDialog(
                scale: scale,
                isMobile: isMobile,
                initialData: item,
                onSave: _saveTask,
              ),
        );
      },
      onDuplicate: (item) => _duplicateTask(item),
      onDelete: (item) {
        showDialog(
          context: context,
          builder:
              (context) => DeleteTaskDialog(
                scale: scale,
                isMobile: isMobile,
                taskName: item['task'],
                onConfirm: () => _deleteTask(item['id']),
              ),
        );
      },
      onComplete: (item) {
        final String status = item['status'];
        if (status == 'TO DO' || status == 'OVERDUE') {
          showDialog(
            context: context,
            builder:
                (context) => StartTaskDialog(
                  scale: scale,
                  isMobile: isMobile,
                  onConfirm: (picName) => _startTask(item['id'], picName),
                ),
          );
        } else if (status == 'IN PROGRESS') {
          showDialog(
            context: context,
            builder:
                (ctx) => CompleteTaskDialog(
                  scale: scale,
                  isMobile: isMobile,
                  onConfirm: () => _markAsCompleted(item['id']),
                ),
          );
        }
      },
    );
    //table styling
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xffA0A0A0), width: 1),
        borderRadius: BorderRadius.circular(8),
        color: Colors.white,
      ),
      clipBehavior: Clip.hardEdge,
      //taruh column dan row dari data model.
      child: FlutterDataTable(
        columnModel: columnModel,
        headerHeight: 50,
        tableDecoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
        rowsData: rowData,
        colors: RowColor(color1: Colors.white, color2: Colors.white),
      ),
    );
  }
}

// start task dialog
class StartTaskDialog extends StatefulWidget {
  final double scale;
  final bool isMobile;
  final Function(String) onConfirm;

  const StartTaskDialog({
    super.key,
    required this.scale,
    required this.isMobile,
    required this.onConfirm,
  });

  @override
  State<StartTaskDialog> createState() => _StartTaskDialogState();
}

class _StartTaskDialogState extends State<StartTaskDialog> {
  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final effectiveScale = widget.isMobile ? 1.0 : widget.scale;
    return Dialog(
      insetPadding:
          widget.isMobile
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      backgroundColor: Colors.transparent,
      child: Container(
        padding: EdgeInsets.all(24 * effectiveScale),
        width: widget.isMobile ? double.infinity : 400 * widget.scale,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Text(
                  "Start working on this task?",
                  style: GoogleFonts.montserrat(
                    fontWeight: FontWeight.w600,
                    fontSize: 16 * effectiveScale,
                  ),
                ),
              ),
              SizedBox(height: 30),
              Text(
                "WHO WILL DO THIS WORK?",
                style: GoogleFonts.montserrat(fontSize: 14 * effectiveScale),
              ),
              SizedBox(height: 5),
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  hintText: "Enter Name",
                  hintStyle: GoogleFonts.montserrat(
                    fontSize: 14 * effectiveScale,
                    color: const Color(0xffCBC5CF),
                  ),
                  filled: true,
                  fillColor: const Color(0xffEFE8F3),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                validator: (v) => v!.isEmpty ? "Required" : null,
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
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        widget.onConfirm(_nameController.text);
                        Navigator.pop(context);
                      }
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
                      "START",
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
      ),
    );
  }
}

//task dialog
class TaskDialog extends StatefulWidget {
  final double scale;
  final bool isMobile;
  final Map<String, dynamic>? initialData;
  final Function({
    String? id,
    required String title,
    required String description,
    required DateTime? dueDate,
    required String status,
    required String priority,
  })
  onSave;

  const TaskDialog({
    super.key,
    required this.scale,
    required this.isMobile,
    this.initialData,
    required this.onSave,
  });

  @override
  State<TaskDialog> createState() => _TaskDialogState();
}

class _TaskDialogState extends State<TaskDialog> {
  late TextEditingController taskName;
  late TextEditingController taskDescription;
  statusOptions selectedStatus = statusOptions.toDo;
  priorityOptions selectedPriority = priorityOptions.high;
  DateTime? selectedDate;

  @override
  void initState() {
    super.initState();
    taskName = TextEditingController(text: widget.initialData?['task'] ?? '');
    String desc = widget.initialData?['description'] ?? '';
    if (desc == '-') desc = '';
    taskDescription = TextEditingController(text: desc);

    if (widget.initialData != null) {
      if (widget.initialData!['deadline_raw'] != null) {
        selectedDate = DateTime.tryParse(widget.initialData!['deadline_raw']);
      }
      String st = widget.initialData!['status'] ?? 'To Do';
      if (st.toUpperCase() == 'IN PROGRESS') {
        selectedStatus = statusOptions.inProgress;
      } else if (st.toUpperCase() == 'COMPLETED') {
        selectedStatus = statusOptions.completed;
      } else if (st.toUpperCase() == 'OVERDUE') {
        selectedStatus = statusOptions.overdue;
      }
      String pr = widget.initialData!['priority'] ?? 'high';
      if (pr.toUpperCase() == 'MEDIUM') {
        selectedPriority = priorityOptions.medium;
      } else if (pr.toUpperCase() == 'LOW') {
        selectedPriority = priorityOptions.low;
      }
    }

    if (widget.initialData != null) {
      // Biarkan tetap Custom jika sedang mengedit agar tidak menimpa data yang sudah ada
      selectedTemplate = 'Custom';
    }
  }

  @override
  void dispose() {
    taskName.dispose();
    taskDescription.dispose();
    super.dispose();
  }

  void _submit() {
    if (taskName.text.isEmpty) return;

    String statusStr = 'TO DO';
    if (selectedStatus == statusOptions.inProgress) statusStr = 'IN PROGRESS';
    if (selectedStatus == statusOptions.completed) statusStr = 'COMPLETED';
    if (selectedStatus == statusOptions.overdue) statusStr = 'OVERDUE';

    String priorityStr = 'HIGH';
    if (selectedPriority == priorityOptions.high) priorityStr = 'HIGH';
    if (selectedPriority == priorityOptions.medium) priorityStr = 'MEDIUM';
    if (selectedPriority == priorityOptions.low) priorityStr = 'LOW';

    widget.onSave(
      id: widget.initialData?['id'],
      title: taskName.text,
      description: taskDescription.text,
      dueDate: selectedDate,
      status: statusStr,
      priority: priorityStr,
    );
    Navigator.pop(context);
  }

  final Map<String, Map<String, String>> taskOptions = {
    'Custom': {'name': '', 'desc': ''},

    'Planning & Consultation': {
      'name': 'Perencanaan dan Konsultasi Pernikahan',
      'desc': 'Diskusi konsep, tema, timeline, dan anggaran bersama klien.',
    },

    'Vendor Management': {
      'name': 'Koordinasi dan Pengelolaan Vendor',
      'desc':
          'Mengatur komunikasi, jadwal, dan kesiapan seluruh vendor yang terlibat.',
    },

    'Budget & Administration': {
      'name': 'Pengelolaan Anggaran dan Administrasi',
      'desc':
          'Mencatat transaksi, mengatur pembayaran, dan menyimpan dokumen kontrak.',
    },

    'Event Preparation': {
      'name': 'Persiapan Teknis Acara',
      'desc':
          'Menyusun rundown, briefing tim, serta memastikan seluruh kebutuhan acara siap.',
    },

    'Event Day Coordination': {
      'name': 'Koordinasi Hari H',
      'desc':
          'Mengatur jalannya acara, mengoordinasikan vendor, dan menangani kendala di lokasi.',
    },

    'Post-Event Handling': {
      'name': 'Penutupan dan Evaluasi Acara',
      'desc':
          'Menyelesaikan administrasi akhir, evaluasi acara, dan follow-up dengan klien.',
    },
  };

  String selectedTemplate = 'Custom';

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initialData != null;
    final effectiveScale = widget.isMobile ? 1.0 : widget.scale;

    bool isFormValid =
        taskName.text.isNotEmpty &&
        taskDescription.text.isNotEmpty &&
        selectedDate != null;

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
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Text(
                  isEdit ? 'Update Task' : 'Add New Task',
                  style: GoogleFonts.montserrat(
                    fontSize: 16 * effectiveScale,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(height: 30),

              _buildLabel('CHOOSE TASK', effectiveScale),
              _buildDropdown(
                DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedTemplate,
                    isExpanded: true,
                    items:
                        taskOptions.keys.map((String key) {
                          return DropdownMenuItem<String>(
                            value: key,
                            child: Text(key),
                          );
                        }).toList(),
                    onChanged: (value) {
                      setState(() {
                        selectedTemplate = value!;
                        // Inilah inti dari Scaffolding: Mengisi field otomatis
                        if (value != 'Custom') {
                          taskName.text = taskOptions[value]!['name']!;
                          taskDescription.text = taskOptions[value]!['desc']!;
                        }
                      });
                    },
                  ),
                ),
              ),
              SizedBox(height: 20),

              _buildLabel('TASK NAME', effectiveScale),
              _buildInput(taskName, 'Enter task name', effectiveScale),
              SizedBox(height: 20),

              _buildLabel('DESCRIPTION', effectiveScale),
              TextFormField(
                controller: taskDescription,
                maxLines: 3,
                onChanged: (v) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Enter task description',
                  filled: true,
                  fillColor: const Color(0xffEFE8F3),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              SizedBox(height: 20),
              _buildLabel('DEADLINE', effectiveScale),

              Theme(
                data: Theme.of(context).copyWith(
                  colorScheme: const ColorScheme.light(
                    primary: Color(0xffE673B2),
                    onPrimary: Colors.white,
                    onSurface: Colors.black,
                    surface: Colors.white,
                  ),
                  textButtonTheme: TextButtonThemeData(
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xffE673B2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                  dialogTheme: DialogTheme(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                child: DateTimeFormField(
                  initialValue: selectedDate,
                  decoration: InputDecoration(
                    hintText: 'Select deadline',
                    hintStyle: GoogleFonts.montserrat(
                      fontSize: 14 * effectiveScale,
                      color: const Color(0xffCBC5CF),
                    ),
                    filled: true,
                    fillColor: const Color(0xffEFE8F3),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    suffixIcon: Icon(
                      Icons.calendar_month_rounded,
                      color: const Color(0xffE673B2),
                      size: 20 * effectiveScale,
                    ),
                  ),
                  mode: DateTimeFieldPickerMode.date,
                  onChanged: (dt) => setState(() => selectedDate = dt),
                ),
              ),

              SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('PRIORITY', effectiveScale),
                        _buildDropdown(
                          DropdownButtonHideUnderline(
                            child: DropdownButton<priorityOptions>(
                              value: selectedPriority,
                              isExpanded: true,
                              dropdownColor: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              items:
                                  priorityOptions.values
                                      .map(
                                        (p) => DropdownMenuItem(
                                          value: p,
                                          child: Text(p.name.toUpperCase()),
                                        ),
                                      )
                                      .toList(),
                              onChanged:
                                  (v) => setState(() => selectedPriority = v!),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('STATUS', effectiveScale),
                        _buildDropdown(
                          DropdownButtonHideUnderline(
                            child: DropdownButton<statusOptions>(
                              value: selectedStatus,
                              isExpanded: true,
                              dropdownColor: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              items:
                                  statusOptions.values
                                      .map(
                                        (s) => DropdownMenuItem(
                                          value: s,
                                          child: Text(_getStatusLabel(s)),
                                        ),
                                      )
                                      .toList(),
                              onChanged:
                                  (v) => setState(() => selectedStatus = v!),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xffD5D4DF),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 20,
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'CANCEL',
                      style: TextStyle(
                        color: const Color(0xff5E5757),
                        fontWeight: FontWeight.bold,
                        fontSize: 12 * widget.scale,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: isFormValid ? _submit : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xffE673B2),
                      disabledBackgroundColor: const Color(
                        0xffE673B2,
                      ).withValues(alpha: 0.5),
                      disabledForegroundColor: Colors.white.withValues(
                        alpha: 0.7,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 20,
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'SAVE',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12 * widget.scale,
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

  String _getStatusLabel(statusOptions s) {
    switch (s) {
      case statusOptions.toDo:
        return 'TO DO';
      case statusOptions.inProgress:
        return 'IN PROGRESS';
      case statusOptions.completed:
        return 'COMPLETED';
      case statusOptions.overdue:
        return 'OVERDUE';
    }
  }

  Widget _buildLabel(String text, double scale) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Text(text, style: GoogleFonts.montserrat(fontSize: 14 * scale)),
  );
  Widget _buildInput(TextEditingController c, String h, double s) =>
      TextFormField(
        controller: c,
        decoration: InputDecoration(
          hintText: h,
          filled: true,
          fillColor: const Color(0xffEFE8F3),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
        ),
      );
  Widget _buildDropdown(Widget child) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(
      color: const Color(0xffEFE8F3),
      borderRadius: BorderRadius.circular(8),
    ),
    child: child,
  );
}

//complete task dialog
class CompleteTaskDialog extends StatelessWidget {
  final double scale;
  final bool isMobile;
  final VoidCallback onConfirm;

  const CompleteTaskDialog({
    super.key,
    required this.scale,
    required this.isMobile,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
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
                "Complete Task?",
                style: GoogleFonts.montserrat(
                  fontWeight: FontWeight.w600,
                  fontSize: 16 * effectiveScale,
                ),
              ),
            ),
            SizedBox(height: 30),
            Text(
              "Are you sure this task is completed?",
              style: GoogleFonts.montserrat(fontSize: 14 * effectiveScale),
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
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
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
                  onPressed: () {
                    onConfirm();
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xffE673B2),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  child: Text(
                    "YES, COMPLETE",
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
  }
}

//delete task dialog
class DeleteTaskDialog extends StatelessWidget {
  final double scale;
  final bool isMobile;
  final String taskName;
  final VoidCallback onConfirm;

  const DeleteTaskDialog({
    super.key,
    required this.scale,
    required this.isMobile,
    required this.taskName,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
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
                "Delete Task?",
                style: GoogleFonts.montserrat(
                  fontWeight: FontWeight.w600,
                  fontSize: 16 * effectiveScale,
                ),
              ),
            ),
            SizedBox(height: 30),
            RichText(
              text: TextSpan(
                style: GoogleFonts.montserrat(
                  fontSize: 14 * effectiveScale,
                  color: Colors.black87,
                ),
                children: [
                  const TextSpan(text: "Are you sure you want to delete '"),
                  TextSpan(
                    text: taskName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const TextSpan(text: "'?"),
                ],
              ),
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
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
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
                  onPressed: () {
                    onConfirm();
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xffDE6060),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  child: Text(
                    "DELETE",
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
  }
}
