import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class PlaceholderPage extends StatelessWidget {
  final String title;
  const PlaceholderPage({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: Center(
        child: Text(
          "This is the $title screen.\n"
          "The content will be added here later!",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18.sp, color: Colors.grey.shade600),
        ),
      ),
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) => const PlaceholderPage(title: "Settings");
}

class EditProfilePage extends StatelessWidget {
  const EditProfilePage({super.key});
  @override
  Widget build(BuildContext context) => const PlaceholderPage(title: "Edit Profile");
}

class AppGuidePage extends StatelessWidget {
  const AppGuidePage({super.key});
  @override
  Widget build(BuildContext context) => const PlaceholderPage(title: "App Guide");
}

class ContactSupportPage extends StatelessWidget {
  const ContactSupportPage({super.key});
  @override
  Widget build(BuildContext context) => const PlaceholderPage(title: "Contact Support");
}

class CompoundPage extends StatelessWidget {
  const CompoundPage({super.key});
  @override
  Widget build(BuildContext context) => const PlaceholderPage(title: "Compound Page");
}

class ReceiptsPage extends StatelessWidget {
  const ReceiptsPage({super.key});
  @override
  Widget build(BuildContext context) => const PlaceholderPage(title: "Receipts");
}

class CreditTransferPage extends StatelessWidget {
  const CreditTransferPage({super.key});
  @override
  Widget build(BuildContext context) => const PlaceholderPage(title: "Credit Transfer to Others");
}

class TopUpPage extends StatelessWidget {
  const TopUpPage({super.key});
  @override
  Widget build(BuildContext context) => const PlaceholderPage(title: "Reload Credit");
}

class PayParkingPage extends StatelessWidget {
  const PayParkingPage({super.key});
  @override
  Widget build(BuildContext context) => const PlaceholderPage(title: "Pay Parking");
}

class LPRPage extends StatelessWidget {
  const LPRPage({super.key});
  @override
  Widget build(BuildContext context) => const PlaceholderPage(title: "Authorize LPR");
}

class ManageVehiclesPage extends StatelessWidget {
  const ManageVehiclesPage({super.key});
  @override
  Widget build(BuildContext context) => const PlaceholderPage(title: "Manage Vehicles");
}

class SeasonPassPage extends StatelessWidget {
  const SeasonPassPage({super.key});
  @override
  Widget build(BuildContext context) => const PlaceholderPage(title: "Season Pass");
}

class EVChargingPage extends StatelessWidget {
  const EVChargingPage({super.key});
  @override
  Widget build(BuildContext context) => const PlaceholderPage(title: "EV Charging");
}

class PowerPortPage extends StatelessWidget {
  const PowerPortPage({super.key});
  @override
  Widget build(BuildContext context) => const PlaceholderPage(title: "Power Port");
}

class AgentsPage extends StatelessWidget {
  const AgentsPage({super.key});
  @override
  Widget build(BuildContext context) => const PlaceholderPage(title: "Agents");
}