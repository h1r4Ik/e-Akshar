import 'package:e_akshar/widget/widget_support.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax/iconsax.dart';
import 'package:provider/provider.dart';
import 'package:e_akshar/utils/highlight_shortcut.dart';
import 'package:e_akshar/providers/nav_provider.dart';

class DesktopSidebar extends StatefulWidget {
  const DesktopSidebar({super.key});

  @override
  State<DesktopSidebar> createState() => _DesktopSidebarState();
}

class _DesktopSidebarState extends State<DesktopSidebar> {
  final FocusNode _focusNode = FocusNode();
  late NavProvider _navProvider;

  // Map of first letters to navigation indices
  final Map<String, int> _keyboardShortcuts = {
    'a': 0, // Accounts Info (dropdown index)
    'g': 1, // Groups (dropdown index)
    'l': 2, // Ledgers (dropdown index)
    'v': 3, // Billing (dropdown index)
    'c': 6,
    'd': 7,

    // Vouchers
    'o': 10, //voucher types
    't': 11, // Transactions
    'b': 12, // Account Books
    'p': 13, // Profile

    's': 4,
    'm': 5,
    'i': 8,
    'u': 9,
  };

  @override
  void initState() {
    super.initState();
    _focusNode.requestFocus();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _handleKeyPress(RawKeyEvent event) {
    if (event is RawKeyDownEvent) {
      final String key = event.logicalKey.keyLabel.toLowerCase();
      if (_keyboardShortcuts.containsKey(key)) {
        final int targetIndex = _keyboardShortcuts[key]!;

        // If it's a dropdown, toggle it
        if (key == 'a' || key == 'v') {
          _navProvider.toggleDropdown(targetIndex, isMainDropdown: true);
        } else if (key == 'g' || key == 'l') {
          _navProvider.toggleDropdown(targetIndex, isMainDropdown: false);
        } else {
          _navProvider.setIndex(targetIndex);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    _navProvider = Provider.of<NavProvider>(context);

    return RawKeyboardListener(
      focusNode: _focusNode,
      // onKey: _handleKeyPress,
      child: Container(
        decoration: BoxDecoration(color: Color(0xFF1E3A5F), boxShadow: [
          BoxShadow(
            color: const Color.fromARGB(255, 0, 0, 0).withAlpha(50),
            blurRadius: 26,
            spreadRadius: 10,
          )
        ]),
        width: 300,
        child: Column(
          children: [
            Padding(
                padding: EdgeInsets.all(20),
                child: Text('Akshar Depo',
                    style: AppWidget.boldTextFieldStyle()
                        .copyWith(color: Colors.white))),
            Expanded(
              child: ListView(
                children: [
                  _buildDropdownNavItem(
                    Iconsax.calculator,
                    'Accounts Info.',
                    // shortcut: 'A',
                    dropdownIndex: 0,

                    subItems: [
                      {
                        'label': 'Groups',
                        'index': 1,
                        // 'shortcut': 'G',
                        'subItems': [
                          {
                            'label': 'Single Group',
                            'index': 4,
                          },
                          {
                            'label': 'Multiple Groups',
                            'index': 5,
                          },
                        ]
                      },
                      {
                        'label': 'Ledgers',
                        'index': 2,
                        // 'shortcut': 'L',
                        'subItems': [
                          {
                            'label': 'Single Ledgers',
                            'index': 8,
                          },
                          {
                            'label': 'Multiple Ledgers',
                            'index': 9,
                          },
                        ]
                      },
                      {
                        'label': 'Voucher Types',
                        'index': 10,
                      },
                    ],
                  ),
                  _buildDropdownNavItem(
                    Iconsax.money_add,
                    'Ac. Vouchers',
                    // shortcut: 'V',
                    dropdownIndex: 3,

                    subItems: [
                      {
                        'label': 'Create',
                        'index': 6,
                        // 'shortcut': 'C',
                      },
                      {
                        'label': 'Display',
                        'index': 7,
                        // 'shortcut': '',
                      },
                    ],
                  ),
                  // _buildNavItem(Iconsax.profile_2user, 'Clients', index: 1),
                  // _buildNavItem(Iconsax.briefcase, 'Portfolio', index: 2),
                  // _buildNavItem(Iconsax.money_recive, 'Transactions',
                  //     index: 11,  ),
                  _buildNavItem(
                    Iconsax.book,
                    'Account Books',
                    index: 12,
                  ),
                  // _buildNavItem(Iconsax.box, 'Inventory', index: 4),
                  // _buildNavItem(Iconsax.buildings, 'Agencies', index: 5),

                  // _buildNavItem(Iconsax.money_add, 'Salary', index: 10),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 25),
              child: _buildNavItem(
                Icons.person,
                'Profile',
                index: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _buildNavItem(IconData icon, String label,
    {required int index, String? shortcut}) {
  return Consumer<NavProvider>(
    builder: (context, navProvider, child) {
      // ✅ Check if ANY dropdown is expanded
      final bool anyDropdownExpanded = [0, 1, 2, 3]
          .any((dropdownIdx) => navProvider.isDropdownExpanded(dropdownIdx));

      // ✅ Only highlight if selected AND no dropdown is expanded
      final bool selected =
          navProvider.currentIndex == index && !anyDropdownExpanded;

      return Tooltip(
        message: shortcut != null ? 'Press "$shortcut" to navigate' : '',
        child: Container(
            margin: EdgeInsets.only(left: 20, right: 20, top: 10),
            // ← Wrap in Container for full control
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                color: selected
                    ? Color.fromARGB(255, 96, 96, 96)
                    : Colors.transparent,
                border: selected
                    ? Border.all(color: Color(0xFF8DC6FB), width: 1.0)
                    : Border.all(width: 0, color: Colors.transparent),
                boxShadow: [
                  selected
                      ? BoxShadow(
                          color:
                              const Color.fromARGB(255, 0, 0, 0).withAlpha(50),
                          blurRadius: 12,
                          spreadRadius: 8,
                        )
                      : BoxShadow(
                          color: Colors.transparent,
                          blurRadius: 12,
                          spreadRadius: 8,
                        )
                ]),
            child: ListTile(
              leading: Icon(icon, color: Colors.white, size: 30),
              title: highlightShortcutBold(
                label,
                shortcut,
                baseStyle: AppWidget.settingsubTextFieldStyle().copyWith(
                  color: Colors.white,
                  fontSize: 18,
                ),
                highlightColor: const Color(0xFF8DC6FB),
              ),
              selected: selected,
              iconColor: selected
                  ? const Color.fromARGB(255, 20, 20, 20)
                  : Colors.white, // ← Extra safety
              textColor:
                  selected ? const Color.fromARGB(255, 0, 0, 0) : Colors.white,
              onTap: () {
                // ✅ Close all dropdowns before navigating
                navProvider.closeAllDropdowns();
                navProvider.setIndex(index); // Navigate!
              },
            )),
      );
    },
  );
}

Widget _buildDropdownNavItem(IconData icon, String label,
    {required int dropdownIndex,
    required List<Map<String, dynamic>> subItems,
    String? shortcut}) {
  return Consumer<NavProvider>(
    builder: (context, navProvider, child) {
      final bool expanded = navProvider.isDropdownExpanded(dropdownIndex);
      final bool hasSelectedSubItem = subItems.any((item) =>
          navProvider.currentIndex == item['index'] ||
          (item['subItems'] != null &&
              item['subItems'].any(
                  (subItem) => navProvider.currentIndex == subItem['index'])));

      return Tooltip(
        message: shortcut != null ? 'Press "$shortcut" to toggle dropdown' : '',
        child: Column(
          children: [
            Container(
               margin: EdgeInsets.only(left: 20, right: 20, top: 10),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  color: expanded
                      ? Color.fromARGB(255, 96, 96, 96)
                      : Colors.transparent,
                  border: expanded
                      ? Border.all(color: Color(0xFF8DC6FB), width: 1.0)
                      : Border.all(width: 0, color: Colors.transparent),
                  boxShadow: [
                    expanded
                        ? BoxShadow(
                            color: const Color.fromARGB(255, 0, 0, 0)
                                .withAlpha(50),
                            blurRadius: 12,
                            spreadRadius: 8,
                          )
                        : BoxShadow(
                            color: Colors.transparent,
                            blurRadius: 12,
                            spreadRadius: 8,
                          )
                  ]),
              child: ListTile(
                leading: Icon(icon, color: Colors.white, size: 30),

                title: highlightShortcutBold(
                  label,
                  shortcut,
                  baseStyle: AppWidget.settingsubTextFieldStyle().copyWith(
                    color: Colors.white,
                    fontSize: 18,
                  ),
                  highlightColor: const Color(0xFF8DC6FB),
                ),
                trailing: Icon(
                  expanded ? Iconsax.arrow_up_2 : Iconsax.arrow_down_1,
                  color: Colors.white,
                  size: 20,
                ),
                iconColor: expanded
                    ? const Color.fromARGB(255, 20, 20, 20)
                    : Colors.white, // ← Extra safety
                textColor: expanded
                    ? const Color.fromARGB(255, 0, 0, 0)
                    : Colors.white,
                onTap: () {
                  if (!expanded) {
                    // Get all dropdown indices except current
                    final otherDropdowns = [0, 1, 2, 3]
                        .where((idx) => idx != dropdownIndex)
                        .toList();

                    for (var idx in otherDropdowns) {
                      if (navProvider.isDropdownExpanded(idx)) {
                        navProvider.toggleDropdown(idx,
                            isMainDropdown: idx == 0 || idx == 3);
                      }
                    }
                  }

                  navProvider.toggleDropdown(dropdownIndex,
                      isMainDropdown: true);
                },
              ),
            ),
            if (expanded)
              ...subItems.map((item) {
                if (item['subItems'] != null) {
                  // This is a nested dropdown
                  return _buildNestedDropdownItem(
                    item,
                    dropdownIndex,
                    40,
                    item['shortcut'],
                  );
                } else {
                  final bool selected =
                      navProvider.currentIndex == item['index'];
                  return Container(
                    margin: EdgeInsets.only(left: 40, right: 20, top: 5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(0),
                      color: Colors.transparent,
                      border: Border(
                          bottom: BorderSide(width: 0.5, color: Colors.grey)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.transparent,
                          blurRadius: 8,
                          spreadRadius: 4,
                        )
                      ],
                    ),
                    child: ListTile(
                      title: highlightShortcutBold(
                        item['label'],
                        item['shortcut'],
                        baseStyle:
                            AppWidget.settingsubTextFieldStyle().copyWith(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                        highlightColor: const Color(0xFF8DC6FB),
                      ),
                      onTap: () {
                        navProvider.setIndex(item['index']);
                      },
                    ),
                  );
                }
              }),
          ],
        ),
      );
    },
  );
}

Widget _buildNestedDropdownItem(Map<String, dynamic> item,
    int parentDropdownIndex, double leftMargin, String? shortcut) {
  return Consumer<NavProvider>(
    builder: (context, navProvider, child) {
      final int nestedDropdownIndex = item['index'];
      final bool expanded = navProvider.isDropdownExpanded(nestedDropdownIndex);
      final bool hasSelectedSubItem = item['subItems'] != null &&
          item['subItems']
              .any((subItem) => navProvider.currentIndex == subItem['index']);

      return Tooltip(
        message: shortcut != null ? 'Press "$shortcut" to toggle dropdown' : '',
        child: Column(
          children: [
            Container(
              margin: EdgeInsets.only(left: leftMargin, right: 20, top: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(0),
                color: Colors.transparent,
                border: Border(bottom: BorderSide(width: 0.5, color: Colors.grey)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.transparent,
                    blurRadius: 8,
                    spreadRadius: 4,
                  )
                ],
              ),
              child: ListTile(
                title: highlightShortcutBold(
                  item['label'],
                  shortcut,
                  baseStyle: AppWidget.settingsubTextFieldStyle().copyWith(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                  highlightColor: const Color(0xFF8DC6FB),
                ),
                trailing: Icon(
                  expanded ? Iconsax.arrow_up_2 : Iconsax.arrow_down_1,
                  color: Colors.white70,
                  size: 16,
                ),
                onTap: () {
                  navProvider.toggleDropdown(nestedDropdownIndex,
                      isMainDropdown: false);
                },
              ),
            ),
            if (expanded && item['subItems'] != null)
              ...item['subItems'].map((subItem) {
                final bool selected =
                    navProvider.currentIndex == subItem['index'];
                return Container(
                  margin:
                      EdgeInsets.only(left: leftMargin + 20, right: 20, top: 5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(0),
                    color: Colors.transparent,
                    border:
                        Border(bottom: BorderSide(width: 0.5, color: Colors.grey)),
                  ),
                  child: ListTile(
                    title: highlightShortcutBold(
                      subItem['label'],
                      subItem['shortcut'],
                      baseStyle: AppWidget.settingsubTextFieldStyle().copyWith(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                      highlightColor: const Color(0xFF8DC6FB),
                    ),
                    onTap: () {
                      navProvider.setIndex(subItem['index']);
                    },
                  ),
                );
              }).toList(),
          ],
        ),
      );
    },
  );
}
