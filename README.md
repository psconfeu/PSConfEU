# PSConfEU

PowerShell tools for exploring the PSConfEU 2027 programme from Sessionize. Commands return rich objects that work naturally with the PowerShell pipeline, with built-in filtering, short-lived response caching, and export to CSV, HTML, JSON, or Excel.


[![.github/workflows/main.yml](https://github.com/PSConfEU/PSConfEU/actions/workflows/main.yml/badge.svg?branch=main)](https://github.com/PSConfEU/PSConfEU/actions/workflows/main.yml) 
[![GitHub release badge](https://badgen.net/github/release/PSConfEU/PSConfEU/stable)](https://github.com/PSConfEU/PSConfEU/releases/latest)
[![PowerShell Gallery](https://img.shields.io/powershellgallery/v/PSConfEU?label=PSConfEU)](https://www.powershellgallery.com/packages/PSConfEU/)  
[![GitHub license badge](https://badgen.net/github/license/PSConfEU/PSConfEU)](https://github.com/PSConfEU/PSConfEU/blob/43423437f831e2844452d482a50864f224f12534/LICENSE)  
[![GitHub releases badge](https://badgen.net/github/releases/PSConfEU/PSConfEU)](https://github.com/PSConfEU/PSConfEU/releases)  
![Ubuntu Linux](https://badgen.net/badge/icon/Ubuntu?icon=terminal&label)[![Linux Tests](https://gist.githubusercontent.com/SQLDBAWithABeard/b1fc4cba1712da56f2673c147f5787f2/raw/linux-badge.svg)](https://github.com/SQLDBAWithABeard/PSConfEU/actions/)  
![macOS](https://badgen.net/badge/icon/macOS?icon=apple&label)[![MacOs Tests](https://gist.githubusercontent.com/SQLDBAWithABeard/b1fc4cba1712da56f2673c147f5787f2/raw/macos-badge.svg)](https://github.com/SQLDBAWithABeard/PSConfEU/actions/)  
![Windows badge](https://badgen.net/badge/icon/windows?icon=windows&label)[![Windows pwsh Tests](https://gist.githubusercontent.com/SQLDBAWithABeard/b1fc4cba1712da56f2673c147f5787f2/raw/winps7-badge.svg)](https://github.com/SQLDBAWithABeard/PSConfEU/actions/)  
 ![Windows badge](https://badgen.net/badge/icon/windows?icon=windows&label)[![Windows PowerShell 5.1 Tests](https://gist.githubusercontent.com/SQLDBAWithABeard/b1fc4cba1712da56f2673c147f5787f2/raw/winps51-badge.svg)](https://github.com/SQLDBAWithABeard/PSConfEU/actions/)  
  


# Usage

The PowerShell module follows normal good procedures 
## Installation

To install the module from the PowerShell Gallery

`Install-Module PSConfEU`

## What Commands?

To identify the commands for the module

`Get-Command -Module PSConfEU`

## Using Commands

To use the commands use the embedded PowerShell help

`Get-Help Get-PSConfEUSchedule`

or

`Get-Help Get-PSConfEUSchedule -Full `

## Schedule and session commands

The commands use the PSConfEU 2027 Sessionize event by default. Schedule and session commands return normalized session objects with `StartsAt`, `EndsAt`, `Date`, `Day`, `Room`, `Speakers`, and `SpeakerNames` properties.

```powershell
# Browse sessions in the pipeline
Get-PSConfEUSession | Sort-Object StartsAt |
    Format-Table Day, StartTime, EndTime, Room, SpeakerNames, Title

# Find sessions by speaker, title, room, or date (wildcards are supported)
Get-PSConfEUSession -Speaker '*Smith*'
Get-PSConfEUSession -Title '*PowerShell*' -Room '*Main*'
Get-PSConfEUSession -Date '2027-06-08'

# Search across title, speakers, and room
Get-PSConfEUSchedule -Search '*automation*'

# Retrieve event directory data
Get-PSConfEUSpeaker
Get-PSConfEURoom
```

`Get-PSConfEUSchedule` also supports `-Output Raw` for the unmodified Sessionize response and `-Output Json`, `Csv`, `Html`, or `Excel` for exports. File exports are saved to the system temporary directory by default; use `-FileDirectory` to choose another folder and `-Show` to open the result. Excel export requires the optional [ImportExcel](https://www.powershellgallery.com/packages/ImportExcel) module.

Sessionize responses are cached in memory for five minutes. Use `-CacheDurationMinutes 0` or `-NoCache` to always fetch fresh data, and `Clear-PSConfEUCache` to clear the cache explicitly.

```powershell
Get-PSConfEUSchedule -Output Csv -FileDirectory ./agenda
Get-PSConfEUSchedule -Output Excel -Show
Get-PSConfEUSchedule -Output Json
Clear-PSConfEUCache
```
