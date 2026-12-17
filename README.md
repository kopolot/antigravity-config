# antigravity-config

Konfiguracja routingu modeli, custom agentów, dedykowanych skilli i wrapperów CLI dla Google Antigravity (`agy` 1.5.26+) na wzór workflow `opusplan` + dedykowane code review z Claude Code.

## Routing modeli

| Tryb / zadanie | Model | Effort | Mechanizm |
|---|---|---|---|
| Domyślna sesja (`agy`) | Orchestrator: Planner `Gemini 4 Neon` + Executor `Gemini 4 Hydrogen` | `Medium` | `~/.gemini/antigravity-cli/settings.json` + `AGENTS.md` |
| `/review-neon` (code review) | Wyłącznie `Gemini 4 Neon` (bez Orkiestratora) | `Medium` | Skill `review-neon`, `agy-review` lub subagent `code-reviewer-neon` (`model: pro`) |
| `/fix-review-hydrogen` (odbiór uwag) | Wyłącznie `Gemini 4 Hydrogen` (bez Orkiestratora) | `Medium` | Skill `fix-review-hydrogen`, `agy-receive-review` lub natychmiastowe `exit_plan_mode` / subagent `review-fixer-hydrogen` (`model: flash`) |
| `/neonplan` (tylko plan) | `Gemini 4 Neon` (read-only) | `Medium` | Skill `neonplan` + delegacja szukania do `explore-lite` |
| Eksploracja repo | `flash_lite` (read-only) | — | Subagent `explore-lite` |
| Proste zadania / fixy | Wyłącznie `Gemini 4 Hydrogen` (bez Orkiestratora) | `Medium` | Wrapper `agy-fast` |

## Dlaczego architektura hybrydowa?

W `agy` 1.5.26 występują dwa twarde ograniczenia platformowe względem Claude Code:
1. **`SKILL.md` nie obsługuje `model:` ani `effort:` w frontmatter** — są ignorowane przez loader skilli.
2. **`~/.gemini/antigravity-cli/settings.json` nie obsługuje klucza top-level `"effort"`** — poziom rozumowania w konfiguracji Orkiestratora jest zapisany w nazwie wariantu modelu (`"Gemini 4 Neon (Medium)"` / `"Gemini 4 Hydrogen (Medium)"`), a w wrapperach CLI przez jawne ID wariantu (`gemini-4-neon-medium` / `gemini-4-hydrogen-medium`) wraz z `--effort medium`.

Dlatego konfiguracja łączy:
- **Dedykowane bezkolizyjne skille** (`/review-neon`, `/fix-review-hydrogen`, `/neonplan`) w `~/.gemini/config/skills/` — unikalne nazwy eliminują ostrzeżenie „Źródła (2)” w Orca/Antigravity przy włączonym pluginie `superpowers`, a `AGENTS.md` przekierowuje na nie także ogólne prośby o code review,
- **Custom agentów** w `~/.gemini/config/agents/` (`code-reviewer-neon`, `review-fixer-hydrogen`, `explore-lite`),
- **Globalne reguły** w `~/.gemini/config/AGENTS.md`,
- **Wrappery CLI** w `~/.local/bin/` (`agy-review`, `agy-receive-review`, `agy-fast`), które gwarantują 100% pojedynczy model, brak tury Orkiestratora i jawne `--effort medium`,
- **Bezpieczną aktualizację `settings.json`** wyłącznie dla pól `.model` i `.orchestrator` (bez wrzucania lokalnych IP/uprawnień z `~/.gemini/antigravity-cli/settings.json` do Gita).

## Instalacja

```bash
bash install.sh
```

Skrypt jest idempotentny:
- tworzy symlinki do `~/.gemini/config/` i `~/.local/bin/` (w tym `agy-update`),
- instaluje zewnętrzne pluginy git (`superpowers` z `obra/superpowers` oraz `trello` z `atlassian/trello-mcp-server`) do `~/.gemini/config/plugins/`,
- robi backup zastanych plików w `~/.gemini/backups/`,
- aktualizuje wyłącznie `.model` i `.orchestrator` w `~/.gemini/antigravity-cli/settings.json` (z zachowaniem uprawnień `0600`).

Jeśli chcesz zaktualizować wyłącznie symlinki i routing bez klonowania pluginów:

```bash
bash install.sh --skip-plugins
```

## Aktualizacja

```bash
agy-update
```

(lub `bash update.sh` z katalogu repozytorium) pobiera najnowsze zmiany z `antigravity-config`, odświeża symlinki, routing i pluginy przez `install.sh`, a następnie aktualizuje (`git pull --ff-only`) wszystkie pluginy gitowe w `~/.gemini/config/plugins/*`.

## Pliki lokalne i bezpieczeństwo (poza repo)

Żywe pliki zależne od maszyny lub mogące zawierać tokeny i klucze API pozostają wyłącznie lokalnie i są wykluczone w `.gitignore`:
- `~/.gemini/config/mcp_config.json`
- `~/.gemini/antigravity-cli/mcp_oauth_tokens.json`
- `~/.gemini/antigravity-cli/settings.json` (poza polami `.model` i `.orchestrator` aktualizowanymi przez `install.sh`)
- `~/.gemini/config/config.json` oraz `~/.gemini/config/hooks.json`

## Użycie wrapperów CLI

```bash
# Niezależny przegląd na Neon Medium (bez Orkiestratora)
agy-review
agy-review "Zrób review HEAD~1..HEAD"
agy-review -p "Zrób review diffu względem main"

# Odbiór feedbacku i poprawki na Hydrogen Medium (bez Orkiestratora)
agy-receive-review
agy-receive-review "Zweryfikuj i wdróż uwagi z review"

# Szybkie zadania bez narzutu Orkiestratora (Hydrogen Medium)
agy-fast "Popraw literówkę w README.md"

# Aktualizacja konfiguracji, symlinków i zainstalowanych pluginów
agy-update
```

## Pro-tipy optymalizacji zużycia

1. **Omijaj Orkiestratora przy prostych zadaniach:** używaj `agy-fast` (albo ustaw ten sam model i effort dla Plannera i Executora w `/model`), żeby nie płacić narzutem dwufazowego planowania.
2. **Deleguj szukanie do `explore-lite` (`flash_lite`) i używaj `@ścieżka`:** oszczędza to limit Neona i okno kontekstowe głównego wątku.
3. **Izoluj kontekst review:** uruchamiaj `agy-review` (świeży kontekst Neon Medium) i `agy-receive-review` (Hydrogen Medium bez fazy planowania) zamiast wklejać długie diffy do głównej sesji.
4. **Kontroluj limity i kontekst na bieżąco:** używaj `/btw` do pytań pobocznych, `/compact` przed ~60–70% okna oraz `agy usage` do podglądu pul `5h` i `wk`.
5. **Pilnuj budżetu reguł (20k tokenów) i `disable-slash-command: true`:** utrzymuj `AGENTS.md` zwięzły, a rzadko wywoływane ręcznie skille ukrywaj przed menu `/`.

## Klonowanie i instalacja z GitHuba

```bash
git clone https://github.com/kopolot/antigravity-config.git
cd antigravity-config
bash install.sh
```
