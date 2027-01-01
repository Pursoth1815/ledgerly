/// Reads one line typed in the capture sheet into a draft to confirm
/// (proposal section 10): an expense, a loan, a repayment, a task or a
/// note. Rule-based and offline. Pure Dart: no Flutter, no database, no
/// network.
library;

export 'src/model.dart';
export 'src/parse.dart' show addToLine, cardsSaid, cashAccountId, closestName, parseCommand;
export 'src/tools.dart' show TextToolResult, runTool, tidyLines;
