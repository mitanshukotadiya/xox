import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../utils/constants.dart';
import '../../../widgets/animated_background.dart';
import '../../../widgets/game_over_dialog.dart';
import 'water_sort_logic.dart';

class WaterSortScreen extends StatefulWidget {
  const WaterSortScreen({super.key});

  @override
  State<WaterSortScreen> createState() => _WaterSortScreenState();
}

class _WaterSortScreenState extends State<WaterSortScreen> {
  final WaterSortLogic _logic = WaterSortLogic();
  int? _selectedTube;

  @override
  void initState() {
    super.initState();
    _logic.generateLevel(1);
  }

  void _handleTubeTap(int index) {
    setState(() {
      if (_selectedTube == null) {
        // Only select if not empty
        if (!_logic.tubes[index].isEmpty) {
          _selectedTube = index;
        }
      } else {
        if (_selectedTube == index) {
          // Deselect
          _selectedTube = null;
        } else {
          // Try to pour
          bool success = _logic.pour(_selectedTube!, index);
          if (success) {
            _selectedTube = null;
            _checkWin();
          } else {
            // Failed pour - change selection if new tube isn't empty, otherwise deselect
           if (!_logic.tubes[index].isEmpty) {
             _selectedTube = index;
           } else {
             _selectedTube = null;
           }
          }
        }
      }
    });
  }

  void _checkWin() {
    if (_logic.checkWin()) {
      Future.delayed(const Duration(milliseconds: 300), () {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => GameOverDialog(
            title: 'LEVEL COMPLETED!',
            subtitle: "You finished Level ${_logic.currentLevel} in ${_logic.moves} moves.",
            neonColor: AppColors.neonBlue,
            onReplay: () {
               setState(() {
                 _logic.generateLevel(_logic.currentLevel); // Re-gen same or next? 
               });
            },
            onHome: () {
              Navigator.pop(context);
            },
          ),
        );
      });
    }
  }
  
  void _nextLevel() {
    setState(() {
      _selectedTube = null;
      _logic.generateLevel(_logic.currentLevel + 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    int columns = _logic.tubes.length <= 6 ? 3 : 4;
    
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text('WATER SORT - LEVEL ${_logic.currentLevel}'),
        centerTitle: true,
      ),
      body: AnimatedBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildStatsBar(),
              const SizedBox(height: 20),
              Expanded(
                child: Center(
                  child: GridView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
                    shrinkWrap: true,
                    physics: const BouncingScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      childAspectRatio: 0.35, // Tall tubes
                      crossAxisSpacing: 20,
                      mainAxisSpacing: 40,
                    ),
                    itemCount: _logic.tubes.length,
                    itemBuilder: (context, index) {
                      return GestureDetector(
                        onTap: () => _handleTubeTap(index),
                        child: _buildTube(index),
                      );
                    },
                  ),
                ),
              ),
              _buildBottomControls(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsBar() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'MOVES: ${_logic.moves}',
            style: GoogleFonts.orbitron(
              color: Colors.white,
              fontSize: 18,
              shadows: [const Shadow(color: AppColors.neonCyan, blurRadius: 10)],
            ),
          ),
          if (_logic.checkWin())
             ElevatedButton(
               style: ElevatedButton.styleFrom(
                 backgroundColor: AppColors.neonBlue,
               ),
               onPressed: _nextLevel, 
               child: const Text('NEXT LEVEL', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
             )
        ],
      ),
    );
  }

  Widget _buildTube(int index) {
    bool isSelected = _selectedTube == index;
    TubeState tube = _logic.tubes[index];

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      transform: Matrix4.translationValues(0, isSelected ? -20 : 0, 0),
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: AppColors.neonBlue.withOpacity(0.8), width: 3),
            right: BorderSide(color: AppColors.neonBlue.withOpacity(0.8), width: 3),
            bottom: BorderSide(color: AppColors.neonBlue.withOpacity(0.8), width: 3),
          ),
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: AppColors.neonBlue.withOpacity(0.4),
                blurRadius: 15,
                spreadRadius: 2,
              )
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(16),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Empty space at top
              Expanded(
                flex: tube.capacity - tube.colors.length,
                child: Container(),
              ),
              // Colored liquids
              ...tube.colors.reversed.map((color) => Expanded(
                    flex: 1,
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.8),
                        border: Border(top: BorderSide(color: Colors.white.withOpacity(0.2), width: 1)),
                      ),
                    ),
                  )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomControls() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          IconButton(
            icon: const Icon(Icons.undo, color: Colors.white, size: 32),
            onPressed: () {
              setState(() {
                _logic.undo();
                _selectedTube = null;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.neonPink, size: 32),
            onPressed: () {
              setState(() {
                _logic.restartLevel();
                _selectedTube = null;
              });
            },
          ),
        ],
      ),
    );
  }
}
