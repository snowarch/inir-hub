# Music Speed

Slow your music down or speed it up, from 50 to 150 percent, while it plays. It works like turning a record: tempo and pitch move together, so there is no warble. That is the sound of "slowed" and "sped up" edits, for any song you have.

It changes the app the current player belongs to, such as Spotify or a browser. Every app keeps its own speed, and gets it back the next time it plays.

## Where it shows

| Family | Where |
| --- | --- |
| Material | A card on the desktop |
| iRiS desktop | The same card in the iRiS or the Prism style; pick one in the widget's settings |
| iRiS Island | A slider on the Island's Desktop page |

Add the card by editing the desktop and picking Music Speed. For the Island, turn it on in iRiS Settings › Island › Desktop page › Your modules.

## Using it

- Drag the slider, or scroll on it: the music follows as you move. It catches at 100 percent.
- The round arrow on the card, or a tap on the Island's percentage, goes back to normal speed.
- **Medium** shows the speed, the song and the app. **Small** shows the speed only.

## Popular speeds

Turn on **Match the popular version's speed** in the widget's settings, and every song gets the speed people know it at:

- Below 100 percent, the speed of its most viewed slowed version on YouTube.
- Above 100 percent, the speed of its most viewed sped up version.
- At 100 percent nothing changes and nothing is looked up.

The speed is worked out from the two lengths, so a version with a long intro can be a little off. If none is found, the speed stays as it was. A song that is already a slowed or sped up version plays as it is.

It is off by default. While it is on, the song's title and artist are sent to YouTube through `yt-dlp`, which has to be installed.

## Good to know

- The speed belongs to the app, so every tab of a browser shares it, a call in another tab too.
- The player still counts the song at normal speed, so its progress bar and synced lyrics can drift while the speed is changed.
- A live stream can't stay ahead of itself: speeding one up makes it stop to load.
- Removing the widget puts every app back to normal speed.

It needs PipeWire and its `pw-cli` command, which most desktops already have (Debian and Ubuntu: `pipewire-bin`). It uses no internet unless popular speeds are on.
