import 'dart:typed_data';
import 'dart:convert'; 
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';

class PdfInvoiceApi {
  static final currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'IDR ',
    decimalDigits: 0,
  );
  static final dateFormat = DateFormat('dd MMMM yyyy');

  static Future<void> generate(Map<String, dynamic> invoice) async {
    final pdf = pw.Document();

    final double subtotal = (invoice['subtotal'] ?? 0).toDouble();
    final double discountPercent = (invoice['discount'] ?? 0).toDouble();
    final double taxPercent = (invoice['tax_rate'] ?? 0).toDouble();

    final double discountAmount = subtotal * (discountPercent / 100);
    final double taxable = subtotal - discountAmount;
    final double taxAmount = taxable * (taxPercent / 100);
    final double total = taxable + taxAmount;

  
    final company = invoice['company'] ?? {};
    final String companyName = company['company_name'] ?? 'VOW ORGANIZER';
    final String bankDetails =
        company['invoice_bank_details'] ??
        'Bank: BCA\nAccount Name: VOW ORGANIZER\nAccount No: 123 456 7890';
    final String footerNotes =
        company['invoice_footer_notes'] ??
        'Note: Please include invoice number in transfer news.';

 
    final String status =
        (invoice['status'] ?? 'PENDING').toString().toUpperCase();
    PdfColor statusColor = PdfColors.red;
    if (status == 'PAID') statusColor = PdfColors.green;
    if (status == 'DP') statusColor = PdfColors.orange;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (pw.Context context) {
          return [
            _buildHeader(invoice, companyName),
            pw.SizedBox(height: 30),

            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _buildTitle(invoice),
             
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: statusColor, width: 2),
                    borderRadius: pw.BorderRadius.circular(5),
                  ),
                  child: pw.Text(
                    status,
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),

            pw.SizedBox(height: 20),

            _buildInvoiceTable(invoice, subtotal),
            pw.SizedBox(height: 20),

            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  flex: 6,
                  child: _buildPaymentInfo(bankDetails, footerNotes),
                ),
                pw.SizedBox(width: 20),
                pw.Expanded(
                  flex: 4,
                  child: _buildTotalSection(
                    subtotal: subtotal,
                    discountAmount: discountAmount,
                    taxAmount: taxAmount,
                    total: total,
                  ),
                ),
              ],
            ),
            pw.Spacer(),
            _buildFooter(),
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Invoice_${invoice['invoice_number'] ?? 'Draft'}.pdf',
    );
  }

  static pw.Widget _buildHeader(
    Map<String, dynamic> invoice,
    String companyName,
  ) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'INVOICE TO:',
              style: pw.TextStyle(
                fontSize: 10,
                color: PdfColors.grey700,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 5),
            pw.Text(
              (invoice['projects']?['client_name'] ?? 'CLIENT')
                  .toString()
                  .toUpperCase(),
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              companyName.toUpperCase(),
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.pink400,
              ),
            ),
            pw.Text(
              'Wedding Management',
              style: const pw.TextStyle(fontSize: 10),
            ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _buildTitle(Map<String, dynamic> invoice) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'INVOICE',
          style: pw.TextStyle(
            fontSize: 24,
            fontWeight: pw.FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        pw.SizedBox(height: 10),
        pw.Row(
          children: [
            _buildLabelValue('INVOICE NO', invoice['invoice_number'] ?? '-'),
            pw.SizedBox(width: 40),
            _buildLabelValue('DATE', _formatDate(invoice['issue_date'])),
          ],
        ),
      ],
    );
  }

  static pw.Widget _buildLabelValue(String label, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: 9,
            color: PdfColors.grey700,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.Text(value, style: const pw.TextStyle(fontSize: 11)),
      ],
    );
  }

  static pw.Widget _buildInvoiceTable(
    Map<String, dynamic> invoice,
    double subtotal,
  ) {
    final headers = ['Item', 'Description', 'Qty', 'Price', 'Total'];
    List<List<String>> data = [];

    try {
      final desc = invoice['item_description'];
      if (desc != null && desc.toString().startsWith('[')) {
        List<dynamic> items = jsonDecode(desc);
        for (var item in items) {
          double p = double.tryParse(item['price'].toString()) ?? 0;
          double q = double.tryParse(item['qty'].toString()) ?? 0;
          data.add([
            item['name'],
            item['desc'] ?? '-',
            item['qty'].toString(),
            currencyFormat.format(p),
            currencyFormat.format(p * q),
          ]);
        }
      } else {
        data.add([
          invoice['item_name'] ?? 'Item',
          (invoice['item_description'] ?? '').toString().trim(),
          (invoice['quantity'] ?? 1).toString(),
          currencyFormat.format(subtotal), 
          currencyFormat.format(subtotal),
        ]);
      }
    } catch (e) {
      data.add([
        invoice['item_name'] ?? 'Item',
        '-',
        '1',
        currencyFormat.format(subtotal),
        currencyFormat.format(subtotal),
      ]);
    }

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: data,
      border: null,
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
      headerDecoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.grey, width: 1),
          top: pw.BorderSide(color: PdfColors.grey, width: 1),
        ),
      ),
      rowDecoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
        ),
      ),
      cellHeight: 30,
      cellAlignments: {
        0: pw.Alignment.centerLeft,
        1: pw.Alignment.centerLeft,
        2: pw.Alignment.center,
        3: pw.Alignment.centerRight,
        4: pw.Alignment.centerRight,
      },
      cellStyle: const pw.TextStyle(fontSize: 10),
      cellPadding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 5),
    );
  }

  static pw.Widget _buildPaymentInfo(String bankInfo, String notes) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          "Payment Details:",
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
        ),
        pw.SizedBox(height: 5),
        pw.Text(bankInfo, style: const pw.TextStyle(fontSize: 10)),
        pw.SizedBox(height: 10),
        pw.Text(
          notes,
          style: pw.TextStyle(
            fontSize: 9,
            fontStyle: pw.FontStyle.italic,
            color: PdfColors.grey600,
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildTotalSection({
    required double subtotal,
    required double discountAmount,
    required double taxAmount,
    required double total,
  }) {
    return pw.Column(
      children: [
        _buildSummaryRow("Sub-Total", currencyFormat.format(subtotal)),
        if (discountAmount > 0)
          _buildSummaryRow(
            "Discount",
            "- ${currencyFormat.format(discountAmount)}",
            color: PdfColors.red,
          ),
        if (taxAmount > 0)
          _buildSummaryRow("Tax", currencyFormat.format(taxAmount)),
        pw.Divider(),
        _buildSummaryRow(
          "Total",
          currencyFormat.format(total),
          isBold: true,
          fontSize: 14,
        ),
      ],
    );
  }

  static pw.Widget _buildSummaryRow(
    String label,
    String value, {
    bool isBold = false,
    double fontSize = 10,
    PdfColor? color,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: fontSize,
              fontWeight: isBold ? pw.FontWeight.bold : null,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: fontSize,
              fontWeight: isBold ? pw.FontWeight.bold : null,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildFooter() {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Text(
          "THANK YOU",
          style: pw.TextStyle(
            fontSize: 16,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.grey800,
          ),
        ),
        pw.SizedBox(height: 5),
        pw.Container(height: 1, color: PdfColors.pink400, width: 100),
      ],
    );
  }

  static String _formatDate(String? dateStr) {
    if (dateStr == null) return '-';
    try {
      return dateFormat.format(DateTime.parse(dateStr));
    } catch (e) {
      return dateStr;
    }
  }
}
