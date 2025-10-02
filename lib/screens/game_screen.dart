import 'package:flutter/material.dart';
import '../models/card.dart';
import '../widgets/card_widget.dart';

class GameScreen extends StatefulWidget {
  static const int selfPlayerIndex = 0;  // Self player is always player 0

  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final List<String> suits = ['Spades', 'Hearts', 'Diamonds', 'Clubs'];
  final List<String> ranks = ['7', '8', '9', '10', 'J', 'Q', 'K', 'A'];

  late List<List<CardModel>> playerHands;
  late List<CardModel?> currentTrick;
  late List<int> playerScores;

  // --- Bidding state for strict 29 rules ---
  List<int> passed = [];
  int dealer = 0;
  int? activeBidder1;
  int? activeBidder2;
  int highestBid = 16;
  int highestBidder = -1;
  bool biddingActive = true;
  int currentBidder = 0;
  Map<int, int> playerBids = {};
  final int minBid = 16;
  final int maxBid = 28;

  int currentPlayer = 0;
  int leaderPlayer = 0;
  String? trumpSuit;
  bool selectingTrump = false;

  int? lastTrickWinner;
  bool showTrickWinner = false;

  @override
  void initState() {
    super.initState();
    initializeGame();
  }

  void initializeGame() {
    var deck = [for (var suit in suits) for (var rank in ranks) CardModel(suit, rank)];
    deck.shuffle();
    playerHands = List.generate(4, (_) => []);

    // Deal cards to players
    for (int i = 0; i < 32; i++) {
      playerHands[i % 4].add(deck[i]);
    }

    // Sort each player's hand
    for (int i = 0; i < 4; i++) {
      playerHands[i] = CardModel.sortCards(playerHands[i]);
    }

    // Initialize game state
    currentTrick = List<CardModel?>.filled(4, null);
    playerScores = [0, 0, 0, 0];
    currentPlayer = 0;
    leaderPlayer = 0;
    trumpSuit = null;
    selectingTrump = false; // start with bidding phase
    playerBids = {};
    dealer = 0; // or rotate for each new game
    passed = [];
    highestBid = 16;
    highestBidder = -1;
    biddingActive = true;
    // Set up first two bidders: right of dealer and dealer
    activeBidder1 = (dealer + 3) % 4;
    activeBidder2 = dealer;
    currentBidder = activeBidder1!;
    setState(() {});
  }

  void onBidSelected(int bid) {
    setState(() {
      playerBids[currentBidder] = bid;
      highestBid = bid;
      highestBidder = currentBidder;
      // Switch to the other active bidder
      currentBidder = (currentBidder == activeBidder1) ? activeBidder2! : activeBidder1!;
    });
  }

  void onPass() {
    setState(() {
      passed.add(currentBidder);
      // If three have passed, bidding ends
      if (passed.length == 3) {
        biddingActive = false;
        // The last player who didn't pass is the winner
        int winner = [0,1,2,3].firstWhere((i) => !passed.contains(i));
        currentBidder = winner;
        selectingTrump = true;
        trumpSuit = null;
        return;
      }
      // The remaining bidder stays, next eligible player joins
      int remainingBidder = (currentBidder == activeBidder1) ? activeBidder2! : activeBidder1!;
      int nextBidder = (remainingBidder + 1) % 4;
      while (passed.contains(nextBidder)) {
        nextBidder = (nextBidder + 1) % 4;
      }
      activeBidder1 = remainingBidder;
      activeBidder2 = nextBidder;
      currentBidder = nextBidder;
    });
  }

  void selectTrump(String suit) {
    setState(() {
      trumpSuit = suit;
      selectingTrump = false;
      currentPlayer = leaderPlayer = currentBidder;
    });
    if (currentPlayer != GameScreen.selfPlayerIndex) {
      tryBotPlays();
    }
  }

  void onCardPlay(CardModel card) {
    if (selectingTrump || currentPlayer != GameScreen.selfPlayerIndex) return;
    if (!playerHands[GameScreen.selfPlayerIndex].contains(card)) return;

    String? leadSuit = currentTrick[leaderPlayer]?.suit;
    bool hasLeadSuit = playerHands[GameScreen.selfPlayerIndex].any((c) => c.suit == leadSuit);

    if (leadSuit != null && card.suit != leadSuit && hasLeadSuit) return;

    playCard(GameScreen.selfPlayerIndex, card);
  }

  void playCard(int playerIndex, CardModel card) {
    setState(() {
      playerHands[playerIndex].remove(card);
      currentTrick[playerIndex] = card;

      if (currentTrick.contains(null)) {
        currentPlayer = (currentPlayer + 1) % 4;
      } else {
        int winner = evaluateTrickWinner();
        leaderPlayer = winner;
        currentPlayer = winner;
        lastTrickWinner = winner;
        showTrickWinner = true;
        int trickPoints = currentTrick.fold(0, (sum, c) => sum + (c?.pointValue ?? 0));
        playerScores[winner] += trickPoints;

        Future.delayed(const Duration(milliseconds: 900), () {
          setState(() {
            showTrickWinner = false;
            currentTrick = List<CardModel?>.filled(4, null);
            if (playerHands.every((hand) => hand.isEmpty)) {
              WidgetsBinding.instance.addPostFrameCallback((_) => showEndGameDialog());
            }
          });
        });
      }
    });

    if (currentPlayer != GameScreen.selfPlayerIndex && !selectingTrump && playerHands[currentPlayer].isNotEmpty) {
      tryBotPlays();
    }
  }

  Future<void> tryBotPlays() async {
    while (currentPlayer != GameScreen.selfPlayerIndex && !selectingTrump && playerHands[currentPlayer].isNotEmpty) {
      await Future.delayed(const Duration(milliseconds: 700));
      String? leadSuit = currentTrick[leaderPlayer]?.suit;
      var hand = playerHands[currentPlayer];
      CardModel? toPlay;
      if (leadSuit != null) {
        toPlay = hand.firstWhere((c) => c.suit == leadSuit, orElse: () => hand.first);
      } else {
        toPlay = hand.first;
      }
      playCard(currentPlayer, toPlay);
      await Future.delayed(const Duration(milliseconds: 300));
    }
  }

  int evaluateTrickWinner() {
    String leadSuit = currentTrick[leaderPlayer]!.suit;
    List<int> candidates = [];
    bool trumpPlayed = currentTrick.any((c) => c!.suit == trumpSuit);

    if (trumpPlayed) {
      for (int i = 0; i < 4; i++) {
        if (currentTrick[i]!.suit == trumpSuit) candidates.add(i);
      }
    } else {
      for (int i = 0; i < 4; i++) {
        if (currentTrick[i]!.suit == leadSuit) candidates.add(i);
      }
    }

    int winner = candidates.first;
    int maxRank = currentTrick[winner]!.rankValue;
    for (int idx in candidates.skip(1)) {
      if (currentTrick[idx]!.rankValue > maxRank) {
        winner = idx;
        maxRank = currentTrick[idx]!.rankValue;
      }
    }
    return winner;
  }

  void showEndGameDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Game Over'),
        content: Text(
          'Bids: ' +
              playerBids.entries.map((e) => 'P${e.key + 1}: ${e.value}').join(', ') +
              '\n\nScores:\n' +
              playerScores.asMap().entries.map((e) => 'Player ${e.key + 1}: ${e.value} points').join('\n'),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              initializeGame();
            },
            child: const Text('Restart'),
          )
        ],
      ),
    );
  }

  Widget buildBidSelection() {
    if (!biddingActive) return const SizedBox.shrink();
    List<int> bids = List.generate(maxBid - highestBid, (i) => i + highestBid + 1);
    // Only show for currentBidder
    return Center(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha((0.95 * 255).toInt()),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha((0.18 * 255).toInt()),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
          border: Border.all(color: Colors.blue.shade700, width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Player ${currentBidder + 1} Bid',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Colors.blue.shade900)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: bids.map((bid) {
                bool disabled = passed.contains(currentBidder);
                return ElevatedButton(
                  onPressed: disabled ? null : () => onBidSelected(bid),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: disabled ? Colors.grey.shade300 : Colors.blue.shade600,
                    foregroundColor: Colors.white,
                    elevation: 2,
                  ),
                  child: Text('$bid', style: const TextStyle(fontSize: 18)),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: passed.contains(currentBidder) ? null : onPass,
              icon: const Icon(Icons.skip_next),
              label: const Text('Pass'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade700,
                foregroundColor: Colors.white,
                elevation: 2,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            if (playerBids.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Current bids:', style: TextStyle(color: Colors.blueGrey.shade700, fontWeight: FontWeight.bold)),
              Text(
                playerBids.entries.map((e) => 'P${e.key + 1}: ${e.value}').join(', '),
                style: const TextStyle(fontSize: 16, color: Colors.black87),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget buildTrumpSelection() {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 12),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha((0.97 * 255).toInt()),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha((0.18 * 255).toInt()),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
          border: Border.all(color: Colors.purple.shade700, width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Select Trump Suit', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Colors.purple.shade900)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 20,
              children: suits.map((suit) {
                String symbol;
                Color color;
                switch (suit) {
                  case 'Spades': symbol = '♠'; color = Colors.black; break;
                  case 'Hearts': symbol = '♥'; color = Colors.red; break;
                  case 'Diamonds': symbol = '♦'; color = Colors.red; break;
                  case 'Clubs': symbol = '♣'; color = Colors.black; break;
                  default: symbol = ''; color = Colors.black;
                }
                return ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(60, 60),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 4,
                  ),
                  onPressed: () => selectTrump(suit),
                  child: Text(symbol, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildCurrentTrick() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      child: Container(
        key: ValueKey(currentTrick.map((c) => c?.toString()).join()),
        margin: const EdgeInsets.only(bottom: 18),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.orange, width: 2),
          borderRadius: BorderRadius.circular(12),
          color: Colors.orange.shade50,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(4, (index) {
            final card = currentTrick[index];
            final isWinner = showTrickWinner && lastTrickWinner == index && card != null;
            return Column(
              children: [
                Text('Player ${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                card != null
                    ? AnimatedContainer(
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeInOut,
                        decoration: isWinner
                            ? BoxDecoration(
                                border: Border.all(color: Colors.greenAccent, width: 4),
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.greenAccent.withAlpha((0.5 * 255).toInt()),
                                    blurRadius: 16,
                                    spreadRadius: 2,
                                  ),
                                ],
                              )
                            : null,
                        child: CardWidget(card: card, enabled: false),
                      )
                    : Container(
                        width: 42,
                        height: 65,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.grey),
                          color: Colors.grey.shade200,
                        ),
                        child: const Center(child: Text('Empty')),
                      ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget buildScores() {
    return Container(
      margin: const EdgeInsets.only(top: 6, bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.green, width: 2),
        borderRadius: BorderRadius.circular(12),
        color: Colors.green.shade50,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(4, (index) {
          return Column(
            children: [
              Text('Player ${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('${playerScores[index]} points', style: const TextStyle(fontSize: 16)),
            ],
          );
        }),
      ),
    );
  }

  Widget buildHand() {
    bool isActive = currentPlayer == GameScreen.selfPlayerIndex;
    return Container(
      decoration: BoxDecoration(
        color: Colors.blue.shade100,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isActive ? Colors.green : Colors.transparent, width: 2),
      ),
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Your Hand',
              style:
              TextStyle(fontWeight: FontWeight.bold, color: isActive ? Colors.green.shade700 : Colors.black87)),
          SizedBox(
            height: 82,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: playerHands[GameScreen.selfPlayerIndex]
                  .map((card) => CardWidget(card: card, enabled: isActive && !selectingTrump, onTap: () => onCardPlay(card)))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          color: Colors.black87,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.black87,
              Colors.black54,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildGameHeader(theme),
              Expanded(
                child: Stack(
                  children: [
                    _buildGameTable(theme),
                    if (biddingActive) _buildBiddingOverlay(theme),
                    if (selectingTrump) _buildTrumpSelectionOverlay(theme),
                    if (showTrickWinner) _buildTrickWinnerOverlay(theme),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGameHeader(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Twenty Nine',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          Row(
            children: [
              _buildScoreChip(0, theme),
              const SizedBox(width: 8),
              _buildScoreChip(1, theme),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScoreChip(int team, ThemeData theme) {
    final teamScore = team == 0 ? playerScores[0] + playerScores[2] : playerScores[1] + playerScores[3];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'Team ${team + 1}: $teamScore',
        style: theme.textTheme.titleMedium?.copyWith(
          color: theme.colorScheme.onPrimaryContainer,
        ),
      ),
    );
  }

  Widget _buildGameTable(ThemeData theme) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Container(
      color: const Color(0xFF1B1B1B),
      child: Stack(
        children: [
          // Center pile
          Center(
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.green.shade900.withOpacity(0.3),
              ),
              child: Stack(
                children: [
                  for (int i = 0; i < currentTrick.length; i++)
                    if (currentTrick[i] != null)
                      Positioned(
                        left: 65 + (i % 2 == 0 ? 0 : 70),
                        top: 60 + (i < 2 ? 0 : 80),
                        child: CardWidget(
                          card: currentTrick[i]!,
                          enabled: false,
                        ),
                      ),
                ],
              ),
            ),
          ),

          // Player hands
          // Bottom player (self)
          Positioned(
            bottom: 25, // Increased from 16 to prevent overflow
            left: 0,
            right: 0,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: screenWidth * 0.95,
                child: _buildPlayerHand(GameScreen.selfPlayerIndex),
              ),
            ),
          ),

          // Left player
          Positioned(
            left: -screenWidth * 0.25,
            top: screenHeight * 0.35,
            child: Transform.rotate(
              angle: 1.5708,
              child: Container(
                width: screenWidth * 0.5,
                child: _buildPlayerHand(3, faceDown: true),
              ),
            ),
          ),

          // Top player
          Positioned(
            top: 16,
            left: 0,
            right: 0,
            child: Align(
              alignment: Alignment.topCenter,
              child: Container(
                width: screenWidth * 0.95,
                child: _buildPlayerHand(2, faceDown: true),
              ),
            ),
          ),

          // Right player
          Positioned(
            right: -screenWidth * 0.25,
            top: screenHeight * 0.35,
            child: Transform.rotate(
              angle: -1.5708,
              child: Container(
                width: screenWidth * 0.5,
                child: _buildPlayerHand(1, faceDown: true),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerHand(int playerIndex, {bool faceDown = false}) {
    final handCards = playerHands[playerIndex];
    final sortedCards = CardModel.sortCards(handCards);

    return Center(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.black12,
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4), // Reduced vertical padding
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(width: 2),
              for (int i = 0; i < sortedCards.length; i++)
                Align(
                  widthFactor: 0.7,
                  child: CardWidget(
                    key: ValueKey('${sortedCards[i].suit}_${sortedCards[i].rank}'),
                    card: sortedCards[i],
                    enabled: !faceDown &&
                            playerIndex == currentPlayer &&
                            !selectingTrump &&
                            !biddingActive,
                    onTap: () => onCardPlay(sortedCards[i]),
                    faceDown: faceDown,
                  ),
                ),
              SizedBox(width: 2),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBiddingOverlay(ThemeData theme) {
    return Container(
      color: Colors.black54,
      child: Center(
        child: Card(
          margin: const EdgeInsets.all(32),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Bidding Round',
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                Text(
                  'Current Bid: $highestBid',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 24),
                if (currentBidder == GameScreen.selfPlayerIndex) ...[
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ElevatedButton(
                        onPressed: () => onPass(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.errorContainer,
                        ),
                        child: const Text('Pass'),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton(
                        onPressed: () => onBidSelected(highestBid + 1),
                        child: Text('Bid ${highestBid + 1}'),
                      ),
                    ],
                  ),
                ] else
                  Text(
                    'Player ${currentBidder + 1} is bidding...',
                    style: theme.textTheme.titleMedium,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTrumpSelectionOverlay(ThemeData theme) {
    return Container(
      color: Colors.black54,
      child: Center(
        child: Card(
          margin: const EdgeInsets.all(32),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Select Trump Suit',
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: suits.map((suit) {
                    return ElevatedButton(
                      onPressed: () => _selectTrump(suit),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                      ),
                      child: Text(
                        CardModel('', '').suitSymbol,
                        style: const TextStyle(fontSize: 24),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTrickWinnerOverlay(ThemeData theme) {
    return AnimatedOpacity(
      opacity: showTrickWinner ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 300),
      child: Container(
        color: Colors.black54,
        child: Center(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Trick Winner',
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Player ${lastTrickWinner! + 1}',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _playCard(CardModel card) {
    // Implement card playing logic
  }

  void _selectTrump(String suit) {
    setState(() {
      trumpSuit = suit;
      selectingTrump = false;
      currentPlayer = highestBidder;
    });
  }
}
