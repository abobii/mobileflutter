import '../models/chemical_reaction.dart';
import '../models/substance.dart';
import '../models/reaction_result.dart';
import '../utils/chemistry_calculator.dart';

class ReactionService {
  
  ReactionResult performReaction({
    required ChemicalReaction reaction,
    required Map<String, double> inputMasses,
    required List<Substance> allSubstances,
  }) {
    try {
      final coefficients = _parseCoefficients(reaction.balancedCoefficients);
      final reactants = _parseCompounds(reaction.reactants);
      final products = _parseCompounds(reaction.products);

      final limitingReagent = _findLimitingReagent(
        inputMasses,
        reactants,
        allSubstances,
      );

      if (limitingReagent.isEmpty) {
        return ReactionResult(
          success: false,
          message: 'Недостаточно реагентов для реакции',
          productMasses: {},
          remainingMasses: {},
        );
      }

      final productMasses = _calculateProductMasses(
        limitingReagent,
        inputMasses[limitingReagent]!,
        reactants,
        products,
        coefficients,
        allSubstances,
      );

      final remainingMasses = _calculateRemainingMasses(
        inputMasses,
        limitingReagent,
        inputMasses[limitingReagent]!,
        reactants,
        coefficients,
        allSubstances,
      );

      final efficiency = _calculateEfficiency(inputMasses, reactants, allSubstances);

      return ReactionResult(
        success: true,
        message: 'Реакция прошла успешно! Лимитирующий реагент: $limitingReagent',
        productMasses: productMasses,
        remainingMasses: remainingMasses,
        limitingReagent: limitingReagent,
        efficiency: efficiency,
      );

    } catch (e) {
      return ReactionResult(
        success: false,
        message: 'Ошибка при выполнении реакции: $e',
        productMasses: {},
        remainingMasses: {},
      );
    }
  }

  String _findLimitingReagent(
    Map<String, double> masses,
    Map<String, int> coefficients,
    List<Substance> substances,
  ) {
    double minMoleRatio = double.infinity;
    String limitingReagent = '';

    masses.forEach((formula, mass) {
      if (coefficients.containsKey(formula) && mass > 0) {
        final substance = substances.firstWhere(
          (s) => s.formula == formula,
          orElse: () => Substance(
            substanceId: 0,
            name: formula,
            formula: formula,
            molarMass: 1.0,
            description: '',
          ),
        );
        
        final moles = mass / substance.molarMass;
        final moleRatio = moles / coefficients[formula]!;
        
        if (moleRatio < minMoleRatio) {
          minMoleRatio = moleRatio;
          limitingReagent = formula;
        }
      }
    });

    return limitingReagent;
  }

  Map<String, double> _calculateProductMasses(
    String limitingReagent,
    double limitingMass,
    Map<String, int> reactants,
    Map<String, int> products,
    List<int> coefficients,
    List<Substance> allSubstances,
  ) {
    final productMasses = <String, double>{};
    final limitingIndex = _getCompoundIndex(limitingReagent, reactants);
    final limitingCoefficient = coefficients[limitingIndex];
    
    final limitingSubstance = allSubstances.firstWhere(
      (s) => s.formula == limitingReagent,
      orElse: () => Substance(
        substanceId: 0,
        name: limitingReagent,
        formula: limitingReagent,
        molarMass: 1.0,
        description: '',
      ),
    );
    
    final limitingMoles = limitingMass / limitingSubstance.molarMass;

    for (final product in products.entries) {
      final productFormula = product.key;
      final productSubstance = allSubstances.firstWhere(
        (s) => s.formula == productFormula,
        orElse: () => Substance(
          substanceId: 0,
          name: productFormula,
          formula: productFormula,
          molarMass: 1.0,
          description: '',
        ),
      );
      
      final productIndex = reactants.length + _getCompoundIndex(productFormula, products);
      final productCoefficient = coefficients[productIndex];
      
      final productMoles = limitingMoles * (productCoefficient / limitingCoefficient);
      final mass = productMoles * productSubstance.molarMass;
      
      productMasses[productFormula] = double.parse(mass.toStringAsFixed(2));
    }
    
    return productMasses;
  }

  Map<String, double> _calculateRemainingMasses(
    Map<String, double> inputMasses,
    String limitingReagent,
    double limitingMass,
    Map<String, int> reactants,
    List<int> coefficients,
    List<Substance> allSubstances,
  ) {
    final remainingMasses = <String, double>{};
    final limitingIndex = _getCompoundIndex(limitingReagent, reactants);
    final limitingCoefficient = coefficients[limitingIndex];
    
    final limitingSubstance = allSubstances.firstWhere(
      (s) => s.formula == limitingReagent,
      orElse: () => Substance(
        substanceId: 0,
        name: limitingReagent,
        formula: limitingReagent,
        molarMass: 1.0,
        description: '',
      ),
    );
    
    final limitingMoles = limitingMass / limitingSubstance.molarMass;

    for (final reactant in reactants.entries) {
      final formula = reactant.key;
      if (formula == limitingReagent) {
        remainingMasses[formula] = 0.0;
        continue;
      }
      
      final reactantCoefficient = coefficients[_getCompoundIndex(formula, reactants)];
      final requiredMoles = limitingMoles * (reactantCoefficient / limitingCoefficient);
      
      final reactantSubstance = allSubstances.firstWhere(
        (s) => s.formula == formula,
        orElse: () => Substance(
          substanceId: 0,
          name: formula,
          formula: formula,
          molarMass: 1.0,
          description: '',
        ),
      );
      
      final requiredMass = requiredMoles * reactantSubstance.molarMass;
      final inputMass = inputMasses[formula] ?? 0;
      final remaining = inputMass - requiredMass;
      
      remainingMasses[formula] = remaining > 0 ? double.parse(remaining.toStringAsFixed(2)) : 0.0;
    }
    
    return remainingMasses;
  }

  double _calculateEfficiency(
    Map<String, double> inputMasses, 
    Map<String, int> reactants,
    List<Substance> substances,
  ) {
    if (inputMasses.isEmpty || reactants.isEmpty) return 1.0;
    
    double totalExpected = 0;
    double totalActual = 0;
    
    for (final reactant in reactants.entries) {
      final formula = reactant.key;
      if (inputMasses.containsKey(formula)) {
        final substance = substances.firstWhere(
          (s) => s.formula == formula,
          orElse: () => Substance(
            substanceId: 0,
            name: formula,
            formula: formula,
            molarMass: 1.0,
            description: '',
          ),
        );
        
        totalActual += inputMasses[formula]! / substance.molarMass;
        totalExpected += reactant.value.toDouble();
      }
    }
    
    if (totalExpected == 0) return 1.0;
    
    final efficiency = totalActual / totalExpected;
    return efficiency.clamp(0.5, 1.0);
  }

  Map<String, int> _parseCompounds(String compoundsString) {
    final compounds = <String, int>{};
    final parts = compoundsString.split(',');
    
    for (final part in parts) {
      final compoundParts = part.split(':');
      if (compoundParts.length == 2) {
        compounds[compoundParts[0]] = int.parse(compoundParts[1]);
      }
    }
    
    return compounds;
  }

  List<int> _parseCoefficients(String coefficientsString) {
    return coefficientsString.split(',').map(int.parse).toList();
  }

  int _getCompoundIndex(String formula, Map<String, int> compounds) {
    final keys = compounds.keys.toList();
    return keys.indexOf(formula);
  }
}