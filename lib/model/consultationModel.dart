// lib/models/consultation_method.dart
import 'package:flutter/material.dart';

enum ConsultationMethod {
  videoCall,
  voiceCall,
  messaging,
  inPerson;

  String get name {
    switch (this) {
      case ConsultationMethod.videoCall:
        return 'Video Call';
      case ConsultationMethod.voiceCall:
        return 'Voice Call';
      case ConsultationMethod.messaging:
        return 'Messaging';
      case ConsultationMethod.inPerson:
        return 'In-Person';
    }
  }

  String get description {
    switch (this) {
      case ConsultationMethod.videoCall:
        return 'Face-to-face virtual consultation';
      case ConsultationMethod.voiceCall:
        return 'Audio-only consultation';
      case ConsultationMethod.messaging:
        return 'Text-based asynchronous chat';
      case ConsultationMethod.inPerson:
        return 'Physical clinic visit';
    }
  }

  String get price {
    switch (this) {
      case ConsultationMethod.videoCall:
        return 'PKR 1500';
      case ConsultationMethod.voiceCall:
        return 'PKR 1000';
      case ConsultationMethod.messaging:
        return 'PKR 500';
      case ConsultationMethod.inPerson:
        return 'PKR 2000';
    }
  }

  String get duration {
    switch (this) {
      case ConsultationMethod.videoCall:
        return '30 mins';
      case ConsultationMethod.voiceCall:
        return '20 mins';
      case ConsultationMethod.messaging:
        return '24 hrs';
      case ConsultationMethod.inPerson:
        return '45 mins';
    }
  }

  List<String> get features {
    switch (this) {
      case ConsultationMethod.videoCall:
        return [
          'HD video quality',
          'Secure connection',
          'Recording available',
          'Instant start'
        ];
      case ConsultationMethod.voiceCall:
        return [
          'Clear audio quality',
          'Call recording option',
          'No video required'
        ];
      case ConsultationMethod.messaging:
        return [
          'Asynchronous communication',
          'Unlimited messages',
          'File sharing',
          '24-hour response'
        ];
      case ConsultationMethod.inPerson:
        return [
          'Direct physical examination',
          'Clinic facilities',
          'Personal interaction'
        ];
    }
  }

  IconData get icon {
    switch (this) {
      case ConsultationMethod.videoCall:
        return Icons.videocam_rounded;
      case ConsultationMethod.voiceCall:
        return Icons.phone_in_talk_rounded;
      case ConsultationMethod.messaging:
        return Icons.chat_bubble_rounded;
      case ConsultationMethod.inPerson:
        return Icons.person_pin_circle_rounded;
    }
  }

  List<Color> get gradient {
    switch (this) {
      case ConsultationMethod.videoCall:
        return [Color(0xFF6A11CB), Color(0xFF2575FC)];
      case ConsultationMethod.voiceCall:
        return [Color(0xFF11998E), Color(0xFF38EF7D)];
      case ConsultationMethod.messaging:
        return [Color(0xFFDA22FF), Color(0xFF9733EE)];
      case ConsultationMethod.inPerson:
        return [Color(0xFFFF416C), Color(0xFFFF4B2B)];
    }
  }
}