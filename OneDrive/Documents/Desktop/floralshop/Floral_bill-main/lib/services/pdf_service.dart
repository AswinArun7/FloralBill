import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/models.dart';
import './boxes.dart';

Future<void> generateInvoice(Sale sale) async {
  final doc = pw.Document();

  doc.addPage(
    pw.Page(
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('Invoice', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 20),
            pw.Text('Invoice ID: ${sale.id}'),
            pw.Text('Date: ${DateFormat('yyyy-MM-dd HH:mm').format(sale.date)}'),
            if (sale.customerName.isNotEmpty) pw.Text('Customer Name: ${sale.customerName}'),
            if (sale.customerPhone.isNotEmpty) pw.Text('Customer Phone: ${sale.customerPhone}'),
            pw.SizedBox(height: 20),
            pw.Text('Items:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.Table.fromTextArray(
              headers: ['Product', 'Qty', 'Unit Price', 'Subtotal'],
              data: sale.items.map((item) {
                final product = Hive.box<Product>(Boxes.products).get(item.productId);
                return [
                  product?.name ?? 'Unknown',
                  '${item.qty.toStringAsFixed(product?.unit == UnitType.kg ? 1 : 0)} ${item.unitLabel}',
                  '₹${item.sellingPrice.toStringAsFixed(2)}',
                  '₹${item.subtotal.toStringAsFixed(2)}',
                ];
              }).toList(),
              border: pw.TableBorder.all(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              cellAlignment: pw.Alignment.centerRight,
              cellAlignments: {0: pw.Alignment.centerLeft},
            ),
            pw.SizedBox(height: 20),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Subtotal:'),
                pw.Text('₹${sale.items.fold(0.0, (a, b) => a + b.subtotal).toStringAsFixed(2)}'),
              ],
            ),
            if (sale.discount > 0)
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Discount:'),
                  pw.Text('-₹${sale.discount.toStringAsFixed(2)}'),
                ],
              ),
            pw.Divider(),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Total Amount:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.Text('₹${sale.totalAmount.toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              ],
            ),
            pw.SizedBox(height: 10),
            pw.Text('Payment Method: ${sale.payment.name.toUpperCase()}'),
          ],
        );
      },
    ),
  );

  await Printing.sharePdf(bytes: await doc.save(), filename: 'invoice_${sale.id}.pdf');
}
