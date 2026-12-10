local u = require("modules.snippets")

return {
  u.tab("pp", { t("print("), i(1), t(")") }),
  u.tab("pl", { t("print("), i(1), t(", sep='\\n')") }),
  u.tab("exit", t("import sys; sys.exit()")),
}
