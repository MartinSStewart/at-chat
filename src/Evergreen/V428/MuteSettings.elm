module Evergreen.V428.MuteSettings exposing (..)

import Evergreen.V428.Discord
import Evergreen.V428.Id
import Evergreen.V428.Slack
import SeqDict


type IsMuted
    = IsNotMuted
    | IsPartiallyMuted
    | IsFullyMuted


type alias MutedChannel =
    { mutedChannel : IsMuted
    , mutedThreads : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) IsMuted
    }


type alias MutedGuild =
    { mutedGuild : IsMuted
    , channels : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId) MutedChannel
    }


type alias MutedDiscordGuild =
    { mutedGuild : IsMuted
    , channels : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) MutedChannel
    }


type alias MutedSlackWorkspace =
    { mutedWorkspace : IsMuted
    , channels : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId) MutedChannel
    }


type alias Model =
    { mutedGuilds : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) MutedGuild
    , mutedDms : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) MutedChannel
    , mutedDiscordGuilds : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) MutedDiscordGuild
    , mutedDiscordDms : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) IsMuted
    , mutedSlackWorkspaces : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) MutedSlackWorkspace
    , mutedSlackDms : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.DmChannelId) MutedChannel
    }
