import 'package:flutter/material.dart';

import '../../../design_system/components/loopd_sheet.dart';
import 'name_form.dart';

/// Changes the owner's name, from More. What waits in the Review Inbox is
/// checked against the new name at once.
Future<void> showNameSheet(BuildContext context) => showLoopdSheet<void>(
  context: context,
  title: 'Your name',
  builder: (context) => NameForm(buttonLabel: 'Save', onSaved: () => Navigator.of(context).pop()),
);
