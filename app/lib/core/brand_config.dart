import 'package:flutter/material.dart';

class BrandConfig {
  final String appName;
  final Color primaryColor;
  final Color accentColor;
  final String supabaseUrl;
  final String supabaseAnonKey;
  final String targetOrgId;

  const BrandConfig({
    required this.appName,
    required this.primaryColor,
    required this.accentColor,
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    this.targetOrgId = '',
  });

  static const String _envAppName = String.fromEnvironment('APP_NAME', defaultValue: 'Nivanta PG');
  static const String _envPrimary = String.fromEnvironment('PRIMARY_HEX', defaultValue: '#4F46E5');
  static const String _envAccent = String.fromEnvironment('ACCENT_HEX', defaultValue: '#059669');
  static const String _envSupabaseUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: '');
  static const String _envSupabaseKey = String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');
  static const String _envTargetOrgId = String.fromEnvironment('TARGET_ORG_ID', defaultValue: '');

  factory BrandConfig.fromEnv() {
    return BrandConfig(
      appName: _envAppName,
      primaryColor: parseHexColor(_envPrimary, const Color(0xFF4F46E5)),
      accentColor: parseHexColor(_envAccent, const Color(0xFF059669)),
      supabaseUrl: _envSupabaseUrl,
      supabaseAnonKey: _envSupabaseKey,
      targetOrgId: _envTargetOrgId,
    );
  }

  bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty &&
      supabaseAnonKey.isNotEmpty &&
      !supabaseUrl.contains('YOUR_PROJECT_REF');

  BrandConfig copyWith({
    String? appName,
    Color? primaryColor,
    Color? accentColor,
  }) {
    return BrandConfig(
      appName: appName ?? this.appName,
      primaryColor: primaryColor ?? this.primaryColor,
      accentColor: accentColor ?? this.accentColor,
      supabaseUrl: supabaseUrl,
      supabaseAnonKey: supabaseAnonKey,
      targetOrgId: targetOrgId,
    );
  }

  static Color parseHexColor(String hex, Color fallback) {
    final clean = hex.replaceAll('#', '').trim();
    if (clean.length == 6) {
      final val = int.tryParse('FF$clean', radix: 16);
      if (val != null) return Color(val);
    }
    return fallback;
  }

  static String toHex(Color color) {
    final argb = color.toARGB32();
    return '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }
}
