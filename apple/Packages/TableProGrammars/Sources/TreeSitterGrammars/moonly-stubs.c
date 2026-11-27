// Moonly addition (not from TablePro): only the SQL and JSON grammars are vendored. These stand in for the
// bash and JavaScript parsers that CodeLanguage still names, so the vendored Swift stays unchanged.
#include <stddef.h>
#include "TreeSitterGrammars.h"
const TSLanguage *tree_sitter_bash(void) { return NULL; }
const TSLanguage *tree_sitter_javascript(void) { return NULL; }
