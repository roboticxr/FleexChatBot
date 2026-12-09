import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../screens/placeholder_page.dart'; // Ensure this path is correct

class ServiceGrid extends StatelessWidget {
  final Color primaryColor;

  const ServiceGrid({super.key, required this.primaryColor});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 4,
      crossAxisSpacing: 4.w,
      mainAxisSpacing: 10.h,
      childAspectRatio: 0.75,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _buildItem(
          context,
          label: "Season\nPass",
          imagePath: 'assets/icons/ofsp.png',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const SeasonPassPage())),
        ),
        _buildItem(
          context,
          label: "EV Charging\nLocations",
          imagePath: 'assets/icons/evcharge.png',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const EVChargingPage())),
        ),
        _buildItem(
          context,
          label: "Power\nPort",
          imagePath: 'assets/icons/evpp.png',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const PowerPortPage())),
        ),
        _buildItem(
          context,
          label: "Top up\nAgents",
          imagePath: 'assets/icons/agents.png',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => const AgentsPage())),
        ),
      ],
    );
  }

  Widget _buildItem(BuildContext context, {required String label, required String imagePath, required VoidCallback onTap}) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10.r),
          child: SizedBox(
            width: 70.w,
            height: 70.w,
            child: Image.asset(imagePath, fit: BoxFit.contain),
          ),
        ),
        SizedBox(height: 2.h),
        Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w600)),
      ],
    );
  }
}