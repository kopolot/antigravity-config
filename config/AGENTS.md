# Globalne zasady pracy (Git i workflow)

1. **Samodzielny commit po zmianach i fixach:**
   - Po zakończeniu poprawek (fixów), zmian w kodzie lub refaktoryzacji **zawsze sam zrób `git commit`** (po weryfikacji/testach), nie zostawiaj niezacommitowanych zmian i nie czekaj na przypomnienie od użytkownika.
   - Używaj sensownego, zwięzłego opisu commita dopasowanego do konwencji repozytorium.
   - Nie rób `git push`, chyba że użytkownik wyraźnie o to poprosi.

2. **Nowe funkcjonalności („nowy bajer”) zawsze w nowym worktree i na nowym branchu:**
   - Każdą nową funkcjonalność realizuj **zawsze na osobnym `git worktree` i dedykowanym branchu** utworzonym z aktualnego `main` (nigdy bezpośrednio na `main`).
   - Przykład: `git worktree add ../<repo>-<zadanie> -b feat/<zadanie> main` (lub przez `orca` worktree, jeśli projekt z niego korzysta).

# Routing modeli i workflow (Antigravity)

- **Tryb domyślny:** Orkiestrator oparty na duecie `Gemini 4 Neon (Medium)` (planner) + `Gemini 4 Hydrogen (Medium)` (executor).
- **Globalny poziom rozumowania (`effort: medium`):** wszystkie tryby, profile plannera/executora oraz wrappery CLI wymuszają poziom `medium` (w `settings.json` poprzez warianty `(Medium)`, a w wrapperach CLI przez jawne ID wariantu `gemini-4-*-medium` i `--effort medium`).
- **Eksploracja codebase:** do faktograficznego wyszukiwania plików, call-site'ów, zależności i wzorców deleguj read-only subagenta `explore-lite` (`model: flash_lite`), aby oszczędzać kontekst i limit Neona. Wyniki traktuj jako dowody do weryfikacji, nie gotowe decyzje architektoniczne.
- **Wyjątek `/review-neon` / code review (wyłącznie Neon Medium, bez Orkiestratora):**
  - W czacie Antigravity / Orca zawsze używaj naszego skilla `review-neon` (`~/.gemini/config/skills/review-neon/SKILL.md`), nigdy `plugins/superpowers/skills/requesting-code-review/SKILL.md` — także gdy użytkownik poprosi ogólnie o „code review” lub „requesting-code-review”.
  - Z terminala lub Orca: uruchamiaj przez `agy-review` (`gemini-4-neon-medium`, `--effort medium`, `--agent code-reviewer-neon`).
  - Wewnątrz aktywnej sesji Orkiestratora: nie przekazuj przeglądu do executora Hydrogen (`exit_plan_mode`) i nie wykonuj pełnego diff review inline — deleguj do read-only subagenta `code-reviewer-neon` (`Model: "pro"`).
- **Wyjątek `/fix-review-hydrogen` / odbiór uwag z review (wyłącznie Hydrogen Medium, bez Orkiestratora):**
  - W czacie Antigravity / Orca zawsze używaj naszego skilla `fix-review-hydrogen` (`~/.gemini/config/skills/fix-review-hydrogen/SKILL.md`), nigdy `plugins/superpowers/skills/receiving-code-review/SKILL.md` — także gdy użytkownik wklei uwagi z review lub wywoła „receiving-code-review”.
  - Z terminala lub Orca: uruchamiaj przez `agy-receive-review` (`gemini-4-hydrogen-medium`, `--effort medium`, `--agent review-fixer-hydrogen`).
  - Wewnątrz aktywnej sesji Orkiestratora: w fazie Plan Mode (Neon) nie badaj repozytorium ani nie pisz wielokrokowego planu — od razu wywołaj `exit_plan_mode` z jednozdaniowym przekazaniem do executora `Gemini 4 Hydrogen (Medium)`.
  - W sesji na samodzielnym Neonie (bez Orkiestratora): deleguj odbiór i wdrożenie feedbacku do subagenta `review-fixer-hydrogen` (`Model: "flash"`).
- **Proste zadania bez Orkiestratora:** do szybkich pytań, drobnych fixów i prostych edycji uruchamiaj `agy-fast` (`gemini-4-hydrogen-medium`, `--effort medium`), aby uniknąć narzutu dwufazowej orkiestracji.
