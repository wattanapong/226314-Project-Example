import 'json_utils.dart';

class AdminStats {
  final int users, sellers, customers, shopsApproved, shopsPending, cards, tx7d, pointsEarned, pointsRedeemed;

  const AdminStats({
    this.users = 0,
    this.sellers = 0,
    this.customers = 0,
    this.shopsApproved = 0,
    this.shopsPending = 0,
    this.cards = 0,
    this.tx7d = 0,
    this.pointsEarned = 0,
    this.pointsRedeemed = 0,
  });

  factory AdminStats.fromJson(Map<String, dynamic> j) => AdminStats(
        users: asInt(j['users']),
        sellers: asInt(j['sellers']),
        customers: asInt(j['customers']),
        shopsApproved: asInt(j['shops_approved']),
        shopsPending: asInt(j['shops_pending']),
        cards: asInt(j['cards']),
        tx7d: asInt(j['tx_7d']),
        pointsEarned: asInt(j['points_earned']),
        pointsRedeemed: asInt(j['points_redeemed']),
      );
}
