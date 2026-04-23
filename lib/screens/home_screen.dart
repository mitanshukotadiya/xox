import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/constants.dart';
import '../widgets/game_card.dart';
import '../widgets/animated_background.dart';

import '../screens/games/tic_tac_toe/tic_tac_toe_menu.dart';
import '../screens/games/water_sort/water_sort_screen.dart';
import '../screens/games/air_hockey/air_hockey_screen.dart';
import '../screens/games/hexa_fall/hexa_fall_screen.dart';
import '../screens/games/eight_ball_pool/eight_ball_pool_screen.dart';
import '../screens/games/ludo/ludo_screen.dart';
import '../screens/games/carrom/carrom_screen.dart';
import '../screens/games/chess/chess_screen.dart';
import '../screens/games/crazy_knife/crazy_knife_screen.dart';
import '../screens/games/block_puzzle/block_puzzle_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBackground(
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 20),
              // App Title with Neon Effect
              Text(
                'GAME ZONE',
                style: GoogleFonts.orbitron(
                  fontSize: 42,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: [
                    const Shadow(color: AppColors.neonCyan, blurRadius: 15),
                    const Shadow(color: AppColors.neonPurple, blurRadius: 30),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              // Game Grid
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    physics: const BouncingScrollPhysics(),
                    children: [
                      GameCard(
                        title: GameConstants.ticTacToe,
                        icon: Icons.grid_3x3,
                        neonColor: AppColors.neonCyan,
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const TicTacToeMenu()));
                        },
                      ),
                      GameCard(
                        title: GameConstants.waterSort,
                        icon: Icons.science,
                        neonColor: AppColors.neonBlue,
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const WaterSortScreen()));
                        },
                      ),
                      GameCard(
                        title: GameConstants.airHockey,
                        icon: Icons.sports_hockey,
                        neonColor: AppColors.neonRed,
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const AirHockeyScreen()));
                        },
                      ),
                      GameCard(
                        title: GameConstants.hexaFall,
                        icon: Icons.hexagon,
                        neonColor: AppColors.neonOrange,
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const HexaFallScreen()));
                        },
                      ),
                      GameCard(
                        title: GameConstants.eightBallPool,
                        icon: Icons.sports_esports, 
                        neonColor: AppColors.neonPurple,
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const EightBallPoolScreen()));
                        },
                      ),
                      GameCard(
                        title: GameConstants.ludo,
                        icon: Icons.casino, // Dice
                        neonColor: AppColors.neonYellow,
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const LudoScreen()));
                        },
                      ),
                      GameCard(
                        title: GameConstants.carrom,
                        icon: Icons.circle_outlined,
                        neonColor: AppColors.neonGold,
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const CarromScreen()));
                        },
                      ),
                      GameCard(
                        title: GameConstants.chess,
                        icon: Icons.grid_on,
                        neonColor: Colors.white,
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const ChessScreen()));
                        },
                      ),
                      GameCard(
                        title: GameConstants.crazyKnife,
                        icon: Icons.kitchen, // Placeholder for knife
                        neonColor: AppColors.neonPink,
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => CrazyKnifeScreen()));
                        },
                      ),
                      GameCard(
                        title: GameConstants.blockPuzzle,
                        icon: Icons.dashboard,
                        neonColor: AppColors.neonGreen,
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const BlockPuzzleScreen()));
                        },
                      ),
                    ],
                  ),
                ),
              ),
              // Bottom Nav / Action Bar (Placeholder)
              Container(
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  border: const Border(top: BorderSide(color: AppColors.neonCyan, width: 1)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.settings, color: Colors.white),
                      onPressed: () {
                        // TODO: Open Settings
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.info_outline, color: Colors.white),
                      onPressed: () {
                        // TODO: Open About/Instructions
                      },
                    ),
                  ],
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToGame(BuildContext context, String routeName) {
    // For now show a snackbar if not implemented
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Navigating to $routeName... coming soon!'),
        backgroundColor: Colors.black87,
      ),
    );
  }
}
