import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/providers/account_provider.dart';
import 'package:e_akshar/widget/responsive_home.dart';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:e_akshar/widget/sidebar.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/nav_provider.dart';
import 'dart:io' as Platform;
import 'package:e_akshar/widget/jumping_dots_loader.dart';

class ManageAccountsPage extends StatefulWidget {
  final bool entryFlow;

  const ManageAccountsPage({super.key, this.entryFlow = false});

  @override
  State<ManageAccountsPage> createState() => _ManageAccountsPageState();
}

class _ManageAccountsPageState extends State<ManageAccountsPage> {
  String? _selectedAccountId;

  static String _subtitleFor(Map<String, dynamic> account) {
    final gstin = (account['gstin'] ?? account['salesTaxNo'] ?? '').toString();
    final phone =
        (account['contactNo'] ?? account['phone'] ?? account['mobile'] ?? '')
            .toString();

    if (gstin.isNotEmpty) return 'GSTIN: $gstin';
    if (phone.isNotEmpty) return phone;
    return 'Open account details';
  }

  Future<void> _openAccountForm(
    BuildContext context, {
    Map<String, dynamic>? account,
  }) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AccountFormPage(account: account),
      ),
    );
  }

  void _openAccountFormDesktop(
    BuildContext context, {
    Map<String, dynamic>? account,
  }) {
    try {
      final nav = context.read<NavProvider>();
      if (account != null) {
        nav.openEditAccount(account['id'].toString());
      } else {
        nav.openCreateAccount();
      }
    } catch (_) {
      _openAccountForm(context, account: account);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AccountProvider>(
      builder: (context, accountProvider, child) {
        final accounts = accountProvider.accounts;
        final activeId = accountProvider.activeAccountId;
        final selectedId = _selectedAccountId ??
            (accounts.any((a) => a['id'] == activeId)
                ? activeId
                : (accounts.isNotEmpty ? accounts.first['id']?.toString() : null));

        return LayoutBuilder(
          builder: (context, constraints) {
            bool isDesktop = constraints.maxWidth > 800;

            Widget bodyWidget = accountProvider.isLoading
                ? const Center(child: JumpingDotsLoader())
                : accounts.isEmpty
                    ? _EmptyAccountsState(
                        entryFlow: widget.entryFlow,
                        onAdd: () => _openAccountForm(context),
                      )
                    : isDesktop
                        ? _buildDesktopSplitView(
                            context,
                            accountProvider,
                            accounts,
                            selectedId,
                          )
                        : _buildMobileList(
                            context,
                            accountProvider,
                            accounts,
                          );

            bool hasSidebarAncestor = false;
            try {
              Provider.of<NavProvider>(context, listen: false);
              if (ModalRoute.of(context)?.canPop != true) {
                hasSidebarAncestor = true;
              }
            } catch (_) {
              hasSidebarAncestor = false;
            }

            if (isDesktop && !hasSidebarAncestor) {
              Widget desktopContent = Scaffold(
                body: Row(
                  children: [
                    const DesktopSidebar(),
                    Expanded(
                      child: Scaffold(
                        appBar: AppBar(
                          automaticallyImplyLeading: !widget.entryFlow,
                          title: Text(widget.entryFlow ? 'Choose Account' : 'Manage Accounts'),
                        ),
                        body: bodyWidget,
                      ),
                    ),
                  ],
                ),
              );

              try {
                Provider.of<NavProvider>(context, listen: false);
                return desktopContent;
              } catch (_) {
                return ChangeNotifierProvider<NavProvider>(
                  create: (_) => NavProvider(),
                  child: desktopContent,
                );
              }
            }

            return Scaffold(
              appBar: AppBar(
                automaticallyImplyLeading: !widget.entryFlow,
                title: Text(widget.entryFlow ? 'Choose Account' : 'Manage Accounts'),
              ),
              floatingActionButton: isDesktop
                  ? null
                  : FloatingActionButton.extended(
                      onPressed: () {
                        Platform.Platform.isAndroid || Platform.Platform.isIOS
                            ? _openAccountForm(context)
                            : _openAccountFormDesktop(context);
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Add Account'),
                    ),
              body: bodyWidget,
            );
          },
        );
      },
    );
  }

  Widget _buildDesktopSplitView(
    BuildContext context,
    AccountProvider accountProvider,
    List<Map<String, dynamic>> accounts,
    String? selectedId,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left Column: Account Selection List
        SizedBox(
          width: 380,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  border: Border(
                    bottom: BorderSide(
                      color: Theme.of(context).dividerColor.withValues(alpha: 0.15),
                    ),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Accounts List',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).textTheme.bodySmall?.color,
                          ),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        Platform.Platform.isAndroid || Platform.Platform.isIOS
                            ? _openAccountForm(context)
                            : _openAccountFormDesktop(context);
                      },
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add Account', style: TextStyle(fontSize: 13)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: accounts.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final account = accounts[index];
                    final accountId = account['id']?.toString() ?? '';
                    final accountName = (account['name'] ??
                            account['displayName'] ??
                            accountId)
                        .toString();
                    final isSelected = accountId == selectedId;
                    final isActive = accountId == accountProvider.activeAccountId;

                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        setState(() {
                          _selectedAccountId = accountId;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.12)
                              : Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context)
                                    .dividerColor
                                    .withValues(alpha: 0.2),
                            width: isSelected ? 2.0 : 0.6,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: isSelected
                                  ? Theme.of(context)
                                      .colorScheme
                                      .primary
                                      .withValues(alpha: 0.2)
                                  : Colors.black.withValues(alpha: 0.04),
                              blurRadius: isSelected ? 10 : 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            _AccountLogoAvatar(account: account, radius: 26),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          accountName,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                                color: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall
                                                    ?.color,
                                              ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (isActive) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary
                                                .withValues(alpha: 0.2),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            'Active',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _subtitleFor(account),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: Theme.of(context)
                                              .secondaryHeaderColor,
                                          fontSize: 12,
                                        ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.arrow_forward_ios,
                              size: 16,
                              color: isSelected
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.color
                                      ?.withValues(alpha: 0.4),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 1,
          color: Theme.of(context).dividerColor.withValues(alpha: 0.15),
        ),
        // Right Column: Highlighted Active Account Details View
        Expanded(
          child: selectedId == null
              ? const Center(child: Text('Select an account to view details'))
              : AccountDetailsViewContent(
                  accountId: selectedId,
                  entryFlow: widget.entryFlow,
                ),
        ),
      ],
    );
  }

  Widget _buildMobileList(
    BuildContext context,
    AccountProvider accountProvider,
    List<Map<String, dynamic>> accounts,
  ) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: accounts.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final account = accounts[index];
        final accountId = account['id']?.toString() ?? '';
        final accountName = (account['name'] ??
                account['displayName'] ??
                accountId)
            .toString();
        final isActive = accountId == accountProvider.activeAccountId;

        return InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () async {
            await accountProvider.setActiveAccount(accountId);

            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (BuildContext context) {
                return const Center(
                  child: JumpingDotsLoader(),
                );
              },
            );

            await Future.delayed(const Duration(seconds: 3));

            if (context.mounted) {
              Navigator.of(context).pop();

              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => const ResponsiveHome(),
                ),
              );

              CustomSnackBar.show(
                context,
                message: 'Active Account : $accountName',
                type: SnackBarType.info,
              );
            }
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isActive
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context)
                        .dividerColor
                        .withValues(alpha: 0.2),
                width: isActive ? 1 : 0.6,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                _AccountLogoAvatar(account: account, radius: 28),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        accountName,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.color,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _subtitleFor(account),
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(
                              color: Theme.of(context)
                                  .secondaryHeaderColor,
                              fontSize: 13,
                            ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AccountDetailsPage(
                          accountId: accountId,
                          entryFlow: widget.entryFlow,
                        ),
                      ),
                    );
                  },
                  icon: Icon(
                    Icons.arrow_forward_ios,
                    size: 20,
                    color: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.color,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class AccountDetailsPage extends StatelessWidget {
  final String accountId;
  final bool entryFlow;

  const AccountDetailsPage({
    super.key,
    required this.accountId,
    this.entryFlow = false,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<AccountProvider>(
      builder: (context, accountProvider, child) {
        final account = accountProvider.getAccountById(accountId);
        final accountName = account != null
            ? (account['name'] ?? account['displayName'] ?? accountId).toString()
            : 'Account Details';

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                Navigator.pop(context);
              },
            ),
            title: Text(accountName),
          ),
          body: AccountDetailsViewContent(
            accountId: accountId,
            entryFlow: entryFlow,
          ),
        );
      },
    );
  }
}

class AccountDetailsViewContent extends StatelessWidget {
  final String accountId;
  final bool entryFlow;

  const AccountDetailsViewContent({
    super.key,
    required this.accountId,
    this.entryFlow = false,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<AccountProvider>(
      builder: (context, accountProvider, child) {
        final account = accountProvider.getAccountById(accountId);

        if (account == null) {
          return const Center(child: Text('Account not found'));
        }

        final accountName =
            (account['name'] ?? account['displayName'] ?? accountId).toString();
        final gstin =
            (account['gstin'] ?? account['salesTaxNo'] ?? '').toString();
        final bank = (account['bank'] ?? account['bankName'] ?? '').toString();
        final bankAc =
            (account['bankAc'] ?? account['bankAcNo'] ?? '').toString();
        final ifsc = (account['ifsc'] ?? '').toString();
        final contactNo = (account['contactNo'] ??
                account['phone'] ??
                account['mobile'] ??
                '')
            .toString();
        final address =
            (account['address'] ?? account['location'] ?? '').toString();

        final phone = (account['phone'] ?? '').toString();

        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 16,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _AccountLogoAvatar(account: account, radius: 42),
                  const SizedBox(height: 14),
                  Text(
                    accountName,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).textTheme.bodySmall?.color,
                        ),
                  ),
                  if (address.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      address,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            _InfoCard(
              title: 'Business Details',
              children: [
                _InfoRow(label: 'GSTIN', value: gstin),
                _InfoRow(label: 'Primary Contact', value: contactNo),
                if (phone.isNotEmpty) _InfoRow(label: 'Secondary Contact', value: phone),
              ],
            ),
            const SizedBox(height: 16),
            _InfoCard(
              title: 'Bank Details',
              children: [
                _InfoRow(label: 'Bank', value: bank),
                _InfoRow(label: 'Account No.', value: bankAc),
                _InfoRow(label: 'IFSC', value: ifsc),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).cardColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.primary,
                      width: 0.5,
                    ),
                  ),
                  elevation: 2,
                ),
                onPressed: () async {
                  await accountProvider.setActiveAccount(accountId);
                  if (!context.mounted) return;

                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (BuildContext context) {
                      return const Center(
                        child: JumpingDotsLoader(),
                      );
                    },
                  );

                  await Future.delayed(const Duration(seconds: 3));

                  if (context.mounted) {
                    if (Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                    }

                    if (entryFlow) {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ResponsiveHome(),
                        ),
                        (route) => false,
                      );
                    } else {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ResponsiveHome(),
                        ),
                      );
                    }

                    CustomSnackBar.show(
                      context,
                      message: 'Active Account : $accountName',
                      type: SnackBarType.info,
                    );
                  }
                },
                child: const Text('Continue with this Account >'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).cardColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.primary,
                      width: 0.5,
                    ),
                  ),
                  elevation: 2,
                ),
                onPressed: () async {
                  Platform.Platform.isAndroid || Platform.Platform.isIOS
                      ? await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AccountFormPage(account: account),
                          ),
                        )
                      : _openEditDesktop(context, accountId, account);
                },
                child: Text(
                  'Edit Account',
                  style: TextStyle(color: Theme.of(context).primaryColor),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).cardColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.primary,
                      width: 0.5,
                    ),
                  ),
                  elevation: 2,
                ),
                onPressed: () async {
                  await accountProvider.setActiveAccount(accountId);
                  if (!context.mounted) return;
                  _deleteAccount(context, account);
                },
                child: const Text(
                  'Delete Account',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _openEditDesktop(
    BuildContext context,
    String accountId,
    Map<String, dynamic> account,
  ) {
    try {
      context.read<NavProvider>().openEditAccount(accountId);
    } catch (_) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AccountFormPage(account: account),
        ),
      );
    }
  }

  Future<void> _deleteAccount(
    BuildContext context,
    Map<String, dynamic> account,
  ) async {
    final accountProvider = context.read<AccountProvider>();
    final accountId = account['id']?.toString() ?? '';
    final accountName =
        (account['name'] ?? account['displayName'] ?? accountId).toString();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account'),
        content: Text('Delete $accountName? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('accounts')
          .doc(accountId)
          .delete();
      await accountProvider.refreshAccounts();

      if (accountProvider.activeAccountId == accountId &&
          accountProvider.accounts.isNotEmpty) {
        await accountProvider
            .setActiveAccount(accountProvider.accounts.first['id'].toString());
      }

      if (context.mounted) {
        CustomSnackBar.show(
          context,
          message: 'Account $accountName deleted',
          type: SnackBarType.success,
        );
      }
    } catch (e) {
      if (context.mounted) {
        CustomSnackBar.show(
          context,
          message: 'Failed to delete account: $e',
          type: SnackBarType.error,
        );
      }
    }
  }
}

class AccountFormPage extends StatefulWidget {
  final Map<String, dynamic>? account;

  const AccountFormPage({super.key, this.account});

  @override
  State<AccountFormPage> createState() => _AccountFormPageState();
}

class _AccountFormPageState extends State<AccountFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _idController;
  late final TextEditingController _nameController;
  late final TextEditingController _displayNameController;
  late final TextEditingController _gstinController;
  late final TextEditingController _bankController;
  late final TextEditingController _bankAcController;
  late final TextEditingController _ifscController;
  late final TextEditingController _contactController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _logoUrlController;
  late final TextEditingController _voucherLogoUrlController;
  bool _isSaving = false;
  bool _isUploadingLogo = false;
  bool _isUploadingVoucherLogo = false;
  Uint8List? _selectedLogoBytes;
  Uint8List? _selectedVoucherLogoBytes;
  String? _selectedLogoName;
  String? _selectedVoucherLogoName;

  bool get isEdit => widget.account != null;

  @override
  void initState() {
    super.initState();
    final account = widget.account;
    _idController =
        TextEditingController(text: account?['id']?.toString() ?? '');
    _nameController =
        TextEditingController(text: account?['name']?.toString() ?? '');
    _displayNameController =
        TextEditingController(text: account?['displayName']?.toString() ?? '');
    _gstinController = TextEditingController(
      text: (account?['gstin'] ?? account?['salesTaxNo'] ?? '').toString(),
    );
    _bankController = TextEditingController(
      text: (account?['bank'] ?? account?['bankName'] ?? '').toString(),
    );
    _bankAcController = TextEditingController(
      text: (account?['bankAc'] ?? account?['bankAcNo'] ?? '').toString(),
    );
    _ifscController =
        TextEditingController(text: account?['ifsc']?.toString() ?? '');
    _contactController = TextEditingController(
      text: (account?['contactNo'] ??
              account?['mobile'] ??
              '')
          .toString(),
    );
    _phoneController = TextEditingController(
      text: (account?['phone'] ?? '').toString(),
    );
    _addressController = TextEditingController(
        text: (account?['address'] ?? account?['location'] ?? '').toString());
    _logoUrlController =
        TextEditingController(text: account?['logoUrl']?.toString() ?? '');
    _voucherLogoUrlController =
        TextEditingController(text: account?['voucherLogo']?.toString() ?? '');
  }

  @override
  void dispose() {
    _idController.dispose();
    _nameController.dispose();
    _displayNameController.dispose();
    _gstinController.dispose();
    _bankController.dispose();
    _bankAcController.dispose();
    _ifscController.dispose();
    _contactController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _logoUrlController.dispose();
    _voucherLogoUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AccountProvider>(
        builder: (context, accountProvider, child) {
      final account =
          accountProvider.getAccountById(widget.account?['id'] ?? '');

      return Scaffold(
        appBar: AppBar(
          title: Text(
            isEdit ? 'Edit Account' : 'Add Account',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Theme.of(context).textTheme.bodySmall?.color,
                ),
          ),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 20),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 16,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    if (account != null) ...[
                      _AccountLogoAvatar(account: account, radius: 42),
                      const SizedBox(height: 14),
                    ],
                    Text(
                      isEdit ? 'Update Account Details' : 'Create New Account',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).textTheme.bodySmall?.color,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _InfoCard(
                title: 'Business Details',
                children: [
                  _field(
                    controller: _idController,
                    label: 'Account ID',
                    enabled: !isEdit,
                    helper: isEdit
                        ? 'ID cannot be changed'
                        : 'This cannot be changed later. Choose wisely.',
                    validator: (value) {
                      if ((value ?? '').trim().isEmpty)
                        return 'Account ID is required';
                      return null;
                    },
                  ),
                  _field(
                    controller: _nameController,
                    label: 'Account Name',
                    validator: (value) {
                      if ((value ?? '').trim().isEmpty)
                        return 'Account name is required';
                      return null;
                    },
                  ),
                  _field(
                    controller: _displayNameController,
                    label: 'Display Name',
                  ),
                  _field(
                    controller: _gstinController,
                    label: 'GSTIN',
                  ),
                  _field(
                    controller: _contactController,
                    label: 'Primary Contact (e.g. Pranav - 9879929270)',
                    keyboardType: TextInputType.text,
                  ),
                  _field(
                    controller: _phoneController,
                    label: 'Secondary Contact (e.g. Aakash - 9408890989)',
                    keyboardType: TextInputType.text,
                  ),
                  _field(
                    controller: _addressController,
                    label: 'Address',
                    maxLines: 3,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _InfoCard(
                title: 'Bank Details',
                children: [
                  _field(
                    controller: _bankController,
                    label: 'Bank Name',
                  ),
                  _field(
                    controller: _bankAcController,
                    label: 'Bank Account Number',
                  ),
                  _field(
                    controller: _ifscController,
                    label: 'IFSC',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildLogoSection(context),
              const SizedBox(height: 16),
              _buildVoucherLogoSection(context),
              const SizedBox(height: 20),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.primary,
                        width: 0.5,
                      ),
                    ),
                    elevation: 2,
                  ),
                  onPressed:
                      (_isSaving || _isUploadingLogo) ? null : _saveAccount,
                  child: Text(
                    _isSaving
                        ? 'Saving...'
                        : (isEdit ? 'Save Changes' : 'Create Account'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Theme.of(context).textTheme.bodySmall?.color,
                        ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildLogoSection(BuildContext context) {
    final existingLogoUrl = _logoUrlController.text.trim();
    final hasPreview = _selectedLogoBytes != null || existingLogoUrl.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor.withAlpha(100),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Account Logo',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).textTheme.bodySmall?.color,
                ),
          ),
          const SizedBox(height: 10),
          if (hasPreview)
            Center(
              child: Container(
                width: 110,
                height: 110,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color:
                      Theme.of(context).scaffoldBackgroundColor.withAlpha(100),
                  border: Border.all(
                    color:
                        Theme.of(context).dividerColor.withValues(alpha: 0.15),
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: _selectedLogoBytes != null
                    ? Image.memory(_selectedLogoBytes!, fit: BoxFit.contain)
                    : Image.network(
                        existingLogoUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.broken_image_outlined,
                          size: 36,
                        ),
                      ),
              ),
            ),
          if (hasPreview) const SizedBox(height: 12),
          if (_selectedLogoName != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _selectedLogoName!,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isUploadingLogo ? null : _pickLogo,
                  icon: _isUploadingLogo
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: JumpingDotsLoader(),
                        )
                      : Icon(
                          Icons.upload_file,
                          color: Theme.of(context).textTheme.bodySmall?.color,
                        ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.primary,
                      width: 0.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  label: Text(
                    _isUploadingLogo ? 'Uploading...' : 'Upload Logo',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).textTheme.bodySmall?.color,
                        ),
                  ),
                ),
              ),
              if (hasPreview) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: TextButton.icon(
                    onPressed: _isUploadingLogo
                        ? null
                        : () {
                            setState(() {
                              _selectedLogoBytes = null;
                              _selectedLogoName = null;
                              _logoUrlController.clear();
                            });
                          },
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    label: const Text(
                      'Remove',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVoucherLogoSection(BuildContext context) {
    final existingVoucherLogoUrl = _voucherLogoUrlController.text.trim();
    final hasPreview =
        _selectedLogoBytes != null || existingVoucherLogoUrl.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor.withAlpha(100),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Account Voucher Logo',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).textTheme.bodySmall?.color,
                ),
          ),
          const SizedBox(height: 10),
          if (hasPreview)
            Center(
              child: Container(
                width: 110,
                height: 110,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color:
                      Theme.of(context).scaffoldBackgroundColor.withAlpha(100),
                  border: Border.all(
                    color:
                        Theme.of(context).dividerColor.withValues(alpha: 0.15),
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: _selectedVoucherLogoBytes != null
                    ? Image.memory(_selectedVoucherLogoBytes!,
                        fit: BoxFit.contain)
                    : Image.network(
                        existingVoucherLogoUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.broken_image_outlined,
                          size: 36,
                        ),
                      ),
              ),
            ),
          if (hasPreview) const SizedBox(height: 12),
          if (_selectedVoucherLogoName != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _selectedVoucherLogoName!,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isUploadingVoucherLogo ? null : _pickVoucherLogo,
                  icon: _isUploadingVoucherLogo
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: JumpingDotsLoader(),
                        )
                      : Icon(
                          Icons.upload_file,
                          color: Theme.of(context).textTheme.bodySmall?.color,
                        ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.primary,
                      width: 0.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  label: Text(
                    _isUploadingVoucherLogo ? 'Uploading...' : 'Upload Logo',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).textTheme.bodySmall?.color,
                        ),
                  ),
                ),
              ),
              if (hasPreview) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: TextButton.icon(
                    onPressed: _isUploadingVoucherLogo
                        ? null
                        : () {
                            setState(() {
                              _selectedVoucherLogoBytes = null;
                              _selectedVoucherLogoName = null;
                              _voucherLogoUrlController.clear();
                            });
                          },
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    label: const Text(
                      'Remove',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    String? helper,
    String? Function(String?)? validator,
    bool enabled = true,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        maxLines: maxLines,
        keyboardType: keyboardType,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurface,
          fontSize: 16,
        ),
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          labelStyle: TextStyle(
            color: Theme.of(context).textTheme.bodySmall?.color,
            fontSize: 16,
          ),
          helperStyle: TextStyle(
            color: Theme.of(context).secondaryHeaderColor,
          ),
          filled: true,
          fillColor: Theme.of(context).scaffoldBackgroundColor.withAlpha(100),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: Theme.of(context).dividerColor.withValues(alpha: 0.3),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: Theme.of(context).dividerColor.withValues(alpha: 0.3),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: Theme.of(context).colorScheme.primary,
              width: 1,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _saveAccount() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final accountProvider = context.read<AccountProvider>();

    final accountId = _idController.text.trim();
    final data = <String, dynamic>{
      'name': _nameController.text.trim(),
      'displayName': _displayNameController.text.trim(),
      'gstin': _gstinController.text.trim(),
      'salesTaxNo': _gstinController.text.trim(),
      'contactNo': _contactController.text.trim(),
      'phone': _phoneController.text.trim(),
      'mobile': _contactController.text.trim(),
      'address': _addressController.text.trim(),
      'location': _addressController.text.trim(),
      'bank': _bankController.text.trim(),
      'bankName': _bankController.text.trim(),
      'bankAc': _bankAcController.text.trim(),
      'bankAcNo': _bankAcController.text.trim(),
      'ifsc': _ifscController.text.trim(),
      'logoUrl': _logoUrlController.text.trim(),
      'logoAsset': '',
      'updatedAt': FieldValue.serverTimestamp(),
    };

    try {
      final docRef =
          FirebaseFirestore.instance.collection('accounts').doc(accountId);
      if (!isEdit) {
        final existing = await docRef.get();
        if (existing.exists) {
          throw Exception('Account ID already exists');
        }
        data['createdAt'] = FieldValue.serverTimestamp();
      }

      await docRef.set(data, SetOptions(merge: true));
      await accountProvider.refreshAccounts();
      await accountProvider.setActiveAccount(accountId);

      if (!mounted) return;
      CustomSnackBar.show(
        context,
        message: isEdit ? 'Account updated' : 'Account created',
        type: SnackBarType.success,
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      CustomSnackBar.show(
        context,
        message: 'Failed to save account: $e',
        type: SnackBarType.error,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickLogo() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      final bytes = file.bytes;
      if (bytes == null) {
        throw Exception('Unable to read selected image');
      }

      setState(() {
        _isUploadingLogo = true;
      });

      final accountKey = _idController.text.trim().isNotEmpty
          ? _idController.text.trim()
          : 'draft';
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final safeName = (file.name.isNotEmpty ? file.name : 'logo.png')
          .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final ref = FirebaseStorage.instance
          .ref()
          .child('account_logos/$accountKey/$timestamp\_$safeName');

      await ref.putData(
        bytes,
        SettableMetadata(contentType: _contentTypeForFileName(file.name)),
      );
      final downloadUrl = await ref.getDownloadURL();

      if (!mounted) return;
      setState(() {
        _selectedLogoBytes = bytes;
        _selectedLogoName = file.name;
        _logoUrlController.text = downloadUrl;
        _isUploadingLogo = false;
      });

      CustomSnackBar.show(
        context,
        message: 'Logo uploaded successfully',
        type: SnackBarType.success,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isUploadingLogo = false;
      });
      CustomSnackBar.show(
        context,
        message: 'Failed to upload logo: $e',
        type: SnackBarType.error,
      );
    }
  }

  Future<void> _pickVoucherLogo() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      final bytes = file.bytes;
      if (bytes == null) {
        throw Exception('Unable to read selected image');
      }

      setState(() {
        _isUploadingLogo = true;
      });

      final accountKey = _idController.text.trim().isNotEmpty
          ? _idController.text.trim()
          : 'draft';
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final safeName = (file.name.isNotEmpty ? file.name : 'logo.png')
          .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final ref = FirebaseStorage.instance
          .ref()
          .child('account_voucher_logos/$accountKey/$timestamp\_$safeName');

      await ref.putData(
        bytes,
        SettableMetadata(contentType: _contentTypeForFileName(file.name)),
      );
      final downloadUrl = await ref.getDownloadURL();

      if (!mounted) return;
      setState(() {
        _selectedVoucherLogoBytes = bytes;
        _selectedVoucherLogoName = file.name;
        _voucherLogoUrlController.text = downloadUrl;
        _isUploadingVoucherLogo = false;
      });

      CustomSnackBar.show(
        context,
        message: 'Voucher logo uploaded successfully',
        type: SnackBarType.success,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isUploadingVoucherLogo = false;
      });
      CustomSnackBar.show(
        context,
        message: 'Failed to upload voucher logo: $e',
        type: SnackBarType.error,
      );
    }
  }

  String _contentTypeForFileName(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
      return 'image/jpeg';
    }
    if (lower.endsWith('.webp')) {
      return 'image/webp';
    }
    if (lower.endsWith('.gif')) {
      return 'image/gif';
    }
    return 'image/png';
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _InfoCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value.isEmpty ? 'Not available' : value,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountLogoAvatar extends StatelessWidget {
  final Map<String, dynamic> account;
  final double radius;

  const _AccountLogoAvatar({required this.account, required this.radius});

  @override
  Widget build(BuildContext context) {
    final logoUrl = (account['logoUrl'] ?? '').toString();
    final logoAsset = (account['logoAsset'] ?? '').toString();
    final accountName =
        (account['name'] ?? account['displayName'] ?? 'A').toString();

    ImageProvider? imageProvider;
    if (logoUrl.isNotEmpty) {
      imageProvider = NetworkImage(logoUrl);
    } else if (logoAsset.isNotEmpty) {
      imageProvider = AssetImage(logoAsset);
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      backgroundImage: imageProvider,
      child: imageProvider == null
          ? Text(
              accountName.isNotEmpty ? accountName[0].toUpperCase() : 'A',
              style: TextStyle(
                fontSize: radius * 0.75,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
            )
          : null,
    );
  }
}

class _EmptyAccountsState extends StatelessWidget {
  final bool entryFlow;
  final VoidCallback onAdd;

  const _EmptyAccountsState({
    required this.entryFlow,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.account_balance_outlined,
              size: 56,
              color: Theme.of(context).secondaryHeaderColor,
            ),
            const SizedBox(height: 12),
            Text(
              'No accounts available',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              entryFlow
                  ? 'Add an account before continuing.'
                  : 'Your account list is currently empty.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Add Account'),
            ),
          ],
        ),
      ),
    );
  }
}
