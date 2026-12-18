# PSConfEU

PowerShell commands for exploring the PSConfEU 2027 sessions, speakers, rooms and schedule from Sessionize. They return objects that work with the pipeline, and can export the schedule to JSON, CSV, HTML or Excel. The module runs on Windows PowerShell 5.1 and PowerShell 7.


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

## Sessions, speakers and rooms

The commands read PSConfEU 2027 from Sessionize by default and return objects, so they work with the rest of PowerShell.

```powershell
# Every session, whether or not it has a time yet
Get-PSConfEUSession

# Find sessions. Title, Speaker and Room accept wildcards; Search looks everywhere
Get-PSConfEUSession -Speaker '*Smith*'
Get-PSConfEUSession -Title '*PowerShell*' -Room 'Main*'
Get-PSConfEUSession -Search Pester

# Speakers and rooms
Get-PSConfEUSpeaker -Name '*Smith*' | Format-List FullName, TagLine, Bio, Sessions
Get-PSConfEURoom

# The commands work together in the pipeline
Get-PSConfEUSpeaker -Name '*Smith*' | Get-PSConfEUSession
Get-PSConfEUSession -Search Pester | Get-PSConfEUSpeaker
```

A session has `Title`, `Description`, `Speakers`, `SpeakerNames`, `Room`, `StartsAt`, `EndsAt`, `Date`, `Day`, `StartTime`, `EndTime`, `Duration` and `Status`. The categories and questions that the organisers defined in Sessionize are added as properties named after their titles. For 2027 these are `SessionFormat`, `PowerShellAudience`, `Technologies`, `TechnologyAudience` and `OneLiner`.

```powershell
Get-PSConfEUSession | Where-Object Technologies -contains 'Azure'
Get-PSConfEUSession | Group-Object { $_.SessionFormat } -NoElement
```

## Tab completion

Speaker names, room names, session titles and schedule dates complete with <kbd>Tab</kbd>, from any part of the value. The first completion in a session asks Sessionize for the data; after that it comes from the cache.

```powershell
Get-PSConfEUSession -Speaker smi<Tab>
Get-PSConfEUSession -Title pester<Tab>
Get-PSConfEUSchedule -Date <Ctrl+Space>
```

## The schedule

`Get-PSConfEUSchedule` returns only the sessions that have a time, in running order. Until the schedule is published it returns nothing and writes a warning. It takes the same filters as `Get-PSConfEUSession`, and `-Date` for one day.

```powershell
Get-PSConfEUSchedule -Date 2027-06-08 | Format-Table StartTime, EndTime, Room, SpeakerNames, Title
```

`-Output` chooses what you get back:

| Output | Result |
| --- | --- |
| `Object` (default) | Session objects |
| `Json` | A JSON string |
| `Csv`, `Html`, `Excel` | A file, which is returned as a `FileInfo` |
| `Raw` | The data exactly as Sessionize sent it, without filtering |

Files are saved in the temporary directory of the current user. Use `-FileDirectory` to choose another directory and `-Show` to open the file. Excel needs the [ImportExcel](https://www.powershellgallery.com/packages/ImportExcel) module.

```powershell
Get-PSConfEUSchedule -Output Csv -FileDirectory ./agenda
Get-PSConfEUSchedule -Output Excel -Show
```

## Caching

All commands share one request to Sessionize, and its result is kept in memory for five minutes. Use `-NoCache` to request the data again now, `-CacheDurationMinutes` to change the time, and `Clear-PSConfEUCache` to empty the cache.

## More help

`Get-Help about_PSConfEU`
