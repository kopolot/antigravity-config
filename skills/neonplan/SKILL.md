---
name: neonplan
description: "[Neon Medium, tylko plan] Bada repozytorium i tworzy konkretny plan wdrożenia bez edycji plików."
---
Przeanalizuj repozytorium pod kątem zadania: $ARGUMENTS

Do faktograficznego skanowania dużego repozytorium deleguj subagenta `explore-lite` (`flash_lite`), a kluczowe fakty zweryfikuj bezpośrednio w plikach.

NIE edytuj żadnych plików i NIE wywołuj `exit_plan_mode`. Zwróć zwięzły, konkretny plan wdrożenia gotowy do wykonania krok po kroku:
1. Dokładne ścieżki plików do zmiany / utworzenia.
2. Konkretne zmiany w każdym pliku i istotne edge case'y.
3. Komendy weryfikacyjne (testy / lint / build).

Zakończ po przedstawieniu planu.
