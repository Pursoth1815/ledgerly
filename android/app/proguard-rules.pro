# Flutter's release build reads this file by itself.
# Real class names and line numbers, so that a crash in an exported log says
# where it happened (ADR 0014). Unused code is still removed.
-dontobfuscate
-keepattributes SourceFile,LineNumberTable
