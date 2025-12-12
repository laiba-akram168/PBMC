import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../constants/pbmc_theme.dart';


class AudioCallScreen extends StatefulWidget {
  final Map<String, dynamic> caretaker;

  const AudioCallScreen({super.key, required this.caretaker});

  @override
  State<AudioCallScreen> createState() => _AudioCallScreenState();
}

class _AudioCallScreenState extends State<AudioCallScreen> {
  bool _isMuted = false;
  bool _isSpeakerOn = false;
  bool _isCalling = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PBMCTheme.primaryColor,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 60.r,
              backgroundImage: AssetImage(widget.caretaker['image']),
            ),
            SizedBox(height: 20.h),
            Text(
              widget.caretaker['name'],
              style: TextStyle(
                fontSize: 22.sp,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 10.h),
            Text(
              _isCalling ? "Calling..." : "Call Ended",
              style: TextStyle(fontSize: 14.sp, color: Colors.white70),
            ),
            SizedBox(height: 40.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildIconButton(
                  icon: _isMuted ? Icons.mic_off : Icons.mic,
                  label: _isMuted ? 'Unmute' : 'Mute',
                  onPressed: () {
                    setState(() => _isMuted = !_isMuted);
                    // integrate SDK mute logic here
                  },
                ),
                _buildIconButton(
                  icon: Icons.call_end,
                  label: 'End',
                  color: Colors.red,
                  onPressed: () {
                    setState(() => _isCalling = false);
                    Navigator.pop(context);
                  },
                ),
                _buildIconButton(
                  icon: _isSpeakerOn ? Icons.volume_up : Icons.volume_off,
                  label: _isSpeakerOn ? 'Speaker' : 'Earpiece',
                  onPressed: () {
                    setState(() => _isSpeakerOn = !_isSpeakerOn);
                    // integrate SDK speaker toggle logic here
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    Color? color,
  }) {
    return Column(
      children: [
        CircleAvatar(
          backgroundColor: color ?? PBMCTheme.secondaryColor,
          radius: 28.r,
          child: IconButton(
            icon: Icon(icon, color: Colors.white),
            onPressed: onPressed,
          ),
        ),
        SizedBox(height: 6.h),
        Text(label, style: TextStyle(color: Colors.white)),
      ],
    );
  }
}
