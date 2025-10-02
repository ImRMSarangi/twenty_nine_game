import 'package:flutter/material.dart';
import 'card.dart';

enum GamePhase {
  bidding,
  trumpSelection,
  playing,
  roundEnd,
  gameEnd
}

class GameState extends ChangeNotifier {
  final List<String> suits = ['Spades', 'Hearts', 'Diamonds', 'Clubs'];
  final List<String> ranks = ['7', '8', '9', '10', 'J', 'Q', 'K', 'A'];

  late List<List<CardModel>> playerHands;
  late List<CardModel?> currentTrick;
  late List<int> playerScores;
  late List<int> teamScores;

  GamePhase currentPhase = GamePhase.bidding;
  int currentPlayer = 0;
  int dealer = 0;
  String? trumpSuit;

  // Bidding state
  int highestBid = 16;
  int highestBidder = -1;
  List<int> passedPlayers = [];
  Map<int, int> playerBids = {};

  // Game progress
  int roundNumber = 1;
  int trickNumber = 0;
  List<int> trickWinners = [];
  int? lastTrickWinner;

  // Constants
  static const int minBid = 16;
  static const int maxBid = 28;
  static const int pointsToWin = 29;

  GameState() {
    initializeGame();
  }

  void initializeGame() {
    var deck = [for (var suit in suits) for (var rank in ranks) CardModel(suit, rank)];
    deck.shuffle();

    playerHands = List.generate(4, (_) => []);
    for (int i = 0; i < 32; i++) {
      playerHands[i % 4].add(deck[i]);
    }

    // Sort hands for better display
    for (var hand in playerHands) {
      hand.sort((a, b) {
        if (a.suit != b.suit) return suits.indexOf(a.suit) - suits.indexOf(b.suit);
        return ranks.indexOf(a.rank) - ranks.indexOf(b.rank);
      });
    }

    currentTrick = List<CardModel?>.filled(4, null);
    playerScores = List.filled(4, 0);
    teamScores = List.filled(2, 0);
    currentPhase = GamePhase.bidding;
    currentPlayer = (dealer + 1) % 4;
    highestBid = 16;
    highestBidder = -1;
    passedPlayers = [];
    playerBids = {};
    trumpSuit = null;
    trickWinners = [];
    lastTrickWinner = null;
    trickNumber = 0;

    notifyListeners();
  }

  bool canPlayCard(int playerIndex, CardModel card) {
    if (currentPhase != GamePhase.playing) return false;
    if (currentPlayer != playerIndex) return false;
    if (!playerHands[playerIndex].contains(card)) return false;

    // Check if player must follow suit
    CardModel? leadCard = currentTrick[trickWinners.isEmpty ? currentPlayer : trickWinners.last];
    if (leadCard != null) {
      bool hasLeadSuit = playerHands[playerIndex].any((c) => c.suit == leadCard.suit);
      if (hasLeadSuit && card.suit != leadCard.suit) return false;
    }

    return true;
  }

  void playCard(int playerIndex, CardModel card) {
    if (!canPlayCard(playerIndex, card)) return;

    playerHands[playerIndex].remove(card);
    currentTrick[playerIndex] = card;

    if (!currentTrick.contains(null)) {
      // Evaluate trick winner
      lastTrickWinner = evaluateTrickWinner();
      trickWinners.add(lastTrickWinner!);

      // Update scores
      int trickPoints = calculateTrickPoints();
      playerScores[lastTrickWinner!] += trickPoints;
      teamScores[lastTrickWinner! % 2] += trickPoints;

      // Prepare for next trick
      Future.delayed(Duration(milliseconds: 1000), () {
        currentTrick = List<CardModel?>.filled(4, null);
        trickNumber++;

        if (playerHands.every((hand) => hand.isEmpty)) {
          endRound();
        } else {
          currentPlayer = lastTrickWinner!;
        }

        notifyListeners();
      });
    } else {
      currentPlayer = (currentPlayer + 1) % 4;
    }

    notifyListeners();
  }

  int evaluateTrickWinner() {
    int leadPlayer = trickWinners.isEmpty ? 0 : trickWinners.last;
    String leadSuit = currentTrick[leadPlayer]!.suit;
    List<int> candidates = [];
    bool trumpPlayed = currentTrick.any((c) => c?.suit == trumpSuit);

    if (trumpPlayed) {
      for (int i = 0; i < 4; i++) {
        if (currentTrick[i]?.suit == trumpSuit) candidates.add(i);
      }
    } else {
      for (int i = 0; i < 4; i++) {
        if (currentTrick[i]?.suit == leadSuit) candidates.add(i);
      }
    }

    return candidates.reduce((winner, i) =>
      (currentTrick[i]!.rankValue > currentTrick[winner]!.rankValue) ? i : winner);
  }

  int calculateTrickPoints() {
    return currentTrick.fold(0, (sum, card) => sum + (card?.pointValue ?? 0));
  }

  void makeBid(int playerIndex, int? bid) {
    if (currentPhase != GamePhase.bidding || currentPlayer != playerIndex) return;

    if (bid == null) {
      passedPlayers.add(playerIndex);
    } else {
      playerBids[playerIndex] = bid;
      highestBid = bid;
      highestBidder = playerIndex;
    }

    if (passedPlayers.length == 3) {
      // Last player wins the bid
      highestBidder = [0, 1, 2, 3].firstWhere((i) => !passedPlayers.contains(i));
      currentPhase = GamePhase.trumpSelection;
      currentPlayer = highestBidder;
    } else {
      currentPlayer = (currentPlayer + 1) % 4;
      while (passedPlayers.contains(currentPlayer)) {
        currentPlayer = (currentPlayer + 1) % 4;
      }
    }

    notifyListeners();
  }

  void selectTrump(String suit) {
    if (currentPhase != GamePhase.trumpSelection || currentPlayer != highestBidder) return;

    trumpSuit = suit;
    currentPhase = GamePhase.playing;
    currentPlayer = highestBidder;

    notifyListeners();
  }

  void endRound() {
    currentPhase = GamePhase.roundEnd;

    // Check if bid was met
    int winningTeam = highestBidder % 2;
    int teamPoints = teamScores[winningTeam];

    if (teamPoints < highestBid) {
      // Team failed to meet bid
      teamScores[winningTeam] = -highestBid;
    }

    if (teamScores.any((score) => score >= pointsToWin)) {
      currentPhase = GamePhase.gameEnd;
    } else {
      // Prepare for next round
      dealer = (dealer + 1) % 4;
      roundNumber++;
      Future.delayed(Duration(seconds: 2), initializeGame);
    }

    notifyListeners();
  }
}
