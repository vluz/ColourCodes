# Colour Codes

A highlight plugin for [KOReader](https://github.com/koreader/koreader), made for colour e-ink readers such as the Kobo Clara Colour.

KOReader can highlight in nine colours. Colour Codes gives each colour a meaning, gathers the highlights from all your books in one place, and shows a few again each day so that you remember them.

![The board, the colour key and a daily review](screenshots/overview.png)

## Features

| Feature | Description |
| --- | --- |
| A meaning for each colour | Yellow can mean "Quote", red "Disagree", green "Look up", blue "New word". These are only starting points: rename any colour on the **Colour key** screen. |
| Every highlight in one place | Highlights from every book in the reading history, newest first. Each card shows the quote, your note, its meaning, the book and the page. |
| Filters | Tap a colour to see only that colour across all books, or pick one book from the menu. Opened from inside a book, it starts with that book's highlights. |
| A short daily review | A few highlights a day, five by default. The three review buttons are described below. |
| Open in book | Jump from a highlight to its place in the book. EPUB and PDF both work. |
| Export | Save what is on screen as a Markdown file, grouped by meaning, then by book, with chapter, page and notes. |
| Night mode | KOReader's night mode does not invert the highlight colours. |

In the daily review, each highlight has three buttons:

| Button | Effect |
| --- | --- |
| **Again** | Brings the highlight back tomorrow. |
| **Keep** | Brings it back after a longer gap each time: 3, 7, 16, 35, then 90 days. |
| **Retire** | Stops it coming back. |

| | |
| --- | --- |
| ![Yellow highlights with their meaning](screenshots/board-yellow-renamed.png) | ![One highlight](screenshots/detail.png) |
| ![Board](screenshots/board.png) | ![Night mode](screenshots/board-night.png) |

## Install

1. Download this repository as a zip file and unpack it.

2. Connect the reader to a computer over USB.

3. Copy the `colourcodes.koplugin` folder into KOReader's `plugins` folder. On a Kobo this is `.adds/koreader/plugins/`.

4. Eject the reader, then restart KOReader.

## Use

Highlight in a book as usual and pick a colour for each highlight. Then open the **Tools** menu (the wrench icon) and tap **Colour Codes**. To open it with a gesture, add it in **Gesture manager**.

The default colours and their starting meanings:

| Colour | Meaning |
| --- | --- |
| Red | Disagree |
| Orange | Important |
| Yellow | Quote |
| Green | Look up |
| Olive | Example |
| Cyan | Question |
| Blue | New word |
| Purple | Idea |
| Grey | Unsorted |

The menu sets the daily review goal (3, 5, 10 or 20), picks a book and exports. Exports go to a `Highlights` folder at the top of the reader's storage, one file per export, named with the date and time.

Colour Codes only reads your books' highlights. It never changes them: renaming a meaning does not recolour anything in the book.

## Files and settings

Meanings, review dates and the daily goal are kept in KOReader's own folder (`.adds/koreader` on a Kobo), in `settings/colourcodes.lua`.

## Known limits

- Books are found through KOReader's reading history. Highlights in a book removed from the history are not shown.
- Bookmarks without a highlight are left out.

## Status

Version 0.1. Tested on a Kobo Clara Colour with KOReader v2026.07.1.

## Licence

[CC0 1.0](LICENSE). The plugin is dedicated to the public domain. The UI kit in `colourcodes.koplugin/cckit` is part of the same work and carries the same licence.
