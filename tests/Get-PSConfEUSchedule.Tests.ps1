BeforeAll {
    Import-Module (Join-Path $PSScriptRoot '../source/PSConfEU.psd1') -Force
}

Describe 'PSConfEU Sessionize commands' {
    BeforeEach {
        Clear-PSConfEUCache
        $script:SessionizeFixture = [pscustomobject]@{
            rooms = @(
                [pscustomobject]@{ id = 12; name = 'Main Hall' }
            )
            speakers = @(
                [pscustomobject]@{ id = 'speaker-1'; fullName = 'Ada Lovelace' }
            )
            sessions = @(
                [pscustomobject]@{
                    id = 'session-1'
                    title = 'PowerShell at scale'
                    description = 'A practical session'
                    startsAt = '2027-06-08T09:00:00+02:00'
                    endsAt = '2027-06-08T09:45:00+02:00'
                    roomId = 12
                    speakers = @('speaker-1')
                }
            )
        }
        Mock -ModuleName PSConfEU Invoke-RestMethod {
            if ($Uri -match '/Speakers$') {
                return $script:SessionizeFixture.speakers
            }
            if ($Uri -match '/Rooms$') {
                return $script:SessionizeFixture.rooms
            }
            $script:SessionizeFixture
        }
    }

    It 'normalizes sessions, room names, and speaker IDs' {
        $result = Get-PSConfEUSchedule

        $result | Should -HaveCount 1
        $result[0].Title | Should -Be 'PowerShell at scale'
        $result[0].Room | Should -Be 'Main Hall'
        $result[0].SpeakerNames | Should -Be 'Ada Lovelace'
        $result[0].Date | Should -Be '2027-06-08'
        $result[0].StartsAt | Should -BeOfType ([datetimeoffset])
    }

    It 'filters sessions by speaker and room' {
        $result = Get-PSConfEUSession -Speaker '*Lovelace*' -Room 'Main*'

        $result | Should -HaveCount 1
    }

    It 'requests the 2027 event and caches the response' {
        Get-PSConfEUSchedule | Out-Null
        Get-PSConfEUSchedule | Out-Null

        Should -Invoke -ModuleName PSConfEU Invoke-RestMethod -Times 1 -ParameterFilter {
            $Uri -eq 'https://sessionize.com/api/v2/9d68ehft/view/All'
        }
    }

    It 'bypasses the cache when requested' {
        Get-PSConfEUSchedule -NoCache | Out-Null
        Get-PSConfEUSchedule -NoCache | Out-Null

        Should -Invoke -ModuleName PSConfEU Invoke-RestMethod -Times 2
    }

    It 'passes raw Sessionize data through' {
        $result = Get-PSConfEUSchedule -Output Raw

        $result.sessions[0].id | Should -Be 'session-1'
    }

    It 'returns speakers and rooms from their Sessionize resources' {
        (Get-PSConfEUSpeaker).FullName | Should -Be 'Ada Lovelace'
        (Get-PSConfEURoom).Name | Should -Be 'Main Hall'
    }

    It 'returns filtered normalized sessions as JSON' {
        $result = Get-PSConfEUSchedule -Title '*scale*' -Output Json | ConvertFrom-Json

        $result.Title | Should -Be 'PowerShell at scale'
    }

    It 'exports to CSV and returns the created file' {
        $directory = Join-Path $TestDrive 'schedule'
        $result = Get-PSConfEUSchedule -Output Csv -FileDirectory $directory

        $result.Extension | Should -Be '.csv'
        (Import-Csv -LiteralPath $result.FullName).Title | Should -Be 'PowerShell at scale'
    }
}
