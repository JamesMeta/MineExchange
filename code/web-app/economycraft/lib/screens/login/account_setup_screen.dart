import 'package:economycraft/classes/account_setup_progress.dart';
import 'package:economycraft/classes/account_setup_status.dart';
import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/classes/owned_colony.dart';
import 'package:economycraft/classes/server_rules_info.dart';
import 'package:economycraft/classes/starting_loan_option.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_blurred_background.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_colony_page.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_finalizing_page.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_loan_page.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_profile_page.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_resume_card.dart';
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
  // ── State ──────────────────────────────────────────────────────────────────

  /// Current page and choices. Cached on every change so a
  /// refresh resumes here instead of restarting at the welcome page.
  AccountSetupProgress _progress = const AccountSetupProgress();

  /// True until the finished steps are known and [_progress] can be shown.
  bool _isResuming = true;
  bool _hasResumeFailed = false;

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
    _resumeSetup();
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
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
                child:
                    _isResuming
                        ? SetupResumeCard(
                          hasFailed: _hasResumeFailed,
                          onRetry: _retryResume,
                        )
                        : KeyedSubtree(
                          key: ValueKey<int>(_pageIndex),
                          child: _buildPages()[_pageIndex],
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
        stepLabel: _stepLabel(AccountSetupPage.rules),
        rules: serverRules,
        info: serverInfo,
        onAgreed: () => _goToPage(AccountSetupPage.profile),
      ),
      SetupProfilePage(
        stepLabel: _stepLabel(AccountSetupPage.profile),
        loadPlayerNames: _getAllJoinedPlayerNames,
        uploadAvatar: _uploadUserAvatar,
        onContinue: _handleProfileSubmitted,
      ),
      SetupColonyPage(
        stepLabel: _stepLabel(AccountSetupPage.colony),
        description: colonyCreationDescription,
        uploadAvatar: _uploadCompanyAvatar,
        onContinue: _handleColonySubmitted,
      ),
      SetupLoanPage(
        stepLabel: _stepLabel(AccountSetupPage.loan),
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

  /// Continues at the first step the database doesn't have yet. Shows an error
  /// if that can't be checked, since guessing could repeat a step.
  Future<void> _resumeSetup() async {
    final status = await _loadSetupStatus();
    if (!mounted) return;
    if (status == null) {
      _showResumeFailure();
      return;
    }

    if (status.isComplete) {
      // Saved again so the router sees it too and lets the player through.
      final isSaved = await _completeAccountSetup();
      if (!mounted) return;
      if (!isSaved) {
        _showResumeFailure();
        return;
      }
      _clearCachedProgress();
      context.go('/home');
      return;
    }

    final saved = _getCachedProgress() ?? const AccountSetupProgress();
    setState(() {
      _progress = status.resume(saved, _loanOptions);
      _isResuming = false;
    });
  }

  void _showResumeFailure() {
    setState(() {
      _hasResumeFailed = true;
    });
  }

  void _retryResume() {
    setState(() {
      _hasResumeFailed = false;
    });
    _resumeSetup();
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
    if (_pageIndex != AccountSetupPage.welcome) return;
    _updateProgress(
      _progress.copyWith(
        hasPlayedBefore: hasPlayedBefore,
        pageIndex:
            hasPlayedBefore ? AccountSetupPage.profile : AccountSetupPage.rules,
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

    _goToPage(AccountSetupPage.colony);
  }

  Future<void> _handleColonySubmitted(
    String colonyName,
    String avatarUrl,
  ) async {
    // An earlier try may have created the colony without getting this far.
    final owned = await _getOwnedColony();
    if (!mounted) return;
    if (owned == null) {
      showErrorSnackbar(
        context,
        'Could not check whether you already have a colony. Please try again.',
      );
      return;
    }

    var colonyId = owned.colony?.id;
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

    _goToPage(AccountSetupPage.loan);
  }

  void _handleLoanSelected(StartingLoanOption loan) {
    if (_pageIndex != AccountSetupPage.loan) return;
    _updateProgress(
      _progress.copyWith(
        selectedLoanKey: loan.key,
        pageIndex: AccountSetupPage.finalizing,
      ),
    );
  }

  /// Creates the starting loan and items, then marks setup as complete. Safe to
  /// run again: steps that are already done are skipped.
  Future<bool> _runFinalSetupTasks() async {
    final loan = _selectedLoan;
    if (loan == null) return false;

    if (!loan.isNoLoan) {
      // During setup the database returns an existing loan instead of adding
      // another.
      final isLoanCreated = await _setStartingLoan(
        loan.principal,
        loan.durationWeeks,
        loan.fixedRate,
        startingLoanAutoPay,
      );
      if (isLoanCreated != true) return false;
    }

    if (loan.startingItems.isNotEmpty) {
      final hasItems = await _hasStartingItems();
      if (hasItems == null) return false;
      if (!hasItems) {
        final areItemsAdded = await _setStartingItems(
          loan.startingItems.map((item) => item.toMap()).toList(),
        );
        if (areItemsAdded != true) return false;
      }
    }

    final isSaved = await _completeAccountSetup();
    if (!isSaved) return false;
    _clearCachedProgress();
    return true;
  }

  void _handleSetupComplete() {
    if (!mounted) return;
    showSuccessSnackbar(context, 'Welcome to ${serverInfo["packName"]}!');
    context.go('/home');
  }

  // ── Data & backend calls ───────────────────────────────────────────────────

  /// Which setup steps are already done, or null if that could not be checked.
  /// Also links the player to their colony if an earlier try didn't get to it.
  Future<AccountSetupStatus?> _loadSetupStatus() async {
    final player = await SupabaseHelper.player.getUserData();
    if (player.isEmpty) return null;

    final owned = await _getOwnedColony();
    final loans = await SupabaseHelper.loan.getUsersLoans();
    if (owned == null || loans == null) return null;

    final colony = owned.colony;
    if (colony != null && player['linked_colony'] == null) {
      final isLinked = await _linkPlayerToColony(colony.id);
      if (!isLinked) return null;
    }

    // The oldest loan, which is the one create_loan returns during setup
    loans.sort((a, b) => a.id.compareTo(b.id));
    final username = player['minecraft_username'] as String? ?? '';
    return AccountSetupStatus(
      isComplete: player['account_setup_complete'] == true,
      hasUsername: username.trim().isNotEmpty,
      hasColony: colony != null,
      startingLoanPrincipal: loans.firstOrNull?.startingPrincipal,
    );
  }

  /// Whether the player already has items, or null if that could not be
  /// checked. Rows with a quantity of 0 don't count.
  Future<bool?> _hasStartingItems() async {
    final inventory = await SupabaseHelper.inventory.getUserInventory();
    return inventory?.any((item) => item.quantity > 0);
  }

  Future<OwnedColony?> _getOwnedColony() async {
    return await SupabaseHelper.company.getUsersColony();
  }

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

  Future<bool> _completeAccountSetup() async {
    return await SupabaseHelper.login.setSignupComplete(true);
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
