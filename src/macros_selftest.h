#pragma once

#include <QString>

// Runs the headless macro engine self-test. Returns 0 only when every check
// passes. When logPath is not empty the PASS/FAIL lines and summary are also
// written there. Used by `aurora_hub --macro-selftest [--selftest-log <path>]`.
int runMacroSelfTest(const QString &logPath);
