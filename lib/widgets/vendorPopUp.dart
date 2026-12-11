import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:responsive_framework/responsive_framework.dart';

class VendorDetailPopup extends StatelessWidget {
  final Map<String, dynamic> vendorData;

  const VendorDetailPopup({super.key, required this.vendorData});

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final scale = isMobile ? 1.0 : 0.8;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        padding: EdgeInsets.all(24 * scale),
        width: isMobile ? double.infinity : 500 * scale,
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
                child: Column(
                  children: [
                    Container(
                      width: 100 * scale,
                      height: 100 * scale,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        shape: BoxShape.circle,
                        image: const DecorationImage(
                          image: AssetImage('images/vendor.png'),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    SizedBox(height: 16 * scale),
                    Text(
                      vendorData['name'] ?? 'Vendor Name',
                      style: GoogleFonts.montserrat(
                        fontSize: 20 * scale,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 8 * scale),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xffE673B2).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        (vendorData['category'] ?? '-')
                            .toString()
                            .toUpperCase(),
                        style: GoogleFonts.montserrat(
                          fontSize: 12 * scale,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xffE673B2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 30 * scale),

              _buildDetailRow(
                FontAwesomeIcons.user,
                "Contact Person",
                vendorData['contact_person'],
                scale,
              ),
              SizedBox(height: 16 * scale),
              _buildDetailRow(
                FontAwesomeIcons.envelope,
                "Email",
                vendorData['email'],
                scale,
              ),
              SizedBox(height: 16 * scale),
              _buildDetailRow(
                FontAwesomeIcons.whatsapp,
                "Phone",
                vendorData['phone'],
                scale,
              ),
              SizedBox(height: 16 * scale),
              _buildDetailRow(
                FontAwesomeIcons.locationDot,
                "Address",
                vendorData['address'],
                scale,
              ),
              SizedBox(height: 16 * scale),
              _buildDetailRow(
                FontAwesomeIcons.noteSticky,
                "Notes",
                vendorData['notes'],
                scale,
              ),

              SizedBox(height: 30 * scale),

              Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xffE673B2),
                    padding: EdgeInsets.symmetric(
                      horizontal: 40 * scale,
                      vertical: 16 * scale,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    "CLOSE",
                    style: GoogleFonts.montserrat(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      fontSize: 14 * scale,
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

  Widget _buildDetailRow(
    IconData icon,
    String label,
    String? value,
    double scale,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 24 * scale,
          child: FaIcon(icon, size: 18 * scale, color: Colors.grey[600]),
        ),
        SizedBox(width: 12 * scale),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.montserrat(
                  fontSize: 12 * scale,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[600],
                ),
              ),
              SizedBox(height: 4 * scale),
              Text(
                value != null && value.isNotEmpty ? value : '-',
                style: GoogleFonts.montserrat(
                  fontSize: 14 * scale,
                  color: Colors.black87,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
