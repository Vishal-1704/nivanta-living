import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nivanta_app/core/app_controller.dart';
import 'package:nivanta_app/core/billing_math.dart';
import 'package:nivanta_app/core/brand_config.dart';
import 'package:nivanta_app/core/l10n.dart';
import 'package:nivanta_app/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('BillingMath', () {
    test('splits equally among active occupants in 2-sharing room', () {
      final res = BillingMath.calculateElectricitySplit(
        previousReading: 1240,
        currentReading: 1380,
        ratePerUnit: 10,
        occupiedCount: 2,
      );
      expect(res.units, 140);
      expect(res.totalAmount, 1400);
      expect(res.perTenantShare, 700);
    });

    test('charges 100% when 1 tenant occupies a 2-sharing room', () {
      final res = BillingMath.calculateElectricitySplit(
        previousReading: 500,
        currentReading: 620,
        ratePerUnit: 10,
        occupiedCount: 1,
      );
      expect(res.units, 120);
      expect(res.totalAmount, 1200);
      expect(res.effectiveOccupants, 1);
      expect(res.perTenantShare, 1200);
    });

    test('rejects lower current meter reading', () {
      expect(
        () => BillingMath.calculateElectricitySplit(
          previousReading: 1000,
          currentReading: 950,
          ratePerUnit: 10,
          occupiedCount: 2,
        ),
        throwsArgumentError,
      );
    });

    test('computes pro-rata rent for first_to_first vs full rent for join_date', () {
      final joinNov16 = DateTime(2026, 11, 16); // Nov has 30 days -> 15 days left
      expect(
        BillingMath.calculateFirstCycleRent(
          monthlyRent: 9000,
          joinDate: joinNov16,
          billingCycle: 'first_to_first',
        ),
        4500,
      );
      expect(
        BillingMath.calculateFirstCycleRent(
          monthlyRent: 9000,
          joinDate: joinNov16,
          billingCycle: 'join_date',
        ),
        9000,
      );
    });

    test('computes caretaker cash custody balance', () {
      expect(
        BillingMath.calculateCashInHand(cashCollected: 15000, expenses: 2300, handedOver: 5000),
        7700,
      );
    });
  });

  group('Localization', () {
    test('every L10n key has both English and Hindi translations', () {
      for (final key in L10n.allKeys) {
        expect(L10n.hasBothLanguages(key), isTrue, reason: 'Missing translation for $key');
      }
    });
  });

  testWidgets('NivantaApp renders LoginScreen and supports EN <-> HI localization controller', (tester) async {
    SharedPreferences.setMockInitialValues({});
    const brand = BrandConfig(
      appName: 'Green Residency',
      primaryColor: Color(0xFF0F766E),
      accentColor: Color(0xFFF59E0B),
      supabaseUrl: '',
      supabaseAnonKey: '',
    );
    final ctrl = AppController(brand);
    await ctrl.init();

    await tester.pumpWidget(NivantaApp(ctrl: ctrl));
    await tester.pumpAndSettle();

    expect(find.text('Green Residency'), findsOneWidget);
    expect(find.text('Sign In'), findsWidgets);

    // Language toggle UI is held for the next milestone; verify controller switching works cleanly.
    await ctrl.toggleLanguage();
    await tester.pumpAndSettle();

    expect(find.text('लॉग इन करें'), findsWidgets);
  });
}
