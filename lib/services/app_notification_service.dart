import 'dart:convert';
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:e_akshar/pages/add_voucher.dart';
import 'package:e_akshar/pages/multiple_group.dart';
import 'package:e_akshar/pages/multiple_ledger.dart';
import 'package:e_akshar/pages/vouchers.dart';
import 'package:e_akshar/pages/pdfview_screen.dart';
import 'package:e_akshar/pages/vouchers_types.dart';
// import 'package:e_akshar/pages/pending_dues_screen.dart';
import 'package:e_akshar/pages/accountledger.dart';
import 'package:e_akshar/services/connectivity_service.dart';
import 'package:e_akshar/services/update_service.dart';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/account_provider.dart';
import 'package:local_notifier/local_notifier.dart';
import 'dart:io' show Platform;

enum AppNotificationKind { created, updated, deleted, info, warning }

class AppNotificationItem {
  final String id;
  final String title;
  final String body;
  final AppNotificationKind kind;
  final DateTime createdAt;
  final String? source;
  final Map<String, dynamic>? payload;
  final bool isRead;
  final String? accountName;

  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.kind,
    required this.createdAt,
    this.source,
    this.payload,
    this.isRead = false,
    this.accountName,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'kind': kind.name,
        'createdAt': createdAt.toIso8601String(),
        'source': source,
        'payload': payload,
        'isRead': isRead,
        'accountName': accountName,
      };

  factory AppNotificationItem.fromJson(Map<String, dynamic> json) {
    return AppNotificationItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      kind: AppNotificationKind.values.firstWhere(
        (kind) => kind.name == json['kind'],
        orElse: () => AppNotificationKind.info,
      ),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      source: json['source']?.toString(),
      isRead: json['isRead'] == true,
      payload: json['payload'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['payload'] as Map)
          : null,
      accountName: json['accountName']?.toString(),
    );
  }
}

class AppNotificationService {
  AppNotificationService._();

  static final AppNotificationService instance = AppNotificationService._();
  static const _storageKey = 'app_notifications_v1';
  static const _readStorageKey = 'app_notifications_read_v1';
  static const _firestoreCollection = 'app_notifications';
  static const _deviceCollection = 'notification_devices';
  static const int _maxItems = 100;
  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'e_akshar_activity',
    'e-Akshar Activity',
    description: 'Voucher, ledger, and business activity notifications.',
    importance: Importance.high,
  );
  static const AndroidNotificationChannel _updateChannel =
      AndroidNotificationChannel(
    'e_akshar_update_channel',
    'App Updates',
    description: 'Notifications for e-Akshar app update downloads and status.',
    importance: Importance.low,
  );

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  FirebaseMessaging get _messaging => FirebaseMessaging.instance;
  final FlutterTts _tts = FlutterTts();

  final ValueNotifier<List<AppNotificationItem>> notifications =
      ValueNotifier<List<AppNotificationItem>>(<AppNotificationItem>[]);

  final Set<String> _seenRemoteIds = <String>{};
  final Set<String> _readIds = <String>{};
  void Function(String? payload)? onNotificationTap;

  bool _isLoaded = false;
  bool _isSystemReady = false;
  bool _isListening = false;
  bool _isMessagingReady = false;
  bool _hasHydratedRemoteNotifications = false;
  bool _ttsReady = false;
  bool _speechEnabled = false;
  StreamSubscription<bool>? _connectivitySubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _firestoreSubscription;

 
  Future<void> _initTts() async {
    if (_ttsReady) return;
    try {
      await _tts.setLanguage('en-IN');
      await _tts.setPitch(1.0);
      await _tts.setSpeechRate(0.5);
      _ttsReady = true;
    } catch (e) {
      if (kDebugMode) debugPrint('TTS init failed: $e');
      _ttsReady = false;
    }
  }

  String _buildSpeakTextForPayload(
      String title, Map<String, dynamic>? payload) {
    if (payload == null || payload.isEmpty) return '';
    final party = payload['partyName']?.toString() ??
        payload['clientName']?.toString() ??
        '';
    var amount = payload['primaryDetail']?.toString() ?? '';
    // normalize amount like '₹123.45' -> '123.45'
    amount = amount.replaceAll('₹', '').replaceAll(',', '').trim();
    final parts = <String>[];
    
    if (party.isNotEmpty) parts.add(party);
    if (amount.isNotEmpty) parts.add('amount $amount rupees');

    return parts.join(', ');
  } 

  Future<void> _speakIfEnabled(String text) async {
    final speakText = text.trim();
    if (speakText.isEmpty || !_ttsReady || _speechEnabled) return;
    await _tts.awaitSpeakCompletion(true);
    await _tts.speak(speakText);
  }

Future<void> initializeMessaging() async {
  if (_isMessagingReady) return;

  // Desktop doesn't support firebase_messaging
  if (Platform.isWindows || Platform.isLinux) {
    debugPrint('Desktop: using Firestore notifications');

    _isMessagingReady = true;
    return;
  }

  await FirebaseMessaging.instance.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );

  FirebaseMessaging.onMessage.listen(_handleRemoteMessage);

  FirebaseMessaging.onMessageOpenedApp.listen((message) {
    onNotificationTap?.call(jsonEncode(message.data));
  });

  final token = await _messaging.getToken();

  if (token != null) {
    await _saveDeviceToken(token);
  }

  FirebaseMessaging.instance.onTokenRefresh.listen(_saveDeviceToken);

  _isMessagingReady = true;
}

Future<void> _saveDeviceToken(String? token) async {
    if (token == null || token.isEmpty) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await FirebaseFirestore.instance
        .collection(_deviceCollection)
        .doc(token)
        .set({
      'token': token,
      'userId': user.uid,
      'email': user.email,
      'platform': defaultTargetPlatform.name,
      'updatedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
      'enabled': true,
    }, SetOptions(merge: true));
  }

  Future<void> _handleRemoteMessage(RemoteMessage message) async {
    final data = message.data;
    final id = data['id']?.toString();
    if (id != null && id.isNotEmpty) {
      if (_seenRemoteIds.contains(id)) {
        if (kDebugMode) {
          debugPrint('FCM message already seen/processed: $id');
        }
        return;
      }
      _seenRemoteIds.add(id);
    }

    final title = message.notification?.title ??
        data['title']?.toString() ??
        'Notification';
    final body = message.notification?.body ?? data['body']?.toString() ?? '';
    final kind = AppNotificationKind.values.firstWhere(
      (value) => value.name == data['kind'],
      orElse: () => AppNotificationKind.info,
    );
    final item = AppNotificationItem(
      id: id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      body: body,
      kind: kind,
      createdAt: DateTime.tryParse(data['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      source: data['source']?.toString(),
      payload: data,
      accountName: data['accountName']?.toString() ?? data['activeAccountName']?.toString(),
    );

    final currentIds = notifications.value.map((n) => n.id).toSet();
    if (currentIds.contains(item.id)) return;
    if (_readIds.contains(item.id)) return;

    notifications.value = <AppNotificationItem>[item, ...notifications.value]
        .take(_maxItems)
        .toList();

  

    // Speak aloud for receipt creation notifications
    try {
      final payloadMap = item.payload;
      final voucherType = payloadMap?['voucherType']?.toString();
      if (voucherType == 'Receipt' && kind == AppNotificationKind.created) {
        final speakText = _buildSpeakTextForPayload(item.title, payloadMap);
        await _speakIfEnabled(speakText);
      }
    } catch (e) {
      if (kDebugMode) debugPrint('TTS speak error: $e');
    }
  }

  Future<String?> getLaunchPayload() async {
    await initializeSystemNotifications();
    final details = await _plugin.getNotificationAppLaunchDetails();
    final notificationResponse = details?.notificationResponse;
    final payload = notificationResponse?.payload;
    if (payload == null || payload.isEmpty) return null;
    return payload;
  }

  Future<Map<String, dynamic>?> _fetchVoucherByPayload(
      Map<String, dynamic> data) async {
    final voucherType = data['voucherType']?.toString();
    final voucherId = data['voucherId']?.toString();
    if (voucherType == null || voucherId == null || voucherId.isEmpty) {
      return null;
    }

    final collection = _collectionForVoucherType(voucherType);
    if (collection == null) return null;

    try {
      final prefs = await SharedPreferences.getInstance();
      final activeAccountId = data['accountId']?.toString() ?? prefs.getString('activeAccountId') ?? 'akshar_depo';
      final snapshot = await FirebaseFirestore.instance
          .collection('accounts')
          .doc(activeAccountId)
          .collection(collection)
          .doc(voucherId)
          .get();
      if (!snapshot.exists) return null;
      return snapshot.data();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed to load voucher for notification tap: $e');
      }
      return null;
    }
  }

  // String _displayAction(AppNotificationKind kind) {
  //   switch (kind) {
  //     case AppNotificationKind.created:
  //       return 'Added';
  //     case AppNotificationKind.updated:
  //       return 'Updated';
  //     case AppNotificationKind.deleted:
  //       return 'Deleted';
  //     case AppNotificationKind.info:
  //       return 'Saved';
  //     case AppNotificationKind.warning:
  //       return 'Updated';
  //   }
  // }

  String _buildProfessionalBody({
    required AppNotificationKind kind,
    required String fallbackBody,
    Map<String, dynamic>? payload,
  }) {
    if (payload == null || payload.isEmpty) return fallbackBody;

    Map<String, dynamic>? asMap(dynamic value) {
      if (value is Map<String, dynamic>) {
        return value;
      }
      if (value is Map) {
        return Map<String, dynamic>.from(value);
      }
      return null;
    }

    final module = payload['module']?.toString().toLowerCase() ?? '';
    final entityType = payload['entityType']?.toString().toLowerCase() ?? '';
    final entityName = payload['entityName']?.toString() ?? '';
    final identifier = payload['identifier']?.toString() ?? '';
    final partyName = payload['partyName']?.toString() ?? '';
    final primaryDetail = payload['primaryDetail']?.toString() ?? '';
    final secondaryDetail = payload['secondaryDetail']?.toString() ?? '';
    final changedField = payload['changedField']?.toString() ?? '';
    final newValue = payload['newValue']?.toString() ?? '';
    final notification = asMap(payload['notification']);
    final compactBody = notification?['compactBody']?.toString().trim() ?? '';

    String actionWord() {
      switch (kind) {
        case AppNotificationKind.created:
          return 'Created';
        case AppNotificationKind.updated:
          return 'Updated';
        case AppNotificationKind.deleted:
          return 'Deleted';
        case AppNotificationKind.info:
          return 'Saved';
        case AppNotificationKind.warning:
          return 'Updated';
      }
    }

    String clean(String value) => value.trim();

    if (compactBody.isNotEmpty) {
      return compactBody;
    }

    String buildDetails(List<String> parts) {
      return parts.where((part) => part.trim().isNotEmpty).join(' - ');
    }

    if (module == 'voucher' || entityType.contains('sales')) {
      final billNo = clean(entityName.isNotEmpty ? entityName : identifier);
      final party = clean(partyName);
      final details = <String>[];
      if (party.isNotEmpty) details.add(party);
      if (primaryDetail.isNotEmpty) details.add(primaryDetail);
      if (secondaryDetail.isNotEmpty) details.add(secondaryDetail);

      final type = entityType.isNotEmpty ? entityType : (payload['voucherType']?.toString().toLowerCase() ?? '');
      String label = 'Bill';
      if (type.contains('sales') || type.contains('bill')) {
        label = 'Bill';
      } else if (type.contains('purchase')) {
        label = 'Purchase';
      } else if (type.contains('receipt')) {
        label = 'Receipt';
      } else if (type.contains('payment')) {
        label = 'Payment';
      } else if (type.contains('credit')) {
        label = 'Credit Note';
      } else if (type.contains('debit')) {
        label = 'Debit Note';
      }

      final body = buildDetails([
        '$label ${billNo.isNotEmpty ? billNo : 'record'} ${actionWord()}',
        ...details,
      ]);
      return body.isNotEmpty ? body : fallbackBody;
    }

    if (module == 'ledger' || entityType == 'ledger') {
      final ledgerName = clean(entityName.isNotEmpty ? entityName : identifier);
      final details = <String>[];
      if (kind == AppNotificationKind.created) {
        if (primaryDetail.isNotEmpty) details.add(primaryDetail);
        if (secondaryDetail.isNotEmpty) details.add(secondaryDetail);
      } else if (changedField.isNotEmpty) {
        details.add(
            newValue.isNotEmpty ? '$changedField: $newValue' : changedField);
      }
      final body = buildDetails([
        'Ledger${ledgerName.isNotEmpty ? ': $ledgerName' : ''} ${actionWord()}',
        ...details,
      ]);
      return body.isNotEmpty ? body : fallbackBody;
    }

    if (module == 'group' || entityType == 'group') {
      final groupName = clean(entityName.isNotEmpty ? entityName : identifier);
      final details = <String>[];
      if (kind == AppNotificationKind.created) {
        if (primaryDetail.isNotEmpty) details.add(primaryDetail);
        if (secondaryDetail.isNotEmpty) details.add(secondaryDetail);
      } else if (kind == AppNotificationKind.updated &&
          changedField.isNotEmpty) {
        details.add(
            newValue.isNotEmpty ? '$changedField: $newValue' : changedField);
      }
      final body = buildDetails([
        'Group${groupName.isNotEmpty ? ' $groupName' : ''} ${actionWord()}',
        ...details,
      ]);
      return body.isNotEmpty ? body : fallbackBody;
    }

    bool sameText(String left, String right) {
      final normalizedLeft = left.trim().toLowerCase();
      final normalizedRight = right.trim().toLowerCase();
      return normalizedLeft.isNotEmpty && normalizedLeft == normalizedRight;
    }

    final headParts = <String>[
      if (entityName.isNotEmpty && !sameText(entityName, identifier))
        '$entityName'
      else if (partyName.isNotEmpty &&
          !sameText(partyName, identifier) &&
          !sameText(partyName, entityName))
        '$partyName',
    ];

    final message =
        StringBuffer(headParts.where((part) => part.isNotEmpty).join(' '));

    if (primaryDetail.isNotEmpty) {
      message.write(' - $primaryDetail');
    }
    if (secondaryDetail.isNotEmpty) {
      message.write(' - $secondaryDetail');
    }

    if (kind == AppNotificationKind.updated && changedField.isNotEmpty) {
      message.write(' - $changedField');
      if (newValue.isNotEmpty) {
        message.write(' Updated to $newValue');
      }
    }

    final result = message.toString().trim();
    return result.isEmpty ? fallbackBody : result;
  }

  String? _collectionForVoucherType(String voucherType) {
    final type = voucherType.toLowerCase().trim();
    switch (type) {
      case 'sales':
        return 'bills';
      case 'credit note':
        return 'credit_notes';
      case 'debit note':
        return 'debit_notes';
      case 'purchase':
        return 'purchases';
      case 'receipt':
        return 'receipts';
      case 'payment':
        return 'payments';
      default:
        return null;
    }
  }

  Future<void> openNotification(BuildContext context, String? payload) async {
    if (payload == null || payload.isEmpty) return;

    Map<String, dynamic>? data;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map<String, dynamic>) {
        data = decoded;
      } else if (decoded is Map) {
        data = Map<String, dynamic>.from(decoded);
      }
    } catch (_) {
      return;
    }

    if (data == null) return;

    final action = data['action']?.toString();
    if (action == 'install_update') {
      final filePath = data['filePath']?.toString();
      if (filePath != null && filePath.isNotEmpty) {
        try {
          await UpdateService.installUpdate(filePath);
        } catch (e) {
          if (kDebugMode) {
            debugPrint('Failed to install update from notification tap: $e');
          }
        }
        return;
      }
    }

    final payloadAccountId = data['accountId']?.toString();
    if (payloadAccountId != null && payloadAccountId.isNotEmpty) {
      try {
        final accountProvider = Provider.of<AccountProvider>(context, listen: false);
        if (accountProvider.activeAccountId != payloadAccountId) {
          await accountProvider.setActiveAccount(payloadAccountId);
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Failed to switch active account: $e');
        }
      }
    }

    if (!context.mounted) return;

    final voucherType = data['voucherType']?.toString();
    final voucherId = data['voucherId']?.toString();
    final collection = data['collection']?.toString();
    final module = data['module']?.toString().toLowerCase();
    final navigator = Navigator.of(context);

    final voucherData = await _fetchVoucherByPayload(data);
    if (!context.mounted) return;
    final pdfUrl = voucherData?['url']?.toString() ?? '';

    if (pdfUrl.isNotEmpty && voucherType != null && voucherId != null) {
      navigator.push(MaterialPageRoute(
        builder: (_) => PdfViewScreen(
          pdfUrl: pdfUrl,
          title:
              'Voucher ${voucherData?['billNo'] ?? voucherData?['receiptNo'] ?? voucherData?['paymentNo'] ?? voucherData?['purchaseNo'] ?? voucherId}',
          docId: voucherId,
          voucherData: voucherData,
        ),
      ));
      return;
    }

    if (module == 'ledger') {
      final ledgerId = data['entityId']?.toString();
      if (ledgerId != null && ledgerId.isNotEmpty) {
        navigator.push(MaterialPageRoute(
          builder: (_) => MultipleLedgerScreen(initialLedgerId: ledgerId),
        ));
        return;
      }
      navigator.push(
          MaterialPageRoute(builder: (_) => const MultipleLedgerScreen()));
      return;
    }

    if (module == 'group') {
      final groupId = data['entityId']?.toString();
      if (groupId != null && groupId.isNotEmpty) {
        navigator.push(MaterialPageRoute(
          builder: (_) => MultipleGroup(initialGroupId: groupId),
        ));
        return;
      }
      navigator.push(MaterialPageRoute(builder: (_) => const MultipleGroup()));
      return;
    }

    // if (module == 'debtor_digest') {
    //   navigator.push(MaterialPageRoute(builder: (_) => const PendingDuesScreen()));
    //   return;
    // }

    if (module == 'debtor_alert') {
      final ledgerId = data['entityId']?.toString();
      if (ledgerId != null && ledgerId.isNotEmpty) {
        // Find ledger name/opening balance (we don't have it directly in payload)
        try {
          final prefs = await SharedPreferences.getInstance();
          final activeAccountId = data['accountId']?.toString() ?? prefs.getString('activeAccountId') ?? 'akshar_depo';
          final doc = await FirebaseFirestore.instance.collection('accounts').doc(activeAccountId).collection('ledgers').doc(ledgerId).get();
          if (doc.exists) {
            if (context.mounted) {
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => AccountLedger(
                ledgerId: ledgerId,
                ledgerName: doc.data()?['name'] ?? '',
                openingBalance: (doc.data()?['openingBalance'] ?? 0).toDouble(),
              )));
            }
            return;
          }
        } catch (e) {
          debugPrint('Error routing to debtor alert: $e');
        }
      }
    }

    navigator.push(MaterialPageRoute(
      builder: (_) {
        if (voucherType != null && voucherId != null && collection != null) {
          if (collection == 'voucherTypes') {
            return VoucherType();
          }

          if (collection == 'bills' ||
              collection == 'receipts' ||
              collection == 'payments' ||
              collection == 'purchases') {
            return AddVoucher(
              voucherType: voucherType,
              voucherId: voucherId,
              voucherData: voucherData,
            );
          }
        }

        return Vouchers();
      },
    ));
  }

  Future<void> initialize() async {
    if (_isLoaded) return;
    await initializeSystemNotifications();
    await initializeMessaging();
    await _initTts();
    final prefs = await SharedPreferences.getInstance();
    _speechEnabled = prefs.getBool('speech_notifications_enabled') ?? true;
    final readRaw = prefs.getString(_readStorageKey);
    if (readRaw != null && readRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(readRaw);
        if (decoded is List) {
          _readIds
            ..clear()
            ..addAll(decoded.map((value) => value.toString()));
        }
      } catch (e) {
        if (kDebugMode) debugPrint('Failed to load read notifications: $e');
      }
    }
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        final loadedNotifications = decoded
            .whereType<Map<String, dynamic>>()
            .map((entry) {
              final item = AppNotificationItem.fromJson(entry);
              _seenRemoteIds.add(item.id);
              return AppNotificationItem(
                id: item.id,
                title: item.title,
                body: item.body,
                kind: item.kind,
                createdAt: item.createdAt,
                source: item.source,
                payload: item.payload,
                isRead: _readIds.contains(item.id) || item.isRead,
                accountName: item.accountName,
              );
            })
            .toList();
        notifications.value = loadedNotifications
            .where((item) => !item.isRead)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

        if (loadedNotifications.any((item) => item.isRead)) {
          await _persistNotifications();
        }
      } catch (e) {
        if (kDebugMode) debugPrint('Failed to load notifications: $e');
      }
    }
    _connectivitySubscription ??=
        ConnectivityService.instance.connectionStream.listen((online) {
      if (online) {
        _startFirestoreListener();
      } else {
        _stopFirestoreListener();
      }
    });

    if (ConnectivityService.instance.currentStatus) {
      _startFirestoreListener();
    }
    _isLoaded = true;
  }

  void _startFirestoreListener() {
    if (_isListening) return;
    if (!ConnectivityService.instance.currentStatus) return;
    _isListening = true;

    _firestoreSubscription = FirebaseFirestore.instance
        .collection(_firestoreCollection)
        .orderBy('createdAt', descending: true)
        .limit(_maxItems)
        .snapshots()
        .listen((snapshot) async {
      final isInitialLoad = !_hasHydratedRemoteNotifications;

      if (isInitialLoad) {
        final remoteItems = snapshot.docs.map((doc) {
          final data = doc.data();
          _seenRemoteIds.add(doc.id);
          return AppNotificationItem.fromJson({
            'id': doc.id,
            ...data,
          });
        }).toList();

        final localIds = notifications.value.map((item) => item.id).toSet();
        final merged = <AppNotificationItem>[
          ...notifications.value,
          ...remoteItems.where(
            (item) =>
                !localIds.contains(item.id) && !_readIds.contains(item.id),
          ),
        ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

        notifications.value =
            merged.where((item) => !item.isRead).take(_maxItems).toList();
        _hasHydratedRemoteNotifications = true;
        return;
      }

      for (final change in snapshot.docChanges) {
        if (change.type != DocumentChangeType.added) continue;
        if (_seenRemoteIds.contains(change.doc.id)) continue;

        final data = change.doc.data();
        if (data == null) continue;
        _seenRemoteIds.add(change.doc.id);

        final item = AppNotificationItem.fromJson({
          'id': change.doc.id,
          ...data,
        });

        final currentIds = notifications.value.map((n) => n.id).toSet();
        if (currentIds.contains(item.id)) continue;

        if (_readIds.contains(item.id)) continue;

        notifications.value = <AppNotificationItem>[
          item,
          ...notifications.value
        ].take(_maxItems).toList();
      }
    }, onError: (error) {
      if (kDebugMode) {
        debugPrint('Firestore listener error: $error');
      }
    });
  }

  void _stopFirestoreListener() {
    _firestoreSubscription?.cancel();
    _firestoreSubscription = null;
    _isListening = false;
  }

  Future<void> record({
    required AppNotificationKind kind,
    required String title,
    required String body,
    String? source,
    Map<String, dynamic>? payload,
    String? accountName,
  }) async {
    await initialize();
    final prefs = await SharedPreferences.getInstance();
    final resolvedAccountName = accountName ?? prefs.getString('activeAccountName') ?? '';

    String prefixedTitle = title;
    if (resolvedAccountName.isNotEmpty) {
      final prefix1 = '$resolvedAccountName:';
      final prefix2 = '[$resolvedAccountName]';
      if (!title.trim().startsWith(prefix1) && !title.trim().startsWith(prefix2)) {
        prefixedTitle = '$resolvedAccountName: $title';
      }
    }

    final activeAccountId = prefs.getString('activeAccountId') ?? 'akshar_depo';
    final Map<String, dynamic> updatedPayload = payload != null 
        ? Map<String, dynamic>.from(payload) 
        : <String, dynamic>{};
    if (!updatedPayload.containsKey('accountId')) {
      updatedPayload['accountId'] = activeAccountId;
    }

    final resolvedBody = _buildProfessionalBody(
      kind: kind,
      fallbackBody: body,
      payload: updatedPayload,
    );
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final item = AppNotificationItem(
      id: id,
      title: prefixedTitle,
      body: resolvedBody,
      kind: kind,
      createdAt: DateTime.now(),
      source: source,
      payload: updatedPayload,
      accountName: resolvedAccountName,
    );

    notifications.value = <AppNotificationItem>[item, ...notifications.value]
        .take(_maxItems)
        .toList();

    _seenRemoteIds.add(id);
    await FirebaseFirestore.instance
        .collection(_firestoreCollection)
        .doc(id)
        .set(item.toJson());

    await _sendPushToDevices(item);

    await _showSystemNotification(item);

    final shouldSpeak = payload != null &&
        payload['voucherType']?.toString() == 'Receipt' &&
        kind == AppNotificationKind.created;
    if (shouldSpeak) {
      await _speakIfEnabled(_buildSpeakTextForPayload(title, payload));
    }

    await _persistNotifications();
    await _persistReadIds();
  }

  Future<void> setSpeechEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('speech_notifications_enabled', enabled);
    _speechEnabled = enabled;
  }

  Future<void> markAsRead(String id) async {
    await initialize();
    if (id.isEmpty || _readIds.contains(id)) return;
    _readIds.add(id);

    notifications.value =
        notifications.value.where((item) => item.id != id).toList();

    await _persistNotifications();
    await _persistReadIds();
  }

  Future<void> markAllAsRead() async {
    await initialize();
    final unreadIds = notifications.value.map((item) => item.id).toList();
    if (unreadIds.isEmpty) return;
    _readIds.addAll(unreadIds);

    notifications.value = <AppNotificationItem>[];

    await _persistNotifications();
    await _persistReadIds();
  }

@pragma('vm:entry-point')
  static void notificationTapBackground(NotificationResponse response) async {
  if (response.actionId == 'mark_as_read') {
    final payload = response.payload;
    if (payload != null && payload.isNotEmpty) {
      try {
        final data = jsonDecode(payload);
        final id = data['notification_id'] ?? data['id'];
        if (id != null) {
          final prefs = await SharedPreferences.getInstance();
          final readRaw = prefs.getString('app_notifications_read_v1');
          final Set<String> readIds = <String>{};
          if (readRaw != null && readRaw.isNotEmpty) {
            final decoded = jsonDecode(readRaw);
            if (decoded is List) {
              readIds.addAll(decoded.map((e) => e.toString()));
            }
          }
          readIds.add(id.toString());
          await prefs.setString('app_notifications_read_v1', jsonEncode(readIds.toList()));
        }
      } catch (e) {
        if (kDebugMode) debugPrint('Error in notificationTapBackground markAsRead: $e');
      }
    }
  }
}

  Future<void> _showSystemNotification(AppNotificationItem item) async {
    await initializeSystemNotifications();

    final payloadMap = Map<String, dynamic>.from(item.payload ?? <String, dynamic>{});
    payloadMap['notification_id'] = item.id;
    payloadMap['id'] = item.id;
    if (item.source != null) {
      payloadMap['source'] = item.source;
    }
    final jsonPayload = jsonEncode(payloadMap);

    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      final notification = LocalNotification(
        title: item.title,
        body: item.body,
        actions: [
          LocalNotificationAction(text: 'Mark as Read'),
        ],
      );

      notification.onClick = () {
        onNotificationTap?.call(jsonPayload);
      };

      notification.onClickAction = (actionIndex) {
        if (actionIndex == 0) {
          markAsRead(item.id);
        }
      };

      await notification.show();
      return;
    }

    const androidDetails = AndroidNotificationDetails(
      'e_akshar_activity',
      'e-Akshar Activity',
      channelDescription:
          'Voucher, ledger, and business activity notifications.',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction(
          'mark_as_read',
          'Mark as Read',
          cancelNotification: true,
        ),
      ],
    );

    const details = NotificationDetails(
      android: androidDetails,
    );

    await _plugin.show(
      item.id.hashCode,
      item.title,
      item.body,
      details,
      payload: jsonPayload,
    );
  }

  Future<void> initializeSystemNotifications() async {
    if (_isSystemReady) return;

    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      await localNotifier.setup(
        appName: 'e-Akshar',
        shortcutPolicy: ShortcutPolicy.requireCreate,
      );
      _isSystemReady = true;
      return;
    }

    const androidSettings =
        AndroidInitializationSettings('@mipmap/launcher_icon');

    const initSettings = InitializationSettings(
      android: androidSettings,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        if (response.actionId == 'mark_as_read') {
          final payload = response.payload;
          if (payload != null && payload.isNotEmpty) {
            try {
              final data = jsonDecode(payload);
              final id = data['notification_id'] ?? data['id'];
              if (id != null) {
                markAsRead(id.toString());
              }
            } catch (e) {
              if (kDebugMode) debugPrint('Error marking notification as read from response: $e');
            }
          }
        } else {
          onNotificationTap?.call(response.payload);
        }
      },
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    final androidImplementation =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidImplementation?.createNotificationChannel(_channel);
    await androidImplementation?.createNotificationChannel(_updateChannel);

    _isSystemReady = true;
  }

  int _lastNotifiedPercent = -1;

  Future<void> showUpdateProgressNotification({
    required int percent,
    required String version,
    int received = 0,
    int total = 0,
  }) async {
    await initializeSystemNotifications();

    if (Platform.isWindows) {
      if (percent == 0 || percent == 100 || (percent - _lastNotifiedPercent).abs() >= 20) {
        _lastNotifiedPercent = percent;
        final notification = LocalNotification(
          title: 'Downloading Update',
          body: '$percent% completed',
        );  
        await notification.show();
      }
      return;
    }

    final bodyText = total > 0
        ? '$percent% (${(received / (1024 * 1024)).toStringAsFixed(1)} MB / ${(total / (1024 * 1024)).toStringAsFixed(1)} MB)'
        : 'Downloading update... $percent%';

    final androidDetails = AndroidNotificationDetails(
      'e_akshar_update_channel',
      'App Updates',
      channelDescription:
          'Notifications for e-Akshar app update downloads and status.',
      importance: Importance.low,
      priority: Priority.low,
      showProgress: true,
      maxProgress: 100,
      progress: percent,
      ongoing: true,
      onlyAlertOnce: true,
    );

    final details = NotificationDetails(android: androidDetails);

    await _plugin.show(
      999111,
      'Downloading Update',
      bodyText,
      details,
    );
  }

  Future<void> showUpdateCompletedNotification({
    required String version,
    required String filePath,
  }) async {
    await initializeSystemNotifications();
    _lastNotifiedPercent = -1;

    if (Platform.isWindows) {
      final notification = LocalNotification(
        title: 'Update Downloaded',
        body: 'e-Akshar v$version download complete. Preparing to install...',
      );
      notification.onClick = () {
        onNotificationTap?.call(
          jsonEncode({'action': 'install_update', 'filePath': filePath}),
        );
      };
      await notification.show();
      return;
    }

    await _plugin.cancel(999111);

    const androidDetails = AndroidNotificationDetails(
      'e_akshar_activity',
      'e-Akshar Activity',
      channelDescription:
          'Voucher, ledger, and business activity notifications.',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      autoCancel: true,
    );

    const details = NotificationDetails(android: androidDetails);

    await _plugin.show(
      999112,
      'Update Ready to Install',
      'e-Akshar v$version downloaded successfully. Tap to install now.',
      details,
      payload: jsonEncode({'action': 'install_update', 'filePath': filePath}),
    );
  }

  Future<void> showUpdateFailedNotification({
    required String version,
  }) async {
    await initializeSystemNotifications();
    _lastNotifiedPercent = -1;

    if (Platform.isWindows) {
      final notification = LocalNotification(
        title: 'Update Failed',
        body: 'Failed to download update v$version.',
      );
      await notification.show();
      return;
    }

    await _plugin.cancel(999111);

    const androidDetails = AndroidNotificationDetails(
      'e_akshar_activity',
      'e-Akshar Activity',
      channelDescription:
          'Voucher, ledger, and business activity notifications.',
      importance: Importance.high,
      priority: Priority.high,
    );

    const details = NotificationDetails(android: androidDetails);

    await _plugin.show(
      999113,
      'Update Download Failed',
      'Failed to download update v$version. Please try again.',
      details,
    );
  }  Future<void> _sendPushToDevices(AppNotificationItem item) async {
    final payload = <String, dynamic>{
      'id': item.id,
      'title': item.title,
      'body': item.body,
      'kind': item.kind.name,
      'createdAt': item.createdAt.toIso8601String(),
      'source': item.source,
      ...?item.payload,
    };

    await FirebaseFirestore.instance
        .collection('notification_outbox')
        .doc(item.id)
        .set({
      'payload': payload,
      'createdAt': FieldValue.serverTimestamp(),
      'sent': false,
    });
  }

  Future<void> clear() async {
    await initialize();
    notifications.value = <AppNotificationItem>[];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }

  Future<void> _persistNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(notifications.value.map((item) => item.toJson()).toList()),
    );
  }

  Future<void> _persistReadIds() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_readStorageKey, jsonEncode(_readIds.toList()));
  }

  String kindLabel(AppNotificationKind kind) {
    switch (kind) {
      case AppNotificationKind.created:
        return 'Created';
      case AppNotificationKind.updated:
        return 'Updated';
      case AppNotificationKind.deleted:
        return 'Deleted';
      case AppNotificationKind.warning:
        return 'Warning';
      case AppNotificationKind.info:
        return 'Info';
    }
  }
}
