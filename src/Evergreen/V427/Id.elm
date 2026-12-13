module Evergreen.V427.Id exposing (..)

import Evergreen.V427.Discord
import Evergreen.V427.Slack


type Id a
    = Id Int


type UserId
    = UserId Never


type GuildId
    = GuildId Never


type ChannelId
    = ChannelId Never


type ChannelMessageId
    = ChannelMessageId Never


type ThreadMessageId
    = ThreadMessageId Never


type QuestionId
    = QuestionId Never


type InviteLinkId
    = InviteLinkId Never


type ThreadRouteWithMaybeMessage
    = NoThreadWithMaybeMessage (Maybe (Id ChannelMessageId))
    | ViewThreadWithMaybeMessage (Id ChannelMessageId) (Maybe (Id ThreadMessageId))


type GamePublicId
    = GoMatchPublicId Never


type alias Viewing_ChannelId =
    { guildId : Id GuildId
    , channelId : Id ChannelId
    }


type alias Viewing_DmId =
    { otherUserId : Id UserId
    }


type GuildOrDmId
    = GuildOrDmId_Guild Viewing_ChannelId
    | GuildOrDmId_Dm Viewing_DmId


type alias Viewing_DiscordChannelId =
    { guildId : Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId
    , channelId : Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId
    , currentUserId : Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId
    }


type alias Viewing_DiscordDmId =
    { currentUserId : Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId
    , channelId : Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId
    }


type DiscordGuildOrDmId
    = DiscordGuildOrDmId_Guild Viewing_DiscordChannelId
    | DiscordGuildOrDmId_Dm Viewing_DiscordDmId


type alias Viewing_SlackChannelId =
    { teamId : Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId
    , channelId : Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId
    , currentUserId : Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId
    }


type alias Viewing_SlackDmId =
    { currentUserId : Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId
    , channelId : Evergreen.V427.Slack.Id Evergreen.V427.Slack.DmChannelId
    }


type SlackGuildOrDmId
    = SlackGuildOrDmId_Workspace Viewing_SlackChannelId
    | SlackGuildOrDmId_Dm Viewing_SlackDmId


type AnyGuildOrDmId
    = GuildOrDmId GuildOrDmId
    | DiscordGuildOrDmId DiscordGuildOrDmId
    | SlackGuildOrDmId SlackGuildOrDmId


type ThreadRoute
    = NoThread
    | ViewThread (Id ChannelMessageId)


type ThreadRouteWithMessage
    = NoThreadWithMessage (Id ChannelMessageId)
    | ViewThreadWithMessage (Id ChannelMessageId) (Id ThreadMessageId)


type CustomEmojiId
    = CustomEmojiId Never


type StickerId
    = StickerId Never


type AnyGuildId
    = AnyGuild_Guild (Id GuildId)
    | AnyGuild_Discord (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId)
    | AnyGuild_Slack (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId)


type ExportChannelId
    = ExportChannel_Guild (Id GuildId) (Id ChannelId)
    | ExportChannel_Discord (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId)
    | ExportChannel_Dm (Id UserId)
    | ExportChannel_DiscordDm (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId)


type alias Viewing_DmThreadId =
    { otherUserId : Id UserId
    , threadId : Id ChannelMessageId
    }


type alias Viewing_ChannelThreadId =
    { guildId : Id GuildId
    , channelId : Id ChannelId
    , threadId : Id ChannelMessageId
    }


type alias Viewing_DiscordChannelThreadId =
    { guildId : Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId
    , channelId : Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId
    , currentUserId : Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId
    , threadId : Id ChannelMessageId
    }
