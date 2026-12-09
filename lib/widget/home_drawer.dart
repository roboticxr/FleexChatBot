import 'package:flutter/material.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import '../screens/placeholder_page.dart';
import '../screens/login_page.dart';

class HomeDrawer extends StatelessWidget {
  final Color primaryColor;
  const HomeDrawer({super.key, required this.primaryColor});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          SizedBox(
            height: 100,
            child: DrawerHeader(
              margin: EdgeInsets.zero,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFFFF176), // same homepage yellow
                    Color(0xFFFFF9C4), // lighter fade
                  ],
                ),
              ),
              child: const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Menu",
                  style: TextStyle(
                    color: Colors.black87,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
          _item(context, MdiIcons.accountEdit, "Edit Profile", const EditProfilePage()),
          _item(context, Icons.settings_outlined, "Settings", const SettingsPage()),
          _item(context, Icons.library_books_outlined, "App Guide", const AppGuidePage()),
          _item(context, Icons.support_agent_outlined, "Contact Support", const ContactSupportPage()),
          _item(context, Icons.local_police, "Pay/Check Compound", const CompoundPage()),
          _item(context, Icons.receipt_long_outlined, "Receipts", const ReceiptsPage()),
          _item(context, Icons.transform_outlined, "Credit Transfer", const CreditTransferPage()),

          const Divider(),

          // Logout
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: const Text(
              "Log out",
              style: TextStyle(color: Colors.redAccent),
            ),
            onTap: () => _confirmLogout(context),
          ),
        ],
      ),
    );
  }

  Widget _item(BuildContext context, IconData icon, String title, Widget page) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      onTap: () {
        Navigator.pop(context);
        Navigator.push(context, MaterialPageRoute(builder: (context) => page));
      },
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Log out"),
        content: const Text("Are you sure you want to log out?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(dialogContext); // close dialog
              // Clear the whole navigation stack and go back to login
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginPage()),
                (route) => false,
              );
            },
            child: const Text("Log out"),
          ),
        ],
      ),
    );
  }
}