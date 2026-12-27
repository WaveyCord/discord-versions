# Discord's versions

Discord's newest desktop versions (canary), and whether
[WaveyCord](https://github.com/WaveyCord/WaveyCord) works on them. A workflow looks for
new ones every three hours, tests them without running Discord, and opens an issue
when something breaks. Nothing of Discord itself is kept here.

WaveyCord reads which plugins are broken on a version from
`<platform>/<arch>/<version>/broken-plugins.json`, like
`linux/x64/2.0.102246/broken-plugins.json`. A plugin that passes the test but does not
work goes in `reported.json`, as `{"2.0.102246": {"Translate": "why"}}`, or under
`*` for all versions. WaveyCord then keeps it off, and says so.

| Platform | Newest version | WaveyCord |
| --- | --- | --- |
| linux-x64 | 2.0.102247 | [Works](linux-x64/2.0.102247.md) |
| osx-x64 | 2.0.102247 | not supported on this platform yet |
| osx-arm64 | 2.0.102247 | not supported on this platform yet |
| win-x64 | 2.0.102247 | not supported on this platform yet |
| win-arm64 | 2.0.102247 | not supported on this platform yet |

Older versions, tested again every day that WaveyCord changed:

- linux-x64 2.0.102220: [Works](linux-x64/2.0.102220.md)
- linux-x64 2.0.102243: [Works](linux-x64/2.0.102243.md)
- linux-x64 2.0.102244: [Works](linux-x64/2.0.102244.md)
- linux-x64 2.0.102247: [Works](linux-x64/2.0.102247.md)
