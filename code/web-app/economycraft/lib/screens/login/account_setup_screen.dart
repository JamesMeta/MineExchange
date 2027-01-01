import 'package:economycraft/classes/account_setup_progress.dart';
import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/classes/server_rules_info.dart';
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
        packName: serverInfo["packName"]!,
        author: serverInfo["author"]!,
        publisher: serverInfo["publisher"]!,
        newPlayerImagePath: newPlayerCardImagePath,
        returningPlayerImagePath: returningPlayerCardImagePath,
        onExperienceSelected: _handleExperienceSelected,
      ),
      SetupRulesPage(
        stepLabel: _stepLabel(_rulesPageIndex),
        rules: serverRules,
        info: serverInfo,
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
    // A retry after a failed link reuses the colony that was already created.
    var colonyId = _progress.createdColonyId;
    if (colonyId == null) {
      colonyId = await _createColony(colonyName, avatarUrl);
      if (!mounted) return;
      if (colonyId == null) {
        showErrorSnackbar(
          context,
          'Could not create your colony. Try a different name or try again.',
        );
        return;
      }
      _updateProgress(_progress.copyWith(createdColonyId: colonyId));
    }

    final isLinked = await _linkPlayerToColony(colonyId);
    if (!mounted) return;
    if (!isLinked) {
      showErrorSnackbar(
        context,
        'Your colony was created but you could not be added to it. '
        'Please try again.',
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
    showSuccessSnackbar(context, 'Welcome to ${serverInfo["packName"]}!');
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
    final upload = await SupabaseHelper.storage.updateUserProfilePicture();
    return upload.url;
  }

  // This function opens a file picker dialog, allowing the user to select an image file. It then uploads the selected file to Supabase Storage and returns the public URL of the uploaded image. It does not update the company table
  Future<String?> _uploadCompanyAvatar() async {
    return await SupabaseHelper.storage.addCompanyAvatar();
  }

  Future<int?> _createColony(String name, String companyAvatarUrl) async {
    return await SupabaseHelper.company.createCompany(name, companyAvatarUrl);
  }

  Future<bool> _linkPlayerToColony(int colonyId) async {
    return await SupabaseHelper.player.setLinkedColony(colonyId);
  }
}
