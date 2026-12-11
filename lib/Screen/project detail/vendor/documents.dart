import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vow_web/widgets/addButton.dart'; 

class DocumentsPage extends StatefulWidget {
  final String projectId;
  const DocumentsPage({super.key, required this.projectId});

  @override
  State<DocumentsPage> createState() => _DocumentsPageState();
}

class _DocumentsPageState extends State<DocumentsPage> {
  final supabase = Supabase.instance.client;
  bool _isLoading = true;
  List<Map<String, dynamic>> _documents = [];
  String _userRole = 'TIM_INTERNAL_WO';
  String _currentUserId = '';

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    final user = supabase.auth.currentUser;
    if (user != null) {
      _currentUserId = user.id;
      final profile =
          await supabase
              .from('profiles')
              .select('role')
              .eq('id', user.id)
              .maybeSingle();

      if (mounted && profile != null) {
        setState(() {
          _userRole = profile['role'] ?? 'TIM_INTERNAL_WO';
        });
      }
    }
    _fetchDocuments();
  }

  Future<void> _fetchDocuments() async {
    try {
      setState(() => _isLoading = true);
      final response = await supabase
          .from('project_documents')
          .select()
          .eq('project_id', widget.projectId)
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _documents = List<Map<String, dynamic>>.from(response);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetching docs: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _uploadFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'pdf',
          'doc',
          'docx',
          'xls',
          'xlsx',
          'ppt',
          'pptx',
          'png',
          'jpg',
          'jpeg',
          'mp3',
          'mp4',
        ],
        withData: true,
      );

      if (result != null) {
        PlatformFile file = result.files.first;

        if (file.size > 10 * 1024 * 1024) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("File too large. Max 10MB.")),
            );
          }
          return;
        }

        setState(() => _isLoading = true);

        final fileExt = file.extension ?? 'bin';
        final fileName =
            '${DateTime.now().millisecondsSinceEpoch}_${file.name.replaceAll(RegExp(r'[^a-zA-Z0-9.]'), '_')}';
        final filePath = '${widget.projectId}/$fileName';

        await supabase.storage
            .from('project_files')
            .uploadBinary(
              filePath,
              file.bytes!,
              fileOptions: FileOptions(contentType: 'application/$fileExt'),
            );

        await supabase.from('project_documents').insert({
          'project_id': widget.projectId,
          'uploaded_by': _currentUserId,
          'document_name': file.name,
          'document_type': fileExt,
          'file_path': filePath,
          'visibility': 'public',
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("File uploaded successfully!")),
          );
        }
        _fetchDocuments();
      }
    } catch (e) {
      debugPrint("Upload Error: $e");
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Upload failed: $e")));
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _deleteFile(String id, String path) async {
    try {
      await supabase.storage.from('project_files').remove([path]);
      await supabase.from('project_documents').delete().eq('id', id);

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("File deleted.")));
        _fetchDocuments();
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  Future<void> _renameFile(String id, String oldName) async {
    await showDialog(
      context: context,
      builder:
          (context) => RenameFileDialog(
            oldName: oldName,
            onSave: (newName) async {
              await supabase
                  .from('project_documents')
                  .update({'document_name': newName})
                  .eq('id', id);
              _fetchDocuments();
            },
          ),
    );
  }

  Future<void> _changeVisibility(String id, String currentVisibility) async {
    await showDialog(
      context: context,
      builder:
          (context) => VisibilityDialog(
            currentVisibility: currentVisibility,
            onSave: (newVisibility) async {
              await supabase
                  .from('project_documents')
                  .update({'visibility': newVisibility})
                  .eq('id', id);
              _fetchDocuments();
            },
          ),
    );
  }

  Future<void> _openFile(String path) async {
    try {
      final url = supabase.storage.from('project_files').getPublicUrl(path);
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url));
      } else {
        throw 'Could not launch $url';
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Can't open file: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final scaleFactor = isMobile ? 1.0 : 0.8;

    bool canAdd =
        _userRole == 'MANAJEMEN_WO' || _userRole.toLowerCase() == 'client';

    return Scaffold(
      backgroundColor: Colors.white,
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha :0.03),
                          offset: Offset(0, 2),
                          blurRadius: 5,
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Documents",
                          style: GoogleFonts.montserrat(
                            fontSize: 20 * scaleFactor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (canAdd)
                          CustomButton(
                            label: "Add New File",
                            icon: FontAwesomeIcons.plus,
                            onPressed: _uploadFile,
                            scale: scaleFactor,
                            isMobile: isMobile,
                          ),
                      ],
                    ),
                  ),

                  Expanded(
                    child:
                        _documents.isEmpty
                            ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.folder_open,
                                    size: 60,
                                    color: Colors.grey,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    "No documents yet.",
                                    style: GoogleFonts.montserrat(
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            )
                            : ClipRect(
                              child: GridView.builder(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical:
                                      20,
                                ),
                                gridDelegate:
                                    SliverGridDelegateWithMaxCrossAxisExtent(
                                      maxCrossAxisExtent: 200,
                                      childAspectRatio: 0.8,
                                      crossAxisSpacing: 20,
                                      mainAxisSpacing: 20,
                                    ),
                                itemCount: _documents.length,
                                itemBuilder: (context, index) {
                                  final item = _documents[index];
                                  return _buildFileCard(item, scaleFactor);
                                },
                              ),
                            ),
                  ),
                ],
              ),
    );
  }

  Widget _buildFileCard(Map<String, dynamic> item, double scale) {
    String type = (item['document_type'] ?? 'file').toString().toLowerCase();
    String name = item['document_name'] ?? 'Untitled';
    String uploaderId = item['uploaded_by'] ?? '';

    bool isManager = _userRole == 'MANAJEMEN_WO';
    bool isMyFile = _currentUserId == uploaderId;
    bool canEdit =
        isManager || (isMyFile && _userRole.toLowerCase() == 'client');

    IconData icon = FontAwesomeIcons.file;
    Color color = Colors.grey;

    if (['pdf'].contains(type)) {
      icon = FontAwesomeIcons.filePdf;
      color = Colors.redAccent;
    } else if (['xls', 'xlsx', 'csv'].contains(type)) {
      icon = FontAwesomeIcons.fileExcel;
      color = Colors.green;
    } else if (['doc', 'docx'].contains(type)) {
      icon = FontAwesomeIcons.fileWord;
      color = Colors.blue;
    } else if (['ppt', 'pptx'].contains(type)) {
      icon = FontAwesomeIcons.filePowerpoint;
      color = Colors.orange;
    } else if (['jpg', 'jpeg', 'png'].contains(type)) {
      icon = FontAwesomeIcons.solidImage;
      color = Colors.purple;
    } else if (['mp3', 'wav'].contains(type)) {
      icon = FontAwesomeIcons.music;
      color = Colors.pink;
    } else if (['mp4', 'mov'].contains(type)) {
      icon = FontAwesomeIcons.video;
      color = Colors.teal;
    }

    return InkWell(
      onTap: () => _openFile(item['file_path']),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Color(0xffF8F9FA),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                ),
                child: Center(
                  child: FaIcon(icon, size: 50 * scale, color: color),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.montserrat(
                            fontWeight: FontWeight.w600,
                            fontSize: 12 * scale,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat(
                            'dd MMM yyyy',
                          ).format(DateTime.parse(item['created_at'])),
                          style: TextStyle(
                            fontSize: 10 * scale,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (canEdit)
                    PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      color: Colors.white,
                      surfaceTintColor: Colors.white,
                      icon: Icon(
                        Icons.more_vert,
                        size: 18 * scale,
                        color: Colors.grey,
                      ),
                      onSelected: (value) {
                        if (value == 'rename') _renameFile(item['id'], name);
                        if (value == 'access')
                          _changeVisibility(
                            item['id'],
                            item['visibility'] ?? 'public',
                          );
                        if (value == 'delete') {
                          showDialog(
                            context: context,
                            builder:
                                (ctx) => DeleteFileDialog(
                                  fileName: name,
                                  onConfirm:
                                      () => _deleteFile(
                                        item['id'],
                                        item['file_path'],
                                      ),
                                ),
                          );
                        }
                      },
                      itemBuilder:
                          (context) => [
                            const PopupMenuItem(
                              value: 'rename',
                              child: Row(
                                children: [
                                  Icon(Icons.edit, size: 16),
                                  SizedBox(width: 8),
                                  Text('Rename'),
                                ],
                              ),
                            ),
                            if (isManager)
                              const PopupMenuItem(
                                value: 'access',
                                child: Row(
                                  children: [
                                    Icon(Icons.lock, size: 16),
                                    SizedBox(width: 8),
                                    Text('Edit Access'),
                                  ],
                                ),
                              ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.delete,
                                    size: 16,
                                    color: Colors.red,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Delete',
                                    style: TextStyle(color: Colors.red),
                                  ),
                                ],
                              ),
                            ),
                          ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class RenameFileDialog extends StatefulWidget {
  final String oldName;
  final Function(String) onSave;

  const RenameFileDialog({
    super.key,
    required this.oldName,
    required this.onSave,
  });

  @override
  State<RenameFileDialog> createState() => _RenameFileDialogState();
}

class _RenameFileDialogState extends State<RenameFileDialog> {
  late TextEditingController _controller;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.oldName);
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final scale = isMobile ? 1.0 : 0.8;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        width: isMobile ? double.infinity : 400 * scale,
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
                  "Rename File",
                  style: GoogleFonts.montserrat(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(height: 30),
              Text(
                "ENTER NEW NAME",
                style: GoogleFonts.montserrat(fontSize: 12),
              ),
              const SizedBox(height: 5),
              TextFormField(
                controller: _controller,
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
                validator: (v) => v!.isEmpty ? "Required" : null,
              ),
              const SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xffD5D4DF),
                      foregroundColor: const Color(0xff5E5757),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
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
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        widget.onSave(_controller.text);
                        Navigator.pop(context);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xffE673B2),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 20,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    child: Text(
                      "SAVE",
                      style: GoogleFonts.montserrat(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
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

class DeleteFileDialog extends StatelessWidget {
  final String fileName;
  final VoidCallback onConfirm;

  const DeleteFileDialog({
    super.key,
    required this.fileName,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final scale = isMobile ? 1.0 : 0.8;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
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
                "Delete File?",
                style: GoogleFonts.montserrat(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(height: 30),
            RichText(
              text: TextSpan(
                style: GoogleFonts.montserrat(
                  fontSize: 14,
                  color: Colors.black87,
                ),
                children: [
                  const TextSpan(text: "Are you sure you want to delete '"),
                  TextSpan(
                    text: fileName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const TextSpan(text: "'?"),
                ],
              ),
            ),
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xffD5D4DF),
                    foregroundColor: const Color(0xff5E5757),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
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
                      fontSize: 12,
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 20,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  child: Text(
                    "DELETE",
                    style: GoogleFonts.montserrat(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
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

class VisibilityDialog extends StatefulWidget {
  final String currentVisibility;
  final Function(String) onSave;

  const VisibilityDialog({
    super.key,
    required this.currentVisibility,
    required this.onSave,
  });

  @override
  State<VisibilityDialog> createState() => _VisibilityDialogState();
}

class _VisibilityDialogState extends State<VisibilityDialog> {
  late String _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.currentVisibility;
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final scale = isMobile ? 1.0 : 0.8;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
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
                "Edit Visibility",
                style: GoogleFonts.montserrat(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(height: 30),
            _buildOption(
              'public',
              'Public',
              'Visible to everyone (Client & Team)',
            ),
            const SizedBox(height: 10),
            _buildOption(
              'team_only',
              'Team Only',
              'Visible to internal team only',
            ),
            const SizedBox(height: 10),
            _buildOption('private', 'Private', 'Visible only to Manager'),
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xffD5D4DF),
                    foregroundColor: const Color(0xff5E5757),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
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
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: () {
                    widget.onSave(_selected);
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xffE673B2),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 20,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  child: Text(
                    "SAVE",
                    style: GoogleFonts.montserrat(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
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

  Widget _buildOption(String value, String title, String subtitle) {
    bool isSelected = _selected == value;
    return InkWell(
      onTap: () => setState(() => _selected = value),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color:
              isSelected
                  ? const Color(0xffE673B2).withOpacity(0.1)
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? const Color(0xffE673B2) : Colors.grey.shade300,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: isSelected ? const Color(0xffE673B2) : Colors.grey,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.montserrat(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.montserrat(
                      fontSize: 10,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
