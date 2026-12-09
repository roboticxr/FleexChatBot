import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'dart:async';

// Internal Imports
import '../widget/service_grid.dart';
import '../widget/home_drawer.dart';
import '../widget/ad_banner.dart';
import '../services/chat_service.dart';
import 'placeholder_page.dart';
import 'chat_bot.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _isOnline = true;
  Timer? _connectionTimer;

  @override
  void initState() {
    super.initState();
    _performHeartbeatCheck();
    Connectivity().onConnectivityChanged.listen((_) => _performHeartbeatCheck());
    _connectionTimer = Timer.periodic(const Duration(seconds: 30), (t) => _performHeartbeatCheck());
  }

  @override
  void dispose() {
    _connectionTimer?.cancel();
    super.dispose();
  }

  // --- Logic ---
  void _nav(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (c) => page));

  Future<void> _performHeartbeatCheck({bool manual = false}) async {
    if (manual) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Checking..."), duration: Duration(seconds: 1)));
    }

    bool reachable = false;
    try {
      await ChatApi.getCategories().timeout(const Duration(seconds: 5));
      reachable = true;
    } catch (_) {}

    if (!mounted) return;
    if (reachable != _isOnline) setState(() => _isOnline = reachable);

    if (manual) {
      showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(reachable ? "Connected" : "Offline"),
          content: Text(reachable ? "Server is online." : "Check your internet and try again."),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text("OK"))],
        ),
      );
    }
  }

  void _changeCouncil() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Change Council"),
        content: const Text("Navigation to the council selection screen will go here."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), 
            child: const Text("OK")
          ),
        ],
      ),
    );
  }

  // --- Main Build ---
  @override
  Widget build(BuildContext context) {
    final Color primaryBlue = Theme.of(context).primaryColor;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        leading: Builder(builder: (c) => IconButton(icon: const Icon(Icons.menu_rounded), onPressed: () => Scaffold.of(c).openDrawer())),
        title: Text("Hello John", style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold)),
        actions: [
          _buildCreditBadge(primaryBlue),
          IconButton(
            icon: Icon(_isOnline ? MdiIcons.wifi : MdiIcons.wifiOff),
            color: _isOnline ? Colors.green : Colors.redAccent,
            onPressed: () => _performHeartbeatCheck(manual: true),
          ),
          SizedBox(width: 8.w),
        ],
      ),
      drawer: HomeDrawer(primaryColor: primaryBlue),
      body: Container(
  decoration: const BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color(0xFFFFF176), // soft yellow
        Colors.white,
      ],
    ),
  ),
  child: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(bottom: 100.h),
            child: Column(
              children: [
                _buildHeaderSection(primaryBlue),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                  child: Column(
                    children: [
                      _buildVehicleActions(primaryBlue),
                      SizedBox(height: 10.h),
                      _title("Additional Services"),
                      ServiceGrid(primaryColor: primaryBlue),
                      const AdBanner(),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _buildFloatingQr(primaryBlue),
        ],
      ),
      ),
    );
  }

  // --- Small UI Helpers ---
  Widget _title(String text) => Container(alignment: Alignment.centerLeft, padding: EdgeInsets.symmetric(vertical: 10.h), child: Text(text, style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold)));

  Widget _buildFloatingQr(Color color) => Positioned(
    left: 0, right: 0, bottom: 20.h + MediaQuery.of(context).viewPadding.bottom,
    child: Center(child: FloatingActionButton(onPressed: () {}, backgroundColor: color, child: const Icon(Icons.qr_code, color: Colors.white))),
  );

  Widget _buildCreditBadge(Color color) => InkWell(
    onTap: () => _nav(const TopUpPage()),
    child: Container(
      margin: EdgeInsets.only(right: 8.w),
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10.r)),
      child: Row(children: [ Icon(MdiIcons.cashMultiple, color: Colors.white, size: 16), SizedBox(width: 5.w), Text("Credit 0.00", style: TextStyle(color: Colors.white, fontSize: 14.sp))]),
    ),
  );

 Widget _buildCouncilSection(Color color) {
  return GestureDetector(
    onTap: _changeCouncil, // Make sure this function still exists in your file!
    child: Column(
      children: [
        CircleAvatar(
  radius: 50.r,
  backgroundColor: Colors.grey.shade200,
  child: ClipOval(
    child: Image.asset(
      'assets/council_logo.png',
      width: 100.r,   // radius * 2
      height: 100.r,  // radius * 2
      fit: BoxFit.contain, 
    ),
  ),
),
        SizedBox(height: 8.h),
        Text(
          "Petaling Jaya", 
          style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold)
        ),
        Text(
          "Tap here to Change Council/Location", 
          style: TextStyle(fontSize: 10.sp, color: Colors.grey)
        ),
      ],
    ),
  );
}

  Widget _buildHeaderSection(Color color) => Container(
    color: Colors.transparent, padding: EdgeInsets.all(16.w),
    child: Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        _timerSection(color),
        _buildCouncilSection(color),
      ]),
      SizedBox(height: 20.h),
      _locationBox(color),
    ]),
  );

  // Keep these as small internal helpers or move to widgets if they grow
  Widget _timerSection(Color color) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [Icon(Icons.timer_outlined, color: color, size: 20.sp), Text(" 2-hour Parking")]),
    Text("1:59:55", style: TextStyle(fontSize: 34.sp, fontWeight: FontWeight.bold)),
    Text("07/11/2025", style: TextStyle(color: Colors.redAccent, fontSize: 18.sp)),
  ]);

  Widget _locationBox(Color color) => InkWell(
    onTap: () {}, // Add location bottom sheet logic
    child: Container(
      padding: EdgeInsets.all(12.h),
      decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(8.r)),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text("PPV4255", style: TextStyle(color: Colors.orange, fontSize: 18.sp, fontWeight: FontWeight.bold)),
        Row(children: [Icon(MdiIcons.mapMarkerAccount, color: color), Text(" PJU 5", style: TextStyle(color: Colors.white))]),
      ]),
    ),
  );

  Widget _buildVehicleActions(Color color) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceAround,
    children: [
      _circleBtn(Icons.local_parking, "Pay\nParking", color, () => _nav(const PayParkingPage())),
      _circleBtn(MdiIcons.boomGateAlertOutline, "Authorize\nLPR", Colors.blueGrey, () => _nav(const LPRPage())),
      _circleBtn(MdiIcons.carMultiple, "Change\nVehicles", Colors.orange, () => _nav(const ManageVehiclesPage())),
      _circleBtn(MdiIcons.robotExcited, "AI Fleex\nSupport", Colors.purple, () => _nav(const ChatBotPage())),
    ],
  );

 

  Widget _circleBtn(IconData icon, String label, Color color, VoidCallback onTap
  ) => Column(
    children: [
      InkWell(onTap: onTap, borderRadius: BorderRadius.circular(50.r),
      child: Container(width: 45.w, height: 45.w, decoration: BoxDecoration(shape: BoxShape.circle, color: color), 
      child: Icon(icon, color: Colors.white, size: 24.sp))),
      SizedBox(height: 6.h),
      Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 10.sp, fontWeight: FontWeight.w500,)),
    ],
  );
}