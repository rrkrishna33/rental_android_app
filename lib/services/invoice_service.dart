import 'dart:typed_data';
import 'dart:io';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/booking.dart';
import '../models/customer.dart';
import 'settings_service.dart';

/// Builds and shares/prints a billing invoice PDF for a booking.
class InvoiceService {
  static Future<void> generateAndShare({
    required Booking booking,
    required Customer customer,
    required SettingsService settings,
  }) async {
    final bytes = await _buildPdf(booking: booking, customer: customer, settings: settings);
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'Invoice_${customer.name.replaceAll(' ', '_')}_${booking.id}.pdf',
    );
  }

  static Future<void> preview({
    required Booking booking,
    required Customer customer,
    required SettingsService settings,
  }) async {
    await Printing.layoutPdf(
      onLayout: (_) => _buildPdf(booking: booking, customer: customer, settings: settings),
    );
  }

  static Future<Uint8List> _buildPdf({
    required Booking booking,
    required Customer customer,
    required SettingsService settings,
  }) async {
    // Base14 PDF fonts don't include the ₹ glyph; Noto Sans does.
    final regularFont = await PdfGoogleFonts.notoSansRegular();
    final boldFont = await PdfGoogleFonts.notoSansBold();
    pw.MemoryImage? logo;
    final logoPath = settings.companyLogoPath;
    if (logoPath != null) {
      final logoFile = File(logoPath);
      if (await logoFile.exists()) {
        logo = pw.MemoryImage(await logoFile.readAsBytes());
      }
    }
    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
    );
    String currency(double value) => '₹${value.toStringAsFixed(0)}';

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  if (logo != null) ...[
                    pw.Container(width: 64, height: 64, child: pw.Image(logo, fit: pw.BoxFit.contain)),
                    pw.SizedBox(width: 12),
                  ],
                  pw.Expanded(
                    child: pw.Text(
                      settings.companyName.isEmpty ? 'Rental Manager' : settings.companyName,
                      style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                ],
              ),
              if (settings.companyAddress.isNotEmpty) pw.Text(settings.companyAddress),
              if (settings.companyPhone.isNotEmpty) pw.Text('Phone: ${settings.companyPhone}'),
              if (settings.companyEmail.isNotEmpty) pw.Text('Email: ${settings.companyEmail}'),
              pw.Divider(height: 24),
              pw.Text('INVOICE', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 8),
              pw.Text('Invoice Date: ${_formatDate(DateTime.now())}'),
              pw.Text('Booking Date: ${_formatDate(booking.bookingDate)}'),
              pw.Text('Event Date: ${_formatDate(booking.eventDate)}'),
              pw.SizedBox(height: 16),
              pw.Text('Bill To', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              pw.Text(customer.name),
              pw.Text(customer.phone),
              if (customer.address != null) pw.Text(customer.address!),
              pw.SizedBox(height: 20),
              pw.TableHelper.fromTextArray(
                headers: ['Item', 'Category', 'Qty'],
                data: booking.items
                    .map((item) => [item.itemName, item.category ?? '-', item.quantity.toString()])
                    .toList(),
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                cellAlignment: pw.Alignment.centerLeft,
              ),
              pw.SizedBox(height: 24),
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    _totalRow('Total Amount', currency(booking.totalAmount)),
                    _totalRow('Deposit Paid', currency(booking.depositAmount)),
                    pw.Divider(),
                    _totalRow(
                      'Balance Due',
                      currency(booking.balanceAmount),
                      bold: true,
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text(
                      booking.balancePaid ? 'Status: PAID IN FULL' : 'Status: BALANCE PENDING',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        color: booking.balancePaid ? PdfColors.green700 : PdfColors.orange700,
                      ),
                    ),
                  ],
                ),
              ),
              if (booking.specialNotes != null && booking.specialNotes!.isNotEmpty) ...[
                pw.SizedBox(height: 20),
                pw.Text('Notes', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.Text(booking.specialNotes!),
              ],
              pw.SizedBox(height: 30),
              pw.Text('Thank you for your business!', style: const pw.TextStyle(fontSize: 12)),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  static pw.Widget _totalRow(String label, String value, {bool bold = false}) {
    final style = pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal, fontSize: bold ? 14 : 12);
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Row(
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          pw.SizedBox(width: 140, child: pw.Text(label, style: style)),
          pw.Text(value, style: style),
        ],
      ),
    );
  }

  static String _formatDate(DateTime date) => '${date.day}/${date.month}/${date.year}';
}
