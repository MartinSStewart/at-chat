module Evergreen.V428.Route exposing (..)

import Effect.Time
import Evergreen.V428.Discord
import Evergreen.V428.DmChannelId
import Evergreen.V428.Id
import Evergreen.V428.Pagination
import Evergreen.V428.SecretId
import Evergreen.V428.Slack
import Evergreen.V428.UserSession


type Overlay
    = E2eeInfoOverlay
    | UserOptionsOverlay
    | SearchOverlay


type ShowChannelSettings
    = ShowChannelSettings
    | HideChannelSettings


type ThreadRouteWithFriends
    = NoThreadWithFriends (Maybe (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId)) ShowChannelSettings
    | ViewThreadWithFriends (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Maybe (Evergreen.V428.Id.Id Evergreen.V428.Id.ThreadMessageId)) ShowChannelSettings


type ChannelRoute
    = ChannelRoute (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId) ThreadRouteWithFriends (Maybe Evergreen.V428.UserSession.ChannelHeaderTab)
    | NewChannelRoute
    | GuildSettingsRoute
    | JoinRoute (Evergreen.V428.SecretId.SecretId Evergreen.V428.Id.InviteLinkId)


type ChannelsVisibleOnMobile
    = ChannelsHiddenOnMobile
    | ChannelsVisibleOnMobile


type DiscordChannelRoute
    = DiscordChannel_ChannelRoute (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) ThreadRouteWithFriends (Maybe Evergreen.V428.UserSession.ChannelHeaderTab)
    | DiscordChannel_NewChannelRoute
    | DiscordChannel_GuildSettingsRoute


type alias DiscordGuildRouteData =
    { currentDiscordUserId : Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId
    , guildId : Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId
    , channelRoute : DiscordChannelRoute
    , channelsVisible : ChannelsVisibleOnMobile
    , overlay : Maybe Overlay
    }


type alias DmRouteData =
    { channelId : Evergreen.V428.DmChannelId.DmChannelId
    , threadRoute : ThreadRouteWithFriends
    , tab : Maybe Evergreen.V428.UserSession.ChannelHeaderTab
    , channelsVisible : ChannelsVisibleOnMobile
    , overlay : Maybe Overlay
    }


type alias DiscordDmRouteData =
    { currentDiscordUserId : Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId
    , channelId : Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId
    , viewingMessage : Maybe (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId)
    , showMembersTab : ShowChannelSettings
    , tab : Maybe Evergreen.V428.UserSession.ChannelHeaderTab
    , channelsVisible : ChannelsVisibleOnMobile
    , overlay : Maybe Overlay
    }


type SlackChannelRoute
    = SlackChannel_ChannelRoute (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId) Evergreen.V428.Id.ThreadRouteWithMaybeMessage ShowChannelSettings
    | SlackChannel_WorkspaceSettingsRoute


type alias SlackWorkspaceRouteData =
    { currentSlackUserId : Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId
    , teamId : Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId
    , channelRoute : SlackChannelRoute
    , channelsVisible : ChannelsVisibleOnMobile
    , overlay : Maybe Overlay
    }


type alias SlackDmRouteData =
    { currentSlackUserId : Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId
    , channelId : Evergreen.V428.Slack.Id Evergreen.V428.Slack.DmChannelId
    , threadRoute : Evergreen.V428.Id.ThreadRouteWithMaybeMessage
    , showMembersTab : ShowChannelSettings
    , channelsVisible : ChannelsVisibleOnMobile
    , overlay : Maybe Overlay
    }


type LinkDiscordError
    = LinkDiscordExpired
    | LinkDiscordServerError
    | LinkDiscordInvalidData
    | LinkDiscordLimitReachedError


type Route
    = HomePageRoute (Maybe Overlay)
    | AdminRoute
        { highlightLog : Maybe (Evergreen.V428.Id.Id Evergreen.V428.Pagination.ItemId)
        }
    | NewGuildRoute
    | GuildRoute (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) ChannelRoute ChannelsVisibleOnMobile (Maybe Overlay)
    | DiscordGuildRoute DiscordGuildRouteData
    | DmRoute DmRouteData
    | DiscordDmRoute DiscordDmRouteData
    | SlackWorkspaceRoute SlackWorkspaceRouteData
    | SlackDmRoute SlackDmRouteData
    | AiChatRoute
    | TextEditorRoute
    | PrivacyRoute
    | LinkDiscord (Result LinkDiscordError Evergreen.V428.Discord.UserAuth)
    | PublicGoMatchRoute (Evergreen.V428.SecretId.SecretId Evergreen.V428.Id.GamePublicId)


type ChannelSidebarMode
    = ChannelSidebarNotDragging
        { offset : Float
        }
    | ChannelSidebarDragging
        { offset : Float
        , previousOffset : Float
        , time : Effect.Time.Posix
        }
