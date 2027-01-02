import 'package:economycraft/classes/listing_details_controller.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Name, description, price and quantity of a listing.
class ListingDetailsFields extends StatefulWidget {
  final ListingDetailsController controller;
  final Color accentColor;
  final bool isEnabled;
  final String quantityLabel;

  const ListingDetailsFields({
    super.key,
    required this.controller,
    required this.accentColor,
    this.isEnabled = true,
    this.quantityLabel = 'Quantity',
  });

  @override
  State<ListingDetailsFields> createState() => _ListingDetailsFieldsState();
}

class _ListingDetailsFieldsState extends State<ListingDetailsFields> {
  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;

    return Column(
      children: [
        TextField(
          controller: controller.nameField,
          enabled: widget.isEnabled,
          onChanged: (_) {
            if (controller.nameError == null) return;
            setState(() => controller.nameError = null);
          },
          decoration: _inputDecoration(
            labelText: 'Listing Name *',
            hintText: 'e.g. Stack of Diamonds',
            errorText: controller.nameError,
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: controller.descriptionField,
          enabled: widget.isEnabled,
          maxLines: 3,
          decoration: _inputDecoration(
            labelText: 'Description',
            hintText: 'Add details about your listing (optional)',
          ),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _buildPriceField()),
            const SizedBox(width: 14),
            Expanded(child: _buildQuantityField()),
          ],
        ),
      ],
    );
  }

  Widget _buildPriceField() {
    final controller = widget.controller;
    return TextField(
      controller: controller.priceField,
      enabled: widget.isEnabled,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
      ],
      onChanged: (_) {
        if (controller.priceError == null) return;
        setState(() => controller.priceError = null);
      },
      decoration: _inputDecoration(
        labelText: 'Unit Price *',
        hintText: '0.00',
        prefixText: '\$ ',
        errorText: controller.priceError,
      ),
    );
  }

  Widget _buildQuantityField() {
    final controller = widget.controller;
    return TextField(
      controller: controller.quantityField,
      enabled: widget.isEnabled,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onChanged: (_) {
        if (controller.quantityError == null) return;
        setState(() => controller.quantityError = null);
      },
      decoration: _inputDecoration(
        labelText: '${widget.quantityLabel} *',
        hintText: '1',
        prefixText: 'x',
        errorText: controller.quantityError,
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String labelText,
    required String hintText,
    String? prefixText,
    String? errorText,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.border),
    );
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      prefixText: prefixText,
      errorText: errorText,
      errorMaxLines: 2,
      filled: true,
      fillColor: AppColors.surfaceInput,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: widget.accentColor, width: 2),
      ),
    );
  }
}
