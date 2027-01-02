import 'package:economycraft/common_widgets/reload_page_button.dart';
import 'package:economycraft/screens/login/widgets/auth_card_shell.dart';
import 'package:flutter/material.dart';

/// Runs in place of the app when Supabase could not be initialized, so nothing
/// in it may use the router or Supabase.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EconomyCraft',
      theme: ThemeData(fontFamily: 'Minecraft'),
      home: const AuthCardShell(
        title: 'Could not start',
        subtitle:
            'Something went wrong while starting MineExchange. Check your '
            'connection and that your browser allows this site to store data, '
            'then reload the page.',
        child: ReloadPageButton(),
      ),
    );
  }
}
