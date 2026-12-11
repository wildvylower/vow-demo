import 'package:flutter/material.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:responsive_framework/responsive_framework.dart';

// Currency formatter
final currencyFormatter = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);


ColumnWidgetModel getInvoiceColumnList(
  BuildContext context,
  double effectiveScale,
) {
  final isMobile = ResponsiveBreakpoints.of(context).isMobile;

  List<ColumnHeaderModel> columnList = [
    ColumnHeaderModel(
      id: 1,
      slug: "number",
      label: "Invoice No.",
      orderNumber: 1,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: isMobile ? 35 : 25,
    ),
    ColumnHeaderModel(
      id: 2,
      slug: "item",
      label: "Item",
      orderNumber: 2,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: isMobile ? 45 : 30,
    ),
    ColumnHeaderModel(
      id: 3,
      slug: "date",
      label: "Date",
      orderNumber: 3,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: isMobile ? 30 : 25,
    ),
    ColumnHeaderModel(
      id: 4,
      slug: "amount",
      label: "Amount",
      orderNumber: 4,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: isMobile ? 35 : 25,
    ),
    ColumnHeaderModel(
      id: 5,
      slug: "status",
      label: "Status",
      orderNumber: 5,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: isMobile ? 25 : 20,
    ),
    ColumnHeaderModel(
      slug: "actions",
      label: 'Actions',
      orderNumber: 6,
      columnType: RowFieldWidgetType.customWidget,
      fixedWidth: isMobile ? 20 : 20,
    ),
  ];

  return ColumnWidgetModel(
    columnsList: columnList,
    backgroundColor: const Color(0xffF799BB),
    headerBorder: true,
    headerBorderColor: Colors.black,
    style: GoogleFonts.montserrat(
      color: Colors.white,
      fontSize: 12,
      fontWeight: FontWeight.bold,
    ),
  );
}

List<RowWidgetModel> getInvoiceTableData({
  required BuildContext context,
  required double effectiveScale,
  List<Map<String, dynamic>>? invoiceData,
  Function(Map<String, dynamic>)? onEdit,
  Function(Map<String, dynamic>)? onDelete,
  Function(Map<String, dynamic>)? onGeneratePdf,
  Function(Map<String, dynamic>, String)? onStatusChange,
}) {
  final isMobile = ResponsiveBreakpoints.of(context).isMobile;
  final columnWidgetModel = getInvoiceColumnList(context, effectiveScale);
  List<RowWidgetModel> rows = [];
  final dataToUse = invoiceData ?? [];

  for (var item in dataToUse) {
    Color statusColor = Colors.black;
    String statusText = (item['status'] ?? '-').toString().toUpperCase();
    if (statusText == 'PAID') statusColor = Colors.green;
    if (statusText == 'DP') statusColor = Colors.orange;
    if (statusText == 'PENDING') statusColor = Colors.red;

    String dateDisplay = item['issue_date'] ?? '-';

    rows.add(
      RowWidgetModel(
        rowFieldList: [
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[0],
            value: item['invoice_number'] ?? '-',
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
              fontWeight: FontWeight.bold,
            ),
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[1],
            value: item['item_name'] ?? '-',
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[2],
            value: dateDisplay,
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[3],
            value: item['amount'] ?? '0',
            style: GoogleFonts.montserrat(
              color: const Color(0xffE673B2),
              fontSize: 12 * effectiveScale,
              fontWeight: FontWeight.bold,
            ),
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[4],
            value: statusText,
            style: GoogleFonts.montserrat(
              color: statusColor,
              fontSize: 12 * effectiveScale,
              fontWeight: FontWeight.bold,
            ),
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[5],
            value: _invoiceActionButtons(
              item,
              context,
              effectiveScale,
              isMobile,
              onEdit: onEdit,
              onDelete: onDelete,
              onGeneratePdf: onGeneratePdf,
            ),
          ),
        ],
      ),
    );
  }
  return rows;
}

Widget _invoiceActionButtons(
  Map<String, dynamic> item,
  BuildContext context,
  double effectiveScale,
  bool isMobile, {
  Function(Map<String, dynamic>)? onEdit,
  Function(Map<String, dynamic>)? onDelete,
  Function(Map<String, dynamic>)? onGeneratePdf,
}) {
  if (isMobile) {
    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      color: Colors.white,
      surfaceTintColor: Colors.white,
      icon: FaIcon(
        FontAwesomeIcons.ellipsisVertical,
        size: 16 * effectiveScale,
        color: Colors.grey,
      ),
      onSelected: (value) {
        if (value == 'edit') onEdit?.call(item);
        if (value == 'pdf') onGeneratePdf?.call(item);
        if (value == 'delete') onDelete?.call(item);
      },
      itemBuilder: (context) {
        return [
          PopupMenuItem(
            value: 'edit',
            child: Row(
              children: [
                const Icon(Icons.edit, color: Colors.black, size: 20),
                const SizedBox(width: 10),
                Text("Edit", style: GoogleFonts.montserrat(fontSize: 12)),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'pdf',
            child: Row(
              children: [
                const Icon(Icons.picture_as_pdf, color: Colors.red, size: 20),
                const SizedBox(width: 10),
                Text(
                  "Download PDF",
                  style: GoogleFonts.montserrat(fontSize: 12),
                ),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'delete',
            child: Row(
              children: [
                const Icon(Icons.delete, color: Color(0xffDE6060), size: 20),
                const SizedBox(width: 10),
                Text(
                  "Delete",
                  style: GoogleFonts.montserrat(
                    fontSize: 12,
                    color: const Color(0xffDE6060),
                  ),
                ),
              ],
            ),
          ),
        ];
      },
    );
  }

  return Row(
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      IconButton(
        icon: Icon(
          Icons.edit,
          size: 12 * effectiveScale,
          color: Colors.black,
        ),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
        onPressed: () => onEdit?.call(item),
        tooltip: "Edit Invoice",
      ),
      SizedBox(width: 4 * effectiveScale),
      IconButton(
        icon: FaIcon(
          FontAwesomeIcons.filePdf,
          size: 12 * effectiveScale,
          color: Colors.red,
        ),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
        onPressed: () => onGeneratePdf?.call(item),
        tooltip: "Download PDF",
      ),
      SizedBox(width: 4 * effectiveScale),
      IconButton(
        icon: Icon(
          Icons.delete,
          size: 12 * effectiveScale,
          color: const Color(0xffDE6060),
        ),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
        onPressed: () => onDelete?.call(item),
        tooltip: "Delete",
      ),
    ],
  );
}
