import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AdBanner extends StatelessWidget {
  const AdBanner({super.key});

  @override
  Widget build(BuildContext context) {
    // Note: Ensure these paths match your actual assets folder structure
    final List<String> adImages = [
      'assets/ads/banner1.png', 
      'assets/ads/banner2.png', 
      'assets/ads/banner3.png'
    ];

    return SizedBox(
      height: 170.h,
      child: PageView.builder(
        itemCount: adImages.length,
        itemBuilder: (context, index) => Padding(
          padding: EdgeInsets.symmetric(horizontal: 4.w),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10.r),
            child: Image.asset(
              adImages[index], 
              fit: BoxFit.cover, 
              // This shows a grey box if the image file is missing
              errorBuilder: (c, e, s) => Container(
                color: Colors.grey.shade300, 
                child: const Icon(Icons.broken_image, color: Colors.grey)
              ),
            ),
          ),
        ),
      ),
    );
  }
}