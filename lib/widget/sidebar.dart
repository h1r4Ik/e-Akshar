import 'package:e_akshar/widget/widget_support.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/nav_provider.dart';

class DesktopSidebar extends StatelessWidget {
  const DesktopSidebar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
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
              child: Text('Akshar Enterprise',
                  style: AppWidget.boldTextFieldStyle()
                      .copyWith(color: Colors.white))),
          Expanded(
            child: ListView(
              children: [
                _buildNavItem(Iconsax.money_add, 'Billing', index: 0),
                _buildNavItem(Iconsax.profile_2user, 'Clients', index: 1),
                _buildNavItem(Iconsax.briefcase, 'Portfolio', index: 2),
                _buildNavItem(Iconsax.money_recive, 'Transactions', index: 3),
                _buildNavItem(Iconsax.box, 'Inventory', index: 4),
                _buildNavItem(Iconsax.buildings, 'Agencies', index: 5),
                _buildNavItem(Iconsax.calendar_1, 'Reports', index: 6),
                _buildNavItem(Iconsax.money_add, 'Salary', index: 7),
              ],
            ),
          ),
          Container(
           

            margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 25),
            child: _buildNavItem(Icons.person, 'Profile', index: 8),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, {required int index}) {
    return Consumer<NavProvider>(
      builder: (context, navProvider, child) {
        final bool selected = navProvider.currentIndex == index;

        return Container(
            margin: EdgeInsets.symmetric(horizontal: 20),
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
              title: Text(
                label,
                style: AppWidget.settingsubTextFieldStyle().copyWith(
                  color: Colors.white,
                  fontSize: 18,
                ),
              ),
              selected: selected,
              iconColor: selected
                  ? const Color.fromARGB(255, 20, 20, 20)
                  : Colors.white, // ← Extra safety
              textColor:
                  selected ? const Color.fromARGB(255, 0, 0, 0) : Colors.white,
              onTap: () {
                navProvider.setIndex(index); // Navigate!
              },
            ));
      },
    );
  }
}
