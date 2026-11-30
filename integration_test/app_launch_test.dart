import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:loopd/app/bootstrap.dart';
import 'package:loopd/app/shell/loopd_tab_bar.dart';
import 'package:loopd/core/database/database_opener.dart';
import 'package:loopd/features/profile/profile.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Phase 0A's "tested when": the app launches into the five-tab shell on a
/// device and its database file is encrypted (Android only).
///
///   flutter test integration_test --flavor personal
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('launches into the shell with an encrypted database', (tester) async {
    await bootstrap();
    // Not pumpAndSettle: the name screen's icons never stop moving.
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (find.byType(NameScreen).evaluate().isNotEmpty || find.byType(LoopdTabBar).evaluate().isNotEmpty) break;
    }

    // A fresh install asks for the owner's name first; after that it opens
    // into the tabs.
    final asksName = find.byType(NameScreen).evaluate().isNotEmpty;
    expect(find.byType(LoopdTabBar), asksName ? findsNothing : findsOneWidget);

    final directory = await getApplicationSupportDirectory();
    final file = File(p.join(directory.path, databaseFileName));
    expect(file.existsSync(), isTrue);
    final header = String.fromCharCodes(file.openSync().readSync(16));
    expect(header, isNot(startsWith('SQLite format 3')));
  });
}
