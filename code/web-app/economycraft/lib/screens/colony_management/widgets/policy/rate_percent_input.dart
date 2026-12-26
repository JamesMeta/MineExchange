import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// A slider and a percentage field kept in sync, for picking a rate between
/// [min] and [max].
///
/// Rates are fractions (0.05 = 5%) to match how they are stored. The slider
/// moves in 0.5% steps; the field accepts any value to one decimal place and
/// is clamped to the range when editing finishes.
class RatePercentInput extends StatefulWidget {
  final double value;
  final double min;
  final double max;
  final AppColorTheme colorTheme;
  final ValueChanged<double> onChanged;
  final bool enabled;

  const RatePercentInput({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.colorTheme = AppColorThemes.diamond,
    this.enabled = true,
  });

  @override
  State<RatePercentInput> createState() => _RatePercentInputState();
}

class _RatePercentInputState extends State<RatePercentInput> {
  static const double _sliderStep = 0.005;
  static final _percentFieldFormat = NumberFormat('0.#');

  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _formatPercent(widget.value));
    _focusNode = FocusNode()..addListener(_onFocusChanged);
  }

  /// Keeps the field showing the value when it changes from outside (the
  /// slider, or the parent resetting it), unless the owner is typing.
  @override
  void didUpdateWidget(covariant RatePercentInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focusNode.hasFocus && oldWidget.value != widget.value) {
      _controller.text = _formatPercent(widget.value);
    }
  }

  // ── Conversions ────────────────────────────────────────────────────────────

  String _formatPercent(double rate) => _percentFieldFormat.format(rate * 100);

  double _clamp(double rate) => rate.clamp(widget.min, widget.max).toDouble();

  // ── Input handling ─────────────────────────────────────────────────────────

  void _onFieldChanged(String text) {
    final percent = double.tryParse(text);
    if (percent == null) return;
    final rate = percent / 100;
    if (rate >= widget.min && rate <= widget.max) widget.onChanged(rate);
  }

  /// Clamps whatever was typed once the owner leaves the field.
  void _onFocusChanged() {
    if (_focusNode.hasFocus) return;
    final percent = double.tryParse(_controller.text);
    final rate = _clamp(percent == null ? widget.value : percent / 100);
    _controller.text = _formatPercent(rate);
    if (rate != widget.value) widget.onChanged(rate);
  }

  void _onSliderChanged(double rate) {
    _controller.text = _formatPercent(rate);
    widget.onChanged(rate);
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final divisions = ((widget.max - widget.min) / _sliderStep).round();

    return Row(
      children: [
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: widget.colorTheme.dark,
              thumbColor: widget.colorTheme.dark,
              inactiveTrackColor: widget.colorTheme.light,
              overlayColor: widget.colorTheme.primary.withValues(alpha: 0.15),
            ),
            child: Slider(
              value: _clamp(widget.value),
              min: widget.min,
              max: widget.max,
              divisions: divisions > 0 ? divisions : null,
              label: '${_formatPercent(widget.value)}%',
              onChanged: widget.enabled ? _onSliderChanged : null,
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 96,
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            enabled: widget.enabled,
            onChanged: _onFieldChanged,
            onSubmitted: (_) => _focusNode.unfocus(),
            textAlign: TextAlign.right,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d?')),
            ],
            decoration: InputDecoration(
              suffixText: '%',
              isDense: true,
              filled: true,
              fillColor: AppColors.surfaceWhite,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: widget.colorTheme.dark, width: 2),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocusChanged)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }
}
