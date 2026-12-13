module Evergreen.V427.Route exposing (..)

import Effect.Time
import Evergreen.V427.Discord
import Evergreen.V427.DmChannelId
import Evergreen.V427.Id
import Evergreen.V427.Pagination
import Evergreen.V427.SecretId
import Evergreen.V427.Slack
import Evergreen.V427.UserSession


type Overlay
    = E2eeInfoOverlay
    | UserOptionsOverlay
    | SearchOverlay


type ShowChannelSettings
    = ShowChannelSettings
    | HideChannelSettings


type ThreadRouteWithFriends
    = NoThreadWithFriends (Maybe (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId)) ShowChannelSettings
    | ViewThreadWithFriends (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Maybe (Evergreen.V427.Id.Id Evergreen.V427.Id.ThreadMessageId)) ShowChannelSettings


type ChannelRoute
    = ChannelRoute (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId) ThreadRouteWithFriends (Maybe Evergreen.V427.UserSession.ChannelHeaderTab)
    | NewChannelRoute
    | GuildSettingsRoute
    | JoinRoute (Evergreen.V427.SecretId.SecretId Evergreen.V427.Id.InviteLinkId)


type ChannelsVisibleOnMobile
    = ChannelsHiddenOnMobile
    | ChannelsVisibleOnMobile


type DiscordChannelRoute
    = DiscordChannel_ChannelRoute (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) ThreadRouteWithFriends (Maybe Evergreen.V427.UserSession.ChannelHeaderTab)
    | DiscordChannel_NewChannelRoute
    | DiscordChannel_GuildSettingsRoute


type alias DiscordGuildRouteData =
    { currentDiscordUserId : Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId
    , guildId : Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId
    , channelRoute : DiscordChannelRoute
    , channelsVisible : ChannelsVisibleOnMobile
    , overlay : Maybe Overlay
    }


type alias DmRouteData =
    { channelId : Evergreen.V427.DmChannelId.DmChannelId
    , threadRoute : ThreadRouteWithFriends
    , tab : Maybe Evergreen.V427.UserSession.ChannelHeaderTab
    , channelsVisible : ChannelsVisibleOnMobile
    , overlay : Maybe Overlay
    }


type alias DiscordDmRouteData =
    { currentDiscordUserId : Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId
    , channelId : Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId
    , viewingMessage : Maybe (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId)
    , showMembersTab : ShowChannelSettings
    , tab : Maybe Evergreen.V427.UserSession.ChannelHeaderTab
    , channelsVisible : ChannelsVisibleOnMobile
    , overlay : Maybe Overlay
    }


type SlackChannelRoute
    = SlackChannel_ChannelRoute (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId) Evergreen.V427.Id.ThreadRouteWithMaybeMessage ShowChannelSettings
    | SlackChannel_WorkspaceSettingsRoute


type alias SlackWorkspaceRouteData =
    { currentSlackUserId : Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId
    , teamId : Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId
    , channelRoute : SlackChannelRoute
    , channelsVisible : ChannelsVisibleOnMobile
    , overlay : Maybe Overlay
    }


type alias SlackDmRouteData =
    { currentSlackUserId : Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId
    , channelId : Evergreen.V427.Slack.Id Evergreen.V427.Slack.DmChannelId
    , threadRoute : Evergreen.V427.Id.ThreadRouteWithMaybeMessage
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
        { highlightLog : Maybe (Evergreen.V427.Id.Id Evergreen.V427.Pagination.ItemId)
        }
    | NewGuildRoute
    | GuildRoute (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) ChannelRoute ChannelsVisibleOnMobile (Maybe Overlay)
    | DiscordGuildRoute DiscordGuildRouteData
    | DmRoute DmRouteData
    | DiscordDmRoute DiscordDmRouteData
    | SlackWorkspaceRoute SlackWorkspaceRouteData
    | SlackDmRoute SlackDmRouteData
    | AiChatRoute
    | TextEditorRoute
    | PrivacyRoute
    | LinkDiscord (Result LinkDiscordError Evergreen.V427.Discord.UserAuth)
    | PublicGoMatchRoute (Evergreen.V427.SecretId.SecretId Evergreen.V427.Id.GamePublicId)


type ChannelSidebarMode
    = ChannelSidebarNotDragging
        { offset : Float
        }
    | ChannelSidebarDragging
        { offset : Float
        , previousOffset : Float
        , time : Effect.Time.Posix
        }
