module UserSession exposing
    ( ChannelHeaderTab(..)
    , DiscordFrontendUser
    , FrontendUserSession
    , LastViewedGuild(..)
    , NotificationMode(..)
    , PreviouslyLastViewedMessage(..)
    , PushSubscription(..)
    , SheepGameQuestion
    , SlackFrontendUser
    , ToBeFilledInByBackend(..)
    , UnreadOverviewData
    , UserOptionSection(..)
    , UserSession
    , ViewDiscordGuildData
    , Viewing(..)
    , Viewing_ChannelData
    , Viewing_ChannelThreadData
    , Viewing_DiscordChannelData
    , Viewing_DiscordChannelThreadData
    , Viewing_DiscordDmData
    , Viewing_DmData
    , Viewing_DmThreadData
    , Viewing_SlackChannelData
    , Viewing_SlackChannelThreadData
    , Viewing_SlackDmData
    , Viewing_SlackDmThreadData
    , collapseUserOptionSection
    , expandUserOptionSection
    , init
    , isViewing
    , isViewingGame
    , setLastViewedGuild
    , setPreviouslyLastViewedChannelMessage
    , setPreviouslyLastViewedThreadMessage
    , setSheepGameQuestions
    , slackBasicUserToFrontend
    , slackUserName
    , truncatePushNotificationText
    , unreadOverviewMessageLimit
    )

import Discord
import Effect.Http as Http
import Effect.Lamdera exposing (ClientId, SessionId)
import Effect.Time as Time
import FileStatus exposing (FileHash, FileId, FileStatus)
import Id exposing (AnyGuildOrDmId(..), ChannelId, ChannelMessageId, DiscordGuildOrDmId(..), GuildId, GuildOrDmId(..), Id, QuestionId, SlackGuildOrDmId(..), ThreadMessageId, ThreadRoute(..), UserId, Viewing_ChannelId, Viewing_ChannelThreadId, Viewing_DiscordChannelId, Viewing_DiscordChannelThreadId, Viewing_DiscordDmId, Viewing_DmId, Viewing_DmThreadId, Viewing_SlackChannelId, Viewing_SlackDmId)
import IdArray exposing (IdArray)
import Message exposing (Message, RepliedToGame)
import PersonName exposing (PersonName)
import Ports exposing (SubscribeData)
import RichText
import SeqDict exposing (SeqDict)
import SeqSet exposing (SeqSet)
import SessionIdHash exposing (SessionIdHash)
import Slack
import UserAgent exposing (UserAgent)
import UserColor exposing (UserColor)


type alias UserSession =
    { userId : Id UserId
    , notificationMode : NotificationMode
    , pushSubscription : PushSubscription
    , userAgent : UserAgent
    , sessionIdHash : SessionIdHash
    , signedInAt : Time.Posix
    , lastClientDisconnect : Maybe Time.Posix
    , expandedUserOptions : SeqSet UserOptionSection
    , savedSheepGameQuestions : IdArray QuestionId SheepGameQuestion
    , lastViewedGuild : Maybe LastViewedGuild
    }


type LastViewedGuild
    = LastViewedGuild (Id GuildId)
    | LastViewedDiscordGuild (Discord.Id Discord.GuildId)
    | LastViewedSlackWorkspace (Slack.Id Slack.TeamId)


type alias SheepGameQuestion =
    { text : String, attachedFiles : SeqDict (Id FileId) FileStatus }


type UserOptionSection
    = UserOption_TwoFactorAuthentication
    | UserOption_Settings
    | UserOption_WhitelistedDomains
    | UserOption_E2ee
    | UserOption_Discord
    | UserOption_ConnectedDevices
    | UserOption_Debug
    | UserOption_Privacy
    | UserOption_Slack
    | UserOption_GuildOrder


type alias FrontendUserSession =
    { notificationMode : NotificationMode
    , currentlyViewing : SeqDict ClientId Viewing
    , userAgent : UserAgent
    , lastActiveAt : Time.Posix
    }


type ChannelHeaderTab
    = ChannelHeaderTab_VoiceChat
    | ChannelHeaderTab_Games (Maybe (Id ChannelMessageId)) (Maybe RepliedToGame)
    | ChannelHeaderTab_ChannelDescription
    | ChannelHeaderTab_Draw


type PushSubscription
    = NotSubscribed
    | Subscribed SubscribeData Time.Posix
    | SubscriptionError SubscribeData Http.Error
    | SubscriptionJsException String Time.Posix


type NotificationMode
    = NoNotifications
    | NotifyWhenRunning
    | PushNotifications


type Viewing
    = Viewing_Dm Viewing_DmData
    | Viewing_DmThread Viewing_DmThreadData
    | Viewing_DiscordDm Viewing_DiscordDmData
    | Viewing_Channel Viewing_ChannelData
    | Viewing_ChannelThread Viewing_ChannelThreadData
    | Viewing_DiscordChannel Viewing_DiscordChannelData
    | Viewing_DiscordChannelThread Viewing_DiscordChannelThreadData
    | Viewing_SlackChannel Viewing_SlackChannelData
    | Viewing_SlackChannelThread Viewing_SlackChannelThreadData
    | Viewing_SlackDm Viewing_SlackDmData
    | Viewing_SlackDmThread Viewing_SlackDmThreadData
    | Viewing_None
    | Viewing_Overview


type PreviouslyLastViewedMessage messageId
    = DontCare
    | PreviouslyLastViewedMessage (Id messageId)


type alias Viewing_DmData =
    { id : Viewing_DmId
    , channelHeaderTab : Maybe ChannelHeaderTab
    , previouslyLastViewedMessage : PreviouslyLastViewedMessage ChannelMessageId
    }


type alias Viewing_DmThreadData =
    { id : Viewing_DmThreadId
    , previouslyLastViewedMessage : PreviouslyLastViewedMessage ThreadMessageId
    }


type alias Viewing_DiscordDmData =
    { id : Viewing_DiscordDmId
    , previouslyLastViewedMessage : PreviouslyLastViewedMessage ChannelMessageId
    }


type alias Viewing_ChannelData =
    { id : Viewing_ChannelId
    , channelHeaderTab : Maybe ChannelHeaderTab
    , previouslyLastViewedMessage : PreviouslyLastViewedMessage ChannelMessageId
    }


type alias Viewing_ChannelThreadData =
    { id : Viewing_ChannelThreadId
    , previouslyLastViewedMessage : PreviouslyLastViewedMessage ThreadMessageId
    }


type alias Viewing_DiscordChannelData =
    { id : Viewing_DiscordChannelId
    , previouslyLastViewedMessage : PreviouslyLastViewedMessage ChannelMessageId
    }


type alias Viewing_SlackChannelData =
    { id : Viewing_SlackChannelId
    , previouslyLastViewedMessage : PreviouslyLastViewedMessage ChannelMessageId
    }


type alias Viewing_SlackDmData =
    { id : Viewing_SlackDmId
    , previouslyLastViewedMessage : PreviouslyLastViewedMessage ChannelMessageId
    }


type alias Viewing_SlackChannelThreadData =
    { id : Viewing_SlackChannelId
    , threadId : Id ChannelMessageId
    , previouslyLastViewedMessage : PreviouslyLastViewedMessage ThreadMessageId
    }


type alias Viewing_SlackDmThreadData =
    { id : Viewing_SlackDmId
    , threadId : Id ChannelMessageId
    , previouslyLastViewedMessage : PreviouslyLastViewedMessage ThreadMessageId
    }


type alias Viewing_DiscordChannelThreadData =
    { id : Viewing_DiscordChannelThreadId
    , previouslyLastViewedMessage : PreviouslyLastViewedMessage ThreadMessageId
    }


{-| How many of a channel's unread messages the unread overview shows. A channel that has
gone unread for a long time can hold thousands of messages, and the overview is a summary,
so only this many of the newest ones are sent and shown.
-}
unreadOverviewMessageLimit : number
unreadOverviewMessageLimit =
    3


{-| What the unread overview needs from the backend: the unread messages of every channel
the user hasn't read to the end, keyed by the index they sit at in that channel. Only the
newest `unreadOverviewMessageLimit` messages of a channel are included, since a channel
that has gone unread for a long time can hold thousands of them.

The frontend holds the newest message of every channel already, but nothing older than
that for channels the user hasn't opened, and it never has the Discord users of a guild
it isn't looking at, so those come along too.

The threads of a channel are unread separately from the channel itself, so they come
along as well, keyed by the message they were started from. Discord DM channels can't
contain threads, so there's nothing to send for those.

-}
type alias UnreadOverviewData =
    { guildChannels :
        SeqDict
            ( Id GuildId, Id ChannelId )
            (SeqDict (Id ChannelMessageId) (Message ChannelMessageId (Id UserId) (Id ChannelId)))
    , guildThreads :
        SeqDict
            ( Id GuildId, Id ChannelId, Id ChannelMessageId )
            (SeqDict (Id ThreadMessageId) (Message ThreadMessageId (Id UserId) (Id ChannelId)))
    , dmChannels : SeqDict (Id UserId) (SeqDict (Id ChannelMessageId) (Message ChannelMessageId (Id UserId) (Id ChannelId)))
    , dmThreads :
        SeqDict
            ( Id UserId, Id ChannelMessageId )
            (SeqDict (Id ThreadMessageId) (Message ThreadMessageId (Id UserId) (Id ChannelId)))
    , discordGuildChannels :
        SeqDict
            ( Discord.Id Discord.GuildId, Discord.Id Discord.ChannelId )
            (SeqDict (Id ChannelMessageId) (Message ChannelMessageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId)))
    , discordGuildThreads :
        SeqDict
            ( Discord.Id Discord.GuildId, Discord.Id Discord.ChannelId, Id ChannelMessageId )
            (SeqDict (Id ThreadMessageId) (Message ThreadMessageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId)))
    , discordDmChannels :
        SeqDict
            (Discord.Id Discord.PrivateChannelId)
            (SeqDict (Id ChannelMessageId) (Message ChannelMessageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId)))
    , discordUsers : SeqDict (Discord.Id Discord.UserId) DiscordFrontendUser
    , slackChannels :
        SeqDict
            ( Slack.Id Slack.TeamId, Slack.Id Slack.ChannelId )
            (SeqDict (Id ChannelMessageId) (Message ChannelMessageId (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId)))
    , slackThreads :
        SeqDict
            ( Slack.Id Slack.TeamId, Slack.Id Slack.ChannelId, Id ChannelMessageId )
            (SeqDict (Id ThreadMessageId) (Message ThreadMessageId (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId)))
    , slackDmChannels :
        SeqDict
            (Slack.Id Slack.DmChannelId)
            (SeqDict (Id ChannelMessageId) (Message ChannelMessageId (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId)))
    , slackDmThreads :
        SeqDict
            ( Slack.Id Slack.DmChannelId, Id ChannelMessageId )
            (SeqDict (Id ThreadMessageId) (Message ThreadMessageId (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId)))
    }


type alias ViewDiscordGuildData messageId =
    { messages : SeqDict (Id messageId) (Message messageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId))
    , newUsers : SeqDict (Discord.Id Discord.UserId) DiscordFrontendUser
    }


type alias SlackFrontendUser =
    { name : PersonName
    , icon : Maybe FileHash
    , color : UserColor
    , teamId : Slack.Id Slack.TeamId
    }


slackBasicUserToFrontend : Slack.User -> Maybe FileHash -> SlackFrontendUser
slackBasicUserToFrontend user icon =
    { name = slackUserName user, icon = icon, color = RichText.defaultColor, teamId = user.teamId }


slackUserName : Slack.User -> PersonName
slackUserName user =
    (if user.displayName /= "" then
        user.displayName

     else if user.realName /= "" then
        user.realName

     else
        user.name
    )
        |> PersonName.fromStringLossy


type alias DiscordFrontendUser =
    { name : PersonName
    , icon : Maybe FileHash
    , color : UserColor
    }


isViewing : AnyGuildOrDmId -> ThreadRoute -> Viewing -> Bool
isViewing guildOrDmId threadRoute viewing =
    case ( viewing, threadRoute ) of
        ( Viewing_Dm data, NoThread ) ->
            guildOrDmId == GuildOrDmId (GuildOrDmId_Dm data.id)

        ( Viewing_DmThread data, ViewThread threadId ) ->
            guildOrDmId == GuildOrDmId (GuildOrDmId_Dm { otherUserId = data.id.otherUserId }) && data.id.threadId == threadId

        ( Viewing_DiscordDm data, NoThread ) ->
            guildOrDmId == DiscordGuildOrDmId (DiscordGuildOrDmId_Dm { currentUserId = data.id.currentUserId, channelId = data.id.channelId })

        ( Viewing_Channel data, NoThread ) ->
            guildOrDmId == GuildOrDmId (GuildOrDmId_Guild data.id)

        ( Viewing_ChannelThread data, ViewThread threadId ) ->
            (guildOrDmId == GuildOrDmId (GuildOrDmId_Guild { guildId = data.id.guildId, channelId = data.id.channelId }))
                && (data.id.threadId == threadId)

        ( Viewing_DiscordChannel data, NoThread ) ->
            guildOrDmId == DiscordGuildOrDmId (DiscordGuildOrDmId_Guild data.id)

        ( Viewing_DiscordChannelThread data, ViewThread threadId ) ->
            guildOrDmId
                == DiscordGuildOrDmId
                    (DiscordGuildOrDmId_Guild
                        { currentUserId = data.id.currentUserId
                        , guildId = data.id.guildId
                        , channelId = data.id.channelId
                        }
                    )
                && (data.id.threadId == threadId)

        ( Viewing_SlackChannel data, NoThread ) ->
            guildOrDmId == SlackGuildOrDmId (SlackGuildOrDmId_Workspace data.id)

        ( Viewing_SlackDm data, NoThread ) ->
            guildOrDmId == SlackGuildOrDmId (SlackGuildOrDmId_Dm data.id)

        ( Viewing_SlackChannelThread data, ViewThread threadId ) ->
            guildOrDmId == SlackGuildOrDmId (SlackGuildOrDmId_Workspace data.id) && data.threadId == threadId

        ( Viewing_SlackDmThread data, ViewThread threadId ) ->
            guildOrDmId == SlackGuildOrDmId (SlackGuildOrDmId_Dm data.id) && data.threadId == threadId

        _ ->
            False


{-| Move the unread divider of the conversation being looked at onto a channel message.
The thread kinds count their messages separately, so they keep the divider they already had.
-}
setPreviouslyLastViewedChannelMessage : Id ChannelMessageId -> Viewing -> Viewing
setPreviouslyLastViewedChannelMessage messageId viewing =
    case viewing of
        Viewing_Dm data ->
            Viewing_Dm { data | previouslyLastViewedMessage = PreviouslyLastViewedMessage messageId }

        Viewing_DiscordDm data ->
            Viewing_DiscordDm { data | previouslyLastViewedMessage = PreviouslyLastViewedMessage messageId }

        Viewing_Channel data ->
            Viewing_Channel { data | previouslyLastViewedMessage = PreviouslyLastViewedMessage messageId }

        Viewing_DiscordChannel data ->
            Viewing_DiscordChannel { data | previouslyLastViewedMessage = PreviouslyLastViewedMessage messageId }

        Viewing_SlackChannel data ->
            Viewing_SlackChannel { data | previouslyLastViewedMessage = PreviouslyLastViewedMessage messageId }

        Viewing_SlackDm data ->
            Viewing_SlackDm { data | previouslyLastViewedMessage = PreviouslyLastViewedMessage messageId }

        Viewing_SlackChannelThread _ ->
            viewing

        Viewing_SlackDmThread _ ->
            viewing

        Viewing_DmThread _ ->
            viewing

        Viewing_ChannelThread _ ->
            viewing

        Viewing_DiscordChannelThread _ ->
            viewing

        Viewing_None ->
            viewing

        Viewing_Overview ->
            viewing


{-| Move the unread divider of the conversation being looked at onto a thread message.
-}
setPreviouslyLastViewedThreadMessage : Id ThreadMessageId -> Viewing -> Viewing
setPreviouslyLastViewedThreadMessage messageId viewing =
    case viewing of
        Viewing_DmThread data ->
            Viewing_DmThread { data | previouslyLastViewedMessage = PreviouslyLastViewedMessage messageId }

        Viewing_ChannelThread data ->
            Viewing_ChannelThread { data | previouslyLastViewedMessage = PreviouslyLastViewedMessage messageId }

        Viewing_DiscordChannelThread data ->
            Viewing_DiscordChannelThread { data | previouslyLastViewedMessage = PreviouslyLastViewedMessage messageId }

        Viewing_SlackChannelThread data ->
            Viewing_SlackChannelThread { data | previouslyLastViewedMessage = PreviouslyLastViewedMessage messageId }

        Viewing_SlackDmThread data ->
            Viewing_SlackDmThread { data | previouslyLastViewedMessage = PreviouslyLastViewedMessage messageId }

        Viewing_Dm _ ->
            viewing

        Viewing_DiscordDm _ ->
            viewing

        Viewing_Channel _ ->
            viewing

        Viewing_DiscordChannel _ ->
            viewing

        Viewing_SlackChannel _ ->
            viewing

        Viewing_SlackDm _ ->
            viewing

        Viewing_None ->
            viewing

        Viewing_Overview ->
            viewing


isViewingGame : GuildOrDmId -> Id ChannelMessageId -> Viewing -> Bool
isViewingGame guildOrDmId matchId viewing =
    case viewing of
        Viewing_None ->
            False

        Viewing_Dm data ->
            case data.channelHeaderTab of
                Just (ChannelHeaderTab_Games (Just viewingMatchId) _) ->
                    isViewing (GuildOrDmId guildOrDmId) NoThread viewing && (matchId == viewingMatchId)

                _ ->
                    False

        Viewing_DmThread _ ->
            False

        Viewing_DiscordDm _ ->
            False

        Viewing_Channel data ->
            case data.channelHeaderTab of
                Just (ChannelHeaderTab_Games (Just viewingMatchId) _) ->
                    isViewing (GuildOrDmId guildOrDmId) NoThread viewing && (matchId == viewingMatchId)

                _ ->
                    False

        Viewing_ChannelThread _ ->
            False

        Viewing_DiscordChannel _ ->
            False

        Viewing_DiscordChannelThread _ ->
            False

        Viewing_SlackChannel _ ->
            False

        Viewing_SlackDm _ ->
            False

        Viewing_SlackChannelThread _ ->
            False

        Viewing_SlackDmThread _ ->
            False

        Viewing_Overview ->
            False


type ToBeFilledInByBackend a
    = EmptyPlaceholder
    | FilledInByBackend a


init : Time.Posix -> SessionId -> Id UserId -> UserAgent -> UserSession
init time sessionId userId userAgent =
    { userId = userId
    , notificationMode = NoNotifications
    , pushSubscription = NotSubscribed
    , userAgent = userAgent
    , sessionIdHash = SessionIdHash.fromSessionId sessionId
    , signedInAt = time
    , lastClientDisconnect = Nothing
    , expandedUserOptions = SeqSet.fromList [ UserOption_Settings ]
    , savedSheepGameQuestions = IdArray.empty
    , lastViewedGuild = Nothing
    }


expandUserOptionSection : UserOptionSection -> { collapseOthers : Bool } -> UserSession -> UserSession
expandUserOptionSection section { collapseOthers } session =
    { session
        | expandedUserOptions =
            if collapseOthers then
                SeqSet.singleton section

            else
                SeqSet.insert section session.expandedUserOptions
    }


collapseUserOptionSection : UserOptionSection -> UserSession -> UserSession
collapseUserOptionSection section session =
    { session | expandedUserOptions = SeqSet.remove section session.expandedUserOptions }


setLastViewedGuild : Viewing -> UserSession -> UserSession
setLastViewedGuild viewing session =
    case viewing of
        Viewing_Channel data ->
            { session | lastViewedGuild = Just (LastViewedGuild data.id.guildId) }

        Viewing_ChannelThread data ->
            { session | lastViewedGuild = Just (LastViewedGuild data.id.guildId) }

        Viewing_DiscordChannel data ->
            { session | lastViewedGuild = Just (LastViewedDiscordGuild data.id.guildId) }

        Viewing_DiscordChannelThread data ->
            { session | lastViewedGuild = Just (LastViewedDiscordGuild data.id.guildId) }

        Viewing_Dm _ ->
            session

        Viewing_DmThread _ ->
            session

        Viewing_DiscordDm _ ->
            session

        Viewing_SlackChannel data ->
            { session | lastViewedGuild = Just (LastViewedSlackWorkspace data.id.teamId) }

        Viewing_SlackDm _ ->
            session

        Viewing_SlackChannelThread data ->
            { session | lastViewedGuild = Just (LastViewedSlackWorkspace data.id.teamId) }

        Viewing_SlackDmThread _ ->
            session

        Viewing_None ->
            session

        Viewing_Overview ->
            session


setSheepGameQuestions : IdArray QuestionId SheepGameQuestion -> UserSession -> UserSession
setSheepGameQuestions questions session =
    { session | savedSheepGameQuestions = questions }


{-| Push services refuse a payload over about 3 KB, and the web-push crate refuses anything
over 3052 bytes before sending it. The text goes into that payload as UTF-8 (up to 4 bytes a
character) and, in an encrypted DM, is base64 encoded on top, so it's cut well short of that.
-}
truncatePushNotificationText : String -> String
truncatePushNotificationText text =
    let
        chars : List Char
        chars =
            String.toList text
    in
    if List.length chars > 400 then
        String.fromList (List.take 399 chars) ++ "…"

    else
        text
