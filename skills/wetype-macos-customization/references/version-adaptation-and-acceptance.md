# Version adaptation and acceptance

Use this checklist when adapting a new WeType build, changing a binary patch,
or investigating a discrepancy between a theme preview and the actual app.
For a routine switch among already validated themes, use the CLI and its
automatic checks; do not open TextEdit just for a color change.

## Carry forward verified evidence

1. Read the closest prior version profiles and patchers, including the actual
   old source **and target** bytes. If a later refactor changed an encoding,
   inspect the relevant Git history. Record which earlier build, theme, slice,
   and UI surface were observed, rather than assuming all uses are equivalent.
2. Identify the official source version, fingerprints, signatures, engine
   version, architecture, layer, and storage format for each target. Treat a
   matching byte sequence as a location clue, not proof of its meaning.
3. Decode the old source and an independently known target. Compare the new
   encoder's output to previously verified bytes before changing a target or
   generalizing the palette. For example, Dart 3.3.4's signed integer encoding
   represents `#23C891` as `11110fb9` and `#007AFF` as `7f7501b8`; raw
   little-endian ARGB `ff7a00ff` is not an equivalent replacement.
4. Keep alpha, serialized width, adjacent bytes, and distinct color roles
   intact. Map and guard arm64 and x86_64 independently. If old references,
   the encoder, and observed bytes disagree, stop and resolve the discrepancy.
5. Build from the untouched official copy. Reject unknown source bytes before
   writing, check idempotence, and use an independent known-value or decoded
   check. Signing and rerunning the same patcher do not validate semantics.

## Separate the acceptance results

For a new build or a changed Settings patch, document the specific result and
evidence for each item before reporting it complete:

| Gate | Evidence required | Does not establish |
| --- | --- | --- |
| Source and patch | Official fingerprints and signature; per-architecture source/target bytes; resource counts and guarded repeat | That the app starts or colors render |
| Signed Settings startup | Launch the signed candidate; after installation launch the installed Settings app. The wrapper performs a hidden six-second process check at both points | A visible window, correct colors, or all Settings pages |
| Affected visual surfaces | Inspect the actual signed candidate Settings UI, including affected controls and the selected candidate preview for relevant themes. Record the host, build, architecture, theme and observed surfaces | All themes, architectures or hosts |
| Installed input source | Installed signature/profile and exactly one enabled, selected Pinyin TIS row stable for five seconds; recover by remove/re-add if needed | A physical shortcut or typing in every host |
| Physical switching | When a new installed build or reported switching problem requires it, ask the user to confirm Control-Space in both directions in their current context | Global compatibility in other apps |

The offline HTML picker is a palette design preview, not evidence of the
installed app's rendering. `wetype-theme build` checks source, bytes and
signature only; `wetype-theme status` checks the installed signature, profile,
bindings and TIS only. `wetype-theme settings-check` starts and stops its own
hidden Settings process and checks startup liveness. It does not inspect the
window or type. Report unperformed or failing gates explicitly, and do not
call a new build fully validated until the requested behavior is observed.

## 697 regression that motivated these gates

The earlier 684 macBlue profile already contained the correct encoded target
`7f7501b8` for its primary Settings color. The later selectable-theme refactor
generated raw ARGB bytes for the same serialized field. A 697 adaptation then
reused that representation and checked its own patcher's output, signature,
and TIS without launching Settings. The signed app therefore passed those
checks while its Settings process crashed. Restoring source snapshot bytes
fixed the crash but left Settings controls green. The 697 profile now uses the
decoded Dart encoding; the older 657, 684, and 689 profiles preserve their
snapshot fields until their own runtime and rendering are checked.
