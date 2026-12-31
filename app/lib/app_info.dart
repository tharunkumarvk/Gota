// app_info.dart - the app's name and look in one place.
// Rename the app later by changing appName here (and android:label, which
// scripts/prepare_android.sh reads from this file).

import 'package:flutter/material.dart';

const String appName = 'Gota';
const String appTagline = 'Drop by drop, build your dream.';

// The colours used across the app.
const Color night = Color(0xFF120C33);
const Color violet = Color(0xFF3B2A7A);
const Color gold = Color(0xFFFFC857);
const Color mint = Color(0xFF80ED99);
const Color sky = Color(0xFF4CC9F0);

/// Colours the player can pick for their dream.
const List<String> dreamColors = ['#ff5a5f', '#ffd166', '#06d6a0', '#4cc9f0', '#9b5de5', '#f15bb5', '#ffffff', '#2b2d42'];

Color colorFromHex(String hex) => Color(int.parse(hex.replaceFirst('#', 'ff'), radix: 16));
