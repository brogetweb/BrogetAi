import 'package:flutter/material.dart';

/// Brand colours used across the agent app.
const ink = Color(0xFF17191E);
const paper = Color(0xFFF6F5F2);
const line = Color(0xFFE6EAF0);
const muted = Color(0xFF64748B);
const indigo = Color(0xFF4F46E5);
const dashBlue = Color(0xFF2F6BFF);
const dashNavy = Color(0xFF12182B);
const dashWash = Color(0xFFF5F7FB);

/// Two-layer card shadow: a tight contact shadow plus a wide soft one, so cards lift off the page.
const deskShadow = [
  BoxShadow(color: Color(0x0A0F172A), blurRadius: 3, offset: Offset(0, 1)),
  BoxShadow(color: Color(0x1412182B), blurRadius: 24, spreadRadius: -4, offset: Offset(0, 10)),
];

/// Stronger lift for hero cards and bottom bars.
const deskShadowLift = [
  BoxShadow(color: Color(0x0D0F172A), blurRadius: 4, offset: Offset(0, 2)),
  BoxShadow(color: Color(0x2212182B), blurRadius: 32, spreadRadius: -6, offset: Offset(0, 16)),
];

/// Header gradient: deep navy into the brand blue.
const deskHeaderGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF12182B), Color(0xFF1E3A8A), Color(0xFF2F6BFF)],
);
