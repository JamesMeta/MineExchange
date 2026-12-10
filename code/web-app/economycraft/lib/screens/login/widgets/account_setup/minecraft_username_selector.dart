import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Searchable dropdown of Minecraft usernames that have joined the server.
///
/// Owns the fetch future so only this widget rebuilds while names load or
/// when the user refreshes the list.
class MinecraftUsernameSelector extends StatefulWidget {
  final Future<List<String>?> Function() loadPlayerNames;
  final ValueChanged<String?> onSelected;
  final bool enabled;

  const MinecraftUsernameSelector({
    super.key,
    required this.loadPlayerNames,
    required this.onSelected,
    this.enabled = true,
  });

  @override
  State<MinecraftUsernameSelector> createState() =>
      _MinecraftUsernameSelectorState();
}

class _MinecraftUsernameSelectorState extends State<MinecraftUsernameSelector> {
  late Future<List<String>?> _playerNamesFuture;
  final TextEditingController _controller = TextEditingController();
  String? _selectedName;

  @override
  void initState() {
    super.initState();
    _playerNamesFuture = _fetchPlayerNames();
    _controller.addListener(_clearSelectionWhenEdited);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FutureBuilder<List<String>?>(
          future: _playerNamesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return _buildLoading();
            }
            final names = snapshot.data;
            if (names == null) {
              return _buildMessage(
                'Could not load player names. Try refreshing.',
                AppColors.errorRedDark,
              );
            }
            return _buildDropdown(names);
          },
        ),
        const SizedBox(height: 8),
        _buildHelpNote(),
      ],
    );
  }

  Widget _buildLoading() {
    return const SizedBox(
      height: 56,
      child: Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
    );
  }

  Widget _buildMessage(String message, Color color) {
    return Row(
      children: [
        Expanded(
          child: Text(message, style: TextStyle(fontSize: 13, color: color)),
        ),
        _buildRefreshButton(),
      ],
    );
  }

  Widget _buildDropdown(List<String> names) {
    if (names.isEmpty) {
      return _buildMessage(
        'No players have joined the server yet.',
        AppColors.textSecondary,
      );
    }

    return Row(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return DropdownMenu<String>(
                controller: _controller,
                width: constraints.maxWidth,
                enabled: widget.enabled,
                enableFilter: true,
                requestFocusOnTap: true,
                menuHeight: 280,
                hintText: 'Search for your username',
                leadingIcon: const Icon(
                  Icons.badge_outlined,
                  color: AppColors.diamondBlueDark,
                ),
                inputDecorationTheme: _buildInputTheme(),
                onSelected: _handleSelected,
                dropdownMenuEntries: [
                  for (final name in names)
                    DropdownMenuEntry<String>(value: name, label: name),
                ],
              );
            },
          ),
        ),
        const SizedBox(width: 4),
        _buildRefreshButton(),
      ],
    );
  }

  InputDecorationTheme _buildInputTheme() {
    OutlineInputBorder border(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceInput,
      border: border(AppColors.border),
      enabledBorder: border(AppColors.border),
      focusedBorder: border(AppColors.diamondBlueDark, 1.5),
    );
  }

  Widget _buildRefreshButton() {
    return IconButton(
      tooltip: 'Refresh player list',
      color: AppColors.diamondBlueDark,
      onPressed: widget.enabled ? _refresh : null,
      icon: const Icon(Icons.refresh_rounded),
    );
  }

  Widget _buildHelpNote() {
    return const Text(
      'You must join the Minecraft server at least once before your username '
      'appears here. If your name is still missing after joining and '
      'refreshing, please contact support.',
      style: TextStyle(
        fontSize: 12,
        color: AppColors.textSecondary,
        height: 1.4,
      ),
    );
  }

  /// Removes blanks and duplicates, then sorts names alphabetically.
  Future<List<String>?> _fetchPlayerNames() async {
    final names = await widget.loadPlayerNames();
    if (names == null) return null;

    final uniqueNames = names.where((name) => name.trim().isNotEmpty).toSet();
    return uniqueNames.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  void _handleSelected(String? name) {
    _selectedName = name;
    widget.onSelected(name);
  }

  /// Typing over a chosen name invalidates the selection.
  void _clearSelectionWhenEdited() {
    if (_selectedName != null && _controller.text != _selectedName) {
      _handleSelected(null);
    }
  }

  void _refresh() {
    _controller.clear();
    _handleSelected(null);
    setState(() {
      _playerNamesFuture = _fetchPlayerNames();
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_clearSelectionWhenEdited);
    _controller.dispose();
    super.dispose();
  }
}
