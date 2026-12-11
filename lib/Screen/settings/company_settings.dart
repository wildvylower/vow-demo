import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart'; 

class CompanySettings extends StatefulWidget {
  const CompanySettings({super.key});

  @override
  State<CompanySettings> createState() => _CompanySettingsState();
}

class _CompanySettingsState extends State<CompanySettings> {
  final supabase = Supabase.instance.client;

  final _nameController = TextEditingController();
  final _bankController = TextEditingController();
  final _notesController = TextEditingController();

  String? _logoUrl; 
  bool _isLoading = true;
  bool _isSaving = false;
  XFile? _pickedImage; 

  @override
  void initState() {
    super.initState();
    _fetchCompanySettings();
  }

  Future<void> _fetchCompanySettings() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

     
      final data =
          await supabase
              .from('company_settings')
              .select()
              .eq('owner_id', user.id)
              .maybeSingle();

      if (data != null) {
        setState(() {
          _nameController.text = data['company_name'] ?? '';
          _bankController.text = data['invoice_bank_details'] ?? '';
          _notesController.text = data['invoice_footer_notes'] ?? '';
          _logoUrl = data['logo_url'];
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint("Error fetching company settings: $e");
      setState(() => _isLoading = false);
    }
  }

 
  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _pickedImage = image;
      });
    }
  }


  Future<void> _saveSettings() async {
    setState(() => _isSaving = true);
    final user = supabase.auth.currentUser;
    if (user == null) return;

    try {
      String finalLogoUrl = _logoUrl ?? '';

    
      if (_pickedImage != null) {
        final bytes = await _pickedImage!.readAsBytes();

      
        final fileExt = _pickedImage!.name.split('.').last;


        final fileName =
            '${user.id}/logo_${DateTime.now().millisecondsSinceEpoch}.$fileExt';

        await supabase.storage
            .from('avatars')
            .uploadBinary(
              fileName,
              bytes,
              fileOptions: const FileOptions(
                contentType:
                    'image/jpeg', 
                upsert: true,
              ),
            );

        finalLogoUrl = supabase.storage.from('avatars').getPublicUrl(fileName);
      }

      final updateData = {
        'owner_id': user.id,
        'company_name': _nameController.text,
        'invoice_bank_details': _bankController.text,
        'invoice_footer_notes': _notesController.text,
        'logo_url': finalLogoUrl,
      };

  
      final check =
          await supabase
              .from('company_settings')
              .select('id')
              .eq('owner_id', user.id)
              .maybeSingle();

      if (check != null) {
        await supabase
            .from('company_settings')
            .update(updateData)
            .eq('owner_id', user.id);
      } else {
        await supabase.from('company_settings').insert(updateData);
      }

      if (finalLogoUrl.isNotEmpty) {
        await supabase
            .from('profiles')
            .update({'avatar_url': finalLogoUrl})
            .eq('id', user.id);

        await supabase
            .from('profiles')
            .update({'avatar_url': finalLogoUrl})
            .eq('manager_id', user.id);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Settings saved & Team Logo updated!")),
        );
        setState(() {
          _logoUrl = finalLogoUrl;
          _pickedImage = null;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error saving: $e")));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final isTablet = ResponsiveBreakpoints.of(context).isTablet;
    final horizontalPadding = isMobile ? 20.0 : (isTablet ? 70.0 : 90.0);

    return Scaffold(
      backgroundColor: Colors.white,
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical:24),
                child: Padding(
                  padding : EdgeInsets.symmetric(horizontal : horizontalPadding),
                  child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!isMobile) ...[
                      Text(
                        "Company Settings",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 30),
                    ],

                    Center(
                      child: Column(
                        children: [
                          Stack(
                            children: [
                              Container(
                                width: 120,
                                height: 120,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white,
                                  border: Border.all(
                                    color: const Color(0xffE673B2),
                                    width: 2,
                                  ),
                                  image: DecorationImage(
                                    image: _getImageProvider(),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                child:
                                    (_pickedImage == null &&
                                            (_logoUrl == null ||
                                                _logoUrl!.isEmpty))
                                        ? const Icon(
                                          Icons.business,
                                          size: 50,
                                          color: Colors.grey,
                                        )
                                        : null,
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: InkWell(
                                  onTap: _pickImage,
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: const BoxDecoration(
                                      color: Color(0xffE673B2),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.edit,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            "Tap to change company logo",
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                          Text(
                            "(This will update profile photos for all team members)",
                            style: TextStyle(
                              fontSize: 10,
                              color: const Color(0xffE673B2),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 40),

                    _buildLabel("COMPANY NAME"),
                    TextFormField(
                      controller: _nameController,
                      decoration: _inputDeco("Enter your WO name"),
                    ),
                    const SizedBox(height: 20),

                    _buildLabel("INVOICE BANK DETAILS"),
                    TextFormField(
                      controller: _bankController,
                      maxLines: 3,
                      decoration: _inputDeco(
                        "e.g. BCA 1234567890 a/n Vow Wedding",
                      ),
                    ),
                    const SizedBox(height: 20),

                    _buildLabel("INVOICE FOOTER NOTES"),
                    TextFormField(
                      controller: _notesController,
                      maxLines: 2,
                      decoration: _inputDeco(
                        "e.g. Thank you for your business!",
                      ),
                    ),
                    const SizedBox(height: 40),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveSettings,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xffE673B2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child:
                            _isSaving
                                ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                                : Text(
                                  "SAVE CHANGES",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                      ),
                    ),
                  ],
                ),
                ),
                
              ),
    );
  }

  ImageProvider _getImageProvider() {
    if (_pickedImage != null) {
      return NetworkImage(_pickedImage!.path);
    } else if (_logoUrl != null && _logoUrl!.isNotEmpty) {
      return NetworkImage(_logoUrl!);
    }
    return const AssetImage(
      'assets/placeholder.png',
    ); 
  }

  Widget _buildLabel(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: Colors.grey,
      ),
    ),
  );

  InputDecoration _inputDeco(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Color(0xffEFE8F3),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }
}
