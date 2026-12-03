# Truss

[![CI](https://github.com/jsperez852/truss/actions/workflows/ci.yml/badge.svg)](https://github.com/jsperez852/truss/actions/workflows/ci.yml)

**Structured architecture for GDScript.** Ports checked by the engine, dependency injection from a composition root,
typed events, commands and queries through a mediator, feature modules, a strict typing profile and a layer linter,
all in pure GDScript for Godot 4.5+.

> Status: **0.6.1**. Implemented and tested on Godot 4.5.1 and 4.7.2: `core`, `di`, `messaging` (with `send_async`,
> priorities and sources), `modules`, automatic injection, `fsm` (with arguments and intents, and `TrPhases` for
> phases in code), `content`, `stats`, `time` (pause tokens, hit stop, lifecycle), `economy` (`TrWallet`,
> `TrCurve`), `save` (`TrSave`), the editor debugger tab and the tooling. The API may still change before 1.0.
> New here? [Getting started](docs/guide/getting-started.md) builds a small game in 15 minutes. Small game? Read
> [Truss Lite](docs/guide/lite.md). Design: [RFC 0001](docs/rfcs/0001-truss-architecture.md).

![The Truss tab of the editor's Debugger panel: modules and services of the running game, a log of events, requests and phase changes, and the current phase of each TrPhases](docs/images/debugger-tab.png)

*The **Truss** debugger tab with messages captured from `examples/arena` (modules, services, events, requests) and a
`TrPhases` test scene.*

## Why

GDScript is great for prototyping. As projects grow, logic ends up trapped in nodes, autoloads become global state,
and string-based calls fail only at runtime. Truss brings the tools of Clean / hexagonal architecture to GDScript
without changing the language or fighting the editor.

| Piece | Status | What it gives you |
|---|---|---|
| `core` | ✅ M1 | `TrResult` for expected errors, `TrOption`, `TrContracts` on top of native `@abstract` ports |
| `di` | ✅ M1 | `TrServiceContainer`: singleton, scoped, transient and instance lifetimes, scopes, cycle detection, startup validation |
| `messaging` | ✅ M1, M4 | Typed `TrEvent` bus; `TrMediator` for commands and queries with `TrBehavior` pipelines; `send_async` for handlers that `await`; event priority and source filtering (0.5) |
| `modules` | ✅ M2 | `TrModule` per feature, `TrBootstrap` composition root with dependency-ordered startup, `Truss` autoload with automatic `_inject()` before `_ready()` |
| `content` | ✅ 0.5 | `TrRegistry`: a Resource database (scan, by id, where, weighted pick, private copies) that also works in exported builds |
| `stats` | ✅ 0.5 | `TrStat` and `TrStats`: base values with flat, percent and multiply modifiers by source, cached, declared keys; `TrModifierDef` for the inspector; `TrFlags`: on/off flags held by sources (unreleased) |
| `time` | ✅ 0.5 | `Truss.pause`: pause tokens that never unpause under another holder, stacking hit stop; `TrAppEvents` for focus, mobile pause/resume and quit, with optional pause on focus loss |
| `economy` | ✅ 0.6 | `TrWallet`: currencies with all-or-nothing spending that returns why it failed; `TrCurve`: values per level (exponential, linear, table, milestones, rounding per level) as inspector Resources |
| `save` | ✅ 0.6 | `TrSave`: one Dictionary per file, atomic writes with a backup, versions and migrations, optional encryption |
| `fsm` | ✅ M4 | Hierarchical node-based `TrStateMachine` with transitions by state class, queued transitions and history; transition arguments and intents (0.5); `TrPhases` for game phases in code (0.5.1), shown in the debugger tab (0.6) |
| `tooling` | ✅ M3, M4 | Strict typing profile, generators (module, use case, port, event), `arch_check.gd` (layers, features, forbidden classes, JUnit), and a **Truss** tab in the editor's Debugger panel |

Every piece is optional. Nothing runs per frame unless you call it.

## Install

1. Copy `addons/truss/` into your project's `addons/` folder (from a release zip or this repository).
2. Enable **Truss** in Project → Project Settings → Plugins. That adds the `Truss` autoload and the
   `truss/injection/automatic` setting. The classes (`TrResult`, `TrServiceContainer`...) work without the plugin.
3. Add your composition root as an autoload **below** `Truss` and call `Truss.boot([...])` from its `_ready()`
   ([modules guide](docs/guide/modules.md)).
4. Requires Godot **4.5 or newer** (for `@abstract`).

## Quick look

```gdscript
@abstract class_name InventoryStore
extends RefCounted

@abstract func save_items(items: Dictionary[StringName, int]) -> Error
```

```gdscript
# Composition root (e.g. an autoload)
var c := TrServiceContainer.new()
c.singleton(InventoryStore, func() -> InventoryStore: return ConfigInventoryStore.new("user://inv.cfg"))
c.singleton(TrMediator, func(s: TrServiceContainer) -> TrMediator:
	var m := TrMediator.new()
	m.register(AddItemHandler.new(s.get_service(InventoryStore) as InventoryStore))
	return m)
var check: TrResult = c.validate()
assert(check.ok, check.message)

var mediator := c.get_service(TrMediator) as TrMediator
var result: TrResult = mediator.send(AddItemRequest.new(potion, 1))
if result.is_err():
	print(result.error, ": ", result.message)
```

## Documentation

- [Getting started](docs/guide/getting-started.md): install, events, phases, a wallet, prices per level and a save file in one small game
- [core](docs/guide/core.md): `TrResult`, `TrOption`, `TrContracts`
- [di](docs/guide/di.md): `TrServiceContainer`, lifetimes, scopes, validation
- [messaging](docs/guide/messaging.md): `TrEventBus`, `TrMediator`, `TrBehavior`
- [modules](docs/guide/modules.md): `TrModule`, `TrBootstrap`, the `Truss` autoload and automatic injection
- [Truss Lite](docs/guide/lite.md): adoption levels, from a single autoload to the full framework
- [content](docs/guide/content.md): `TrRegistry`
- [stats](docs/guide/stats.md): `TrStat`, `TrModifier`, `TrStats`, `TrModifierDef`
- [time](docs/guide/time.md): pause tokens, hit stop, app lifecycle events
- [economy](docs/guide/economy.md): `TrWallet`, `TrCurve`
- [save](docs/guide/save.md): `TrSave`
- [fsm](docs/guide/fsm.md): `TrPhases`, `TrStateMachine`, `TrState`
- [tooling](docs/guide/tooling.md): strict profile, generators, `arch_check`
- [examples/minimal](examples/minimal): a feature through every layer, with failure modes
- [examples/arena](examples/arena): a small game (enemy types from a registry, waves with a state machine, player
  stats that improve each wave, hit stop, a pause menu with a token, async high-score save) that passes `arch_check`
  and the strict profile; `-- --autoplay` lets a bot play it
- Claude Code: install the `godot-truss` plugin from [godot-market-place](https://github.com/jsperez852/godot-market-place) so Claude knows Truss's API and tools
- [benchmarks](docs/benchmarks.md): cost compared to native signals and direct calls
- [RFC 0001](docs/rfcs/0001-truss-architecture.md): design, decisions and roadmap
- [CHANGELOG](CHANGELOG.md)

## Developing Truss

See [CONTRIBUTING](CONTRIBUTING.md) for how to propose changes and the versioning policy.

```bash
bash tools/install_gdunit.sh                                   # gdUnit4 v6.2.3 into addons/gdUnit4 (not committed)
godot --headless --path . --import
godot --headless --path . -s res://tools/compile_check.gd      # strict typing applies to addons/truss on 4.7+
GODOT_BIN="$(command -v godot)" addons/gdUnit4/runtest.sh -a res://tests -c --headless --ignoreHeadlessMode
godot --headless --path . -s res://tools/bench.gd
GODOT="$(command -v godot)" bash tools/run_example.sh             # example in every mode
GODOT="$(command -v godot)" bash tools/test_tooling.sh            # strict profile, generators, arch_check
GODOT="$(command -v godot)" bash tools/run_arena.sh               # the example game, played by a bot
GODOT="$(command -v godot)" bash tools/test_export.sh             # TrRegistry in an exported .pck
GODOT="$(command -v godot)" bash tools/check_doc_snippets.sh docs/guide/lite.md   # guide code compiles (needs gawk)
GODOT="$(command -v godot)" bash tools/check_doc_snippets.sh docs/guide/getting-started.md tools/getting_started_play.gd.txt
```

Known issue: with the **Windows .NET build of Godot 4.5.1**, the full gdUnit4 run can end with a segmentation fault
at exit (code 139) after every test has passed and gdUnit4 reported exit code 0. Subsets of the suite, Godot 4.7.2
and the standard 4.5.1 build used in CI exit cleanly. The leaked objects reported at exit belong to gdUnit4.

## Roadmap

| Milestone | Content |
|---|---|
| M0 ✅ | Design accepted (RFC 0001), name, license, repository |
| M1 ✅ | `core`, `di`, synchronous `messaging`, benchmarks |
| M2 ✅ | `modules`, `TrBootstrap`, automatic injector, minimal example |
| M3 ✅ | Tooling: strict profile, `arch_check` v2, generators, Claude Code skill |
| M4 ✅ | `fsm`, editor panel, async handlers, example game |
| 0.5 ✅ | Content and gameplay primitives: `TrRegistry`, `TrStat`, pause tokens and app lifecycle, event priority and source, FSM arguments and intents, Truss Lite ([RFC 0002](docs/rfcs/0002-truss-0.5-gameplay-primitives.md)) |
| 0.5.1 ✅ | Pilot adjustments from four real projects: `TrPhases`, handlers without arguments, no `_exit_tree` unsubscribe |
| 0.6 ✅ | `TrWallet`, `TrCurve`, `TrSave`, phases in the debugger tab, getting-started guide ([RFC 0003](docs/rfcs/0003-truss-0.6-economy-and-save.md)) |
| 1.0 | Frozen API, Asset Library |

## Related

- [godot-market-place](https://github.com/jsperez852/godot-market-place): Claude Code plugins for Godot. Its
  `godot-architecture` plugin teaches the patterns Truss implements.
- [GF Framework](https://github.com/c76gn/gf-framework): a different take (layered toolkit with a global locator).
  The RFC compares both.

## Resumen en español

Truss es un framework de arquitectura para GDScript (Godot 4.5+), escrito en GDScript puro. Aporta:
- puertos `@abstract` que Godot verifica al cargar el script;
- inyección de dependencias desde una raíz de composición;
- eventos tipados, y comandos y consultas mediante un mediador con pipelines;
- módulos por feature con arranque ordenado;
- un perfil de tipado estricto y un linter de capas para CI.

Cada pieza es opcional y nada se ejecuta en cada frame. Ya están implementados y probados `core`, `di`,
`messaging` (con `send_async`), los módulos con arranque ordenado, la inyección automática, la máquina de estados
jerárquica y `TrPhases`, el contenido (`TrRegistry`), las estadísticas con modificadores, la pausa con tokens,
la economía (`TrWallet`, `TrCurve`), el guardado (`TrSave`), la pestaña del depurador del editor y las
herramientas (perfil estricto, generadores y `arch_check`), probados en Godot 4.5.1 y 4.7.2. El juego de ejemplo
`examples/arena` usa todas las piezas. Para empezar: [Getting started](docs/guide/getting-started.md) (15 minutos).
La documentación está en inglés.

## License

[MIT](LICENSE)
