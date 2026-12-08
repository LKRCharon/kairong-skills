# WeType 3.0.3 (697) patch profile

This profile applies to the official Tencent-signed universal macOS bundle with
CFBundleShortVersionString 3.0.3 and CFBundleVersion 697. Every native and
Flutter offset below is relative to the extracted thin slice, not a virtual
address or a fat-file offset.

## Source fingerprints

| File | SHA-256 |
| --- | --- |
| Contents/MacOS/WeType | 2d900d066604b60ebe7b31897b6ef79d29d6ad581c6a6684d3ffa706442ee37e |
| Settings App.framework | 31a94f799a0a311d20d046d109da17978b22e6945a63fe7c3f7944d9db7e9b56 |
| Contents/Resources/Assets.car | 471fe77b9c25290257c6d969738c38292b443706bb1099107af96865de80a147 |
| icon_button_connect.png | 1bc6ae887c792b3357e133804c6adbe844f47d8b2bdafde76780c1c0b006c34c |

The main executable and Settings App.framework are universal arm64/x86_64
binaries. The connect icon remains a 60 by 60 RGBA PNG.

## Native color offsets

The arm64 V-menu selection is assembled from four MOVK fragments. The source
bytes encode #00B176; the theme profile supplies the destination instructions.

| Surface | Slice | Thin-file offsets | Source |
| --- | --- | --- | --- |
| V-menu selected state | arm64 | 0x1111c8, 0x1111cc, 0x1111d0, 0x1111d4 | MOVK sequence for #00B176 |
| V-menu selected state | x86_64 | 0x124a5f | #00B176 |
| Native accent | x86_64 | 0x79c100 | #23C891 |
| Voice light accents | x86_64 | 0x1cce9e, 0x1cd366 | #62c999 |
| Voice solid accents | x86_64 | 0x1ccec4, 0x1cd38c, 0x1cdf84, 0x1ce115 | #34C759 |
| Voice top red zero instruction | arm64 | 0x74fec8 | VoiceRippleView gradientTopColor initializer +0x18 |
| Voice top red and alignment padding | x86_64 | 0x80a8fb | Original zero sequence before the shared initializer |

Voice channel constants are normalized little-endian IEEE-754 doubles. The
source gradient is #00D48E to #23C891.

| Slice | Channel | Thin-file offset |
| --- | --- | --- |
| arm64 | top green / top blue | 0x2e4a2d0 / 0x2e4a2d8 |
| arm64 | bottom red / green / blue | 0x2e3d440 / 0x2e3d448 / 0x2e3d450 |
| x86_64 | top green / top blue | 0x2147768 / 0x2147770 |
| x86_64 | bottom red / green / blue | 0x213b288 / 0x213b290 / 0x213b298 |

## Flutter AOT offsets

Each row lists the exact 697 instruction starts. Full RGB groups list red,
green, and blue offsets. Sparse gradient starts list green and blue offsets.
Every instruction is checked against its original source encoding before patch.

| Surface | ARM64 thin-file offsets | x86_64 thin-file offsets |
| --- | --- | --- |
| common button gradient 1 | 0x23d46c / 0x23d474 / 0x23d47c | 0x2b55bf / 0x2b55c6 / 0x2b55cd |
| common button gradient 2 | 0x23d4c8 / 0x23d4d0 / 0x23d4d8 | 0x2b5618 / 0x2b561f / 0x2b5626 |
| appearance example gradient 1 | 0x310b60 / 0x310b68 / 0x310b70 | 0x33bba3 / 0x33bbaa / 0x33bbb1 |
| appearance example gradient 2 | 0x310bc0 / 0x310bc8 / 0x310bd0 | 0x33bc00 / 0x33bc07 / 0x33bc0e |
| appearance example gradient 3 | 0x310c34 / 0x310c3c / 0x310c44 | 0x33bc75 / 0x33bc7c / 0x33bc83 |
| appearance example gradient 4 | 0x310c98 / 0x310ca0 / 0x310ca8 | 0x33bcd7 / 0x33bcde / 0x33bce5 |
| phone example gradient 1 | 0x33078c / 0x330794 / 0x33079c | 0x35dd88 / 0x35dd8f / 0x35dd96 |
| phone example gradient 2 | 0x3307e8 / 0x3307f0 / 0x3307f8 | 0x35dde2 / 0x35dde9 / 0x35ddf0 |
| phone example gradient 3 | 0x330854 / 0x33085c / 0x330864 | 0x35de50 / 0x35de57 / 0x35de5e |
| phone example gradient 4 | 0x3308b8 / 0x3308c0 / 0x3308c8 | 0x35deb2 / 0x35deb9 / 0x35dec0 |
| toolbar preview gradient 1 | 0x3347e0 / 0x3347e8 / 0x3347f0 | 0x3622a6 / 0x3622ad / 0x3622b4 |
| toolbar preview gradient 2 | 0x334840 / 0x334848 / 0x334850 | 0x362303 / 0x36230a / 0x362311 |
| toolbar preview gradient 3 | 0x3348b4 / 0x3348bc / 0x3348c4 | 0x362378 / 0x36237f / 0x362386 |
| toolbar preview gradient 4 | 0x334918 / 0x334920 / 0x334928 | 0x3623da / 0x3623e1 / 0x3623e8 |
| input settings accent | 0x23fd60 / 0x23fd68 / 0x23fd70 | 0x2b8222 / 0x2b8229 / 0x2b8230 |
| multi-device gradient 1 end | 0x243d38 / 0x243d40 / 0x243d48 | 0x2bc67c / 0x2bc683 / 0x2bc68a |
| multi-device gradient 2 end | 0x243fa4 / 0x243fac / 0x243fb4 | 0x2bc8e7 / 0x2bc8ee / 0x2bc8f5 |
| multi-device accent 3 | 0x244504 / 0x24450c / 0x244514 | 0x2bcea8 / 0x2bceaf / 0x2bceb6 |
| about/debug accent | 0x30dd64 / 0x30dd6c / 0x30dd74 | 0x338abb / 0x338ac2 / 0x338ac9 |
| hotword operation accent | 0x31f934 / 0x31f93c / 0x31f944 | 0x34bc5a / 0x34bc61 / 0x34bc68 |
| multi-device accent 4 | 0x32b2e0 / 0x32b2e8 / 0x32b2f0 | 0x35835d / 0x358364 / 0x35836b |
| phone download gradient 2 | 0x330e30 / 0x330e38 / 0x330e40 | 0x35e486 / 0x35e48d / 0x35e494 |
| multi-device gradient 1 start | 0x243ce4 / 0x243cec | 0x2bc62a / 0x2bc631 |
| multi-device gradient 2 start | 0x243f50 / 0x243f58 | 0x2bc895 / 0x2bc89c |
| hotword operation gradient 1 | 0x31f8e0 / 0x31f8e8 | 0x34bc08 / 0x34bc0f |
| multi-device gradient 3 start | 0x32b28c / 0x32b294 | 0x35830b / 0x358312 |
| phone download gradient 1 | 0x330ddc / 0x330de4 | 0x35e434 / 0x35e43b |

## Flutter AOT snapshot colors

The 697 Flutter engine identifies itself as Dart 3.3.4. The values below are
signed 32-bit ARGB colors sign-extended to 64 bits and serialized using Dart's
signed 7-bit variable-length integer encoding. The bytes immediately following
each value are a separate `c0` serialized value and must be preserved. Dart's
[`BaseWriteStream::Write`](https://github.com/dart-lang/sdk/blob/3.3.4/runtime/vm/datastream.h)
and `ReadStream::Read` define the encoding. The patcher retains the original
record width, using sign-extension chunks when a target's shortest encoding
would be shorter.

| Source color | ARM64 thin offset | x86_64 thin offset | Theme role |
| --- | --- | --- | --- |
| `#23C891` | `0x522b6d` | `0x561032` | `settingsAccent` |
| `#00A86F` | `0x522b72` | `0x561037` | `settingsAccentDark` |
| `#00B176` | `0x522b81` | `0x561046` | `appearanceSelectedBackground` |
| `#00D48E` | `0x522a56` | `0x560f1b` | `appearanceSelectedBackgroundDark` |
| `#16AC66` | `0x522aa0` | `0x560f65` | `namedColors.candidateAlt` |
| `#E8F7F0` | `0x522b86` | `0x56104b` | `paleBackground` |

For example, `#00B176` is `766202b8`; macBlue `#007AFF` is
`7f7501b8`. These are encoded values, not little-endian ARGB. A previous
raw-byte write at `0x522b6d` caused `EXC_BAD_ACCESS`; source and target bytes,
architecture, adjacent `c0`, and encoded length are now guarded before any
write. The verifier checks the theme-specific result on both slices.

A signed macBlue diagnostic Settings app opened on ARM64 with blue sidebar,
switches, checkboxes, and `1 微信` preview. A signed rosePink candidate also
opened with matching controls and preview; the macBlue x86_64 Settings process
launched under Rosetta. These observations cover those displayed pages on this
Mac, not every possible Settings page or a physical Intel Mac.

## Assets.car color records

These offsets point to the first RGB double in each named-color record. Patches
preserve alpha.

| Name and appearance | Offset | Source RGB |
| --- | --- | --- |
| bg03 default | 0x6ae344 | 0,177,118 |
| bg03 Aqua | 0x73d9c4 | 0,177,118 |
| bg03 Dark Aqua | 0x73bc14 | 0,168,111 |
| bc16 default | 0x6ae6d4 | 22,172,102 |
| bc16 Aqua | 0x73d894 | 22,172,102 |
| bc16 Dark Aqua | 0x73c0d4 | 0,212,142 |
| bg02 default | 0x6aef24 | 232,247,240 |
| bg02 Aqua | 0x73d764 | 232,247,240 |
| bg04 default | 0x6af3e4 | 35,200,145 |
| bg04 Dark Aqua | 0x73ccb4 | 35,200,145 |
| bg04 Aqua | 0x73ea64 | 35,200,145 |

## SVG source counts

The guarded 697 Flutter asset counts are:

| Source color | Count |
| --- | --- |
| #2AE59F | 4 |
| #23C891 | 10 |
| #00B176 | 2 |
| #1AC785 | 2 |
| #16AC66 | 1 |

The connect icon source hash matches the 657, 684, and 689 asset.

## Signing and local checks

The Tencent-signed 697 bundle passed deep strict signature verification.
Its signing target tree and official entitlements match build 689. TIS on the
updated official install reported one WeType Pinyin row with enabled=true and
selected=true on two reads five seconds apart.

On 2026-12-08, the macBlue CLI build passed the 697 patch verifier for both
architectures, including native and Flutter AOT idempotence, the Assets.car
records, SVG counts, and the connect icon. Apple Development signing and deep
signature verification also passed. Installation still requires the operator
to run wetype-theme apply macBlue and authenticate in Terminal. Afterward, the
post-color TIS check must pass and the operator must confirm physical
Control-Space switching in both directions.
