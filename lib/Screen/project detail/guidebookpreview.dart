import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:vow_web/Screen/project detail/guidebook/guidebook.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class GuidebookPreview extends StatefulWidget {
  final String projectId;
  final Function(Widget, {int? menuIndex})? onNavigate;
  final bool hasGuidebook;

  const GuidebookPreview({
    super.key,
    required this.projectId,
    required this.onNavigate,
    this.hasGuidebook = false,
  });

  @override
  State<GuidebookPreview> createState() => GuidebookPreviewState();
}

class GuidebookPreviewState extends State<GuidebookPreview> {
  void _handleTap() async {
    // Check apakah guidebook sudah ada di database
    final hasExistingGuidebook = await _checkGuidebookExists();
    
    if (hasExistingGuidebook) {
      _navigateToEditor();
      return;
    }

    final bool? isConfirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const GuidebookWarningDialog(),
    );

    if (isConfirmed == true) {
      _navigateToEditor();
    }
  }

  Future<bool> _checkGuidebookExists() async {
    try {
      final response = await Supabase.instance.client
          .from('projects')
          .select('guidebook_content')
          .eq('id', widget.projectId)
          .single();
      
      final guidebookContent = response['guidebook_content'];
      // Jika guidebook_content sudah ada dan tidak kosong, berarti guidebook sudah dibuat
      return guidebookContent != null && guidebookContent.toString().isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  void _navigateToEditor() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GuidebookEdit(projectId: widget.projectId),
      ),
    ).then((_) {
      // Setelah kembali dari editor, refresh untuk update hasGuidebook
      if (mounted) {
        setState(() {
          // Trigger rebuild untuk re-check hasGuidebook dari parent
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth;
              final scaleFactor =
                  isMobile ? 1.0 : (availableWidth / 1200).clamp(0.75, 1.0);

              return GestureDetector(
                onTap: _handleTap,
                child: Container(
                  width: 300 * scaleFactor,
                  height: 200 * scaleFactor,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(0xffA0A0A0),
                      width: 1,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0D000000),
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FaIcon(
                        FontAwesomeIcons.filePdf,
                        size: 50 * scaleFactor,
                        color: Colors.grey,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        widget.hasGuidebook
                            ? 'Edit Guidebook'
                            : 'Create New Guidebook',
                        style: GoogleFonts.montserrat(
                          fontSize: 14 * scaleFactor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}



class GuidebookWarningDialog extends StatefulWidget {
  const GuidebookWarningDialog({super.key});

  @override
  State<GuidebookWarningDialog> createState() => _GuidebookWarningDialogState();
}

class _GuidebookWarningDialogState extends State<GuidebookWarningDialog> {
  bool _isUnderstood = false;

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final screenWidth = MediaQuery.of(context).size.width;
    final scale = isMobile ? 1.0 : (screenWidth / 1400).clamp(0.8, 1.0);
    final effectiveScale = isMobile ? 1.0 : scale;

    return Dialog(
      insetPadding:
          isMobile
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      backgroundColor: Colors.transparent,
      child: Container(
        padding: EdgeInsets.all(24 * effectiveScale),
        width:
            isMobile
                ? double.infinity
                : 450 * scale, 
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.orange,
                  size: 24 * effectiveScale,
                ),
                SizedBox(width: 10 * effectiveScale),
                Text(
                  "Important Notice",
                  style: GoogleFonts.montserrat(
                    fontWeight: FontWeight.w600,
                    fontSize: 16 * effectiveScale,
                  ),
                ),
              ],
            ),
            SizedBox(height: 20 * effectiveScale),

            Text(
              "The Guidebook module will fetch project data automatically ONLY ONCE upon creation.",
              style: GoogleFonts.montserrat(
                fontSize: 14 * effectiveScale,
                color: Colors.black87,
                height: 1.5,
              ),
            ),
            SizedBox(height: 15 * effectiveScale),

            Container(
              padding: EdgeInsets.all(12 * effectiveScale),
              decoration: BoxDecoration(
                color: const Color(0xffFFF2F2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xffDE6060).withValues(alpha:0.3)
                ),
              ),
              child: Text(
                "After creating guidebook, any subsequent changes to project details (e.g., venue, date, vendors) will NOT update the Guidebook automatically.",
                style: GoogleFonts.montserrat(
                  fontSize: 12 * effectiveScale,
                  color: const Color(0xffDE6060), 
                  fontWeight: FontWeight.w500,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
            SizedBox(height: 20 * effectiveScale),

          
            GestureDetector(
              onTap: () {
                setState(() {
                  _isUnderstood = !_isUnderstood;
                });
              },
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24 * effectiveScale,
                    height: 24 * effectiveScale,
                    child: Checkbox(
                      value: _isUnderstood,
                      activeColor: const Color(0xffE673B2), 
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      onChanged: (val) {
                        setState(() {
                          _isUnderstood = val ?? false;
                        });
                      },
                    ),
                  ),
                  SizedBox(width: 10 * effectiveScale),
                  Expanded(
                    child: Text(
                      "I understand and confirm that all project data is complete.",
                      style: GoogleFonts.montserrat(
                        fontSize: 13 * effectiveScale,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 30 * effectiveScale),

            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, false),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xffD5D4DF),
                    foregroundColor: const Color(0xff5E5757),
                    elevation: 0,
                    padding: EdgeInsets.symmetric(
                      horizontal: 24 * effectiveScale,
                      vertical: 20 * effectiveScale,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  child: Text(
                    "RECHECK",
                    style: GoogleFonts.montserrat(
                      fontWeight: FontWeight.bold,
                      fontSize: 12 * effectiveScale,
                    ),
                  ),
                ),
                SizedBox(width: 10 * effectiveScale),

                ElevatedButton(
                  onPressed:
                      _isUnderstood
                          ? () => Navigator.pop(context, true)
                          : null, 
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        _isUnderstood
                            ? const Color(0xffE673B2)
                            : Colors.grey[300],
                    foregroundColor:
                        _isUnderstood ? Colors.white : Colors.grey[500],
                    elevation: 0,
                    padding: EdgeInsets.symmetric(
                      horizontal: 24 * effectiveScale,
                      vertical: 20 * effectiveScale,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  child: Text(
                    "CREATE",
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
