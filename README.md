# Discord versions

Does [WaveyCord](https://github.com/WaveyCord/WaveyCord) work on the newest Discord Canary?

| Platform | Newest version | WaveyCord |
| --- | --- | --- |
| Linux | [2.0.102367](linux-x64/2.0.102367) | ✅ Works |
| macOS (Intel) | 2.0.102367 | Not supported yet |
| macOS (Apple silicon) | 2.0.102367 | Not supported yet |
| Windows | 2.0.102367 | Not supported yet |
| Windows (ARM) | 2.0.102367 | Not supported yet |

## Older versions on Linux

| Version | WaveyCord |
| --- | --- |
| [2.0.102365](linux-x64/2.0.102365) | ✅ Works |
| [2.0.102362](linux-x64/2.0.102362) | ✅ Works |
| [2.0.102350](linux-x64/2.0.102350) | ⚠️ 7 of 15 plugins broken |
| [2.0.102348](linux-x64/2.0.102348) | ⚠️ 7 of 15 plugins broken |
| [2.0.102345](linux-x64/2.0.102345) | ⚠️ 7 of 15 plugins broken |
| [2.0.102337](linux-x64/2.0.102337) | ⚠️ 7 of 15 plugins broken |
| [2.0.102310](linux-x64/2.0.102310) | ⚠️ 7 of 15 plugins broken |
| [2.0.102308](linux-x64/2.0.102308) | ⚠️ 7 of 15 plugins broken |
| [2.0.102306](linux-x64/2.0.102306) | ⚠️ 7 of 15 plugins broken |
| [2.0.102298](linux-x64/2.0.102298) | ⚠️ 7 of 15 plugins broken |
| [2.0.102295](linux-x64/2.0.102295) | ⚠️ 7 of 15 plugins broken |
| [2.0.102292](linux-x64/2.0.102292) | ⚠️ 7 of 15 plugins broken |
| [2.0.102290](linux-x64/2.0.102290) | ⚠️ 6 of 15 plugins broken |
| [2.0.102281](linux-x64/2.0.102281) | ⚠️ 5 of 15 plugins broken |
| [2.0.102278](linux-x64/2.0.102278) | ⚠️ 3 of 15 plugins broken |
| [2.0.102275](linux-x64/2.0.102275) | ⚠️ 2 of 15 plugins broken |
| [2.0.102273](linux-x64/2.0.102273) | ⚠️ 2 of 15 plugins broken |
| [2.0.102271](linux-x64/2.0.102271) | ✅ Works |
| [2.0.102264](linux-x64/2.0.102264) | ✅ Works |
| [2.0.102260](linux-x64/2.0.102260) | ✅ Works |
| [2.0.102259](linux-x64/2.0.102259) | ✅ Works |
| [2.0.102250](linux-x64/2.0.102250) | ❌ Broken |
| [2.0.102247](linux-x64/2.0.102247) | ✅ Works |
| [2.0.102244](linux-x64/2.0.102244) | ✅ Works |
| [2.0.102243](linux-x64/2.0.102243) | ✅ Works |
| [2.0.102241](linux-x64/2.0.102241) | ✅ Works |
| [2.0.102230](linux-x64/2.0.102230) | ✅ Works |
| [2.0.102228](linux-x64/2.0.102228) | ✅ Works |
| [2.0.102227](linux-x64/2.0.102227) | ✅ Works |
| [2.0.102220](linux-x64/2.0.102220) | ✅ Works |

## Report a broken plugin

The test only sees whether plugins fit a version, not whether they do their job. If one
does not, add it to [reported.json](reported.json):

```json
{
  "2.0.102247": { "Translate": "Translations never arrive" }
}
```

Use `"*"` in place of the version for all of them. WaveyCord then keeps the plugin off, and
tells people why.

## How it works

- Every three hours, a workflow looks for new versions and tests them, without starting
  Discord. Discord itself is not kept here.
- Click a version to see its test. `broken-plugins.json` next to it is what WaveyCord reads.
- When something breaks, an issue is opened, and a Discord channel is told.
