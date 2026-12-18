# Changelog for PSConfEU

The format is based on and uses the types of changes according to [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- `Get-PSConfEUSession` gets every session, including those without a time yet. It filters by title, speaker, room, date and free-text search.
- `Get-PSConfEUSpeaker` and `Get-PSConfEURoom`.
- `Clear-PSConfEUCache`. Data from Sessionize is kept in memory for five minutes; `-NoCache` and `-CacheDurationMinutes` control this.
- Sessions and speakers have the Sessionize categories and questions as properties, for example `SessionFormat` and `Technologies`.
- Speakers can be piped to `Get-PSConfEUSession`, and sessions to `Get-PSConfEUSpeaker`.
- Table views for sessions, speakers and rooms.
- Tab completion for speaker names, room names, session titles and schedule dates.
- `-EventId` reads another Sessionize event.
- `about_PSConfEU` help topic.

### Changed

- The module reads the PSConfEU 2027 event.
- BREAKING: `Get-PSConfEUSchedule` returns one object for each session instead of one row for each time slot with a column for each room. `PesterCheck.ps1` has been updated for this.
- BREAKING: `Get-PSConfEUSchedule` returns objects by default instead of creating an Excel file. Use `-Output Excel` for a workbook.
- BREAKING: the Excel export is one worksheet with a row for each session. The worksheet for each day with a column for each room, and its colours, are gone.
- `-Output Csv`, `Html` and `Excel` return the file instead of a sentence with its path.
- `-Search` also looks in descriptions and categories.

### Fixed

- Session dates no longer depend on the culture of the computer.
- `-FileDirectory` works on Linux and macOS, where the default was empty.
## [1.1.1-preview0001] - 2022-12-29

### Added

- For new features.

### Changed

- For changes in existing functionality.

### Deprecated

- For soon-to-be removed features.

### Removed

- For now removed features.

### Fixed

- For any bug fix.

### Security

- In case of vulnerabilities.

