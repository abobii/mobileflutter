import 'package:flutter/material.dart';
import '../models/chemical_reaction.dart';
import '../models/substance.dart';
import '../models/reaction_result.dart';
import '../services/reaction_service.dart';
import '../utils/color_palette.dart';
import '../common/animated_button.dart';
import '../common/progress_bar.dart';

class ReactionScreen extends StatefulWidget {
  final ChemicalReaction reaction;
  final Map<String, double> inputMasses;
  final List<Substance> allSubstances;
  final Function(ReactionResult) onReactionComplete;

  const ReactionScreen({
    super.key,
    required this.reaction,
    required this.inputMasses,
    required this.allSubstances,
    required this.onReactionComplete,
  });

  @override
  State<ReactionScreen> createState() => _ReactionScreenState();
}

class _ReactionScreenState extends State<ReactionScreen> with SingleTickerProviderStateMixin {
  final ReactionService _reactionService = ReactionService();
  ReactionResult? _reactionResult;
  bool _isReactionComplete = false;

  @override
  void initState() {
    super.initState();
    _startReaction();
  }

  void _startReaction() {
    Future.delayed(const Duration(seconds: 1), () {
      final result = _reactionService.performReaction(
        reaction: widget.reaction,
        inputMasses: widget.inputMasses,
        allSubstances: widget.allSubstances,
      );
      
      setState(() {
        _reactionResult = result;
        _isReactionComplete = true;
      });
      
      widget.onReactionComplete(result);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Процесс реакции'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Уравнение реакции
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Text(
                      'Уравнение реакции:',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.reaction.reactionString,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        fontStyle: FontStyle.italic,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Прогресс реакции
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ход реакции:',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    _isReactionComplete
                        ? const ProgressBar(progress: 1.0, label: '100%')
                        : const ProgressBar(progress: 0.5, label: '50%'),
                    const SizedBox(height: 8),
                    Text(
                      _isReactionComplete ? 'Реакция завершена' : 'Реакция в процессе...',
                      style: const TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Результат реакции
            if (_reactionResult != null) _buildReactionResult(),
            
            const Spacer(),
            
            // Кнопка закрытия
            if (_reactionResult != null) _buildCloseButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildReactionResult() {
    final result = _reactionResult!;
    
    return Card(
      color: result.success ? AppColors.success.withOpacity(0.1) : AppColors.error.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  result.success ? Icons.check_circle : Icons.error,
                  color: result.success ? AppColors.success : AppColors.error,
                ),
                const SizedBox(width: 8),
                Text(
                  result.success ? 'Реакция успешна!' : 'Ошибка реакции',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: result.success ? AppColors.success : AppColors.error,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 12),
            
            Text(result.message),
            
            if (result.success && result.productMasses.isNotEmpty) ...[
              const SizedBox(height: 16),
              
              const Text(
                'Продукты реакции:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              
              const SizedBox(height: 8),
              
              ...result.productMasses.entries.map((entry) => 
                Text('• ${entry.key}: ${entry.value.toStringAsFixed(2)} г')
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCloseButton() {
    return AnimatedButton(
      onPressed: () => Navigator.pop(context),
      child: const Text(
        'Завершить',
        style: TextStyle(fontSize: 16, color: Colors.white),
      ),
    );
  }
}