import 'package:economycraft/classes/account_setup_progress.dart';
import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/classes/starting_loan_option.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_blurred_background.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_colony_page.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_finalizing_page.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_loan_page.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_profile_page.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_rules_page.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_welcome_page.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

final startingLoans = {
  "none": {
    "principal": 0,
    "durationWeeks": 0,
    "fixedRate": false,
    "startingItems": [],
  },
  "basic": {
    "principal": 1000,
    "durationWeeks": 4,
    "fixedRate": true,
    "startingItems": [
      {
        "minecraft_tag": "minecolonies:blockhuttownhall",
        "quantity": 1,
        "market_item_id": 1,
      },
      {
        "minecraft_tag": "minecolonies:blockhuttavern",
        "quantity": 1,
        "market_item_id": 2,
      },
    ],
  },
  "intermediate": {
    "principal": 5000,
    "durationWeeks": 4,
    "fixedRate": false,
    "startingItems": [
      {
        "minecraft_tag": "minecolonies:blockhuttownhall",
        "quantity": 1,
        "market_item_id": 1,
      },
      {
        "minecraft_tag": "minecolonies:blockhuttavern",
        "quantity": 1,
        "market_item_id": 2,
      },
      {
        "minecraft_tag": "minecolonies:blockhutbuilder",
        "quantity": 1,
        "market_item_id": 3,
      },
      {
        "minecraft_tag": "minecolonies:blockhutguardtower",
        "quantity": 1,
        "market_item_id": 4,
      },
    ],
  },
  "advanced": {
    "principal": 10000,
    "durationWeeks": 4,
    "fixedRate": false,
    "startingItems": [
      {
        "minecraft_tag": "minecolonies:blockhuttownhall",
        "quantity": 1,
        "market_item_id": 1,
      },
      {
        "minecraft_tag": "minecolonies:blockhuttavern",
        "quantity": 1,
        "market_item_id": 2,
      },
      {
        "minecraft_tag": "minecolonies:blockhutbuilder",
        "quantity": 1,
        "market_item_id": 3,
      },
      {
        "minecraft_tag": "minecolonies:blockhutguardtower",
        "quantity": 2,
        "market_item_id": 4,
      },
      {
        "minecraft_tag": "minecolonies:blockhutcitizen",
        "quantity": 1,
        "market_item_id": 5,
      },
      {
        "minecraft_tag": "minecolonies:blockhutwarehouse",
        "quantity": 1,
        "market_item_id": 6,
      },
      {
        "minecraft_tag": "minecolonies:blockhutdeliveryman",
        "quantity": 2,
        "market_item_id": 7,
      },
    ],
  },
};

final rules = {
  1: "No Griefing or Stealing: Players must respect the property and creations of others. Griefing, stealing, or destroying other players' builds is strictly prohibited.",
  2: "No Cheating or Exploiting: Players must not use cheats, hacks, or exploits to gain an unfair advantage in the game. This includes using third-party software or mods that alter gameplay.",
  3: "Respectful Communication: Players must communicate respectfully with others. Harassment, hate speech, or offensive language will not be tolerated.",
  4: "No Intentional Lag or Disruption: Players must not intentionally cause lag or disrupt the gameplay experience for others. This includes actions that overload the server or interfere with other players' connections.",
  5: "Keep complaints and disputes civil. If you have an issue with another player or the server, please address it in a respectful manner. Avoid personal attacks or inflammatory language.",
};

final info = {
  "packName": "The Settlers of Minecraft",
  "publisher": "BisRope Official Modpacks",
  "author": "James Mata",
  "version": "1.0.0",
  "serverDescription":
      "BisRope mod packs are annual release minecraft mod packs created by James Mata. They are designed to push the boundaries of the game and provide players with unique and challenging experiences. Each mod pack is carefully curated to include a variety of mods that enhance gameplay, add new features, and create a cohesive theme. Players can expect to encounter new mechanics, items, and challenges that will test their skills and creativity. The server is open 24/7 and is designed to provide a stable and enjoyable experience for players of all skill levels. Participation is invite only and the server IP should not be shared anywhere other then the official discord server. Permission to invite others is only granted at the discretion of James Mata, However, you are responsible for the actions of anyone you invite to the server. Please be respectful and follow the rules to ensure a positive experience for all players.",
  "description":
      "Welcome to The Settlers of Minecraft! This modpack is designed to provide a unique and immersive experience for players who enjoy building, exploring, and managing their own settlements. In this pack, you'll find a variety of mods that enhance the gameplay, including this modpack's custom features, which focus on economy, trade, and settlement management. Players will have the opportunity to take out loans, manage resources, and interact with thriving communities.",
  "disclaimer":
      "Please note that this modpack is a work in progress and may contain bugs or unfinished features. We appreciate your feedback and support as we continue to improve the experience for all players.",
};

final packImageAssetPath = "assets/images/sofm.png";

// Background art for the two choice cards on the welcome page (Page 1).
final newPlayerCardImagePath = "assets/images/new.png";
final returningPlayerCardImagePath = "assets/images/returning.png";

// TODO: Replace with the final colony creation description (Page 4).
final colonyCreationDescription =
    "Your colony is your home on the server and your identity on MineExchange. "
    "Every trade, order and loan payment you make runs through it.";

// TODO: Replace with the final loan selection description (Page 5).
final loanSelectionDescription =
    "Every settler starts with a loan. Pick the one that matches how much risk "
    "you want to take on: bigger loans come with more starting buildings but "
    "larger weekly payments.";

// Whether starting loans are created with auto payment turned on.
const bool startingLoanAutoPay = true;

class AccountSetupScreen extends StatefulWidget {
  const AccountSetupScreen({super.key});

  @override
  State<AccountSetupScreen> createState() => _AccountSetupScreenState();
}

class _AccountSetupScreenState extends State<AccountSetupScreen>
    with SnackbarService {
  // ── Page indexes ───────────────────────────────────────────────────────────

  static const int _welcomePageIndex = 0;
  static const int _rulesPageIndex = 1;
  static const int _profilePageIndex = 2;
  static const int _colonyPageIndex = 3;
  static const int _loanPageIndex = 4;
  static const int _finalizingPageIndex = 5;

  // ── State ──────────────────────────────────────────────────────────────────

  /// Current page, choices and finished tasks. Cached on every change so a
  /// refresh resumes here instead of restarting at the welcome page.
  late AccountSetupProgress _progress;

  /// Loan options in display order, with the "no loan" option last.
  final List<StartingLoanOption> _loanOptions =
      startingLoans.entries
          .map((entry) => StartingLoanOption.fromMap(entry.key, entry.value))
          .toList()
        ..sort((a, b) => (a.isNoLoan ? 1 : 0).compareTo(b.isNoLoan ? 1 : 0));

  int get _pageIndex => _progress.pageIndex;
  bool get _hasPlayedBefore => _progress.hasPlayedBefore;

  StartingLoanOption? get _selectedLoan {
    for (final option in _loanOptions) {
      if (option.key == _progress.selectedLoanKey) return option;
    }
    return null;
  }

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _progress = _restoreProgress();
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final pages = _buildPages();

    // Setup only moves forward, so block back navigation entirely.
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            SetupBlurredBackground(imagePath: packImageAssetPath),
            SafeArea(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                child: KeyedSubtree(
                  key: ValueKey<int>(_pageIndex),
                  child: pages[_pageIndex],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// One widget per page; [_pageIndex] selects which one is shown.
  List<Widget> _buildPages() {
    return [
      SetupWelcomePage(
        packName: info["packName"]!,
        author: info["author"]!,
        publisher: info["publisher"]!,
        newPlayerImagePath: newPlayerCardImagePath,
        returningPlayerImagePath: returningPlayerCardImagePath,
        onExperienceSelected: _handleExperienceSelected,
      ),
      SetupRulesPage(
        stepLabel: _stepLabel(_rulesPageIndex),
        rules: rules,
        info: info,
        onAgreed: () => _goToPage(_profilePageIndex),
      ),
      SetupProfilePage(
        stepLabel: _stepLabel(_profilePageIndex),
        loadPlayerNames: _getAllJoinedPlayerNames,
        uploadAvatar: _uploadUserAvatar,
        onContinue: _handleProfileSubmitted,
      ),
      SetupColonyPage(
        stepLabel: _stepLabel(_colonyPageIndex),
        description: colonyCreationDescription,
        uploadAvatar: _uploadCompanyAvatar,
        onContinue: _handleColonySubmitted,
      ),
      SetupLoanPage(
        stepLabel: _stepLabel(_loanPageIndex),
        description: loanSelectionDescription,
        loanOptions: _loanOptions,
        hasPlayedBefore: _hasPlayedBefore,
        onLoanSelected: _handleLoanSelected,
      ),
      SetupFinalizingPage(
        runSetupTasks: _runFinalSetupTasks,
        onComplete: _handleSetupComplete,
      ),
    ];
  }

  /// Returning players skip the rules page, so their step count is one less.
  String _stepLabel(int pageIndex) {
    final skipsRules = _hasPlayedBefore;
    final totalSteps = skipsRules ? 4 : 5;
    final stepNumber = skipsRules ? pageIndex : pageIndex + 1;
    return 'Step $stepNumber of $totalSteps';
  }

  // ── Page progression ───────────────────────────────────────────────────────

  /// Loads cached progress, falling back to the loan page if the saved loan
  /// option no longer exists in [startingLoans].
  AccountSetupProgress _restoreProgress() {
    final saved = _getCachedProgress();
    if (saved == null) return const AccountSetupProgress();

    final pageIndex = saved.pageIndex.clamp(
      _welcomePageIndex,
      _finalizingPageIndex,
    );
    final hasValidLoan = _loanOptions.any(
      (option) => option.key == saved.selectedLoanKey,
    );
    if (pageIndex == _finalizingPageIndex && !hasValidLoan) {
      return saved.copyWith(pageIndex: _loanPageIndex);
    }
    return saved.copyWith(pageIndex: pageIndex);
  }

  /// Caches first so progress is kept even if this screen is already gone.
  void _updateProgress(AccountSetupProgress progress) {
    _cacheProgress(progress);
    if (!mounted) {
      _progress = progress;
      return;
    }
    setState(() {
      _progress = progress;
    });
  }

  /// Only ever moves forward; earlier pages cannot be revisited.
  void _goToPage(int pageIndex) {
    if (pageIndex <= _pageIndex) return;
    _updateProgress(_progress.copyWith(pageIndex: pageIndex));
  }

  void _handleExperienceSelected(bool hasPlayedBefore) {
    if (_pageIndex != _welcomePageIndex) return;
    _updateProgress(
      _progress.copyWith(
        hasPlayedBefore: hasPlayedBefore,
        pageIndex: hasPlayedBefore ? _profilePageIndex : _rulesPageIndex,
      ),
    );
  }

  Future<void> _handleProfileSubmitted(
    String username,
    bool notificationsEnabled,
  ) async {
    final isSaved = await _setMinecraftUsername(username);
    if (!mounted) return;
    if (isSaved != true) {
      showErrorSnackbar(
        context,
        'Could not save your Minecraft username. Please try again.',
      );
      return;
    }

    if (notificationsEnabled) {
      await _enableNotifications();
      if (!mounted) return;
    }

    _goToPage(_colonyPageIndex);
  }

  Future<void> _handleColonySubmitted(
    String colonyName,
    String avatarUrl,
  ) async {
    final isCreated = await _createColony(colonyName, avatarUrl);
    if (!mounted) return;
    if (!isCreated) {
      showErrorSnackbar(
        context,
        'Could not create your colony. Try a different name or try again.',
      );
      return;
    }

    _goToPage(_loanPageIndex);
  }

  void _handleLoanSelected(StartingLoanOption loan) {
    if (_pageIndex != _loanPageIndex) return;
    _updateProgress(
      _progress.copyWith(
        selectedLoanKey: loan.key,
        pageIndex: _finalizingPageIndex,
      ),
    );
  }

  /// Creates the starting loan and items, then marks setup as complete.
  Future<bool> _runFinalSetupTasks() async {
    final loan = _selectedLoan;
    if (loan == null) return false;

    if (!loan.isNoLoan && !_progress.hasCreatedLoan) {
      final isLoanCreated = await _setStartingLoan(
        loan.principal,
        loan.durationWeeks,
        loan.fixedRate,
        startingLoanAutoPay,
      );
      if (isLoanCreated != true) return false;
      _updateProgress(_progress.copyWith(hasCreatedLoan: true));
    }

    if (loan.startingItems.isNotEmpty && !_progress.hasAddedStartingItems) {
      final areItemsAdded = await _setStartingItems(
        loan.startingItems.map((item) => item.toMap()).toList(),
      );
      if (areItemsAdded != true) return false;
      _updateProgress(_progress.copyWith(hasAddedStartingItems: true));
    }

    await _completeAccountSetup();
    _clearCachedProgress();
    return true;
  }

  void _handleSetupComplete() {
    if (!mounted) return;
    showSuccessSnackbar(context, 'Welcome to ${info["packName"]}!');
    context.go('/home');
  }

  // ── Data & backend calls ───────────────────────────────────────────────────

  AccountSetupProgress? _getCachedProgress() {
    return SupabaseHelper.login.getCachedAccountSetupProgress();
  }

  void _cacheProgress(AccountSetupProgress progress) {
    SupabaseHelper.login.cacheAccountSetupProgress(progress);
  }

  void _clearCachedProgress() {
    SupabaseHelper.login.clearCachedAccountSetupProgress();
  }

  Future<bool?> _setMinecraftUsername(String username) async {
    return await SupabaseHelper.login.setMinecraftUsername(username);
  }

  Future<bool?> _setStartingLoan(
    double principal,
    int durationWeeks,
    bool fixedRate,
    bool autoPayment,
  ) async {
    return await SupabaseHelper.loan.createLoan(
      principal,
      durationWeeks,
      fixedRate,
      autoPayment,
    );
  }

  Future<bool?> _setStartingItems(List<Map<String, dynamic>> items) async {
    return await SupabaseHelper.inventory.forceAddItemToInventory(items);
  }

  Future<void> _completeAccountSetup() async {
    await SupabaseHelper.login.setSignupComplete(true);
  }

  Future<void> _enableNotifications() async {
    await SupabaseHelper.login.enableNotifications();
  }

  Future<List<String>?> _getAllJoinedPlayerNames() async {
    return await SupabaseHelper.login.getAllJoinedPlayerNames();
  }

  // This function opens a file picker dialog, allowing the user to select an image file. It then uploads the selected file to Supabase Storage and returns the public URL of the uploaded image aswell as updating the users table.
  Future<String?> _uploadUserAvatar() async {
    return await SupabaseHelper.storage.updateUserProfilePicture();
  }

  // This function opens a file picker dialog, allowing the user to select an image file. It then uploads the selected file to Supabase Storage and returns the public URL of the uploaded image. It does not update the company table
  Future<String?> _uploadCompanyAvatar() async {
    return await SupabaseHelper.storage.addCompanyAvatar();
  }

  Future<bool> _createColony(String name, String companyAvatarUrl) async {
    return await SupabaseHelper.company.createCompany(name, companyAvatarUrl);
  }
}
