import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:e_akshar/services/app_notification_service.dart';
import 'package:iconsax/iconsax.dart';
import 'package:flutter/foundation.dart';

class Notifications extends StatefulWidget {
  const Notifications({super.key});

  @override
  State<Notifications> createState() => _Notificationtate();
}

class _Notificationtate extends State<Notifications> {
  Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  List<String> _detailLines(AppNotificationItem item) {
    final payload = item.payload;
    if (payload == null) return const <String>[];

    final notification = _asMap(payload['notification']);
    final details =
        _asMap(notification?['details']) ?? _asMap(payload['details']);
    final lines = <String>[];

    void addLine(String label, dynamic value) {
      final text = value?.toString().trim() ?? '';
      if (text.isNotEmpty) {
        lines.add('$label: $text');
      }
    }

    if (details != null) {
      addLine('Bill No', details['billNo']);
      addLine('Party', details['partyName']);
      addLine('Date', details['date']);
      addLine('Items', details['items']);
      addLine('Taxable', details['taxableAmount']);
      addLine('Discount', details['discountAmount']);
      addLine('SGST', details['sgstAmount']);
      addLine('CGST', details['cgstAmount']);
      addLine('IGST', details['igstAmount']);
      addLine('Round off', details['roundOff']);
      addLine('Grand total', details['grandTotal']);
    }

    final products = payload['products'];
    if (products is List && products.isNotEmpty) {
      lines.add('Products: ${products.length}');
    }

    return lines;
  }

  List<String> _productPreview(AppNotificationItem item) {
    final payload = item.payload;
    if (payload == null) return const <String>[];

    final products = payload['products'];
    if (products is! List || products.isEmpty) return const <String>[];

    return products
        .take(3)
        .map((entry) {
          if (entry is Map) {
            final map = Map<String, dynamic>.from(entry);
            final description = map['description']?.toString().trim() ?? '';
            final qty = map['qty']?.toString().trim() ?? '';
            final amount = map['amount']?.toString().trim() ?? '';
            final parts = <String>[];
            if (description.isNotEmpty) parts.add(description);
            if (qty.isNotEmpty) parts.add('Qty $qty');
            if (amount.isNotEmpty) parts.add('₹$amount');
            return parts.join(' • ');
          }
          return entry.toString();
        })
        .where((value) => value.trim().isNotEmpty)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Notifications",
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Theme.of(context).textTheme.bodySmall?.color)),
        actions: [
          IconButton(
            tooltip: 'Mark all as read',
            onPressed: () => AppNotificationService.instance.markAllAsRead(),
            icon: Icon(Iconsax.tick_square,color: Theme.of(context).iconTheme.color,),
          ),
         
        ],
      ),
      body: ValueListenableBuilder<List<AppNotificationItem>>(
        valueListenable: AppNotificationService.instance.notifications,
        builder: (context, items, _) {
          if (items.isEmpty) {
            return Container(
              color: Theme.of(context).scaffoldBackgroundColor,
              width: double.infinity,
              height: double.infinity,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Image(
                      image: AssetImage("assets/portf_emp.png"),
                      height: 250.0,
                      width: 250.0,
                    ),
                  ],
                ),
              ),
            );
          }

          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 8,vertical: 10),
            decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(25),
          
            ),
            child: ListView.separated(
             
              itemCount: items.length,
              
              separatorBuilder: (context, index) => const SizedBox(height: 0),
              itemBuilder: (context, index) {
                bool lastIndex = index == items.length - 1;
                final item = items[index];
                final color = switch (item.kind) {
                  AppNotificationKind.created => const Color.fromARGB(155, 15, 157, 88),
                  AppNotificationKind.updated => const Color.fromARGB(155, 26, 71, 232),
                  AppNotificationKind.deleted => const Color.fromARGB(155, 217, 49, 37),
                  AppNotificationKind.warning => const Color.fromARGB(155, 242, 153, 0),
                  AppNotificationKind.info => const Color(0xFF5F6368),
                };

                return Dismissible(
                  key: ValueKey(item.id),
                  
                  direction: DismissDirection.startToEnd,
                  background: Container(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Icon(Iconsax.tick_square ,color: Theme.of(context).iconTheme.color),
                  ),
                  onDismissed: (_) =>
                      AppNotificationService.instance.markAsRead(item.id),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                     
                      border:!lastIndex? Border(bottom: BorderSide(
                        color: color.withValues(alpha: 0.15))):null,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () async {
                            if(!kDebugMode){ await AppNotificationService.instance
                                .markAsRead(item.id);
                            if (item.payload != null) {
                              // ignore: use_build_context_synchronously
                              if(!kDebugMode){ await AppNotificationService.instance
                                  .openNotification(
                                context,
                                jsonEncode(item.payload),
                              );
                            }
                          }}
                          },
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(item.title,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall),
                                     
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.end,
                                    children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    AppNotificationService.instance
                                        .kindLabel(item.kind),
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(
                                          color: color.withValues(alpha: 0.45),
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ),
                       ],),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: 
                                      Text(item.body,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyLarge?.copyWith(
                                                color: Theme.of(context)
                                                    .textTheme
                                                    .bodyLarge
                                                    ?.color
                                                    ?.withValues(alpha: 0.75),
                                                    fontSize: 13
                                              )),
                            ),
                          ],
                        ),
                      
                        if (_detailLines(item).isNotEmpty ||
                            _productPreview(item).isNotEmpty) ...[
                          ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            childrenPadding: const EdgeInsets.only(bottom: 15),
                            collapsedIconColor:
                                Theme.of(context).iconTheme.color,
                            iconColor:Theme.of(context).iconTheme.color,
                            
                            title: Text(
                              'View details',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: Theme.of(context).secondaryHeaderColor,
                                  ),
                            ),
                            children: [
                              if (_detailLines(item).isNotEmpty)
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: _detailLines(item).map((line) {
                                    return Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context)
                                            .secondaryHeaderColor
                                            .withValues(alpha: 0.32),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        line,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall?.copyWith(
                                              color: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.color
                                                  ?.withValues(alpha: 0.75),
                                            ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              if (_productPreview(item).isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Products',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    const SizedBox(height: 8),
                                    ..._productPreview(item).map(
                                      (line) => Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 6),
                                        child: Text(
                                          '• $line',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ],
                        const SizedBox(height: 2),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (item.source != null) ...[
                                  Text(
                                    item.source!,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                if (item.accountName != null && item.accountName!.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).primaryColor.withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: Theme.of(context).primaryColor.withValues(alpha: 0.15),
                                        width: 0.5,
                                      ),
                                    ),
                                    child: Text(
                                      item.accountName!,
                                      style: TextStyle(
                                        color: Theme.of(context).primaryColor,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            Text(
                              DateFormat('dd MMM, hh:mm a')
                                  .format(item.createdAt),
                              style: const TextStyle(
                                  color: Color(0xFF7A7A7A), fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
