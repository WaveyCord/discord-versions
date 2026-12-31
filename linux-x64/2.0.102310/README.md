# Discord 2.0.102310 on linux-x64

Broken

Tested with WaveyCord/WaveyCord@00c7a5a1b136ac300754ffcc6e96048394f45e98, without running Discord.

| Part of Discord | Works | Plugins that need it |
| --- | --- | --- |
| Discord's elements | yes | every plugin |
| The settings page | yes | every plugin |
| Drop-down lists | yes | every plugin |
| Discord's icons | yes | every plugin |
| Our own icons | yes | every plugin |
| Messages | yes | every plugin |
| Images and embeds | yes | every plugin |
| Hiding stickers | yes | HideMedia, MessageLogger |
| Gray images | yes | MessageLogger |
| Icons after names | **no**, what skips the name line of most messages not found | PlatformIndicators |
| Names of icons when hovering | yes | PlatformIndicators |
| Icons as large as the zoom | yes | PlatformIndicators |
| Badges in profiles | yes | PlatformIndicators |
| Server list buttons | **no**, what draws the server list not found | ReadAllNotificationsButton |
| The current user | yes | MessageLogger, PlatformIndicators |
| The client of an account | yes | MessageLogger, PlatformIndicators, ReadAllNotificationsButton |
| Chat bar buttons | yes | Translate |
| Context menus | yes | HideMedia, MessageLogger, Translate |
| Modals | yes | every plugin |
| Escape in modals | yes | every plugin |
| HTTP requests | yes | every plugin |
| Theme colors | yes | MessageLogger |
| Earlier texts of messages | yes | MessageLogger |
| Gateway events | yes | MessageLogger, NoBlockedMessages, PlatformIndicators, ReadAllNotificationsButton |
| Notices over the window | **no**, the notice of the last call is made another way |  |
| Link warnings | yes | AlwaysTrust |
| The warning about experiments | **no**, would crash: 0x1183459e takes 11 arguments off the stack, not 9 | CoreUtils |
| Developer tools | yes | DevTools |
| Recording requests | yes | DevTools |
| Recording bodies | yes | DevTools |
| Whole addresses of requests | yes | DevTools |
| The layout of requests | yes | DevTools |
| The columns of requests | yes | DevTools |
| Requests that are noise | yes | DevTools |
| The size of the tools for requests | **no**, how large the search is not found | DevTools |
| Requests as they are | yes | DevTools |
| The details of requests as they are | yes | DevTools |
| Copying text | yes | DevTools |
| The page of elements | yes | DevTools |
| Marking an element | yes | DevTools |
| Picking an element | yes | DevTools |
| Panes that scroll | yes | DevTools |
| The page of requests first | yes | DevTools |
| The tools' own window | yes | DevTools |
| Crowns of owners | yes | ForceOwnerCrown |
| Hiding emojis | yes | HideMedia |
| Keeping deleted messages | yes | MessageLogger |
| Collapsed messages | **no**, what tells the group of a message not found | MessageLogger |
| Badges of muted servers | yes | MutedServersActivityBadge |
| Blocked message toggles | yes | NoBlockedMessages |
| Blocked messages | **no**, where held chat items group collapsed messages not found | NoBlockedMessages |
| Incoming blocked messages | **no**, what checks whether a user is blocked not found | NoBlockedMessages |
| Links pasted over text | yes | NoMaskedUrlPaste |
| Typing dots | **no**, how far an animation is not found | NoTypingAnimation |
| Phones in any color | **no**, the status in a list not found | PlatformIndicators |
| Marking servers as read | yes | ReadAllNotificationsButton |
