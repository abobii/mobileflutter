class ChemistryCalculator {
  static double calculateProductMass({
    required double reagentMass,
    required double reagentMolarMass,
    required double productMolarMass,
    required int reagentCoefficient,
    required int productCoefficient,
  }) {
    final reagentMoles = reagentMass / reagentMolarMass;
    final productMoles = reagentMoles * (productCoefficient / reagentCoefficient);
    return productMoles * productMolarMass;
  }

  static String findLimitingReagent(
    Map<String, double> masses,
    Map<String, int> coefficients,
  ) {
    double minRatio = double.infinity;
    String limitingReagent = '';

    masses.forEach((formula, mass) {
      if (coefficients.containsKey(formula) && mass > 0) {
        final ratio = mass / coefficients[formula]!;
        if (ratio < minRatio) {
          minRatio = ratio;
          limitingReagent = formula;
        }
      }
    });

    return limitingReagent;
  }

  static bool isStoichiometricBalanced(
    Map<String, double> inputMasses,
    Map<String, int> coefficients,
    double tolerance,
  ) {
    final ratios = <double>[];

    inputMasses.forEach((formula, mass) {
      if (coefficients.containsKey(formula) && mass > 0) {
        ratios.add(mass / coefficients[formula]!);
      }
    });

    if (ratios.length < 2) return true;

    final firstRatio = ratios.first;
    for (final ratio in ratios) {
      if ((ratio - firstRatio).abs() > tolerance) {
        return false;
      }
    }

    return true;
  }
}