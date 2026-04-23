import 'package:flutter/material.dart';
import '../../../widgets/neon_button.dart';
import '../../../widgets/animated_background.dart';
import '../../../utils/constants.dart';
import 'package:google_fonts/google_fonts.dart';
import 'tic_tac_toe_screen.dart';
import 'tic_tac_toe_logic.dart';

class TicTacToeMenu extends StatefulWidget {
  const TicTacToeMenu({super.key});

  @override
  State<TicTacToeMenu> createState() => _TicTacToeMenuState();
}

class _TicTacToeMenuState extends State<TicTacToeMenu> {
  int _selectedGridSize = 3;
  GameMode _selectedMode = GameMode.singlePlayer;
  AIDifficulty _selectedDifficulty = AIDifficulty.medium;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('TIC TAC TOE'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: AnimatedBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.neonCyan.withOpacity(0.5), width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.neonCyan.withOpacity(0.2),
                      blurRadius: 20,
                      spreadRadius: 2,
                    )
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSectionTitle('GRID SIZE'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: [3, 6, 9, 11].map((size) {
                        return _buildSelectButton(
                          '$size x $size',
                          _selectedGridSize == size,
                          () => setState(() => _selectedGridSize = size),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 30),
                    
                    _buildSectionTitle('MODE'),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _buildSelectButton(
                            '1 PLAYER',
                            _selectedMode == GameMode.singlePlayer,
                            () => setState(() => _selectedMode = GameMode.singlePlayer),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildSelectButton(
                            '2 PLAYERS',
                            _selectedMode == GameMode.twoPlayer,
                            () => setState(() => _selectedMode = GameMode.twoPlayer),
                          ),
                        ),
                      ],
                    ),
                    
                    if (_selectedMode == GameMode.singlePlayer) ...[
                      const SizedBox(height: 30),
                      _buildSectionTitle('AI DIFFICULTY'),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: [
                          _buildSelectButton(
                            'EASY',
                            _selectedDifficulty == AIDifficulty.easy,
                            () => setState(() => _selectedDifficulty = AIDifficulty.easy),
                          ),
                          _buildSelectButton(
                            'MEDIUM',
                            _selectedDifficulty == AIDifficulty.medium,
                            () => setState(() => _selectedDifficulty = AIDifficulty.medium),
                          ),
                          _buildSelectButton(
                            'HARD',
                            _selectedDifficulty == AIDifficulty.hard,
                            () => setState(() => _selectedDifficulty = AIDifficulty.hard),
                          ),
                        ],
                      ),
                    ],
                    
                    const SizedBox(height: 40),
                    NeonButton(
                      text: 'PLAY NOW',
                      icon: Icons.play_arrow,
                      neonColor: AppColors.neonCyan,
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TicTacToeScreen(
                              gridSize: _selectedGridSize,
                              mode: _selectedMode,
                              difficulty: _selectedDifficulty,
                            ),
                          ),
                        );
                      },
                    )
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String text) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: GoogleFonts.orbitron(
        color: AppColors.neonCyan,
        fontSize: 16,
        fontWeight: FontWeight.bold,
        letterSpacing: 2,
      ),
    );
  }

  Widget _buildSelectButton(String text, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.neonCyan.withOpacity(0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppColors.neonCyan : Colors.grey.withOpacity(0.3),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [BoxShadow(color: AppColors.neonCyan.withOpacity(0.4), blurRadius: 8)]
              : [],
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: GoogleFonts.exo2(
            color: isSelected ? Colors.white : Colors.grey,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
