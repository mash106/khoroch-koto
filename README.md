<img src="docs/icon.png" width="96" alt="Khoroch Koto icon: a taka sign standing in water">

# Khoroch Koto (খরচ কত)

An expense tracker for Bangladesh where you type one line instead of filling in a form.

```
rickshaw 60, lunch 150, রিচার্জ ৫০
```

That line becomes three entries: Transport ৳60, Food ৳150 and Mobile/Internet ৳50. It understands Bangla, English and Banglish, works offline, and needs no account.

| Today | Adding | Report | Light mode |
|---|---|---|---|
| ![Today page](docs/screenshots/today.png) | ![Preview while typing](docs/screenshots/adding.png) | ![Monthly report](docs/screenshots/report.png) | ![Today page in light mode](docs/screenshots/light.png) |

## Download

Get the APK from the [latest release](https://github.com/mash106/khoroch-koto/releases/latest) and open it on your Android phone. Your phone may ask you to allow installs from your browser or file app.

## Features

- **Quick add** with a preview before anything is saved
- **Categories that learn.** Pick a category for a new word once and the app remembers it
- **A monthly budget drawn as a pond.** The water goes down as you spend, and the app tells you how much is left per day
- **Income and balance**, carried over from month to month
- **Monthly report** with spending by day and by category, compared with last month
- **History and search** by name or category
- **Daily reminder** that only appears if nothing was written that day
- **Backup and restore** in a single file that you keep

## What you can type

| You type | You get |
|---|---|
| `cha 10, bus 30` | Two expenses |
| `rickshaw 60 lunch 150` | Two expenses, no comma needed |
| `চা ২০` | Food, ৳20 |
| `yesterday bazar 1,500` | Food, ৳1,500, dated yesterday |
| `2 cha 40` | One entry of ৳40, not ৳2 |
| `chal 5 kg 400` | One entry of ৳400 |
| `salary 15000` | Income |
| `ma 5000 income` | Income from family |

## How it works

The quick add parser is plain Dart with no AI and no internet:

1. **Clean:** turn Bangla digits into English ones and remove signs such as ৳, tk and /-
2. **Split:** find where one entry ends and the next begins, and tell quantities from amounts
3. **Date:** look for words such as yesterday, gotokal or গতকাল
4. **Category:** check the words you taught it, then a built-in word list

```
lib/
  parser/    turns typed text into entries
  data/      SQLite database, backup and restore
  ui/        pages, theme and the pond drawing
  reminder.dart
  app_state.dart
test/        parser, database, reminder and formatting tests
```

Built with Flutter, SQLite (sqflite) and Provider. The pond and the charts are drawn with Flutter's own canvas, without a chart library.

## Run it

You need Flutter and an Android phone or emulator.

```
git clone https://github.com/mash106/khoroch-koto.git
cd khoroch-koto
flutter pub get
flutter run
```

Run the tests with `flutter test`.

To try the app with sample data, copy `docs/demo-backup.json` to your phone, then choose Settings, Restore a backup. This replaces anything already in the app.

## Privacy

Your entries stay on your phone. The app has no server, no account, no ads and no tracking. A backup file goes only where you choose to save it.

## Credits

The font is [Hind Siliguri](https://github.com/google/fonts/tree/main/ofl/hindsiliguri) by Indian Type Foundry, under the SIL Open Font License.
