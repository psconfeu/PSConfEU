BeforeAll {
    # The Sampler build puts the built module on PSModulePath, and that is the copy code
    # coverage is measured on. Without a build, fall back to the source directory.
    $repositoryRoot = Split-Path -Path $PSScriptRoot -Parent
    $builtModule = Get-ChildItem -Path (Join-Path $repositoryRoot 'output') -Filter 'PSConfEU.psd1' -Recurse -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -notmatch 'RequiredModules' } |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1
    $manifest = if ($builtModule) { $builtModule.FullName } else { Join-Path $repositoryRoot 'source/PSConfEU.psd1' }
    Get-Module -Name PSConfEU | Remove-Module -Force
    Import-Module $manifest -Force

    # The same shape as https://sessionize.com/api/v2/<event>/view/All. It goes through
    # ConvertFrom-Json exactly as Invoke-RestMethod would do it, because PowerShell 7 turns
    # the timestamps into DateTime values and Windows PowerShell leaves them as strings.
    $script:SessionizeJson = @'
{
  "sessions": [
    {
      "id": "1002", "title": "Pester for the win", "description": "Testing all the things",
      "startsAt": "2027-06-08T11:00:00", "endsAt": "2027-06-08T11:45:00",
      "isServiceSession": false, "isPlenumSession": false,
      "speakers": ["speaker-2"], "categoryItems": [11, 21, 22],
      "questionAnswers": [{ "questionId": 1, "answerValue": "Test it" }],
      "roomId": 12, "liveUrl": null, "recordingUrl": null, "status": "Accepted"
    },
    {
      "id": "1001", "title": "PowerShell at scale", "description": "A practical session",
      "startsAt": "2027-06-08T09:00:00", "endsAt": "2027-06-08T09:45:00",
      "isServiceSession": false, "isPlenumSession": false,
      "speakers": ["speaker-1", "speaker-2"], "categoryItems": [10, 20],
      "questionAnswers": [],
      "roomId": 12, "liveUrl": null, "recordingUrl": null, "status": "Accepted"
    },
    {
      "id": "a1b2", "title": "Lunch", "description": null,
      "startsAt": "2027-06-09T12:00:00", "endsAt": "2027-06-09T13:00:00",
      "isServiceSession": true, "isPlenumSession": true,
      "speakers": [], "categoryItems": [], "questionAnswers": [],
      "roomId": 13, "liveUrl": null, "recordingUrl": null, "status": null
    },
    {
      "id": "1003", "title": "Not on the schedule yet", "description": "Waiting for a slot",
      "startsAt": null, "endsAt": null,
      "isServiceSession": false, "isPlenumSession": false,
      "speakers": ["speaker-1"], "categoryItems": [10],
      "questionAnswers": [],
      "roomId": null, "liveUrl": null, "recordingUrl": null, "status": "Nominated"
    }
  ],
  "speakers": [
    {
      "id": "speaker-2", "firstName": "Grace", "lastName": "Hopper", "fullName": "Grace Hopper",
      "bio": "Compiler pioneer", "tagLine": "Rear admiral", "profilePicture": null, "isTopSpeaker": true,
      "links": [{ "title": "Blog", "url": "https://example.org", "linkType": "Blog" }],
      "sessions": [1001, 1002], "categoryItems": [],
      "questionAnswers": [{ "questionId": 2, "answerValue": "COBOL" }]
    },
    {
      "id": "speaker-1", "firstName": "Ada", "lastName": "Lovelace", "fullName": "Ada Lovelace",
      "bio": "First programmer", "tagLine": "Analyst", "profilePicture": null, "isTopSpeaker": false,
      "links": [], "sessions": [1001, 1003], "categoryItems": [], "questionAnswers": []
    }
  ],
  "questions": [
    { "id": 1, "question": "One Liner", "questionType": "Short_Text", "sort": 1 },
    { "id": 2, "question": "PowerShell Modules you published", "questionType": "Long_Text", "sort": 2 }
  ],
  "categories": [
    { "id": 1, "title": "Session format", "type": "session", "sort": 1,
      "items": [{ "id": 10, "name": "45min Classic Session", "sort": 1 }, { "id": 11, "name": "90min Deep Dive", "sort": 2 }] },
    { "id": 2, "title": "Technologies", "type": "session", "sort": 2,
      "items": [{ "id": 20, "name": "Azure", "sort": 1 }, { "id": 21, "name": "Pester", "sort": 2 }, { "id": 22, "name": "Git/CI", "sort": 3 }] }
  ],
  "rooms": [
    { "id": 13, "name": "Side Room", "sort": 2 },
    { "id": 12, "name": "Main Hall", "sort": 1 }
  ]
}
'@
}

Describe 'PSConfEU module' {
    It 'exports exactly the documented commands' {
        (Get-Command -Module PSConfEU).Name | Sort-Object | Should -Be @(
            'Clear-PSConfEUCache', 'Get-PSConfEUHallwayTrack', 'Get-PSConfEURoom', 'Get-PSConfEUSchedule', 'Get-PSConfEUSession', 'Get-PSConfEUSpeaker'
        )
    }

    It 'has a valid manifest that supports Windows PowerShell and PowerShell' {
        $module = Get-Module -Name PSConfEU
        $manifest = Test-ModuleManifest -Path (Join-Path $module.ModuleBase 'PSConfEU.psd1')
        $manifest.CompatiblePSEditions | Should -Contain 'Desktop'
        $manifest.CompatiblePSEditions | Should -Contain 'Core'
    }
}

Describe 'PSConfEU Sessionize commands' {
    BeforeEach {
        Clear-PSConfEUCache
        Mock -ModuleName PSConfEU Invoke-RestMethod { $script:SessionizeJson | ConvertFrom-Json }
    }

    Context 'Get-PSConfEUSession' {
        It 'returns every session, scheduled first in running order and then unscheduled' {
            $result = Get-PSConfEUSession

            $result.Title | Should -Be 'PowerShell at scale', 'Pester for the win', 'Lunch', 'Not on the schedule yet'
            $result[0].PSObject.TypeNames | Should -Contain 'PSConfEU.Session'
        }

        It 'resolves room, speaker, category and question IDs to names' {
            $result = Get-PSConfEUSession -Title 'Pester for the win' 6>$null

            $result.Room | Should -Be 'Main Hall'
            $result.Speakers | Should -Be 'Grace Hopper'
            $result.SessionFormat | Should -Be '90min Deep Dive'
            $result.Technologies | Should -Be 'Pester', 'Git/CI'
            $result.OneLiner | Should -Be 'Test it'
            $result.Status | Should -Be 'Accepted'
        }

        It 'gives every session the same properties' {
            $result = Get-PSConfEUSession
            $expected = $result[0].PSObject.Properties.Name -join ','

            $result | ForEach-Object { $_.PSObject.Properties.Name -join ',' | Should -Be $expected }
            $lunch = $result | Where-Object Title -EQ 'Lunch'
            $lunch.Technologies.GetType() | Should -Be ([string[]])
            $lunch.Technologies | Should -HaveCount 0
            $single = $result | Where-Object Title -EQ 'Not on the schedule yet'
            $single.SessionFormat.GetType() | Should -Be ([string[]])
        }

        It 'reads timestamps as day <Day> of June whatever the culture is (<Culture>)' -ForEach @(
            @{ Culture = 'en-GB'; Day = 8 }
            @{ Culture = 'en-US'; Day = 8 }
            @{ Culture = 'de-DE'; Day = 8 }
        ) {
            $previous = [cultureinfo]::CurrentCulture
            try {
                [cultureinfo]::CurrentCulture = [cultureinfo]::GetCultureInfo($Culture)
                $result = Get-PSConfEUSession -Title 'PowerShell at scale' -NoCache
            }
            finally {
                [cultureinfo]::CurrentCulture = $previous
            }

            $result.StartsAt | Should -BeOfType ([datetime])
            $result.StartsAt | Should -Be ([datetime]::new(2027, 6, $Day, 9, 0, 0))
            $result.Date | Should -Be '2027-06-08'
            $result.Day | Should -Be 'Tuesday'
            $result.StartTime | Should -Be '09:00'
            $result.EndTime | Should -Be '09:45'
            $result.Duration | Should -Be ([timespan]::FromMinutes(45))
        }

        It 'reads timestamps that are still ISO 8601 strings, as Windows PowerShell receives them' {
            InModuleScope PSConfEU {
                ConvertTo-PSConfEUDateTime -Value '2027-06-08T09:00:00' | Should -Be ([datetime]::new(2027, 6, 8, 9, 0, 0))
                ConvertTo-PSConfEUDateTime -Value $null | Should -BeNullOrEmpty
                ConvertTo-PSConfEUDateTime -Value '' | Should -BeNullOrEmpty
            }
        }

        It 'leaves the schedule properties of an unscheduled session empty' {
            $result = Get-PSConfEUSession -Title 'Not on the schedule yet'

            $result | Should -HaveCount 1
            $result.StartsAt | Should -BeNullOrEmpty
            $result.Day | Should -BeNullOrEmpty
            $result.Room | Should -BeNullOrEmpty
        }

        It 'filters by title with wildcards, ignoring case' {
            (Get-PSConfEUSession -Title '*powershell*').Title | Should -Be 'PowerShell at scale'
        }

        It 'matches a speaker by exact name on a session with several speakers' {
            (Get-PSConfEUSession -Speaker 'Ada Lovelace').Title | Should -Be 'PowerShell at scale', 'Not on the schedule yet'
        }

        It 'accepts several speakers without returning a shared session twice' {
            $result = Get-PSConfEUSession -Speaker 'Ada*', 'Grace*'

            $result | Should -HaveCount 3
        }

        It 'filters by room and by date together' {
            (Get-PSConfEUSession -Room 'Main*' -Date '2027-06-08').Title | Should -Be 'PowerShell at scale', 'Pester for the win'
            Get-PSConfEUSession -Room 'Main*' -Date '2027-06-09' | Should -BeNullOrEmpty
        }

        It 'accepts a DateTime for the date and ignores its time' {
            (Get-PSConfEUSession -Date ([datetime]::new(2027, 6, 9, 17, 30, 0))).Title | Should -Be 'Lunch'
        }

        It 'searches for plain text anywhere in <Field>' -ForEach @(
            @{ Field = 'the title'; Text = 'scale'; Expected = 'PowerShell at scale' }
            @{ Field = 'the description'; Text = 'all the things'; Expected = 'Pester for the win' }
            @{ Field = 'the room'; Text = 'side'; Expected = 'Lunch' }
            @{ Field = 'a category'; Text = 'azure'; Expected = 'PowerShell at scale' }
        ) {
            (Get-PSConfEUSession -Search $Text).Title | Should -Be $Expected
        }

        It 'searches with a wildcard pattern as given' {
            (Get-PSConfEUSession -Search 'Grace*').Title | Should -Be 'PowerShell at scale', 'Pester for the win'
            Get-PSConfEUSession -Search 'Hopper' | Should -HaveCount 2
            Get-PSConfEUSession -Search 'Hopper?' | Should -BeNullOrEmpty
        }

        It 'gets the sessions of speakers from the pipeline' {
            (Get-PSConfEUSpeaker -Name 'Grace Hopper' | Get-PSConfEUSession).Title |
                Should -Be 'PowerShell at scale', 'Pester for the win'
        }

        It 'returns nothing when the pipeline is empty' {
            Get-PSConfEUSpeaker -Name 'Nobody' | Get-PSConfEUSession | Should -BeNullOrEmpty
        }
    }

    Context 'Get-PSConfEUSchedule' {
        It 'returns only the sessions that have a time' {
            $result = Get-PSConfEUSchedule

            $result.Title | Should -Be 'PowerShell at scale', 'Pester for the win', 'Lunch'
        }

        It 'passes the filters on' {
            (Get-PSConfEUSchedule -Speaker '*Lovelace*' -Room 'Main*' -Date 2027-06-08 -Search scale).Title |
                Should -Be 'PowerShell at scale'
        }

        It 'warns when sessions match but none has a time yet' {
            $result = Get-PSConfEUSchedule -Title 'Not on the schedule yet' -WarningVariable warnings -WarningAction SilentlyContinue

            $result | Should -BeNullOrEmpty
            $warnings | Should -HaveCount 1
            $warnings[0] | Should -BeLike '*Get-PSConfEUSession*'
        }

        It 'does not warn when nothing matches at all' {
            $null = Get-PSConfEUSchedule -Title 'No such session' -WarningVariable warnings -WarningAction SilentlyContinue

            $warnings | Should -BeNullOrEmpty
        }

        It 'passes raw Sessionize data through' {
            $result = Get-PSConfEUSchedule -Output Raw

            $result.sessions | Should -HaveCount 4
            $result.sessions[0].id | Should -Be '1002'
        }

        It 'returns JSON as an array with ISO 8601 dates, even for one session' {
            $json = Get-PSConfEUSchedule -Title '*scale*' -Output Json

            $json | Should -BeOfType ([string])
            $json.TrimStart() | Should -Match '^\['
            $json | Should -Match '"StartsAt":\s*"2027-06-08T09:00:00"'
            $json | Should -Match '"Speakers":\s*\['
        }

        It 'exports to CSV with readable multi-value columns and returns the file' {
            $directory = Join-Path $TestDrive 'schedule'
            $result = Get-PSConfEUSchedule -Output Csv -FileDirectory $directory -WarningVariable warnings

            $warnings | Should -BeNullOrEmpty
            $result | Should -BeOfType ([System.IO.FileInfo])
            $result.Extension | Should -Be '.csv'
            Get-Content -LiteralPath $result.FullName -Raw | Should -Not -Match 'System\.(Object|String)\[\]'
            $rows = Import-Csv -LiteralPath $result.FullName
            $rows | Should -HaveCount 3
            $rows[0].Title | Should -Be 'PowerShell at scale'
            $rows[0].SpeakerNames | Should -Be 'Ada Lovelace, Grace Hopper'
            $rows[0].StartsAt | Should -Be '2027-06-08T09:00:00'
            $rows[1].Technologies | Should -Be 'Pester, Git/CI'
        }

        It 'exports to HTML' {
            $result = Get-PSConfEUSchedule -Output Html -FileDirectory $TestDrive

            $result.Extension | Should -Be '.html'
            $html = Get-Content -LiteralPath $result.FullName -Raw
            $html | Should -Match 'PowerShell at scale'
            $html | Should -Match 'Ada Lovelace, Grace Hopper'
        }

        It 'exports to Excel when ImportExcel can be loaded' -Skip:(-not (Get-Command -Name Export-Excel -ErrorAction Ignore)) {
            $result = Get-PSConfEUSchedule -Output Excel -FileDirectory $TestDrive

            $result.Extension | Should -Be '.xlsx'
            $rows = Import-Excel -Path $result.FullName -WorksheetName Schedule
            $rows | Should -HaveCount 3
            $rows[0].Title | Should -Be 'PowerShell at scale'
        }

        It 'explains how to get Excel output when ImportExcel is missing' {
            Mock -ModuleName PSConfEU Get-Command { } -ParameterFilter { $Name -eq 'Export-Excel' }

            { Get-PSConfEUSchedule -Output Excel -FileDirectory $TestDrive } | Should -Throw '*Install-Module ImportExcel*'
        }
    }

    Context 'Get-PSConfEUSpeaker' {
        It 'returns speakers sorted by name with their session titles' {
            $result = Get-PSConfEUSpeaker

            $result.FullName | Should -Be 'Ada Lovelace', 'Grace Hopper'
            $result[0].PSObject.TypeNames | Should -Contain 'PSConfEU.Speaker'
            $result[0].Sessions | Should -Be 'PowerShell at scale', 'Not on the schedule yet'
            $result[1].Links[0].url | Should -Be 'https://example.org'
        }

        It 'adds the answers to speaker questions, and not to session questions' {
            $result = Get-PSConfEUSpeaker

            $result[1].PowerShellModulesYouPublished | Should -Be 'COBOL'
            $result[0].PSObject.Properties.Name | Should -Contain 'PowerShellModulesYouPublished'
            $result[0].PSObject.Properties.Name | Should -Not -Contain 'OneLiner'
        }

        It 'filters by name with wildcards' {
            (Get-PSConfEUSpeaker -Name '*hopper').FullName | Should -Be 'Grace Hopper'
        }

        It 'gets the speakers of sessions from the pipeline once each' {
            (Get-PSConfEUSession -Room 'Main*' | Get-PSConfEUSpeaker).FullName | Should -Be 'Ada Lovelace', 'Grace Hopper'
        }
    }

    Context 'Get-PSConfEURoom' {
        It 'returns rooms in the order of the organisers' {
            $result = Get-PSConfEURoom

            $result.Name | Should -Be 'Main Hall', 'Side Room'
            $result[0].PSObject.TypeNames | Should -Contain 'PSConfEU.Room'
        }

        It 'filters by name with wildcards' {
            (Get-PSConfEURoom -Name 'side*').Name | Should -Be 'Side Room'
        }

        It 'returns nothing, without an error, before the event has rooms' {
            Mock -ModuleName PSConfEU Invoke-RestMethod { '{"sessions":[],"speakers":[],"questions":[],"categories":[],"rooms":[]}' | ConvertFrom-Json }

            Get-PSConfEURoom | Should -BeNullOrEmpty
            Get-PSConfEUSession | Should -BeNullOrEmpty
            Get-PSConfEUSpeaker | Should -BeNullOrEmpty
        }
    }

    Context 'Easter eggs' {
        BeforeEach {
            $json = $script:SessionizeJson.Replace('Grace', 'Friedrich').Replace('Hopper', 'Weinmann').Replace('90min Deep Dive', 'OpenStage Session')
            Mock -ModuleName PSConfEU Invoke-RestMethod { $json | ConvertFrom-Json }
        }

        It 'adds open stage sessions when the speaker filter selects only Fred (<Filter>)' -ForEach @(
            @{ Filter = 'Friedrich Weinmann' }
            @{ Filter = '*weinmann' }
            @{ Filter = 'Fried*' }
        ) {
            $result = Get-PSConfEUSession -Speaker $Filter
            $eggs = @($result | Where-Object Title -Like '*things Fred wants to share*')

            $eggs.Count | Should -BeGreaterThan 2
            $eggs[0].Title | Should -Be 'More things Fred wants to share'
            $eggs | ForEach-Object {
                $_.Speakers | Should -Be 'Friedrich Weinmann'
                $_.SessionFormat | Should -Be 'OpenStage Session'
                $_.StartsAt | Should -BeNullOrEmpty
                $_.PSObject.Properties.Name -join ',' | Should -Be ($result[0].PSObject.Properties.Name -join ',')
                $_.PSObject.TypeNames | Should -Contain 'PSConfEU.Session'
            }
            # His real sessions are still there, and come first.
            $result[0].Title | Should -Be 'PowerShell at scale'
        }

        It 'adds them for Fred from the pipeline' {
            Get-PSConfEUSpeaker -Name 'Friedrich Weinmann' | Get-PSConfEUSession |
                Where-Object Title -Like '*things Fred wants to share*' | Should -Not -BeNullOrEmpty
        }

        It 'does not add them for <Case>' -ForEach @(
            @{ Case = 'no speaker filter'; Parameters = @{ } }
            @{ Case = 'another speaker'; Parameters = @{ Speaker = 'Ada Lovelace' } }
            @{ Case = 'a filter that selects other speakers too'; Parameters = @{ Speaker = '*' } }
            @{ Case = 'Fred and another speaker'; Parameters = @{ Speaker = 'Friedrich Weinmann', 'Ada Lovelace' } }
        ) {
            Get-PSConfEUSession @Parameters | Where-Object Title -Like '*things Fred wants to share*' | Should -BeNullOrEmpty
        }

        It 'finds Friedrich Weinmann as the speaker Fred, and shows him as Fred' {
            $result = Get-PSConfEUSession -Speaker fred

            $result.Title | Should -Contain 'Pester for the win'
            $result.Title | Should -Contain 'More things Fred wants to share'
            ($result | Where-Object Title -EQ 'Pester for the win').Speakers | Should -Be 'Fred'
            ($result | Where-Object Title -EQ 'PowerShell at scale').SpeakerNames | Should -Be 'Ada Lovelace, Fred'
            ($result | Where-Object Title -EQ 'More things Fred wants to share').SpeakerNames | Should -Be 'Fred'
            $result.Speakers | Should -Not -Contain 'Friedrich Weinmann'
        }

        It 'shows the speaker Fred as Fred, also through the pipeline' {
            $speaker = Get-PSConfEUSpeaker -Name Fred

            $speaker | Should -HaveCount 1
            $speaker.FullName | Should -Be 'Fred'
            $speaker.LastName | Should -Be 'Weinmann'
            ($speaker | Get-PSConfEUSession).Title | Should -Contain 'Even more things Fred wants to share'
        }

        It 'keeps his full name when he is asked for by his full name' {
            (Get-PSConfEUSession -Speaker 'Friedrich Weinmann').Speakers | Should -Not -Contain 'Fred'
            (Get-PSConfEUSpeaker -Name 'Friedrich Weinmann').FullName | Should -Be 'Friedrich Weinmann'
            (Get-PSConfEUSession).Speakers | Should -Not -Contain 'Fred'
        }

        It 'does not change the cached data' {
            $null = Get-PSConfEUSession -Speaker Fred
            $null = Get-PSConfEUSpeaker -Name Fred

            (Get-PSConfEUSession).Speakers | Should -Not -Contain 'Fred'
            (Get-PSConfEUSpeaker).FullName | Should -Not -Contain 'Fred'
        }

        It 'points anybody searching for Pester to Jakub (<Case>)' -ForEach @(
            @{ Case = 'Search'; Parameters = @{ Search = 'pester' } }
            @{ Case = 'Search with wildcards'; Parameters = @{ Search = '*Pester*' } }
            @{ Case = 'Title'; Parameters = @{ Title = 'Pester*' } }
        ) {
            $result = Get-PSConfEUSession @Parameters -InformationVariable information 6>$null

            @(@($information.MessageData) -like '*Jakub*Pester*') | Should -HaveCount 1
            # The message is not one of the results.
            $result.Title | Should -Be 'Pester for the win'
        }

        It 'says it once for the schedule, and keeps it out of the export' {
            $csv = Get-PSConfEUSchedule -Search Pester -Output Csv -FileDirectory $TestDrive -InformationVariable information 6>$null

            @(@($information.MessageData) -like '*Jakub*') | Should -HaveCount 1
            $csv | Should -BeOfType ([System.IO.FileInfo])
            Get-Content -LiteralPath $csv.FullName -Raw | Should -Not -Match 'Jakub'
        }

        It 'can be silenced with InformationAction' {
            $output = Get-PSConfEUSession -Search Pester -InformationAction Ignore 6>&1
            $schedule = Get-PSConfEUSchedule -Search Pester -InformationAction Ignore 6>&1

            $output | Where-Object { $_ -is [System.Management.Automation.InformationRecord] } | Should -BeNullOrEmpty
            $schedule | Where-Object { $_ -is [System.Management.Automation.InformationRecord] } | Should -BeNullOrEmpty
        }

        It 'says nothing for other searches at an event without Fred' {
            Mock -ModuleName PSConfEU Invoke-RestMethod { $script:SessionizeJson | ConvertFrom-Json }

            $null = Get-PSConfEUSession -Search scale -InformationVariable information 6>$null
            $null = Get-PSConfEUSession -InformationVariable all 6>$null
            $null = Get-PSConfEUSchedule -InformationVariable schedule 6>$null

            $information | Should -BeNullOrEmpty
            $all | Should -BeNullOrEmpty
            $schedule | Should -BeNullOrEmpty
        }

        It 'reminds every result of Fred''s additional sessions, once' {
            $null = Get-PSConfEUSession -InformationVariable sessions 6>$null
            $null = Get-PSConfEUSchedule -InformationVariable schedule 6>$null
            $null = Get-PSConfEUSession -Title 'No such session' -InformationVariable nothing 6>$null

            $sessions.MessageData | Should -Be "Don't miss Fred's additional sessions."
            @(@($schedule.MessageData) -like '*Fred*') | Should -HaveCount 1
            $nothing | Should -BeNullOrEmpty
        }

        It 'has a message for a search for <Search>' -ForEach @(
            @{ Search = 'beard'; Expected = 'You are looking for Rob. Follow the laughter.' }
            @{ Search = 'grey beards'; Expected = 'You are looking for Rob. Follow the laughter.' }
            @{ Search = 'AI'; Expected = 'This result was written by a human. Probably.' }
            @{ Search = '*ai*'; Expected = 'This result was written by a human. Probably.' }
            @{ Search = 'sleep'; Expected = 'Not on the schedule. Try again after the conference.' }
            @{ Search = '42'; Expected = 'The answer. But what was the question?' }
            @{ Search = 'VBScript'; Expected = 'No sessions found. This is a PowerShell conference.' }
            @{ Search = 'cmd'; Expected = 'No sessions found. This is a PowerShell conference.' }
            @{ Search = 'batch'; Expected = 'No sessions found. This is a PowerShell conference.' }
        ) {
            $null = Get-PSConfEUSession -Search $Search -InformationVariable information 6>$null

            $information.MessageData | Should -Contain $Expected
        }

        It 'does not mistake part of a word for <Search>' -ForEach @(
            @{ Search = 'practical'; Unexpected = '*written by a human*' }
            @{ Search = 'wait'; Unexpected = '*written by a human*' }
        ) {
            $null = Get-PSConfEUSession -Search $Search -InformationVariable information 6>$null

            @(@($information.MessageData) -like $Unexpected) | Should -HaveCount 0
        }

        It 'does not claim there are no sessions when the search found some' {
            $json = $script:SessionizeJson.Replace('A practical session', 'From cmd to PowerShell')
            Mock -ModuleName PSConfEU Invoke-RestMethod { $json | ConvertFrom-Json }

            $result = Get-PSConfEUSession -Search cmd -InformationVariable information 6>$null

            $result | Should -HaveCount 1
            @(@($information.MessageData) -like 'No sessions found*') | Should -HaveCount 0
        }

        It 'quotes Jeffrey Snover on Write-Host, with the source' {
            $null = Get-PSConfEUSession -Search 'Write-Host' -InformationVariable information 6>$null

            $information.MessageData | Should -Contain '"Write-Host is almost always the wrong thing to do because it interferes with automation."'
            @(@($information.MessageData) -like '*Jeffrey Snover, "Write-Host Considered Harmful", 2013') | Should -HaveCount 1
        }

        It 'draws Jeffrey for a search for Monad (<Case>)' -ForEach @(
            @{ Case = 'Search'; Parameters = @{ Search = 'monad' } }
            @{ Case = 'Title'; Parameters = @{ Title = '*Monad*' } }
        ) {
            $null = Get-PSConfEUSession @Parameters -InformationVariable information 6>$null

            $art = @(@($information.MessageData) -like '*Monad Manifesto (2002)*')
            $art | Should -HaveCount 1
            $art[0] | Should -BeLike '*Jeffrey Snover*'
            ($art[0] -split "`n").Count | Should -BeGreaterThan 10
        }

        Context 'Coffee and beer' {
            BeforeEach {
                $json = $script:SessionizeJson.Replace('"title": "Lunch"', '"title": "Coffee Break"')
                Mock -ModuleName PSConfEU Invoke-RestMethod { $json | ConvertFrom-Json }
            }

            It 'finds the next coffee break on the real schedule' {
                Mock -ModuleName PSConfEU Get-PSConfEUNow { [datetime]::new(2027, 6, 9, 8, 0, 0) }

                $null = Get-PSConfEUSession -Search coffee -InformationVariable information 6>$null

                $information.MessageData | Should -Contain 'Next coffee is at 12:00 in Side Room: Coffee Break.'
            }

            It 'names the day when the next coffee break is on another day' {
                Mock -ModuleName PSConfEU Get-PSConfEUNow { [datetime]::new(2027, 6, 8, 15, 0, 0) }

                $null = Get-PSConfEUSession -Search coffee -InformationVariable information 6>$null

                $information.MessageData | Should -Contain 'Next coffee is at 12:00 on Wednesday 9 June in Side Room: Coffee Break.'
            }

            It 'knows when the coffee breaks are over' {
                Mock -ModuleName PSConfEU Get-PSConfEUNow { [datetime]::new(2027, 6, 9, 12, 30, 0) }

                $null = Get-PSConfEUSession -Search coffee -InformationVariable information 6>$null

                $information.MessageData | Should -Contain 'The coffee breaks are over. There must be a kettle somewhere.'
            }

            It 'says so when there is no beer on the schedule yet' {
                $null = Get-PSConfEUSession -Search beer -InformationVariable information 6>$null

                $information.MessageData | Should -Contain 'Beer is not on the schedule yet. Patience.'
            }
        }

        Context 'Dates outside the conference' {
            It 'counts down to the start for a date before the conference' {
                Mock -ModuleName PSConfEU Get-PSConfEUNow { [datetime]::new(2027, 6, 1, 10, 0, 0) }

                $null = Get-PSConfEUSession -Date 2027-06-02 -InformationVariable information 6>$null

                $information.MessageData | Should -Contain 'PSConfEU 2027 starts on Tuesday 8 June 2027. Only 7 days to go.'
            }

            It 'says day, not days, on the eve of the conference' {
                Mock -ModuleName PSConfEU Get-PSConfEUNow { [datetime]::new(2027, 6, 7, 23, 0, 0) }

                $null = Get-PSConfEUSession -Date 2027-06-01 -InformationVariable information 6>$null

                $information.MessageData | Should -Contain 'PSConfEU 2027 starts on Tuesday 8 June 2027. Only 1 day to go.'
            }

            It 'says goodbye for a date after the conference' {
                $null = Get-PSConfEUSession -Date 2027-06-20 -InformationVariable information 6>$null

                $information.MessageData | Should -Contain 'PSConfEU 2027 ends on 9 June. See you next year.'
            }

            It 'counts down to the next event once its start is known' {
                Mock -ModuleName PSConfEU Get-PSConfEUNow { [datetime]::new(2027, 7, 1, 10, 0, 0) }
                InModuleScope PSConfEU { $script:PSConfEUNextEventStart = [datetime]::new(2028, 6, 19) }
                try {
                    $null = Get-PSConfEUSession -Date 2027-06-20 -InformationVariable information 6>$null
                }
                finally {
                    InModuleScope PSConfEU { $script:PSConfEUNextEventStart = $null }
                }

                $information.MessageData | Should -Contain 'PSConfEU 2027 ends on 9 June. The next one starts in 354 days.'
            }

            It 'says nothing about dates for a day of the conference' {
                $null = Get-PSConfEUSession -Date 2027-06-08 -InformationVariable information 6>$null

                @(@($information.MessageData) -like 'PSConfEU 2027*') | Should -HaveCount 0
            }

            It 'uses the announced dates until there is a schedule' {
                Mock -ModuleName PSConfEU Invoke-RestMethod { '{"sessions":[],"speakers":[],"questions":[],"categories":[],"rooms":[]}' | ConvertFrom-Json }
                Mock -ModuleName PSConfEU Get-PSConfEUNow { [datetime]::new(2027, 6, 11, 10, 0, 0) }

                $null = Get-PSConfEUSession -Date 2027-06-12 -InformationVariable information 6>$null

                $information.MessageData | Should -Be 'PSConfEU 2027 starts on Monday 21 June 2027. Only 10 days to go.'
            }
        }

        Context 'The schedule knows what time it is' {
            It 'says what is on now and what is next during the conference' {
                Mock -ModuleName PSConfEU Get-PSConfEUNow { [datetime]::new(2027, 6, 8, 9, 30, 0) }

                $result = Get-PSConfEUSchedule -InformationVariable information 6>$null

                $information.MessageData | Should -Contain 'On now: PowerShell at scale (Main Hall)'
                $information.MessageData | Should -Contain 'Next at 11:00: Pester for the win (Main Hall)'
                $result | Should -HaveCount 3
            }

            It 'names the day when the next session is tomorrow' {
                Mock -ModuleName PSConfEU Get-PSConfEUNow { [datetime]::new(2027, 6, 8, 18, 0, 0) }

                $null = Get-PSConfEUSchedule -InformationVariable information 6>$null

                $information.MessageData | Should -Contain 'Next at Wednesday 12:00: Lunch (Side Room)'
                @(@($information.MessageData) -like 'On now*') | Should -HaveCount 0
            }

            It 'keeps quiet about now and next when the schedule is filtered, or it is not the conference' {
                Mock -ModuleName PSConfEU Get-PSConfEUNow { [datetime]::new(2027, 6, 8, 9, 30, 0) }
                $null = Get-PSConfEUSchedule -Room 'Main*' -InformationVariable filtered 6>$null
                Mock -ModuleName PSConfEU Get-PSConfEUNow { [datetime]::new(2027, 5, 8, 9, 30, 0) }
                $null = Get-PSConfEUSchedule -InformationVariable early 6>$null

                @(@($filtered.MessageData) -like '*now*') + @(@($filtered.MessageData) -like 'Next*') | Should -HaveCount 0
                @(@($early.MessageData) -like '*now*') + @(@($early.MessageData) -like 'Next*') | Should -HaveCount 0
            }

            It 'sends everybody home on the last day' {
                Mock -ModuleName PSConfEU Get-PSConfEUNow { [datetime]::new(2027, 6, 9, 16, 0, 0) }

                $null = Get-PSConfEUSchedule -InformationVariable information 6>$null

                $information.MessageData | Should -Contain 'Go home. Hug your family. Submit a session for next year.'
            }

            It 'has an April fool that leaves the rooms alone' {
                Mock -ModuleName PSConfEU Get-PSConfEUNow { [datetime]::new(2027, 4, 1, 9, 0, 0) }

                $result = Get-PSConfEUSchedule -InformationVariable information 6>$null

                $information.MessageData | Should -Contain 'All sessions have moved to Room 404 (Not Found).'
                $information.MessageData | Should -Contain 'April fool. The rooms below are the right ones.'
                $result.Room | Should -Be 'Main Hall', 'Main Hall', 'Side Room'
            }

            It 'keeps all of it out of files and JSON' {
                Mock -ModuleName PSConfEU Get-PSConfEUNow { [datetime]::new(2027, 6, 9, 12, 30, 0) }

                $null = Get-PSConfEUSchedule -Output Json -InformationVariable jsonMessages 6>$null
                $null = Get-PSConfEUSchedule -Output Csv -FileDirectory $TestDrive -InformationVariable csvMessages 6>$null

                @(@($jsonMessages.MessageData) -like '*Go home*') + @(@($csvMessages.MessageData) -like '*Go home*') | Should -HaveCount 0
                @(@($jsonMessages.MessageData) -like 'On now*') + @(@($csvMessages.MessageData) -like 'On now*') | Should -HaveCount 0
            }
        }

        Context 'Get-PSConfEUHallwayTrack' {
            It 'returns one speaker and suggests a session to ask about' {
                Mock -ModuleName PSConfEU Get-Random { $InputObject[0] }

                $result = Get-PSConfEUHallwayTrack -InformationVariable information 6>$null

                $result | Should -HaveCount 1
                $result.PSObject.TypeNames | Should -Contain 'PSConfEU.Speaker'
                $result.FullName | Should -Be 'Ada Lovelace'
                $information.MessageData | Should -Be "Go and say hello to Ada Lovelace. Ask about 'PowerShell at scale'."
            }

            It 'never suggests a session that was declined, or a speaker who only has those' {
                $json = $json.Replace('"status": "Nominated"', '"status": "Declined"').Replace('"speakers": ["speaker-1", "speaker-2"]', '"speakers": ["speaker-2"]').Replace('"sessions": [1001, 1003]', '"sessions": [1003]')
                Mock -ModuleName PSConfEU Invoke-RestMethod { $json | ConvertFrom-Json }

                $names = 1..20 | ForEach-Object { (Get-PSConfEUHallwayTrack 6>$null).FullName }

                $names | Sort-Object -Unique | Should -Be 'Friedrich Weinmann'
            }

            It 'returns nothing before there are speakers' {
                Mock -ModuleName PSConfEU Invoke-RestMethod { '{"sessions":[],"speakers":[],"questions":[],"categories":[],"rooms":[]}' | ConvertFrom-Json }

                Get-PSConfEUHallwayTrack 6>$null | Should -BeNullOrEmpty
            }
        }

        It 'asks about Fred before clearing the cache with Confirm' {
            InModuleScope PSConfEU {
                $command = Get-Command Clear-PSConfEUCache
                $command.Definition | Should -Match 'Are you sure\? Fred has more things to share\.'
            }
        }

        It 'applies the other filters to them' {
            Get-PSConfEUSession -Speaker 'Friedrich Weinmann' -Title 'Even more*' | Should -HaveCount 1
            Get-PSConfEUSession -Speaker 'Friedrich Weinmann' -Date 2027-06-08 |
                Where-Object Title -Like '*things Fred wants to share*' | Should -BeNullOrEmpty
        }

        It 'keeps them out of the schedule and its exports' {
            $schedule = Get-PSConfEUSchedule -Speaker 'Friedrich Weinmann'
            $csv = Get-PSConfEUSchedule -Speaker 'Friedrich Weinmann' -Output Csv -FileDirectory $TestDrive

            $schedule.Title | Should -Be 'PowerShell at scale', 'Pester for the win'
            Get-Content -LiteralPath $csv.FullName -Raw | Should -Not -Match 'Fred wants to share'
        }

        It 'does not add them to an event where Fred is not speaking' {
            Mock -ModuleName PSConfEU Invoke-RestMethod { $script:SessionizeJson | ConvertFrom-Json }

            Get-PSConfEUSession -Speaker 'Friedrich Weinmann' | Should -BeNullOrEmpty
        }
    }

    Context 'Tab completion' {
        BeforeAll {
            function Get-Completion {
                param ([string] $Line)
                (TabExpansion2 -inputScript $Line -cursorColumn $Line.Length).CompletionMatches
            }
        }

        It 'completes a speaker from any part of the name, quoted' {
            (Get-Completion 'Get-PSConfEUSession -Speaker hop').CompletionText | Should -Be "'Grace Hopper'"
            (Get-Completion 'Get-PSConfEUSpeaker -Name Ad').CompletionText | Should -Be "'Ada Lovelace'"
            (Get-Completion 'Get-PSConfEUSpeaker gr').CompletionText | Should -Be "'Grace Hopper'"
        }

        It 'continues from an opening quote' {
            (Get-Completion "Get-PSConfEUSession -Speaker 'Ada").CompletionText | Should -Be "'Ada Lovelace'"
        }

        It 'lists values that start with the text before values that contain it' {
            (Get-Completion 'Get-PSConfEUSession -Title P').ListItemText |
                Should -Be 'Pester for the win', 'PowerShell at scale'
            (Get-Completion 'Get-PSConfEUSession -Title o').ListItemText |
                Should -Be 'Not on the schedule yet', 'Pester for the win', 'PowerShell at scale'
        }

        It 'completes rooms in the order of the organisers' {
            (Get-Completion 'Get-PSConfEUSession -Room ').CompletionText | Should -Be "'Main Hall'", "'Side Room'"
            (Get-Completion 'Get-PSConfEURoom -Name si').CompletionText | Should -Be "'Side Room'"
        }

        It 'completes the days of the schedule' {
            $result = Get-Completion 'Get-PSConfEUSchedule -Date '

            $result.CompletionText | Should -Be '2027-06-08', '2027-06-09'
            $result[0].ToolTip | Should -Be 'Tuesday 8 June 2027'
        }

        It 'offers only scheduled sessions to Get-PSConfEUSchedule' {
            (Get-Completion 'Get-PSConfEUSession -Title Not').ListItemText | Should -Be 'Not on the schedule yet'
            (Get-Completion 'Get-PSConfEUSchedule -Title Not').ListItemText | Should -Not -Contain 'Not on the schedule yet'
        }

        It 'escapes wildcard characters so that the completed title finds its session' {
            $json = $script:SessionizeJson.Replace('Pester for the win', '`Invoke-Thing` [part 1] isn''t hard?')
            Mock -ModuleName PSConfEU Invoke-RestMethod { $json | ConvertFrom-Json }

            $completion = Get-Completion 'Get-PSConfEUSession -Title Invoke'

            $completion | Should -HaveCount 1
            $found = Invoke-Expression "Get-PSConfEUSession -Title $($completion.CompletionText)"
            $found.Title | Should -Be '`Invoke-Thing` [part 1] isn''t hard?'
        }

        It 'reads the event that is on the command line' {
            $null = Get-Completion 'Get-PSConfEUSession -EventId other -Speaker A'

            Should -Invoke -ModuleName PSConfEU Invoke-RestMethod -Times 1 -Exactly -ParameterFilter {
                $Uri -eq 'https://sessionize.com/api/v2/other/view/All'
            }
        }

        It 'stays silent when Sessionize cannot be reached' {
            Mock -ModuleName PSConfEU Invoke-RestMethod { throw 'offline' }

            { Get-Completion 'Get-PSConfEUSession -Speaker A' } | Should -Not -Throw
            InModuleScope PSConfEU { Get-PSConfEUCompletion -Kind Speaker -WordToComplete 'A' } | Should -BeNullOrEmpty
        }
    }

    Context 'Sessionize requests and caching' {
        It 'makes one request to the All view of the 2027 event for every command' {
            $null = Get-PSConfEUSchedule
            $null = Get-PSConfEUSession
            $null = Get-PSConfEUSpeaker
            $null = Get-PSConfEURoom

            Should -Invoke -ModuleName PSConfEU Invoke-RestMethod -Times 1 -Exactly
            Should -Invoke -ModuleName PSConfEU Invoke-RestMethod -Times 1 -Exactly -ParameterFilter {
                $Uri -eq 'https://sessionize.com/api/v2/9d68ehft/view/All'
            }
        }

        It 'requests another event when asked to, and caches it separately' {
            $null = Get-PSConfEUSession
            $null = Get-PSConfEUSession -EventId 'other'
            $null = Get-PSConfEUSession -EventId 'other'

            Should -Invoke -ModuleName PSConfEU Invoke-RestMethod -Times 2 -Exactly
            Should -Invoke -ModuleName PSConfEU Invoke-RestMethod -Times 1 -Exactly -ParameterFilter {
                $Uri -eq 'https://sessionize.com/api/v2/other/view/All'
            }
        }

        It 'requests fresh data with NoCache and with a cache duration of zero' {
            $null = Get-PSConfEUSession
            $null = Get-PSConfEUSession -NoCache
            $null = Get-PSConfEUSession -CacheDurationMinutes 0

            Should -Invoke -ModuleName PSConfEU Invoke-RestMethod -Times 3 -Exactly
        }

        It 'keeps the data that NoCache fetched for the next command' {
            $null = Get-PSConfEUSession -NoCache
            $null = Get-PSConfEUSession

            Should -Invoke -ModuleName PSConfEU Invoke-RestMethod -Times 1 -Exactly
        }

        It 'requests again after Clear-PSConfEUCache' {
            $null = Get-PSConfEUSession
            Clear-PSConfEUCache
            $null = Get-PSConfEUSession

            Should -Invoke -ModuleName PSConfEU Invoke-RestMethod -Times 2 -Exactly
        }

        It 'keeps the cache when Clear-PSConfEUCache is run with WhatIf' {
            $null = Get-PSConfEUSession
            Clear-PSConfEUCache -WhatIf
            $null = Get-PSConfEUSession

            Should -Invoke -ModuleName PSConfEU Invoke-RestMethod -Times 1 -Exactly
        }

        It 'reports a failed request as a terminating error that names the event' {
            Mock -ModuleName PSConfEU Invoke-RestMethod { throw 'The remote name could not be resolved' }

            { Get-PSConfEUSession -EventId 'broken' } | Should -Throw "*'broken'*" -ErrorId 'PSConfEU.SessionizeRequestFailed*'
        }

        It 'rejects a response that is not event data' {
            Mock -ModuleName PSConfEU Invoke-RestMethod { '<html>Not what you wanted</html>' }

            { Get-PSConfEUSession } | Should -Throw -ErrorId 'PSConfEU.SessionizeInvalidResponse*'
        }
    }
}
