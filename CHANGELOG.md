# Changelog

All notable changes to viewnest are written here. The format is based on
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-26

### Added

- Pages with addresses: `ViewAddPage`, `ViewPage`, `ViewParam`, `ViewPath`, `ViewQuery`, `ViewGo`, `ViewNav`, `ViewCrumbs`.
- Values of one visitor: `ViewSet`, `ViewGet`, `ViewVisitor`.
- Widgets: `ViewNumber`, `ViewSwitch`, `ViewMulti` (with `ViewPicked`), `ViewTags`, `ViewRating`, `ViewRange` (with `ViewLow`, `ViewHigh`), `ViewTree`, `ViewTabs`, `ViewPager`, `ViewConfirm`, `ViewKey`, `ViewChat`.
- `ViewTable` takes options: a table that sorts, searches, turns pages, is edited and has buttons. `ViewTableAction`, `ViewTableRow` and `ViewTableColumn` say what was done.
- Forms, whose values come together: `ViewForm`, `ViewSubmit`.
- About the next widget: `ViewHint`, `ViewError`, `ViewPlaceholder`, `ViewSuggest`, `ViewRequired`, `ViewDisable`.
- Files: `ViewUpload`, `ViewFileName`, `ViewFileData`, `ViewFileType`, `ViewDownload`.
- Charts: `ViewChartData`, `ViewChart` (`line`, `area`, `bar`, `pie`).
- To show: `ViewBadge`, `ViewMetric`, `ViewSteps`, `ViewAvatar`, `ViewCode`, `ViewMarkdown`, `ViewCopy`, `ViewSpinner`, `ViewSkeleton`, `ViewImage`, `ViewVideo`, `ViewAudio`, `ViewDataUrl`.
- Layout: `ViewGrid`, `ViewDetails`, `ViewSidebar`, `ViewModal`.
- The look and elements of your own: `ViewColor`, `ViewLanguage` (`en`, `th`), `ViewCss`, `ViewScript`, `ViewEvent`, `ViewEventValue`.
- Module `viewnest_frames`: `ViewFrame`, `ViewChartFrame` and `ViewPlot` for frames of dataframe.
- Module `viewnest_codes`: `ViewQr` and `ViewBarcode` with codemark. Module `viewnest_extra` is both.
- Examples `dashboard` and `controls`.

### Changed

- An open page is sent only the bytes that changed, and nothing when nothing did. It was sent the whole page.
- New HTML does not replace the page: what is the same stays, with its scroll, its open parts and a video that plays.
- Less CPU time for lists, long tables and many open tabs.
- A view that nobody uses sleeps longer: after 10 quiet seconds the next request can wait up to 0.01 s.

### Upgrading

- Programs written for 0.3 compile as they are, unless they have a SUB, FUNCTION or variable with one of the new names above: rename it.
- A program of your own that connects to `/_vn/ws` gets the same text messages as before.
- `qbit` installs dataframe and codemark together with viewnest. They are compiled only into programs that import `viewnest_frames`, `viewnest_codes` or `viewnest_extra`.

## [0.3.0] - 2026-12-23

### Changed

- An event from another web site is refused (`403`): a proxy in front has to pass the `Host` on.
- `ViewUpdate` draws at most about 30 times a second.
- Needs QBNex 2.6.2.

### Fixed

- A choice that is not there is ignored.
- Rows above 32,767 are shown but cannot be chosen.

## [0.2.0] - 2026-12-14

### Added

- `ViewUpdate` and `ViewPages`.

### Changed

- The page and the program talk over a WebSocket (webnest 0.2), and every open page shows a change at once.
- `ViewRefresh` is sent by the program.
- The page connects again when the socket drops, and falls back to `POST /_vn/event` without one.

## [0.1.0] - 2026-12-14

The first release.
