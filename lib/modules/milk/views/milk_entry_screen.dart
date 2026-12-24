import 'package:flutter/material.dart';

import 'dialogs/add_production_dialog.dart';

/// The whole app for a MilkMan user: record milk production, nothing else.
/// Single-cow and bulk shift entry, laid out for phones first.
class MilkEntryScreen extends StatelessWidget {
  const MilkEntryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AddProductionDialog(standalone: true);
  }
}
