import 'package:flutter/material.dart';

// Game-wide constants
const int selfPlayerIndex = 0;

class CardModel {
  final String suit;
  final String rank;

  CardModel(this.suit, this.rank);

  String get suitSymbol {
    switch (suit) {
      case 'Spades': return '♠';
      case 'Hearts': return '♥';
      case 'Diamonds': return '♦';
      case 'Clubs': return '♣';
      default: return '';
    }
  }

  Color get suitColor => (suit == 'Hearts' || suit == 'Diamonds') ? Colors.red : Colors.black;

  // Twenty Nine specific card values
  int get pointValue {
    switch (rank) {
      case 'J': return 3;  // Jack is highest in points
      case '9': return 2;  // Nine is second highest
      case 'A': return 1;  // Ace is third
      case '10': return 1; // Ten has 1 point
      default: return 0;   // All other cards have no points
    }
  }

  // Card ranking for trick taking (specific to Twenty Nine)
  int get rankValue {
    switch (rank) {
      case 'J': return 7;  // Jack is highest
      case '9': return 6;  // Nine is second
      case 'A': return 5;  // Ace is third
      case '10': return 4; // Ten is fourth
      case 'K': return 3;  // King is fifth
      case 'Q': return 2;  // Queen is sixth
      case '8': return 1;  // Eight is seventh
      case '7': return 0;  // Seven is lowest
      default: return -1;
    }
  }

  // Helper method for sorting
  static int compareCards(CardModel a, CardModel b) {
    // First compare suits (Spades > Hearts > Diamonds > Clubs)
    final suitOrder = {'Spades': 3, 'Hearts': 2, 'Diamonds': 1, 'Clubs': 0};
    final suitComparison = suitOrder[a.suit]!.compareTo(suitOrder[b.suit]!);
    if (suitComparison != 0) return suitComparison;

    // Then compare ranks within the same suit
    final rankOrder = {
      '7': 0, '8': 1, '9': 2, '10': 3,
      'J': 4, 'Q': 5, 'K': 6, 'A': 7
    };
    return rankOrder[a.rank]!.compareTo(rankOrder[b.rank]!);
  }

  // Group cards by suit
  static Map<String, List<CardModel>> groupBySuit(List<CardModel> cards) {
    final grouped = <String, List<CardModel>>{};
    for (final card in cards) {
      grouped.putIfAbsent(card.suit, () => []).add(card);
    }
    // Sort cards within each suit
    grouped.forEach((suit, cards) {
      cards.sort((a, b) => rankOrder[a.rank]!.compareTo(rankOrder[b.rank]!));
    });
    return grouped;
  }

  static const rankOrder = {
    '7': 0, '8': 1, '9': 2, '10': 3,
    'J': 4, 'Q': 5, 'K': 6, 'A': 7
  };

  static Map<String, List<CardModel>> organizeCardsBySuit(List<CardModel> cards) {
    final Map<String, List<CardModel>> organized = {
      'Spades': [],
      'Hearts': [],
      'Diamonds': [],
      'Clubs': [],
    };

    for (final card in cards) {
      organized[card.suit]!.add(card);
    }

    // Sort cards within each suit in ascending order
    for (final suit in organized.keys) {
      organized[suit]!.sort((a, b) {
        final rankOrder = {'7': 0, '8': 1, '9': 2, '10': 3, 'J': 4, 'Q': 5, 'K': 6, 'A': 7};
        return rankOrder[a.rank]!.compareTo(rankOrder[b.rank]!);
      });
    }

    return organized;
  }

  static List<CardModel> sortCards(List<CardModel> cards) {
    final sortedCards = List<CardModel>.from(cards);
    sortedCards.sort((a, b) {
      final suitOrder = {'Spades': 0, 'Hearts': 1, 'Diamonds': 2, 'Clubs': 3};
      final rankOrder = {'7': 0, '8': 1, '9': 2, '10': 3, 'J': 4, 'Q': 5, 'K': 6, 'A': 7};

      if (suitOrder[a.suit]! != suitOrder[b.suit]!) {
        return suitOrder[a.suit]!.compareTo(suitOrder[b.suit]!);
      }
      return rankOrder[a.rank]!.compareTo(rankOrder[b.rank]!);
    });
    return sortedCards;
  }

  @override
  String toString() => '$rank$suitSymbol';

  @override
  bool operator ==(Object other) =>
    identical(this, other) ||
    other is CardModel &&
    runtimeType == other.runtimeType &&
    suit == other.suit &&
    rank == other.rank;

  @override
  int get hashCode => suit.hashCode ^ rank.hashCode;
}
