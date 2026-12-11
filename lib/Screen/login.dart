import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vow_web/widgets/sidebar.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';
import 'package:vow_web/Screen/super_admin/super_admin_dashboard.dart';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => LoginState();
}

// class login ui
class LoginState extends State<Login> {
  late TextEditingController emailController;
  late TextEditingController passwordController;
  bool _isLoading = false;
  bool _isPasswordVisible = false; // State untuk visibility password

  @override
  void initState() {
    super.initState();
    emailController = TextEditingController();
    passwordController = TextEditingController();
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // 1-Click Demo Login
  Future<void> _quickLogin(String email, String password) async {
    if (_isLoading) return;
    emailController.text = email;
    passwordController.text = password;
    await _signIn();
  }

  // Untuk login
  Future<void> _signIn() async {
    // valisdasi input kosong
    if (emailController.text.isEmpty || passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Harap isi email dan password')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final supabase = Supabase.instance.client;

      // Supabase mengecek email dan password dari supaabase auth
      final AuthResponse res = await supabase.auth.signInWithPassword(
        email: emailController.text.trim(), //trim utk buang spasi
        password: passwordController.text.trim(),
      );
      // ambil data user kalo ada.
      final User? user = res.user;

      if (user != null) {
        // ambil data role dari tabel profiles
        final data =
            await supabase
                .from('profiles')
                .select('role')
                .eq('id', user.id)
                .maybeSingle();

        final String userRole = data?['role'] ?? 'client';

        if (mounted) {
          if (userRole == 'SUPER_ADMIN') {
            // Jika Super Admin, arahkan ke Dashboard Khusus
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const SuperAdminDashboard(),
              ),
            );
          } else {
            // Jika User biasa (WO, Client, Staff), arahkan ke Sidebar
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => Sidebar(userRole: userRole),
              ),
            );
          }
        }
      }
      // kalo gagal login
    } on AuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Login Gagal: ${e.message}')),
        ); //tampilkan pesan error
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Terjadi kesalahan: $e')),
        ); //kalo bukan error krn auth pesan errornya itu
      }
    } finally {
      if (mounted) setState(() => _isLoading = false); //loading selesai
    }
  }

  // fungsi utk buka whatsapp
  Future<void> _launchWhatsApp() async {
    const String phoneNumber = '6283838803083';
    const String message =
        'Hello! I would like to request an account for the VOW system. \n Email: \n Name: \n Company:';
    final Uri url = Uri.parse(
      'https://wa.me/$phoneNumber?text=${Uri.encodeComponent(message)}', //url utk langsung ke nomor dan isi pesan
    );
    

    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url'); //kalo gagal buka whatsapp
    }
  }

  //build ui login
  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return Scaffold(
      backgroundColor: const Color(0xffF799BB),
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: LayoutBuilder(
            //utk tentuin constraints ukuran layar
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth;
              // skala untuk ukuran ui, kalau mobile normal tdk perlu diperkecil, kalau bukan mobile cek dulu dia berapa persen ukurannya dan batasi supaya tidak lbh kecil dari 0.75 dan tidak lebih besar dari 1.0
              final scaleFactor =
                  isMobile ? 1.0 : (availableWidth / 1200).clamp(0.75, 1.0);
              // kolom login fields dll
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width:
                          isMobile
                              ? availableWidth * 0.9
                              : 400 *
                                  scaleFactor, //kalo mobile 90% layar, kalo bukan discale dari ukuran standar
                      padding: EdgeInsets.all(20 * scaleFactor),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10 * scaleFactor),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Welcome!',
                            style: TextStyle(
                              fontSize: 24 * scaleFactor,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Please login to continue!',
                            style: TextStyle(
                              fontSize: 16 * scaleFactor,
                              color: Colors.black,
                            ),
                          ),
                          const SizedBox(height: 20),

                          //autofill agar kalo user sdh pernah login di browser, bisa muncul rekomendasi email/password
                          AutofillGroup(
                            child: Column(
                              children: [
                                // email input
                                TextFormField(
                                  controller: emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  autofillHints: const [
                                    AutofillHints.email,
                                  ], //hint untuk browser
                                  decoration: InputDecoration(
                                    prefixIcon: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      child: FaIcon(
                                        FontAwesomeIcons.envelope,
                                        size: 16 * scaleFactor,
                                        color: const Color(0xffCBC5CF),
                                      ),
                                    ),
                                    prefixIconConstraints: const BoxConstraints(
                                      minWidth: 40,
                                      minHeight: 20,
                                    ),
                                    hintText: 'Email',
                                    hintStyle: TextStyle(
                                      fontSize: 14 * scaleFactor,
                                      color: const Color(0xffCBC5CF),
                                    ),
                                    filled: true,
                                    fillColor: const Color(0xffEFE8F3),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide.none,
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                  textInputAction:
                                      TextInputAction
                                          .next, // tombol next di keyboard
                                ),

                                SizedBox(height: 20 * scaleFactor),

                                // password input
                                TextFormField(
                                  controller: passwordController,
                                  obscureText:
                                      !_isPasswordVisible, // Toggle visibility
                                  autofillHints: const [
                                    AutofillHints.password,
                                  ], // Hint untuk browser
                                  decoration: InputDecoration(
                                    prefixIcon: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      child: FaIcon(
                                        FontAwesomeIcons.key,
                                        size: 16 * scaleFactor,
                                        color: const Color(0xffCBC5CF),
                                      ),
                                    ),
                                    prefixIconConstraints: const BoxConstraints(
                                      minWidth: 40,
                                      minHeight: 20,
                                    ),
                                    // Toggle Show/Hide Password Button
                                    suffixIcon: IconButton(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      constraints: const BoxConstraints(
                                        minWidth: 40,
                                      ),
                                      icon: FaIcon(
                                        _isPasswordVisible
                                            ? FontAwesomeIcons.eye
                                            : FontAwesomeIcons.eyeSlash,
                                        size: 16 * scaleFactor,
                                        color: const Color(0xffCBC5CF),
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _isPasswordVisible =
                                              !_isPasswordVisible; //kalo visible jd unvisible, kl unvisible jd visible
                                        });
                                      },
                                    ),
                                    hintText: 'Password',
                                    hintStyle: TextStyle(
                                      fontSize: 14 * scaleFactor,
                                      color: const Color(0xffCBC5CF),
                                    ),
                                    filled: true,
                                    fillColor: const Color(0xffEFE8F3),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide.none,
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                  textInputAction:
                                      TextInputAction
                                          .done, // tombol done di keyboard
                                  onFieldSubmitted: (value) {
                                    _signIn();
                                  },
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: 30 * scaleFactor),

                          // tombol login
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _signIn,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xffF799BB),
                                padding: EdgeInsets.symmetric(
                                  vertical: 15 * scaleFactor,
                                  horizontal: 50 * scaleFactor,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    20 * scaleFactor,
                                  ),
                                ),
                              ),
                              child:
                                  _isLoading
                                      ? SizedBox(
                                        height: 20 * scaleFactor,
                                        width: 20 * scaleFactor,
                                        child: const CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                      : Text(
                                        'Login',
                                        style: TextStyle(
                                          fontSize:
                                              isMobile ? 16 : 16 * scaleFactor,
                                          color: Colors.white,
                                        ),
                                      ),
                            ),
                          ),

                          const SizedBox(height: 20),

                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 20),
                            child: Divider(color: Colors.grey, thickness: 1),
                          ),

                          const SizedBox(height: 15),

                          // Demo Portfolio Section
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xffFFF2F7),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xffF799BB).withOpacity(0.6),
                              ),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.stars_rounded,
                                      color: Color(0xffE673B2),
                                      size: 18,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Access Portfolio Demo',
                                      style: TextStyle(
                                        fontSize:
                                            isMobile ? 13 : 13 * scaleFactor,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xffA84C82),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed:
                                        _isLoading
                                            ? null
                                            : () => _quickLogin(
                                              'demo.wo@vow.com',
                                              'Demo12345!',
                                            ),
                                    icon: const Icon(
                                      Icons.business_center_rounded,
                                      size: 16,
                                    ),
                                    label: Text(
                                      'Demo as WO Manager',
                                      style: TextStyle(
                                        fontSize:
                                            isMobile ? 13 : 13 * scaleFactor,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xffE673B2),
                                      foregroundColor: Colors.white,
                                      padding: EdgeInsets.symmetric(
                                        vertical: 12 * scaleFactor,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed:
                                        _isLoading
                                            ? null
                                            : () => _quickLogin(
                                              'admin@vow.com',
                                              'Admin12345!',
                                            ),
                                    icon: const Icon(
                                      Icons.admin_panel_settings_rounded,
                                      size: 16,
                                    ),
                                    label: Text(
                                      'Demo as Super Admin',
                                      style: TextStyle(
                                        fontSize:
                                            isMobile ? 13 : 13 * scaleFactor,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xffA84C82),
                                      side: const BorderSide(
                                        color: Color(0xffE673B2),
                                      ),
                                      padding: EdgeInsets.symmetric(
                                        vertical: 12 * scaleFactor,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 12),
                          TextButton.icon(
                            onPressed: _launchWhatsApp,
                            icon: const FaIcon(
                              FontAwesomeIcons.whatsapp,
                              size: 14,
                              color: Colors.green,
                            ),
                            label: Text(
                              'Request custom business account via WhatsApp',
                              style: TextStyle(
                                fontSize: isMobile ? 11 : 11 * scaleFactor,
                                color: Colors.grey.shade700,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '(Staff & Clients: Contact your Manager for access)',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: isMobile ? 10 : 10 * scaleFactor,
                              color: Colors.grey,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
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
}
