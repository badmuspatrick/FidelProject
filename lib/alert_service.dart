import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

/// Alert Service for Driver Drowsiness Detection
/// Handles sound alarms and visual alerts when drowsiness is detected
class AlertService {
  static final AlertService _instance = AlertService._internal();
  
  factory AlertService() {
    return _instance;
  }
  
  AlertService._internal();
  
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isMuted = false;
  bool _isPlaying = false;
  Timer? _alertTimer;
  
  // Alert thresholds
  int _consecutiveDrowsyFrames = 0;
  final int _alertThreshold = 3; // Alert after 3 consecutive drowsy detections
  
  // Callbacks
  Function(bool isAlerting, String alertLevel)? _onAlertStateChanged;
  
  void setCallbacks({
    Function(bool isAlerting, String alertLevel)? onAlertStateChanged,
  }) {
    _onAlertStateChanged = onAlertStateChanged;
  }
  
  /// Initialize the alert service
  Future<void> initialize() async {
    try {
      // Set audio player to loop mode for continuous alarm
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      
      // Load a beep sound (using system sound or asset)
      // For now, we'll use a low frequency beep
      await _audioPlayer.setSource(AssetSource('sounds/alert_beep.mp3'));
      
      if (kDebugMode) {
        print('Alert service initialized');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error initializing alert service: $e');
      }
    }
  }
  
  /// Process drowsiness analysis result and trigger alerts if needed
  void processAnalysisResult(String drowsinessLevel, double confidence) {
    if (_isMuted) return;
    
    // Check if driver is drowsy
    bool isDrowsy = drowsinessLevel == 'mildly drowsy' || 
                    drowsinessLevel == 'moderately drowsy' || 
                    drowsinessLevel == 'highly drowsy';
    
    if (isDrowsy && confidence > 0.6) {
      _consecutiveDrowsyFrames++;
      
      // Trigger alert based on severity and consecutive detections
      if (_consecutiveDrowsyFrames >= _alertThreshold) {
        String alertLevel = _getAlertLevel(drowsinessLevel);
        _triggerAlert(alertLevel);
      }
    } else {
      // Reset counter if driver is awake or confidence is low
      _consecutiveDrowsyFrames = 0;
      _stopAlert();
    }
  }
  
  /// Get alert level based on drowsiness severity
  String _getAlertLevel(String drowsinessLevel) {
    switch (drowsinessLevel) {
      case 'highly drowsy':
        return 'critical';
      case 'moderately drowsy':
        return 'warning';
      case 'mildly drowsy':
        return 'caution';
      default:
        return 'none';
    }
  }
  
  /// Trigger sound and visual alert
  Future<void> _triggerAlert(String alertLevel) async {
    if (_isPlaying) return; // Already alerting
    
    _isPlaying = true;
    _onAlertStateChanged?.call(true, alertLevel);
    
    try {
      // Play alert sound based on severity
      double volume = _getAlertVolume(alertLevel);
      await _audioPlayer.setVolume(volume);
      await _audioPlayer.resume();
      
      if (kDebugMode) {
        print('ALERT TRIGGERED: $alertLevel');
      }
      
      // Auto-stop after 5 seconds to prevent continuous alarm
      _alertTimer?.cancel();
      _alertTimer = Timer(const Duration(seconds: 5), () {
        _stopAlert();
      });
      
    } catch (e) {
      if (kDebugMode) {
        print('Error playing alert sound: $e');
      }
    }
  }
  
  /// Get volume based on alert level
  double _getAlertVolume(String alertLevel) {
    switch (alertLevel) {
      case 'critical':
        return 1.0; // Full volume
      case 'warning':
        return 0.7; // 70% volume
      case 'caution':
        return 0.5; // 50% volume
      default:
        return 0.3;
    }
  }
  
  /// Stop the alert
  Future<void> _stopAlert() async {
    if (!_isPlaying) return;
    
    _isPlaying = false;
    _onAlertStateChanged?.call(false, 'none');
    
    try {
      await _audioPlayer.pause();
      await _audioPlayer.seek(Duration.zero);
      
      if (kDebugMode) {
        print('Alert stopped');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error stopping alert: $e');
      }
    }
  }
  
  /// Mute/unmute alerts
  void setMuted(bool muted) {
    _isMuted = muted;
    if (muted) {
      _stopAlert();
    }
  }
  
  bool get isMuted => _isMuted;
  bool get isPlaying => _isPlaying;
  
  /// Dispose the alert service
  Future<void> dispose() async {
    _alertTimer?.cancel();
    await _audioPlayer.dispose();
  }
}

/// Widget to display alert overlay
class AlertOverlay extends StatelessWidget {
  final bool isAlerting;
  final String alertLevel;
  final VoidCallback? onDismiss;
  final VoidCallback? onMute;

  const AlertOverlay({
    super.key,
    required this.isAlerting,
    required this.alertLevel,
    this.onDismiss,
    this.onMute,
  });

  @override
  Widget build(BuildContext context) {
    if (!isAlerting) return const SizedBox.shrink();

    Color alertColor;
    String alertTitle;
    String alertMessage;
    IconData alertIcon;

    switch (alertLevel) {
      case 'critical':
        alertColor = Colors.red;
        alertTitle = '⚠️ CRITICAL ALERT';
        alertMessage = 'Driver is highly drowsy! Please stop and rest immediately!';
        alertIcon = Icons.warning_amber_rounded;
        break;
      case 'warning':
        alertColor = Colors.orange;
        alertTitle = '⚠️ WARNING';
        alertMessage = 'Driver is moderately drowsy. Consider taking a break.';
        alertIcon = Icons.warning;
        break;
      case 'caution':
        alertColor = Colors.yellow.shade700;
        alertTitle = '⚡ CAUTION';
        alertMessage = 'Driver is showing mild drowsiness. Stay alert!';
        alertIcon = Icons.info;
        break;
      default:
        alertColor = Colors.blue;
        alertTitle = 'Alert';
        alertMessage = 'Please check your status';
        alertIcon = Icons.notifications;
    }

    return Container(
      color: Colors.black.withOpacity(0.8),
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: alertColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: alertColor.withOpacity(0.5),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Pulsing icon
              TweenAnimationBuilder(
                tween: Tween<double>(begin: 1.0, end: 1.3),
                duration: const Duration(milliseconds: 500),
                builder: (context, value, child) {
                  return Transform.scale(
                    scale: value,
                    child: Icon(
                      alertIcon,
                      size: 64,
                      color: Colors.white,
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              Text(
                alertTitle,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                alertMessage,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    onPressed: onMute,
                    icon: const Icon(Icons.volume_off),
                    label: const Text('MUTE'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: alertColor,
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: onDismiss,
                    icon: const Icon(Icons.check),
                    label: const Text('ACKNOWLEDGE'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: alertColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
