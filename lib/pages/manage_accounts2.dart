import 'package:e_akshar/providers/account_provider.dart';
import 'package:e_akshar/widget/responsive_home.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ManageAccountsPage extends StatelessWidget {
  final bool entryFlow;

  const ManageAccountsPage({super.key, this.entryFlow = false});

  @override
  Widget build(BuildContext context) {
    return Consumer<AccountProvider>(
      builder: (context, accountProvider, child) {
        final accounts = accountProvider.accounts;

        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: !entryFlow,
            title: Text(entryFlow ? 'Choose Account' : 'Manage Accounts'),
          ),
          body: accountProvider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : accounts.isEmpty
                  ? _EmptyAccountsState(entryFlow: entryFlow)
                  : ListView.separated(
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
                        final isActive =
                            accountId == accountProvider.activeAccountId;

                        return InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () async {
                            await accountProvider.setActiveAccount(accountId);
                            if (!context.mounted) return;
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AccountDetailsPage(
                                  accountId: accountId,
                                  entryFlow: entryFlow,
                                ),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Theme.of(context).cardColor,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: isActive
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context).dividerColor
                                        .withOpacity(0.2),
                                width: isActive ? 1 : 0.6,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.04),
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                                if (isActive)
                                  Container(
                                    
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary
                                          .withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      'Active',
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  )
                                else
                                  const Icon(Icons.arrow_forward_ios, size: 16),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        );
      },
    );
  }

  static String _subtitleFor(Map<String, dynamic> account) {
    final gstin = (account['gstin'] ?? account['salesTaxNo'] ?? '').toString();
    final phone =
        (account['contactNo'] ?? account['phone'] ?? account['mobile'] ?? '')
            .toString();
    if (gstin.isNotEmpty && phone.isNotEmpty) {
      return 'GSTIN: $gstin • $phone';
    }
    if (gstin.isNotEmpty) return 'GSTIN: $gstin';
    if (phone.isNotEmpty) return phone;
    return 'Open account details';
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

        if (account == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Account Details')),
            body: const Center(child: Text('Account not found')),
          );
        }

        final accountName =
            (account['name'] ?? account['displayName'] ?? accountId).toString();
        final gstin =
            (account['gstin'] ?? account['salesTaxNo'] ?? '').toString();
        final bank = (account['bank'] ?? account['bankName'] ?? '').toString();
        final bankAc =
            (account['bankAc'] ?? account['bankAcNo'] ?? '').toString();
        final ifsc = (account['ifsc'] ?? '').toString();
        final contactNo =
            (account['contactNo'] ?? account['phone'] ?? account['mobile'] ?? '')
                .toString();
        final address =
            (account['address'] ?? account['location'] ?? '').toString();

        return Scaffold(
          appBar: AppBar(
            title: Text(accountName),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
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
                  _InfoRow(label: 'Contact No.', value: contactNo),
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
                  },
                  child: Text(entryFlow ? 'Continue to App' : 'Open Account'),
                ),
              ),
            ],
          ),
        );
      },
    );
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
          color: Theme.of(context).dividerColor.withOpacity(0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).textTheme.bodySmall?.color,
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

  const _EmptyAccountsState({required this.entryFlow});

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
                  ? 'Please add an account before continuing.'
                  : 'Your account list is currently empty.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}