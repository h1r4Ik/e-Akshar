import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:e_akshar/providers/account_provider.dart';
import 'package:e_akshar/services/gstr_report_service.dart';
import 'package:e_akshar/services/gstr_json_service.dart';
import 'package:e_akshar/widget/jumping_dots_loader.dart';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GstrReportsPage extends StatefulWidget {
  const GstrReportsPage({Key? key}) : super(key: key);

  @override
  State<GstrReportsPage> createState() => _GstrReportsPageState();
}

class _GstrReportsPageState extends State<GstrReportsPage> {
  final GstrReportService _reportService = GstrReportService();
  final GstrJsonService _jsonService = GstrJsonService();
  bool _isLoading = false;

  int _selectedReportIndex = 0;
  final List<String> _reports = ['GSTR-1', 'GSTR-2B', 'GSTR-3B', 'GSTR-9'];

  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  final List<int> _months = List.generate(12, (i) => i + 1);
  final List<int> _years = List.generate(5, (i) => DateTime.now().year - 4 + i);

  bool _isQuarterly = false;
  int _selectedQuarterIndex = 0;
  final List<String> _quarters = [
    'Q1 (Apr-Jun)',
    'Q2 (Jul-Sep)',
    'Q3 (Oct-Dec)',
    'Q4 (Jan-Mar)',
  ];

  late FixedExtentScrollController _monthController;
  late FixedExtentScrollController _yearController;
  late FixedExtentScrollController _quarterController;

  @override
  void initState() {
    super.initState();
    _monthController =
        FixedExtentScrollController(initialItem: _selectedMonth - 1);
    _yearController =
        FixedExtentScrollController(initialItem: _years.indexOf(_selectedYear));
    _quarterController =
        FixedExtentScrollController(initialItem: _selectedQuarterIndex);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndShowFirstTimeDialog();
    });
  }

  Future<void> _checkAndShowFirstTimeDialog() async {
    final prefs = await SharedPreferences.getInstance();
    final hasSeenDialog = prefs.getBool('has_seen_gstr_info_dialog') ?? false;
    if (!hasSeenDialog && mounted) {
      await prefs.setBool('has_seen_gstr_info_dialog', true);
      _showHowItWorksDialog(isFirstTime: true);
    }
  }

  void _showHowItWorksDialog({bool isFirstTime = false}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        insetPadding: const EdgeInsets.all(20),
        title: Row(
          children: [
            const Icon(Icons.info_outline, size: 24),
            const SizedBox(width: 8),
            Text(
              'How it works',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        content: _buildLogicPresentation(),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: isFirstTime
                ? _HoverGradientText(
                    text: 'Continue',
                    color1: isDark ? const Color(0xFFFFFFFF) : const Color(0xFF0052D4),
                    color2: isDark ? const Color(0xFF8DDEFB) : const Color.fromARGB(255, 92, 172, 225),
                    color3: isDark ? const Color(0xFFFFFFFF) : const Color(0xFF0052D4),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                : const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _monthController.dispose();
    _yearController.dispose();
    _quarterController.dispose();
    super.dispose();
  }

  String _monthName(int m) {
    if (m >= 101 && m <= 104) {
      return _quarters[m - 101];
    }
    if (m < 1 || m > 12) return 'N/A';
    const names = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return names[m - 1];
  }

  Future<void> _generateReport() async {
    final accountId = context.read<AccountProvider>().activeAccountId;
    if (accountId.isEmpty) {
      CustomSnackBar.show(context,
          message: 'No active account found. Please select an account first.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      String reportType = _reports[_selectedReportIndex];
      if (reportType == 'GSTR-1') {
        await _reportService.generateGstr1(
            accountId, _selectedMonth, _selectedYear);
      } else if (reportType == 'GSTR-2B') {
        await _reportService.generateGstr2B(
            accountId, _selectedMonth, _selectedYear);
      } else if (reportType == 'GSTR-3B') {
        await _reportService.generateGstr3B(
            accountId, _selectedMonth, _selectedYear);
      } else if (reportType == 'GSTR-9') {
        await _reportService.generateGstr9(
            accountId, _selectedYear - 1, _selectedYear);
      }

      if (mounted) {
        CustomSnackBar.show(context,
            message: 'Successfully generated Excel for $reportType.');
      }
    } catch (e) {
      if (mounted) {
        CustomSnackBar.show(context, message: 'Error generating report: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _convertToJson(
      String reportType, int month, int year, Map<String, dynamic> data,
      {String? docId}) async {
    final accountId = context.read<AccountProvider>().activeAccountId;
    final accountData = context.read<AccountProvider>().activeAccountData;
    final accountGstin = (accountData != null && accountData['gstin'] != null)
        ? accountData['gstin'].toString()
        : '';

    setState(() => _isLoading = true);

    try {
      Map<String, String> res = {};
      if (reportType == 'GSTR-1') {
        res = await _jsonService.generateGSTR1(
            accountId, accountGstin, month, year,
            existingDocId: docId);
      } else if (reportType == 'GSTR-2B' || reportType == 'GSTR-2') {
        res = await _jsonService.generateGSTR2B(
            accountId, accountGstin, month, year,
            existingDocId: docId);
      } else if (reportType == 'GSTR-3B') {
        res = await _jsonService.generateGSTR3B(
            accountId, accountGstin, month, year,
            existingDocId: docId);
      } else if (reportType == 'GSTR-9') {
        res = await _jsonService.generateGSTR9(
            accountId, accountGstin, year - 1, year,
            existingDocId: docId);
      }

      final url = res['downloadUrl'];

      if (mounted) {
        CustomSnackBar.show(context, message: 'JSON generated successfully!');
        if (url != null && url.isNotEmpty) {
          launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
        }
      }
    } catch (e) {
      if (mounted) {
        CustomSnackBar.show(context, message: 'Error generating JSON: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildLogicPresentation() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStep('Select the specific report type (1, 2B, 3B, or 9).', '1.'),
        _buildStep('Choose the month and year for the filing period.', '2.'),
        _buildStep('The system fetches relevant Sales & Purchase data.', '3.'),
        _buildStep('Tax (IGST/CGST/SGST) is calculated based on GSTINs.', '4.'),
        _buildStep(
            'An Excel file is generated matching Govt Offline Tool.', '5.'),
        _buildStep(
            'Convert Excel data to official GST portal JSON anytime.', '6.'),
      ],
    );
  }

  Widget _buildStep(String text, String number) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            number,
            style: TextStyle(
                fontSize: 14,
                color: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.color
                    ?.withAlpha(200)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                  fontSize: 14,
                  color: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.color
                      ?.withAlpha(200)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentedControl([StateSetter? setModalState]) {
    return Container(
      height: 50,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor.withAlpha(150),
        borderRadius: BorderRadius.circular(20),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = constraints.maxWidth / _reports.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                left: _selectedReportIndex * itemWidth,
                top: 0,
                bottom: 0,
                width: itemWidth,
                child: Container(
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.secondary.withAlpha(60),
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
              ),
              Row(
                children: List.generate(_reports.length, (index) {
                  final isSelected = _selectedReportIndex == index;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        setState(() {
                          _selectedReportIndex = index;
                          final report = _reports[index];
                          if (report == 'GSTR-9') {
                            _isQuarterly = false;
                            _selectedMonth = 3;
                          } else if (report == 'GSTR-2B') {
                            _isQuarterly = false;
                            if (_selectedMonth > 100) {
                              _selectedMonth = DateTime.now().month;
                            }
                          } else {
                            if (_isQuarterly) {
                              _selectedMonth = 101 + _selectedQuarterIndex;
                            } else if (_selectedMonth > 100) {
                              _selectedMonth = DateTime.now().month;
                            }
                          }
                        });
                        if (setModalState != null) {
                          setModalState(() {});
                        }
                      },
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 250),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight:
                                isSelected ? FontWeight.bold : FontWeight.w500,
                            color: isSelected
                                ? Theme.of(context).textTheme.bodySmall?.color
                                : Colors.grey,
                          ),
                          child: Text(_reports[index]),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFrequencyToggle([StateSetter? setModalState]) {
    final currentReport = _reports[_selectedReportIndex];
    if (currentReport != 'GSTR-1' && currentReport != 'GSTR-3B') {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor.withAlpha(120),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _isQuarterly = false;
                  _selectedMonth = DateTime.now().month;
                });
                if (setModalState != null) setModalState(() {});
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: !_isQuarterly
                      ? Theme.of(context).cardColor
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: !_isQuarterly
                      ? [
                          BoxShadow(
                            color: Colors.black.withAlpha(15),
                            blurRadius: 4,
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    'Monthly',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight:
                          !_isQuarterly ? FontWeight.bold : FontWeight.w500,
                      color: !_isQuarterly
                          ? Theme.of(context).textTheme.bodySmall?.color
                          : Colors.grey,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _isQuarterly = true;
                  _selectedMonth = 101 + _selectedQuarterIndex;
                });
                if (setModalState != null) setModalState(() {});
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: _isQuarterly
                      ? Theme.of(context).cardColor
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: _isQuarterly
                      ? [
                          BoxShadow(
                            color: Colors.black.withAlpha(15),
                            blurRadius: 4,
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    'Quarterly (QRMP)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight:
                          _isQuarterly ? FontWeight.bold : FontWeight.w500,
                      color: _isQuarterly
                          ? Theme.of(context).textTheme.bodySmall?.color
                          : Colors.grey,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernSelector([StateSetter? setModalState]) {
    final isGstr9 = _reports[_selectedReportIndex] == 'GSTR-9';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isGstr9)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.blue.withAlpha(25),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.blue.withAlpha(60)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.blue, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'GSTR-9 is an Annual Return for Financial Year ending March 31 (FY ${_selectedYear - 1}-$_selectedYear).',
                    style: const TextStyle(
                        fontSize: 12,
                        color: Colors.blue,
                        fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        Container(
          height: 180,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                height: 50,
                decoration: BoxDecoration(
                  color:
                      Theme.of(context).scaffoldBackgroundColor.withAlpha(150),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: CupertinoPicker(
                      scrollController: _yearController,
                      itemExtent: 50,
                      selectionOverlay: const SizedBox.shrink(),
                      onSelectedItemChanged: (index) {
                        setState(() {
                          _selectedYear = _years[index];
                        });
                        if (setModalState != null) {
                          setModalState(() {});
                        }
                      },
                      children: _years.map((y) {
                        final isSelected = y == _selectedYear;
                        return Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 200),
                            style: TextStyle(
                              fontSize: isSelected ? 20 : 16,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: isSelected
                                  ? Theme.of(context).textTheme.bodySmall?.color
                                  : Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.color
                                      ?.withAlpha(100),
                            ),
                            child: Text(
                                isGstr9 ? 'FY ${y - 1}-$y' : y.toString()),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  Expanded(
                    child: isGstr9
                        ? Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 10),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .secondary
                                    .withAlpha(50),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'March (FY End)',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.color,
                                ),
                              ),
                            ),
                          )
                        : _isQuarterly
                            ? CupertinoPicker(
                                scrollController: _quarterController,
                                itemExtent: 50,
                                selectionOverlay: const SizedBox.shrink(),
                                onSelectedItemChanged: (index) {
                                  setState(() {
                                    _selectedQuarterIndex = index;
                                    _selectedMonth = 101 + index;
                                  });
                                  if (setModalState != null) {
                                    setModalState(() {});
                                  }
                                },
                                children: List.generate(_quarters.length, (index) {
                                  final isSelected =
                                      _selectedQuarterIndex == index;
                                  return Center(
                                    child: AnimatedDefaultTextStyle(
                                      duration: const Duration(milliseconds: 200),
                                      style: TextStyle(
                                        fontSize: isSelected ? 15 : 13,
                                        fontWeight: isSelected
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        color: isSelected
                                            ? Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.color
                                            : Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.color
                                                ?.withAlpha(100),
                                      ),
                                      child: Text(_quarters[index]),
                                    ),
                                  );
                                }),
                              )
                            : CupertinoPicker(
                                scrollController: _monthController,
                                itemExtent: 50,
                                selectionOverlay: const SizedBox.shrink(),
                                onSelectedItemChanged: (index) {
                                  setState(() {
                                    _selectedMonth = _months[index];
                                  });
                                  if (setModalState != null) {
                                    setModalState(() {});
                                  }
                                },
                                children: _months.map((m) {
                                  final isSelected = m == _selectedMonth;
                                  return Center(
                                    child: AnimatedDefaultTextStyle(
                                      duration: const Duration(milliseconds: 200),
                                      style: TextStyle(
                                        fontSize: isSelected ? 20 : 16,
                                        fontWeight: isSelected
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        color: isSelected
                                            ? Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.color
                                            : Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.color
                                                ?.withAlpha(100),
                                      ),
                                      child: Text(_monthName(m)),
                                    ),
                                  );
                                }).toList(),
                              ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReportHistoryList() {
    final accountId = context.watch<AccountProvider>().activeAccountId;
    if (accountId.isEmpty) return const SizedBox.shrink();

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('accounts')
          .doc(accountId)
          .collection('gstr_reports')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint('Firestore gstr_reports query error: ${snapshot.error}');
          return const SizedBox.shrink();
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Text('No generated reports saved yet.',
                  style: TextStyle(color: Colors.grey, fontSize: 13)),
            ),
          );
        }

        final docs = snapshot.data!.docs;

        return ListView.separated(
          shrinkWrap: true,
        
          physics: const NeverScrollableScrollPhysics(),
          itemCount: docs.length > 5 ? 5 : docs.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final data = docs[index].data() as Map<String, dynamic>;
            final docId = docs[index].id;
            final type = data['reportType'] ?? data['type'] ?? 'GST Report';
            final month = data['month'] ?? 0;
            final year = data['year'] ?? 0;
            final fileUrl = data['excelUrl'] ?? data['excelStorageUrl'] ?? '';
            final jsonUrl = data['jsonUrl'] ?? data['jsonStorageUrl'] ?? '';

            final periodText =
                type == 'GSTR-9' ? 'FY $year' : '${_monthName(month)} $year';

            return ListTile(
              
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              onTap: () => _showReportOptionsSheet(
                docId: docId,
                type: type,
                month: month,
                year: year,
                periodText: periodText,
                fileUrl: fileUrl,
                jsonUrl: jsonUrl,
                data: data,
              ),
              leading: FaIcon(FontAwesomeIcons.fileExcel,
                  color: Colors.green.shade700, size: 28),
              title: Text('$type ($periodText)',
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14)),
              trailing: IconButton(
                icon: const Icon(Icons.more_vert),
                onPressed: () => _showReportOptionsSheet(
                  docId: docId,
                  type: type,
                  month: month,
                  year: year,
                  periodText: periodText,
                  fileUrl: fileUrl,
                  jsonUrl: jsonUrl,
                  data: data,
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showAddSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final reportType = _reports[_selectedReportIndex];
            final periodSubtitle = reportType == 'GSTR-9'
                ? 'Select Financial Year'
                : 'Select Filing Period (Month & Year)';

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  top: 16.0,
                  left: 16.0,
                  right: 16.0,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 16.0,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Drag handle indicator
                    Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey.withAlpha(80),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Generate GSTR Report',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.color,
                                  ),
                        ),
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.info_outline),
                              onPressed: () => _showHowItWorksDialog(),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Select Report Type',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildSegmentedControl(setModalState),
                    _buildFrequencyToggle(setModalState),
                    const SizedBox(height: 20),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        periodSubtitle,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildModernSelector(setModalState),

                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading
                            ? null
                            : () async {
                                Navigator.pop(context);
                                await _generateReport();
                              },
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor:
                              Theme.of(context).colorScheme.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _isLoading
                            ? const JumpingDotsLoader()
                            : Text(
                                'Generate Excel Report',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color:
                                      Theme.of(context).colorScheme.onPrimary,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showReportOptionsSheet({
    required String docId,
    required String type,
    required int month,
    required int year,
    required String periodText,
    required String fileUrl,
    required String jsonUrl,
    required Map<String, dynamic> data,
  }) {
    final accountId = context.read<AccountProvider>().activeAccountId;

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding:
                const EdgeInsets.symmetric(vertical: 16.0, horizontal: 8.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag handle indicator
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.withAlpha(80),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16.0, vertical: 8.0),
                  child: Row(
                    children: [
                      FaIcon(FontAwesomeIcons.fileExcel,
                          color: Colors.green.shade700, size: 28),
                      const SizedBox(width: 20),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$type ($periodText)',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                    fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(),

                // Download Excel Option
                if (fileUrl.isNotEmpty)
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    shape: Border(
                      bottom: BorderSide(
                          color: Colors.grey.withAlpha(50), width: 1),
                    ),
                    leading: Icon(Icons.file_download_outlined,
                        color: Theme.of(context).iconTheme.color),
                    title: const Text('Download Excel Report',
                        style: TextStyle(fontWeight: FontWeight.w500)),
                    onTap: () {
                      Navigator.pop(context);
                      launchUrl(Uri.parse(fileUrl),
                          mode: LaunchMode.externalApplication);
                    },
                  ),

                // Download JSON Option (if already generated)
                if (jsonUrl.isNotEmpty)
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    shape: Border(
                      bottom: BorderSide(
                          color: Colors.grey.withAlpha(50), width: 1),
                    ),
                    leading: Icon(Icons.javascript_outlined,
                        color: Theme.of(context).iconTheme.color),
                    title: const Text('Download Generated JSON',
                        style: TextStyle(fontWeight: FontWeight.w500)),
                    onTap: () {
                      Navigator.pop(context);
                      launchUrl(Uri.parse(jsonUrl),
                          mode: LaunchMode.externalApplication);
                    },
                  ),

                // Convert / Re-generate JSON Option
                ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  shape: Border(
                    bottom:
                        BorderSide(color: Colors.grey.withAlpha(50), width: 1),
                  ),
                  leading: Icon(Icons.code,
                      color: Theme.of(context).iconTheme.color),
                  title: Text(
                      jsonUrl.isNotEmpty
                          ? 'Re-generate GST Portal JSON'
                          : 'Convert to JSON for GST Portal',
                      style: const TextStyle(fontWeight: FontWeight.w500)),
                  onTap: () {
                    Navigator.pop(context);
                    _convertToJson(type, month, year, data, docId: docId);
                  },
                ),

                // Delete Report Option
                ListTile(
                  leading:
                      const Icon(Icons.delete_outline, color: Colors.redAccent),
                  title: const Text('Delete Report',
                      style: TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.w500)),
                  onTap: () async {
                    Navigator.pop(context);
                    final confirm = await showDialog<bool>(
                      context: this.context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Delete Report?'),
                        content: Text(
                            'Are you sure you want to delete $type ($periodText)? This will remove files from cloud storage.'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            style: TextButton.styleFrom(
                                foregroundColor: Colors.red),
                            child: const Text('Delete'),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true) {
                      try {
                        await _reportService.deleteReport(
                          accountId,
                          docId,
                          excelUrl: fileUrl,
                          jsonUrl: jsonUrl,
                        );
                        if (mounted) {
                          CustomSnackBar.show(this.context,
                              message: 'Report deleted successfully.');
                        }
                      } catch (e) {
                        if (mounted) {
                          CustomSnackBar.show(this.context,
                              message: 'Error deleting report: $e');
                        }
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('GSTR Reports',
            style: TextStyle(fontWeight: FontWeight.w600)),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _showHowItWorksDialog,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Saved Reports & Conversion',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildReportHistoryList(),
            ],
          ),
        ),
      ),
      floatingActionButton:
          context.watch<AccountProvider>().activeAccountId.isEmpty
              ? null
              : FloatingActionButton.extended(
                  onPressed: _showAddSheet,
                  icon: const Icon(Icons.add),
                  label: const Text('New Report'),
                ),
    );
  }
}

class _HoverGradientText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final Color color1;
  final Color color2;
  final Color? color3;

  const _HoverGradientText({
    Key? key,
    required this.text,
    this.style,
    required this.color1,
    required this.color2,
    this.color3,
  }) : super(key: key);

  @override
  State<_HoverGradientText> createState() => _HoverGradientTextState();
}

class _HoverGradientTextState extends State<_HoverGradientText>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animatedValue;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _animatedValue = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<Color> colors = [
      widget.color1,
      widget.color2,
      if (widget.color3 != null) widget.color3!,
    ];

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(-2.0 + 4.0 * _animatedValue.value, -2.0),
              end: Alignment(0.0 + 4.0 * _animatedValue.value, 1.0),
              colors: colors,
              stops: const [0.0, 0.65, 0.95],
              tileMode: TileMode.clamp,
            ).createShader(bounds);
          },
          child: Text(
            widget.text,
            style: (widget.style ?? const TextStyle()).copyWith(
              color: Colors.white,
            ),
          ),
        );
      },
    );
  }
}
