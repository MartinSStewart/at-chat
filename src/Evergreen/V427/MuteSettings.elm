module Evergreen.V427.MuteSettings exposing (..)

import Evergreen.V427.Discord
import Evergreen.V427.Id
import Evergreen.V427.Slack
import SeqDict


type IsMuted
    = IsNotMuted
    | IsPartiallyMuted
    | IsFullyMuted


type alias MutedChannel =
    { mutedChannel : IsMuted
    , mutedThreads : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) IsMuted
    }


type alias MutedGuild =
    { mutedGuild : IsMuted
    , channels : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId) MutedChannel
    }


type alias MutedDiscordGuild =
    { mutedGuild : IsMuted
    , channels : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) MutedChannel
    }


type alias MutedSlackWorkspace =
    { mutedWorkspace : IsMuted
    , channels : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId) MutedChannel
    }


type alias Model =
    { mutedGuilds : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) MutedGuild
    , mutedDms : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) MutedChannel
    , mutedDiscordGuilds : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) MutedDiscordGuild
    , mutedDiscordDms : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) IsMuted
    , mutedSlackWorkspaces : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) MutedSlackWorkspace
    , mutedSlackDms : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.DmChannelId) MutedChannel
    }
