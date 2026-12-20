import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/modals/company_share.dart';
import 'package:economycraft/classes/modals/player.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:economycraft/classes/modals/product.dart';
import 'package:economycraft/common_widgets/product_tile_widget.dart';
import 'package:intl/intl.dart';
import 'package:economycraft/common_widgets/build_stat_card_widget.dart';
import 'package:economycraft/common_widgets/build_edit_dialog_widget.dart';
import 'package:economycraft/common_widgets/build_editable_field_widget.dart';
import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/common_widgets/linegraph_2_widget.dart';
import 'package:economycraft/classes/modals/share.dart';

class CompanyPageBackendScreen extends StatefulWidget {
  const CompanyPageBackendScreen({super.key});

  @override
  State<CompanyPageBackendScreen> createState() =>
      _CompanyPageBackendScreenState();
}

class _CompanyPageBackendScreenState extends State<CompanyPageBackendScreen> {
  late final Future<Company?> _colonyFuture;

  @override
  void initState() {
    super.initState();
    _colonyFuture = _fetchUserColony();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final currencyFormat = NumberFormat.currency(
      symbol: '\$',
      decimalDigits: 0,
    );
    final dateFormat = DateFormat('MMM dd, yyyy');

    return Scaffold(
      appBar: AppBar(backgroundColor: const Color.fromARGB(255, 229, 255, 252)),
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

          // Main content
        ],
      ),
    );
  }

  Future<Company?> _fetchUserColony() async {
    return SupabaseHelper.company.getUsersColony();
  }

  Future<void> _updateCompanyName(String newName) async {
    final colony = await _colonyFuture;

    if (colony != null) {
      await SupabaseHelper.company.updateCompanyName(colony.id, newName);
      setState(() {
        colony.name = newName;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Company name updated successfully')),
        );
      }
    }
  }

  Future<void> _updateCompanyAvatar() async {
    final colony = await _colonyFuture;

    if (colony != null) {
      final url = await SupabaseHelper.storage.updateCompanyAvatar(colony!.id);
      setState(() {
        colony.avatarUrl = url ?? colony.avatarUrl;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Company logo updated successfully')),
        );
      }
    }
  }
}
