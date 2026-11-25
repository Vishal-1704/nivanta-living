class ElectricitySplitResult {
  final double units;
  final double totalAmount;
  final int effectiveOccupants;
  final double perTenantShare;

  const ElectricitySplitResult({
    required this.units,
    required this.totalAmount,
    required this.effectiveOccupants,
    required this.perTenantShare,
  });
}

class BillingMath {
  /// Computes room electricity bill and equal split across currently occupied beds.
  /// If 1 person lives in a 2-sharing room, effectiveOccupants = 1 -> 100% billed to that tenant.
  static ElectricitySplitResult calculateElectricitySplit({
    required double previousReading,
    required double currentReading,
    required double ratePerUnit,
    required int occupiedCount,
  }) {
    if (currentReading < previousReading) {
      throw ArgumentError('Current reading cannot be less than previous reading');
    }
    if (ratePerUnit < 0) {
      throw ArgumentError('Rate per unit cannot be negative');
    }
    final units = currentReading - previousReading;
    final total = double.parse((units * ratePerUnit).toStringAsFixed(2));
    final effective = occupiedCount < 1 ? 1 : occupiedCount;
    final share = double.parse((total / effective).toStringAsFixed(2));

    return ElectricitySplitResult(
      units: units,
      totalAmount: total,
      effectiveOccupants: effective,
      perTenantShare: share,
    );
  }

  /// Calculates first-month pro-rata rent when billingCycle == 'first_to_first'.
  /// When billingCycle == 'join_date', returns full monthlyRent.
  static double calculateFirstCycleRent({
    required double monthlyRent,
    required DateTime joinDate,
    required String billingCycle,
  }) {
    if (billingCycle == 'join_date' || joinDate.day == 1) {
      return double.parse(monthlyRent.toStringAsFixed(2));
    }
    final daysInMonth = DateTime(joinDate.year, joinDate.month + 1, 0).day;
    final remainingDays = (daysInMonth - joinDate.day) + 1;
    final proRata = (monthlyRent / daysInMonth) * remainingDays;
    return double.parse(proRata.toStringAsFixed(0));
  }

  /// Computes caretaker cash custody balance: collected - expenses - handedOver.
  static double calculateCashInHand({
    required double cashCollected,
    required double expenses,
    required double handedOver,
  }) {
    return double.parse((cashCollected - expenses - handedOver).toStringAsFixed(2));
  }

  /// Explains clearly when monthly rent generates & when the PG grace window ends.
  static String cycleSummary({
    required DateTime joinDate,
    required String billingCycle,
    required int graceDays,
  }) {
    final g = graceDays < 0 ? 0 : graceDays;
    if (billingCycle == 'join_date') {
      final d = joinDate.day;
      final endDay = d == 1 ? 30 : d - 1;
      final dueDay = ((d - 1 + g) % 28) + 1;
      return 'Monthly ${d}th–${endDay}th · Grace $g d (due by ${dueDay}th)';
    }
    return '1st–1st calendar · Grace $g d (due by ${1 + g}th)';
  }
}
