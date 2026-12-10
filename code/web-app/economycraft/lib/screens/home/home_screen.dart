import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/classes/modals/order.dart';
import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:economycraft/common_widgets/shopping_cart_widget.dart';
import 'package:intl/intl.dart';
import 'dart:developer' as developer;

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final currencyFormat = NumberFormat.currency(symbol: '\$', decimalDigits: 2);

  // Cached data to prevent unnecessary database calls
  late double? _userBalance;
  late String? _userName;
  late String? _userAvatarUrl;

  @override
  void initState() {
    super.initState();
    fetchUserData();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: Stack(
        children: [
          // Background image
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage(
                  'assets/images/background_images/quartz_background.png',
                ),
                fit: BoxFit.cover,
              ),
            ),
          ),

          // Main content layout
        ],
      ),
    );
  }

  Future<bool> isAdmin() async {
    final response = await SupabaseHelper.admin.isAdmin();
    developer.log('Is admin: $response');
    return response;
  }

  Future<Map<String, dynamic>?> fetchUserData() async {
    final response = await SupabaseHelper.player.getUserData();

    _userBalance = response?['balance'] as double?;
    _userName = response?['name'] as String?;
    _userAvatarUrl = response?['avatar_url'] as String?;

    return response;
  }

  Future<List<Order>> fetchUserIsBuyerOrders() async {
    final response = await SupabaseHelper.order.getOrdersUserIsBuyer();
    return response;
  }

  Future<List<Order>> fetchUserIsSellerOrders() async {
    final response = await SupabaseHelper.order.getOrdersUserIsSeller();
    return response;
  }

  Future<List<Loan>?> fetchUserLoans() async {
    final response = await SupabaseHelper.loan.getUsersLoans();
    return response;
  }

  Future<List<PriceVsTime>> fetchNetWorthHistory() async {
    return await SupabaseHelper.home.getNetworthvsTime();
  }

  Future<Company?> fetchUserCompanies() async {
    final response = await SupabaseHelper.company.getUsersColony();
    return response;
  }
}
