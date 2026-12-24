module Broadcast exposing
    ( PushNotification
    , PushNotificationBody(..)
    , adminUserId
    , backendSentDm
    , broadcastDm
    , discordDmNotification
    , discordGuildMessageNotification
    , e2eeRequestNotification
    , encryptedDmNotification
    , gameStartedDmNotification
    , gameStartedGuildNotification
    , getSessionFromSessionIdHash
    , getUserFromSessionId
    , messageNotification
    , notificationAlt
    , notificationEmailContent
    , notificationEmailSubject
    , pushNotification
    , pushNotificationCodec
    , repliedToData
    , slackMentionedMembers
    , slackMessageNotification
    , toAdmins
    , toDiscordDmChannel
    , toDiscordDmChannelExcludingOne
    , toDiscordGuild
    , toDiscordGuildCategory
    , toDiscordGuildChannel
    , toDiscordGuildChannelExcludingOne
    , toDmChannel
    , toDmChannelExcludingOne
    , toEveryone
    , toEveryoneWhoCanSeeDiscordUser
    , toEveryoneWhoCanSeeUser
    , toEveryoneWhoCanSeeUserIncludingUser
    , toGuild
    , toGuildExcludingOne
    , toOtherAdmins
    , toSession
    , toSlack
    , toSlackExcludingOne
    , toSlackTeam
    , toUser
    , toUserAlt
    , userGetAllConnections
    , usersViewing
    , usersViewingDiscordChannel
    , usersViewingDiscordDm
    , usersViewingSlackConversation
    )

import ChannelName
import Codec exposing (Codec)
import Discord
import DiscordUserData exposing (DiscordUserData(..))
import DmChannel
import DmChannelId
import Drawing
import Duration
import Effect.Command as Command exposing (BackendOnly, Command)
import Effect.Http as Http
import Effect.Lamdera as Lamdera exposing (ClientId, SessionId)
import Effect.Task as Task exposing (Task)
import Effect.Time as Time
import Email.Html
import Email.Html.Attributes
import EmailAddress exposing (EmailAddress)
import Emoji exposing (EmojiOrCustomEmoji)
import Encryption exposing (EncryptedData)
import Env
import FileStatus exposing (Attachment, FileHash, FileId)
import Game
import Id exposing (ChannelId, ChannelMessageId, GamePublicId, GuildId, GuildOrDmId(..), Id, SlackGuildOrDmId(..), StickerId, ThreadRoute(..), UserId, Viewing_ChannelId, Viewing_DmId)
import IdArray exposing (IdArray)
import List.Nonempty exposing (Nonempty)
import Local exposing (ChangeId)
import LocalState exposing (PrivateVapidKey(..))
import MembersAndOwner exposing (IsMember(..))
import Message exposing (Message(..), ThreadRouteWithRepliedTo(..), UserTextMessageData)
import MuteSettings
import MyUi
import NonemptyDict
import NonemptySet
import OneToOne exposing (OneToOne)
import PersonName
import Ports exposing (SubscribeData)
import Postmark
import RichText exposing (RichText)
import Route exposing (ChannelRoute(..), ChannelsVisibleOnMobile(..), DiscordChannelRoute(..), Route(..), ShowChannelSettings(..), SlackChannelRoute(..), ThreadRouteWithFriends(..))
import SecretId exposing (SecretId, ServerSecret)
import SeqDict exposing (SeqDict)
import SeqSet exposing (SeqSet)
import SessionIdHash exposing (SessionIdHash)
import Slack
import Sticker exposing (StickerData)
import String.Nonempty exposing (NonemptyString(..))
import Thread exposing (BackendThread)
import Types exposing (BackendModel, BackendMsg(..), LocalChange(..), LocalMsg(..), RepliedToData(..), ServerChange(..), SlackUserData(..), ToFrontend(..))
import Unsafe
import Url
import User exposing (BackendUser, BackendUserStatus(..), EmailNotifications(..), FrontendUser)
import UserSession exposing (NotificationMode(..), PushSubscription(..), UserSession)


adminUserId : Id UserId
adminUserId =
    Id.fromInt 0


toGuildExcludingOne : ClientId -> Id GuildId -> LocalMsg -> BackendModel -> Command BackendOnly ToFrontend msg
toGuildExcludingOne clientToSkip guildId msg model =
    List.filterMap
        (\clientId ->
            if clientToSkip == clientId then
                Nothing

            else
                ChangeBroadcast msg
                    |> Lamdera.sendToFrontend clientId
                    |> Just
        )
        (guildConnections guildId model)
        |> Command.batch


toDiscordGuildChannelExcludingOne :
    ClientId
    -> Discord.Id Discord.GuildId
    -> Discord.Id Discord.ChannelId
    -> LocalMsg
    -> BackendModel
    -> Command BackendOnly ToFrontend msg
toDiscordGuildChannelExcludingOne clientToSkip guildId channelId msg model =
    List.filterMap
        (\clientId ->
            if clientToSkip == clientId then
                Nothing

            else
                ChangeBroadcast msg
                    |> Lamdera.sendToFrontend clientId
                    |> Just
        )
        (discordGuildChannelConnections guildId channelId model)
        |> Command.batch


guildConnections : Id GuildId -> BackendModel -> List ClientId
guildConnections guildId model =
    case SeqDict.get guildId model.guilds of
        Just guild ->
            List.concatMap
                (\member ->
                    List.concatMap
                        (\( _, clientIds ) -> List.Nonempty.toList clientIds)
                        (userConnections member model)
                )
                (MembersAndOwner.membersAndOwner guild.membersAndOwner)

        Nothing ->
            []


discordGuildChannelConnections : Discord.Id Discord.GuildId -> Discord.Id Discord.ChannelId -> BackendModel -> List ClientId
discordGuildChannelConnections guildId channelId model =
    case SeqDict.get guildId model.discordGuilds of
        Just guild ->
            case SeqDict.get channelId guild.channels of
                Just channel ->
                    List.foldl
                        (\member set ->
                            case SeqDict.get member model.discordUsers of
                                Just (FullData discordUser) ->
                                    if LocalState.canViewDiscordChannel guildId channel guild member then
                                        SeqSet.insert discordUser.linkedTo set

                                    else
                                        set

                                _ ->
                                    set
                        )
                        SeqSet.empty
                        (MembersAndOwner.membersAndOwner guild.membersAndOwner)
                        |> SeqSet.toList
                        |> List.concatMap
                            (\linkedTo ->
                                List.concatMap
                                    (\( _, clientIds ) -> List.Nonempty.toList clientIds)
                                    (userConnections linkedTo model)
                            )

                Nothing ->
                    []

        Nothing ->
            []


discordGuildConnections : Discord.Id Discord.GuildId -> BackendModel -> List ClientId
discordGuildConnections guildId model =
    case SeqDict.get guildId model.discordGuilds of
        Just guild ->
            List.foldl
                (\member set ->
                    case SeqDict.get member model.discordUsers of
                        Just (FullData discordUser) ->
                            SeqSet.insert discordUser.linkedTo set

                        _ ->
                            set
                )
                SeqSet.empty
                (MembersAndOwner.membersAndOwner guild.membersAndOwner)
                |> SeqSet.toList
                |> List.concatMap
                    (\linkedTo ->
                        List.concatMap
                            (\( _, clientIds ) -> List.Nonempty.toList clientIds)
                            (userConnections linkedTo model)
                    )

        Nothing ->
            []


discordDmConnections : Discord.Id Discord.PrivateChannelId -> BackendModel -> List ClientId
discordDmConnections channelId model =
    case SeqDict.get channelId model.discordDmChannels of
        Just channel ->
            NonemptyDict.keys channel.members
                |> List.Nonempty.foldl
                    (\member set ->
                        case SeqDict.get member model.discordUsers of
                            Just (FullData discordUser) ->
                                SeqSet.insert discordUser.linkedTo set

                            _ ->
                                set
                    )
                    SeqSet.empty
                |> SeqSet.toList
                |> List.concatMap
                    (\linkedTo ->
                        List.concatMap
                            (\( _, clientIds ) -> List.Nonempty.toList clientIds)
                            (userConnections linkedTo model)
                    )

        Nothing ->
            []


{-| Everyone who has linked a Slack account that can see the channel or DM.
-}
slackConnections : SlackGuildOrDmId -> BackendModel -> List ClientId
slackConnections guildOrDmId model =
    let
        viewers : List (Slack.Id Slack.UserId)
        viewers =
            case guildOrDmId of
                SlackGuildOrDmId_Workspace { teamId, channelId } ->
                    case LocalState.getSlackWorkspaceAndChannel teamId channelId model of
                        Just ( _, channel ) ->
                            SeqSet.toList channel.linkedMembers

                        Nothing ->
                            []

                SlackGuildOrDmId_Dm { channelId } ->
                    case SeqDict.get channelId model.slackDmChannels of
                        Just dmChannel ->
                            NonemptySet.toList dmChannel.members

                        Nothing ->
                            []
    in
    List.foldl
        (\slackUserId set ->
            case SeqDict.get slackUserId model.slackUsers of
                Just (SlackFullData slackUser) ->
                    SeqSet.insert slackUser.linkedTo set

                _ ->
                    set
        )
        SeqSet.empty
        viewers
        |> SeqSet.toList
        |> List.concatMap
            (\linkedTo ->
                List.concatMap
                    (\( _, clientIds ) -> List.Nonempty.toList clientIds)
                    (userConnections linkedTo model)
            )


toSlack : SlackGuildOrDmId -> LocalMsg -> BackendModel -> Command BackendOnly ToFrontend msg
toSlack guildOrDmId msg model =
    List.map
        (\clientId -> ChangeBroadcast msg |> Lamdera.sendToFrontend clientId)
        (slackConnections guildOrDmId model)
        |> Command.batch


{-| Everyone who has linked a Slack account in the workspace.
-}
toSlackTeam : Slack.Id Slack.TeamId -> LocalMsg -> BackendModel -> Command BackendOnly ToFrontend msg
toSlackTeam teamId msg model =
    SeqDict.foldl
        (\_ slackUser set ->
            case slackUser of
                SlackFullData linkedUser ->
                    if linkedUser.user.teamId == teamId then
                        SeqSet.insert linkedUser.linkedTo set

                    else
                        set

                SlackBasicData _ ->
                    set
        )
        SeqSet.empty
        model.slackUsers
        |> SeqSet.toList
        |> List.concatMap
            (\linkedTo ->
                List.concatMap
                    (\( _, clientIds ) -> List.Nonempty.toList clientIds)
                    (userConnections linkedTo model)
            )
        |> List.map (\clientId -> ChangeBroadcast msg |> Lamdera.sendToFrontend clientId)
        |> Command.batch


toSlackExcludingOne : ClientId -> SlackGuildOrDmId -> LocalMsg -> BackendModel -> Command BackendOnly ToFrontend msg
toSlackExcludingOne clientToSkip guildOrDmId msg model =
    List.filterMap
        (\clientId ->
            if clientToSkip == clientId then
                Nothing

            else
                ChangeBroadcast msg
                    |> Lamdera.sendToFrontend clientId
                    |> Just
        )
        (slackConnections guildOrDmId model)
        |> Command.batch


toDiscordDmChannelExcludingOne : ClientId -> Discord.Id Discord.PrivateChannelId -> LocalMsg -> BackendModel -> Command BackendOnly ToFrontend msg
toDiscordDmChannelExcludingOne clientToSkip channelId msg model =
    List.filterMap
        (\clientId ->
            if clientToSkip == clientId then
                Nothing

            else
                ChangeBroadcast msg
                    |> Lamdera.sendToFrontend clientId
                    |> Just
        )
        (discordDmConnections channelId model)
        |> Command.batch


toDiscordDmChannel : Discord.Id Discord.PrivateChannelId -> LocalMsg -> BackendModel -> Command BackendOnly ToFrontend msg
toDiscordDmChannel channelId msg model =
    List.map
        (\clientId -> ChangeBroadcast msg |> Lamdera.sendToFrontend clientId)
        (discordDmConnections channelId model)
        |> Command.batch


toGuild : Id GuildId -> LocalMsg -> BackendModel -> Command BackendOnly ToFrontend msg
toGuild guildId msg model =
    List.map
        (\clientId -> ChangeBroadcast msg |> Lamdera.sendToFrontend clientId)
        (guildConnections guildId model)
        |> Command.batch


toDiscordGuildChannel :
    Discord.Id Discord.GuildId
    -> Discord.Id Discord.ChannelId
    -> LocalMsg
    -> BackendModel
    -> Command BackendOnly ToFrontend msg
toDiscordGuildChannel guildId channelId msg model =
    List.map
        (\otherClientId -> ChangeBroadcast msg |> Lamdera.sendToFrontend otherClientId)
        (discordGuildChannelConnections guildId channelId model)
        |> Command.batch


{-| Everyone who can see at least one channel in the category.
-}
toDiscordGuildCategory :
    Discord.Id Discord.GuildId
    -> Discord.Id Discord.ChannelId
    -> LocalMsg
    -> BackendModel
    -> Command BackendOnly ToFrontend msg
toDiscordGuildCategory guildId categoryId msg model =
    case SeqDict.get guildId model.discordGuilds of
        Just guild ->
            SeqDict.foldl
                (\channelId channel set ->
                    if channel.parentId == Just categoryId then
                        List.foldl SeqSet.insert set (discordGuildChannelConnections guildId channelId model)

                    else
                        set
                )
                SeqSet.empty
                guild.channels
                |> SeqSet.toList
                |> List.map (\clientId -> ChangeBroadcast msg |> Lamdera.sendToFrontend clientId)
                |> Command.batch

        Nothing ->
            Command.none


toDiscordGuild : Discord.Id Discord.GuildId -> LocalMsg -> BackendModel -> Command BackendOnly ToFrontend msg
toDiscordGuild guildId msg model =
    List.map
        (\otherClientId -> ChangeBroadcast msg |> Lamdera.sendToFrontend otherClientId)
        (discordGuildConnections guildId model)
        |> Command.batch


toSession : SessionId -> ServerChange -> BackendModel -> Command BackendOnly ToFrontend msg
toSession sessionId msg model =
    let
        toFrontend : ToFrontend
        toFrontend =
            ServerChange msg |> ChangeBroadcast
    in
    case SeqDict.get sessionId model.connections of
        Just connections ->
            NonemptyDict.keys connections
                |> List.Nonempty.toList
                |> List.map (\clientId -> Lamdera.sendToFrontend clientId toFrontend)
                |> Command.batch

        Nothing ->
            Command.none


toEveryone : ClientId -> ServerChange -> BackendModel -> Command BackendOnly ToFrontend msg
toEveryone clientToSkip serverChange model =
    let
        toFrontend : ToFrontend
        toFrontend =
            ChangeBroadcast (ServerChange serverChange)
    in
    SeqDict.filterMap
        (\sessionId _ ->
            case SeqDict.get sessionId model.connections of
                Just clientIds ->
                    List.filterMap
                        (\( otherClientId, _ ) ->
                            if clientToSkip == otherClientId then
                                Nothing

                            else
                                Lamdera.sendToFrontend otherClientId toFrontend |> Just
                        )
                        (NonemptyDict.toList clientIds)
                        |> Command.batch
                        |> Just

                Nothing ->
                    Nothing
        )
        model.sessions
        |> SeqDict.values
        |> Command.batch


toUser : Maybe ClientId -> Maybe SessionId -> Id UserId -> LocalMsg -> BackendModel -> Command BackendOnly ToFrontend msg
toUser clientToSkip sessionToSkip userId msg model =
    SeqDict.filterMap
        (\sessionId otherUserSession ->
            if sessionToSkip /= Just sessionId && userId == otherUserSession.userId then
                case SeqDict.get sessionId model.connections of
                    Just clientIds ->
                        List.filterMap
                            (\( otherClientId, _ ) ->
                                if clientToSkip == Just otherClientId then
                                    Nothing

                                else
                                    ChangeBroadcast msg
                                        |> Lamdera.sendToFrontend otherClientId
                                        |> Just
                            )
                            (NonemptyDict.toList clientIds)
                            |> Command.batch
                            |> Just

                    Nothing ->
                        Nothing

            else
                Nothing
        )
        model.sessions
        |> SeqDict.values
        |> Command.batch


toUserAlt : Id UserId -> (UserSession -> LocalState.ConnectionData -> LocalMsg) -> BackendModel -> Command BackendOnly ToFrontend msg
toUserAlt userId sessionToMsg model =
    SeqDict.filterMap
        (\sessionId otherUserSession ->
            if userId == otherUserSession.userId then
                case SeqDict.get sessionId model.connections of
                    Just clientIds ->
                        List.map
                            (\( otherClientId, connection ) ->
                                sessionToMsg otherUserSession connection
                                    |> ChangeBroadcast
                                    |> Lamdera.sendToFrontend otherClientId
                            )
                            (NonemptyDict.toList clientIds)
                            |> Command.batch
                            |> Just

                    Nothing ->
                        Nothing

            else
                Nothing
        )
        model.sessions
        |> SeqDict.values
        |> Command.batch


toAdmins : BackendModel -> LocalMsg -> Command BackendOnly ToFrontend msg
toAdmins model broadcastMsg =
    List.concatMap
        (\( sessionId, clientIds ) ->
            case getUserFromSessionId sessionId model of
                Just ( _, user ) ->
                    if user.isAdmin then
                        NonemptyDict.toList clientIds
                            |> List.map
                                (\( clientId2, _ ) ->
                                    ChangeBroadcast broadcastMsg
                                        |> Lamdera.sendToFrontend clientId2
                                )

                    else
                        []

                Nothing ->
                    []
        )
        (SeqDict.toList model.connections)
        |> Command.batch


toOtherAdmins : ClientId -> BackendModel -> LocalMsg -> Command BackendOnly ToFrontend msg
toOtherAdmins currentClientId model broadcastMsg =
    List.concatMap
        (\( sessionId, clientIds ) ->
            case getUserFromSessionId sessionId model of
                Just ( _, user ) ->
                    if user.isAdmin then
                        NonemptyDict.toList clientIds
                            |> List.filterMap
                                (\( clientId2, _ ) ->
                                    if clientId2 == currentClientId then
                                        Nothing

                                    else
                                        ChangeBroadcast broadcastMsg
                                            |> Lamdera.sendToFrontend clientId2
                                            |> Just
                                )

                    else
                        []

                Nothing ->
                    []
        )
        (SeqDict.toList model.connections)
        |> Command.batch


getUserFromSessionId : SessionId -> BackendModel -> Maybe ( UserSession, BackendUser )
getUserFromSessionId sessionId model =
    SeqDict.get sessionId model.sessions
        |> Maybe.andThen (\session -> NonemptyDict.get session.userId model.users |> Maybe.map (Tuple.pair session))


userConnections : Id UserId -> BackendModel -> List ( UserSession, Nonempty ClientId )
userConnections userId model =
    SeqDict.foldl
        (\sessionId session list ->
            if session.userId == userId then
                case SeqDict.get sessionId model.connections of
                    Just connection ->
                        ( session, NonemptyDict.keys connection ) :: list

                    Nothing ->
                        list

            else
                list
        )
        []
        model.sessions


getSessionFromSessionIdHash : SessionIdHash -> BackendModel -> Maybe ( SessionId, UserSession )
getSessionFromSessionIdHash sessionIdHash model =
    SeqDict.foldl
        (\sessionId session state ->
            case state of
                Just _ ->
                    state

                Nothing ->
                    if session.sessionIdHash == sessionIdHash then
                        Just ( sessionId, session )

                    else
                        Nothing
        )
        Nothing
        model.sessions


messageNotification :
    SeqSet (Id UserId)
    -> Time.Posix
    -> Id UserId
    -> Viewing_ChannelId
    -> ThreadRoute
    -> UserTextMessageData messageId (Id UserId) (Id ChannelId)
    -> List (Id UserId)
    -> BackendModel
    -> ( SeqDict SessionId UserSession, List (Command BackendOnly toMsg BackendMsg) )
messageNotification usersMentioned time sender id threadRoute message members model =
    let
        plainText : String
        plainText =
            RichText.toString Time.utc True (NonemptyDict.toSeqDict model.users) channels message.content.content

        channels : SeqDict ( Id ChannelId, Maybe (Id ChannelMessageId) ) { name : String }
        channels =
            case SeqDict.get id.guildId model.guilds of
                Just guild ->
                    LocalState.guildChannelNames Time.utc (NonemptyDict.toSeqDict model.users) guild.channels

                Nothing ->
                    SeqDict.empty

        alwaysNotify : SeqSet (Id UserId)
        alwaysNotify =
            List.filter
                (\userId ->
                    case NonemptyDict.get userId model.users of
                        Just user ->
                            SeqSet.member id.guildId user.notifyOnAllMessages

                        Nothing ->
                            False
                )
                members
                |> SeqSet.fromList

        threadRouteWithFriends : ThreadRouteWithFriends
        threadRouteWithFriends =
            case threadRoute of
                NoThread ->
                    NoThreadWithFriends Nothing HideChannelSettings

                ViewThread threadId ->
                    ViewThreadWithFriends threadId Nothing HideChannelSettings
    in
    SeqSet.union alwaysNotify usersMentioned
        |> SeqSet.remove sender
        |> SeqSet.foldl
            (\userId2 ( sessions, cmds ) ->
                let
                    isViewing =
                        List.any
                            (\connection ->
                                case ( connection.currentlyViewing, threadRoute ) of
                                    ( UserSession.Viewing_Channel data, NoThread ) ->
                                        data.id == id

                                    ( UserSession.Viewing_ChannelThread data, ViewThread threadId ) ->
                                        data.id.guildId == id.guildId && data.id.channelId == id.channelId && data.id.threadId == threadId

                                    _ ->
                                        False
                            )
                            (userGetAllConnections userId2 model)
                in
                if isViewing then
                    ( sessions, cmds )

                else
                    case NonemptyDict.get sender model.users of
                        Just user2 ->
                            notification
                                time
                                userId2
                                (PersonName.toString user2.name)
                                user2.icon
                                (\userId3 ->
                                    case NonemptyDict.get userId3 model.users of
                                        Just user3 ->
                                            PersonName.toString user3.name

                                        Nothing ->
                                            User.missingName
                                )
                                channels
                                plainText
                                (UserTextMessage message)
                                (GuildRoute
                                    id.guildId
                                    (ChannelRoute id.channelId threadRouteWithFriends Nothing)
                                    ChannelsHiddenOnMobile
                                    Nothing
                                    |> Just
                                )
                                sessions
                                model
                                |> Tuple.mapSecond (\a -> Command.batch a :: cmds)

                        Nothing ->
                            ( sessions, cmds )
            )
            ( model.sessions, [] )


discordGuildMessageNotification :
    SeqSet (Discord.Id Discord.UserId)
    -> Time.Posix
    -> Discord.Id Discord.UserId
    -> Discord.Id Discord.GuildId
    -> Discord.Id Discord.ChannelId
    -> ThreadRoute
    -> Message messageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId)
    -> List (Discord.Id Discord.UserId)
    -> BackendModel
    -> ( SeqDict SessionId UserSession, List (Command BackendOnly toMsg BackendMsg) )
discordGuildMessageNotification usersMentioned time sender guildId channelId threadRoute message members model =
    let
        channels : SeqDict ( Discord.Id Discord.ChannelId, Maybe (Id ChannelMessageId) ) { name : String }
        channels =
            case SeqDict.get guildId model.discordGuilds of
                Just guild ->
                    LocalState.discordGuildChannelNames Time.utc (DiscordUserData.names members model.discordUsers) guild.channels

                Nothing ->
                    SeqDict.empty

        senderData : Maybe DiscordUserData
        senderData =
            SeqDict.get sender model.discordUsers

        alwaysNotify : SeqSet (Discord.Id Discord.UserId)
        alwaysNotify =
            List.filter
                (\userId ->
                    case SeqDict.get userId model.discordUsers of
                        Just (FullData discordUser) ->
                            case NonemptyDict.get discordUser.linkedTo model.users of
                                Just user ->
                                    SeqSet.member guildId user.discordNotifyOnAllMessages

                                Nothing ->
                                    False

                        _ ->
                            False
                )
                members
                |> SeqSet.fromList

        threadRouteWithFriends : ThreadRouteWithFriends
        threadRouteWithFriends =
            case threadRoute of
                NoThread ->
                    NoThreadWithFriends Nothing HideChannelSettings

                ViewThread threadId ->
                    ViewThreadWithFriends threadId Nothing HideChannelSettings
    in
    SeqSet.union alwaysNotify usersMentioned
        |> SeqSet.remove sender
        |> SeqSet.foldl
            (\userId2 ( sessions, cmds ) ->
                case SeqDict.get userId2 model.discordUsers of
                    Just (FullData discordUser) ->
                        let
                            isViewing : Bool
                            isViewing =
                                List.any
                                    (\connection ->
                                        case ( connection.currentlyViewing, threadRoute ) of
                                            ( UserSession.Viewing_DiscordChannel data, NoThread ) ->
                                                data.id.guildId == guildId && data.id.channelId == channelId

                                            ( UserSession.Viewing_DiscordChannelThread data, ViewThread threadId ) ->
                                                data.id.guildId == guildId && data.id.channelId == channelId && data.id.threadId == threadId

                                            _ ->
                                                False
                                    )
                                    (userGetAllConnections discordUser.linkedTo model)
                        in
                        if isViewing then
                            ( sessions, cmds )

                        else
                            notification
                                time
                                discordUser.linkedTo
                                (case senderData of
                                    Just user ->
                                        DiscordUserData.username user

                                    Nothing ->
                                        User.missingName
                                )
                                (Maybe.andThen DiscordUserData.icon senderData)
                                (\userId3 ->
                                    case SeqDict.get userId3 model.discordUsers of
                                        Just user3 ->
                                            DiscordUserData.username user3

                                        Nothing ->
                                            User.missingName
                                )
                                channels
                                (case message of
                                    UserTextMessage message2 ->
                                        RichText.toStringWithGetter
                                            Time.utc
                                            DiscordUserData.username
                                            True
                                            model.discordUsers
                                            channels
                                            message2.content.content

                                    EncryptedUserTextMessage _ ->
                                        "Message is encrypted"

                                    UserJoinedMessage _ _ _ _ ->
                                        "New user joined!"

                                    DeletedMessage _ ->
                                        ""

                                    CallStarted callStarted ->
                                        LocalState.callStartedText callStarted.endedAt

                                    GameStarted gameStarted ->
                                        LocalState.gameStartedText gameStarted.gameType
                                )
                                message
                                (DiscordGuildRoute
                                    { currentDiscordUserId = userId2
                                    , guildId = guildId
                                    , channelRoute = DiscordChannel_ChannelRoute channelId threadRouteWithFriends Nothing
                                    , channelsVisible = ChannelsHiddenOnMobile
                                    , overlay = Nothing
                                    }
                                    |> Just
                                )
                                sessions
                                model
                                |> Tuple.mapSecond (\a -> Command.batch a :: cmds)

                    _ ->
                        ( sessions, cmds )
            )
            ( model.sessions, [] )


{-| Everyone with a client open on this conversation right now. A message arriving in it
shouldn't leave them with something unread, so they need their last viewed message moved
along with it.
-}
usersViewing : Id.AnyGuildOrDmId -> ThreadRoute -> BackendModel -> SeqSet (Id UserId)
usersViewing guildOrDmId threadRoute model =
    SeqDict.foldl
        (\sessionId session set ->
            case SeqDict.get sessionId model.connections of
                Just connections ->
                    if
                        NonemptyDict.values connections
                            |> List.Nonempty.any
                                (\connection ->
                                    UserSession.isViewing guildOrDmId threadRoute connection.currentlyViewing
                                )
                    then
                        SeqSet.insert session.userId set

                    else
                        set

                Nothing ->
                    set
        )
        SeqSet.empty
        model.sessions


{-| Everyone with a client open on this Discord channel right now, along with the id the
channel goes by for them. A Discord conversation keeps its unread state under the reader's
own Discord account rather than the account that wrote the message, so the id can't be taken
from the message.
-}
usersViewingDiscordChannel :
    Discord.Id Discord.GuildId
    -> Discord.Id Discord.ChannelId
    -> ThreadRoute
    -> BackendModel
    -> List ( Id UserId, Id.AnyGuildOrDmId )
usersViewingDiscordChannel guildId channelId threadRoute model =
    viewingConnections
        (\viewing ->
            case ( viewing, threadRoute ) of
                ( UserSession.Viewing_DiscordChannel data, NoThread ) ->
                    if data.id.guildId == guildId && data.id.channelId == channelId then
                        Id.DiscordGuildOrDmId (Id.DiscordGuildOrDmId_Guild data.id) |> Just

                    else
                        Nothing

                ( UserSession.Viewing_DiscordChannelThread data, ViewThread threadId ) ->
                    if data.id.guildId == guildId && data.id.channelId == channelId && data.id.threadId == threadId then
                        Id.DiscordGuildOrDmId
                            (Id.DiscordGuildOrDmId_Guild
                                { guildId = data.id.guildId
                                , channelId = data.id.channelId
                                , currentUserId = data.id.currentUserId
                                }
                            )
                            |> Just

                    else
                        Nothing

                _ ->
                    Nothing
        )
        model


{-| The same as `usersViewingDiscordChannel`, for a Discord DM channel.
-}
usersViewingDiscordDm :
    Discord.Id Discord.PrivateChannelId
    -> BackendModel
    -> List ( Id UserId, Id.AnyGuildOrDmId )
usersViewingDiscordDm channelId model =
    viewingConnections
        (\viewing ->
            case viewing of
                UserSession.Viewing_DiscordDm data ->
                    if data.id.channelId == channelId then
                        Id.DiscordGuildOrDmId (Id.DiscordGuildOrDmId_Dm data.id) |> Just

                    else
                        Nothing

                _ ->
                    Nothing
        )
        model


{-| Each viewer is keyed by their own linked Slack account, which is the id their last viewed
message is stored under.
-}
usersViewingSlackConversation : SlackGuildOrDmId -> ThreadRoute -> BackendModel -> List ( Id UserId, Id.AnyGuildOrDmId )
usersViewingSlackConversation guildOrDmId threadRoute model =
    viewingConnections
        (\viewing ->
            case ( viewing, guildOrDmId, threadRoute ) of
                ( UserSession.Viewing_SlackChannel data, SlackGuildOrDmId_Workspace { teamId, channelId }, NoThread ) ->
                    if data.id.teamId == teamId && data.id.channelId == channelId then
                        Id.SlackGuildOrDmId (SlackGuildOrDmId_Workspace data.id) |> Just

                    else
                        Nothing

                ( UserSession.Viewing_SlackDm data, SlackGuildOrDmId_Dm { channelId }, NoThread ) ->
                    if data.id.channelId == channelId then
                        Id.SlackGuildOrDmId (SlackGuildOrDmId_Dm data.id) |> Just

                    else
                        Nothing

                ( UserSession.Viewing_SlackChannelThread data, SlackGuildOrDmId_Workspace { teamId, channelId }, ViewThread threadId ) ->
                    if data.id.teamId == teamId && data.id.channelId == channelId && data.threadId == threadId then
                        Id.SlackGuildOrDmId (SlackGuildOrDmId_Workspace data.id) |> Just

                    else
                        Nothing

                ( UserSession.Viewing_SlackDmThread data, SlackGuildOrDmId_Dm { channelId }, ViewThread threadId ) ->
                    if data.id.channelId == channelId && data.threadId == threadId then
                        Id.SlackGuildOrDmId (SlackGuildOrDmId_Dm data.id) |> Just

                    else
                        Nothing

                _ ->
                    Nothing
        )
        model


viewingConnections :
    (UserSession.Viewing -> Maybe Id.AnyGuildOrDmId)
    -> BackendModel
    -> List ( Id UserId, Id.AnyGuildOrDmId )
viewingConnections toGuildOrDmId model =
    SeqDict.toList model.sessions
        |> List.concatMap
            (\( sessionId, session ) ->
                case SeqDict.get sessionId model.connections of
                    Just connections ->
                        NonemptyDict.values connections
                            |> List.Nonempty.toList
                            |> List.filterMap
                                (\connection ->
                                    toGuildOrDmId connection.currentlyViewing
                                        |> Maybe.map (Tuple.pair session.userId)
                                )

                    Nothing ->
                        []
            )


userGetAllConnections : Id UserId -> BackendModel -> List LocalState.ConnectionData
userGetAllConnections userId model =
    SeqDict.toList model.sessions
        |> List.concatMap
            (\( sessionId, session ) ->
                if session.userId == userId then
                    case SeqDict.get sessionId model.connections of
                        Just connection ->
                            NonemptyDict.values connection |> List.Nonempty.toList

                        Nothing ->
                            []

                else
                    []
            )


notification :
    Time.Posix
    -> Id UserId
    -> String
    -> Maybe FileHash
    -> (userId -> String)
    -> SeqDict ( channelId, Maybe (Id ChannelMessageId) ) { name : String }
    -> String
    -> Message messageId userId channelId
    -> Maybe Route
    -> SeqDict SessionId UserSession
    ->
        { a
            | serverSecret : SecretId ServerSecret
            , privateVapidKey : PrivateVapidKey
            , users : NonemptyDict.NonemptyDict (Id UserId) BackendUser
            , postmarkApiKey : Postmark.ApiKey
        }
    -> ( SeqDict SessionId UserSession, List (Command BackendOnly toMsg BackendMsg) )
notification time userToNotify title senderIcon userToString channels plainText message navigateTo sessions model =
    let
        -- Email notifications are a user setting (not a session setting like push
        -- notifications) so we send at most one email per notification, regardless
        -- of how many sessions the user has open.
        emailCmds : List (Command BackendOnly toMsg BackendMsg)
        emailCmds =
            case NonemptyDict.get userToNotify model.users of
                Just user ->
                    case ( user.emailNotifications, user.email ) of
                        ( NotifyMeWhenMentioned, UserHasEmail email ) ->
                            [ messageNotificationEmail
                                time
                                email
                                title
                                senderIcon
                                userToString
                                channels
                                navigateTo
                                plainText
                                message
                                model.postmarkApiKey
                            ]

                        _ ->
                            []

                Nothing ->
                    []
    in
    SeqDict.foldl
        (\sessionId session ( sessions2, cmds ) ->
            if session.userId == userToNotify then
                case ( session.notificationMode, session.pushSubscription ) of
                    ( PushNotifications, Subscribed pushSubscription _ ) ->
                        ( SeqDict.insert
                            sessionId
                            { session | pushSubscription = Subscribed pushSubscription time }
                            sessions2
                        , pushNotification
                            sessionId
                            session.userId
                            time
                            title
                            (UnencryptedBody plainText)
                            (case senderIcon of
                                Just icon ->
                                    FileStatus.fileUrl FileStatus.pngContent icon

                                Nothing ->
                                    Env.domain ++ "/cacheable/at-logo-no-background.png"
                            )
                            navigateTo
                            pushSubscription
                            model
                            :: cmds
                        )

                    _ ->
                        ( sessions2, cmds )

            else
                ( sessions2, cmds )
        )
        ( sessions, emailCmds )
        sessions


notificationAlt :
    Time.Posix
    -> Id UserId
    -> NonemptyString
    -> String
    -> PushNotificationBody
    -> String
    -> Email.Html.Html
    -> Maybe Route
    -> SeqDict SessionId UserSession
    ->
        { a
            | serverSecret : SecretId ServerSecret
            , privateVapidKey : PrivateVapidKey
            , users : NonemptyDict.NonemptyDict (Id UserId) BackendUser
            , postmarkApiKey : Postmark.ApiKey
        }
    -> ( SeqDict SessionId UserSession, List (Command BackendOnly toMsg BackendMsg) )
notificationAlt time userToNotify title icon pushNotificationText emailText emailHtml navigateTo sessions model =
    let
        emailCmds : List (Command BackendOnly toMsg BackendMsg)
        emailCmds =
            case NonemptyDict.get userToNotify model.users of
                Just user ->
                    case ( user.emailNotifications, user.email ) of
                        ( NotifyMeWhenMentioned, UserHasEmail email ) ->
                            [ Postmark.sendEmail
                                (SentNotificationEmail time email)
                                model.postmarkApiKey
                                { from = { name = "", email = notificationEmailFrom }
                                , to = List.Nonempty.fromElement { name = "", email = email }
                                , subject = title
                                , body = Postmark.BodyBoth emailHtml emailText
                                , messageStream = "outbound"
                                }
                            ]

                        _ ->
                            []

                Nothing ->
                    []
    in
    SeqDict.foldl
        (\sessionId session ( sessions2, cmds ) ->
            if session.userId == userToNotify then
                case ( session.notificationMode, session.pushSubscription ) of
                    ( PushNotifications, Subscribed pushSubscription _ ) ->
                        ( SeqDict.insert
                            sessionId
                            { session | pushSubscription = Subscribed pushSubscription time }
                            sessions2
                        , pushNotification
                            sessionId
                            session.userId
                            time
                            (String.Nonempty.toString title)
                            pushNotificationText
                            icon
                            navigateTo
                            pushSubscription
                            model
                            :: cmds
                        )

                    _ ->
                        ( sessions2, cmds )

            else
                ( sessions2, cmds )
        )
        ( sessions, emailCmds )
        sessions


{-| Send an email notifying a user that they were mentioned or sent a message.
Sent when the user has enabled email notifications in their settings.
-}
messageNotificationEmail :
    Time.Posix
    -> EmailAddress
    -> String
    -> Maybe FileHash
    -> (userId -> String)
    -> SeqDict ( channelId, Maybe (Id ChannelMessageId) ) { name : String }
    -> Maybe Route
    -> String
    -> Message messageId userId channelId
    -> Postmark.ApiKey
    -> Command BackendOnly toMsg BackendMsg
messageNotificationEmail time email senderName senderIcon userToString channels navigateTo plainText message postmarkApiKey =
    let
        helper subject body =
            Postmark.sendEmail
                (SentNotificationEmail time email)
                postmarkApiKey
                { from = { name = "", email = notificationEmailFrom }
                , to = List.Nonempty.fromElement { name = "", email = email }
                , subject = subject
                , body = body
                , messageStream = "outbound"
                }

        link =
            case navigateTo of
                Just navigateTo2 ->
                    Env.domain ++ Route.encode navigateTo2

                Nothing ->
                    Env.domain
    in
    case message of
        UserTextMessage data ->
            helper
                (notificationEmailSubject senderName)
                (Postmark.BodyBoth
                    (notificationEmailContent userToString channels senderName senderIcon link data.content.content data.content.attachedFiles)
                    (senderName ++ ": " ++ plainText ++ "\n\nOpen " ++ link ++ " to reply.")
                )

        EncryptedUserTextMessage _ ->
            helper
                (notificationEmailSubject senderName)
                (Postmark.BodyBoth
                    (notificationEmailContent userToString channels senderName senderIcon link RichText.messageIsEncrypted SeqDict.empty)
                    (senderName ++ ": " ++ plainText ++ "\n\nOpen " ++ link ++ " to reply.")
                )

        UserJoinedMessage _ _ _ _ ->
            helper
                (NonemptyString 'N' "ew user joined")
                (Postmark.BodyText (senderName ++ " joined!"))

        DeletedMessage _ ->
            Command.none

        CallStarted _ ->
            helper
                (NonemptyString 'C' "all started")
                (Postmark.BodyText (senderName ++ " started a call"))

        GameStarted _ ->
            helper
                (NonemptyString 'G' "ame started")
                (Postmark.BodyText (senderName ++ " started a game"))


notificationEmailSubject : String -> NonemptyString
notificationEmailSubject senderName =
    NonemptyString 'N' ("ew message from " ++ senderName)


{-| Render the message that triggered a notification roughly the way it looks in
at-chat: a dark message card with the sender's name in bold above the message
text. Email clients only support a small subset of CSS, so this sticks to inline
styles and basic block elements.
-}
notificationEmailContent :
    (userId -> String)
    -> SeqDict ( channelId, Maybe (Id ChannelMessageId) ) { name : String }
    -> String
    -> Maybe FileHash
    -> String
    -> Nonempty (RichText userId channelId)
    -> SeqDict (Id FileId) Attachment
    -> Email.Html.Html
notificationEmailContent userToString channels senderName senderIcon link content attachedFiles =
    -- A table rather than flexbox since plenty of email clients don't support the latter
    Email.Html.table
        [ Email.Html.Attributes.backgroundColor (MyUi.colorToStyle MyUi.background3)
        , Email.Html.Attributes.padding "8px"
        , Email.Html.Attributes.borderRadius "8px"
        , Email.Html.Attributes.fontFamily "Arial, Helvetica, sans-serif"
        , Email.Html.Attributes.attribute "role" "presentation"
        , Email.Html.Attributes.attribute "cellpadding" "0"
        , Email.Html.Attributes.attribute "cellspacing" "0"
        ]
        [ Email.Html.tr
            []
            [ Email.Html.td
                [ Email.Html.Attributes.attribute "valign" "top"
                , Email.Html.Attributes.style "vertical-align" "top"
                , Email.Html.Attributes.width (String.fromInt User.profileImageSize ++ "px")
                , Email.Html.Attributes.paddingRight "8px"
                ]
                [ Email.Html.img
                    [ Email.Html.Attributes.src
                        (case senderIcon of
                            Just icon ->
                                FileStatus.fileUrl FileStatus.pngContent icon

                            Nothing ->
                                Env.domain ++ "/cacheable/at-logo-no-background.png"
                        )
                    , Email.Html.Attributes.alt ""
                    , Email.Html.Attributes.attribute "width" (String.fromInt User.profileImageSize)
                    , Email.Html.Attributes.attribute "height" (String.fromInt User.profileImageSize)
                    , Email.Html.Attributes.width (String.fromInt User.profileImageSize ++ "px")
                    , Email.Html.Attributes.height (String.fromInt User.profileImageSize ++ "px")
                    , Email.Html.Attributes.borderRadius (String.fromInt User.profileImageRounding ++ "px")
                    , Email.Html.Attributes.style "display" "block"
                    ]
                    []
                ]
            , Email.Html.td
                [ Email.Html.Attributes.attribute "valign" "top"
                , Email.Html.Attributes.style "vertical-align" "top"
                ]
                [ Email.Html.div
                    [ Email.Html.Attributes.color (MyUi.colorToHex MyUi.white)
                    , Email.Html.Attributes.fontSize "16px"
                    , Email.Html.Attributes.paddingBottom "4px"
                    ]
                    [ Email.Html.strong [] [ Email.Html.text senderName ] ]
                , Email.Html.div
                    [ Email.Html.Attributes.color (MyUi.colorToHex MyUi.white)
                    , Email.Html.Attributes.fontSize "15px"
                    , Email.Html.Attributes.lineHeight "1.4"
                    , Email.Html.Attributes.style "white-space" "pre-wrap"
                    ]
                    (RichText.emailView { userToString = userToString, channels = channels, attachedFiles = attachedFiles } content)
                , Email.Html.div
                    [ Email.Html.Attributes.paddingTop "20px" ]
                    [ Email.Html.b
                        []
                        [ Email.Html.a
                            [ Email.Html.Attributes.href link
                            , Email.Html.Attributes.backgroundColor (MyUi.colorToHex MyUi.buttonBackground)
                            , Email.Html.Attributes.color (MyUi.colorToHex MyUi.white)
                            , Email.Html.Attributes.fontSize "14px"
                            , Email.Html.Attributes.padding "4px 8px"
                            , Email.Html.Attributes.borderRadius "4px"
                            , Email.Html.Attributes.style "text-decoration" "none"
                            , Email.Html.Attributes.style "display" "inline-block"
                            ]
                            [ Email.Html.text "Open at-chat" ]
                        ]
                    ]
                ]
            ]
        ]


notificationEmailFrom : EmailAddress
notificationEmailFrom =
    Unsafe.emailAddress "no-reply@at-chat.app"


isViewingDiscordDm : Discord.Id Discord.PrivateChannelId -> Id UserId -> BackendModel -> Bool
isViewingDiscordDm channelId userId2 model =
    List.any
        (\connection ->
            case connection.currentlyViewing of
                UserSession.Viewing_DiscordDm data ->
                    data.id.channelId == channelId

                _ ->
                    False
        )
        (userGetAllConnections userId2 model)


discordDmNotification :
    Time.Posix
    -> Discord.Id Discord.PrivateChannelId
    -> Discord.Id Discord.UserId
    -> String
    -> Maybe FileHash
    -> String
    -> UserTextMessageData messageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId)
    -> BackendModel
    -> ( SeqDict SessionId UserSession, List (Command BackendOnly toMsg BackendMsg) )
discordDmNotification time channelId senderId senderName senderIcon text message model =
    let
        isMuted : Id UserId -> Bool
        isMuted userId =
            case NonemptyDict.get userId model.users of
                Just user ->
                    MuteSettings.hidesWhiteDot (MuteSettings.isDiscordDmMuted user.muteSettings channelId)

                Nothing ->
                    False

        usersToNotify : SeqDict (Id UserId) (Discord.Id Discord.UserId)
        usersToNotify =
            case SeqDict.get channelId model.discordDmChannels of
                Just channel ->
                    NonemptyDict.keys channel.members
                        |> List.Nonempty.toList
                        |> List.filterMap
                            (\member ->
                                if member == senderId then
                                    Nothing

                                else
                                    case SeqDict.get member model.discordUsers of
                                        Just (FullData discordUser) ->
                                            if
                                                isViewingDiscordDm channelId discordUser.linkedTo model
                                                    || isMuted discordUser.linkedTo
                                            then
                                                Nothing

                                            else
                                                Just ( discordUser.linkedTo, member )

                                        _ ->
                                            Nothing
                            )
                        |> SeqDict.fromList

                Nothing ->
                    SeqDict.empty
    in
    SeqDict.foldl
        (\userId discordUserId ( sessions, cmds ) ->
            notification
                time
                userId
                senderName
                senderIcon
                (\userId2 ->
                    case SeqDict.get userId2 model.discordUsers of
                        Just user ->
                            DiscordUserData.username user

                        Nothing ->
                            User.missingName
                )
                SeqDict.empty
                text
                (UserTextMessage message)
                (Route.DiscordDmRoute
                    { currentDiscordUserId = discordUserId
                    , channelId = channelId
                    , viewingMessage = Nothing
                    , showMembersTab = HideChannelSettings
                    , tab = Nothing
                    , channelsVisible = ChannelsHiddenOnMobile
                    , overlay = Nothing
                    }
                    |> Just
                )
                sessions
                model
                |> Tuple.mapSecond (\a -> Command.batch a :: cmds)
        )
        ( model.sessions, [] )
        usersToNotify


{-| Leaves out linked users who aren't in the channel, so a private channel's messages don't reach
someone just because it mentions them.
-}
slackMentionedMembers :
    Slack.Id Slack.TeamId
    -> Slack.Id Slack.ChannelId
    -> Nonempty (RichText (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId))
    -> BackendModel
    -> SeqSet (Slack.Id Slack.UserId)
slackMentionedMembers teamId channelId content model =
    case SeqDict.get teamId model.slackWorkspaces |> Maybe.andThen (\workspace -> SeqDict.get channelId workspace.channels) of
        Just channel ->
            SeqSet.filter (\userId -> SeqSet.member userId channel.linkedMembers) (RichText.mentionsUser content)

        Nothing ->
            SeqSet.empty


{-| Linked accounts hear about every message in a Slack DM, and about the messages that mention
them in a channel they're in. `guildOrDmId` is the author's.
-}
slackMessageNotification :
    Time.Posix
    -> SlackGuildOrDmId
    -> ThreadRoute
    -> UserTextMessageData messageId (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId)
    -> BackendModel
    -> ( SeqDict SessionId UserSession, List (Command BackendOnly toMsg BackendMsg) )
slackMessageNotification time guildOrDmId threadRoute message model =
    let
        author : Slack.Id Slack.UserId
        author =
            case guildOrDmId of
                SlackGuildOrDmId_Workspace data ->
                    data.currentUserId

                SlackGuildOrDmId_Dm data ->
                    data.currentUserId

        authorLinkedTo : Maybe (Id UserId)
        authorLinkedTo =
            case SeqDict.get author model.slackUsers of
                Just (SlackFullData linkedUser) ->
                    Just linkedUser.linkedTo

                Just (SlackBasicData _) ->
                    Nothing

                Nothing ->
                    Nothing

        viewers : List (Id UserId)
        viewers =
            usersViewingSlackConversation guildOrDmId threadRoute model |> List.map Tuple.first

        isMutedDm : Id UserId -> Bool
        isMutedDm userId =
            case guildOrDmId of
                SlackGuildOrDmId_Workspace _ ->
                    False

                SlackGuildOrDmId_Dm { channelId } ->
                    case NonemptyDict.get userId model.users of
                        Just user ->
                            MuteSettings.hidesWhiteDot (MuteSettings.isSlackDmMuted user.muteSettings channelId threadRoute)

                        Nothing ->
                            False

        recipients : List (Slack.Id Slack.UserId)
        recipients =
            case guildOrDmId of
                SlackGuildOrDmId_Workspace { teamId, channelId } ->
                    let
                        alwaysNotify : List (Slack.Id Slack.UserId)
                        alwaysNotify =
                            case LocalState.getSlackWorkspaceAndChannel teamId channelId model of
                                Just ( _, channel ) ->
                                    SeqSet.toList channel.linkedMembers
                                        |> List.filter
                                            (\slackUserId ->
                                                case SeqDict.get slackUserId model.slackUsers of
                                                    Just (SlackFullData linkedUser) ->
                                                        case NonemptyDict.get linkedUser.linkedTo model.users of
                                                            Just user ->
                                                                SeqSet.member teamId user.slackNotifyOnAllMessages

                                                            Nothing ->
                                                                False

                                                    Just (SlackBasicData _) ->
                                                        False

                                                    Nothing ->
                                                        False
                                            )

                                Nothing ->
                                    []
                    in
                    SeqSet.union
                        (slackMentionedMembers teamId channelId message.content.content model)
                        (SeqSet.fromList alwaysNotify)
                        |> SeqSet.toList

                SlackGuildOrDmId_Dm { channelId } ->
                    case SeqDict.get channelId model.slackDmChannels of
                        Just dmChannel ->
                            NonemptySet.toList dmChannel.members

                        Nothing ->
                            []

        channels : SeqDict ( Slack.Id Slack.ChannelId, Maybe (Id ChannelMessageId) ) { name : String }
        channels =
            case guildOrDmId of
                SlackGuildOrDmId_Workspace { teamId } ->
                    case SeqDict.get teamId model.slackWorkspaces of
                        Just workspace ->
                            SeqDict.foldl
                                (\channelId channel dict ->
                                    SeqDict.insert ( channelId, Nothing ) { name = ChannelName.toString channel.name } dict
                                )
                                SeqDict.empty
                                workspace.channels

                        Nothing ->
                            SeqDict.empty

                SlackGuildOrDmId_Dm _ ->
                    SeqDict.empty

        userDataName : SlackUserData -> String
        userDataName userData =
            case userData of
                SlackFullData linkedUser ->
                    UserSession.slackUserName linkedUser.user |> PersonName.toString

                SlackBasicData { user } ->
                    UserSession.slackUserName user |> PersonName.toString

        userToString : Slack.Id Slack.UserId -> String
        userToString userId =
            case SeqDict.get userId model.slackUsers of
                Just userData ->
                    userDataName userData

                Nothing ->
                    User.missingName
    in
    List.foldl
        (\recipient ( sessions, cmds ) ->
            case SeqDict.get recipient model.slackUsers of
                Just (SlackFullData linkedUser) ->
                    if
                        (recipient == author)
                            || (Just linkedUser.linkedTo == authorLinkedTo)
                            || List.member linkedUser.linkedTo viewers
                            || isMutedDm linkedUser.linkedTo
                    then
                        ( sessions, cmds )

                    else
                        notification
                            time
                            linkedUser.linkedTo
                            (userToString author)
                            Nothing
                            userToString
                            channels
                            (RichText.toStringWithGetter Time.utc userDataName True model.slackUsers channels message.content.content)
                            (UserTextMessage message)
                            (case guildOrDmId of
                                SlackGuildOrDmId_Workspace { teamId, channelId } ->
                                    Route.SlackWorkspaceRoute
                                        { currentSlackUserId = recipient
                                        , teamId = teamId
                                        , channelRoute = SlackChannel_ChannelRoute channelId (Id.threadRouteWithNoMessage threadRoute) HideChannelSettings
                                        , channelsVisible = ChannelsHiddenOnMobile
                                        , overlay = Nothing
                                        }
                                        |> Just

                                SlackGuildOrDmId_Dm { channelId } ->
                                    Route.SlackDmRoute
                                        { currentSlackUserId = recipient
                                        , channelId = channelId
                                        , threadRoute = Id.threadRouteWithNoMessage threadRoute
                                        , showMembersTab = HideChannelSettings
                                        , channelsVisible = ChannelsHiddenOnMobile
                                        , overlay = Nothing
                                        }
                                        |> Just
                            )
                            sessions
                            model
                            |> Tuple.mapSecond (\a -> Command.batch a :: cmds)

                Just (SlackBasicData _) ->
                    ( sessions, cmds )

                Nothing ->
                    ( sessions, cmds )
        )
        ( model.sessions, [] )
        recipients


toDmChannelExcludingOne :
    ClientId
    -> Id UserId
    -> Viewing_DmId
    -> (Viewing_DmId -> ServerChange)
    -> BackendModel
    -> Command BackendOnly ToFrontend BackendMsg
toDmChannelExcludingOne clientId userId id serverMsg model =
    if userId == id.otherUserId then
        toUser (Just clientId) Nothing userId (serverMsg id |> ServerChange) model

    else
        Command.batch
            [ toUser (Just clientId) Nothing userId (serverMsg id |> ServerChange) model
            , toUser (Just clientId) Nothing id.otherUserId (serverMsg { otherUserId = userId } |> ServerChange) model
            ]


toDmChannel :
    Id UserId
    -> Viewing_DmId
    -> (Viewing_DmId -> ServerChange)
    -> BackendModel
    -> Command BackendOnly ToFrontend msg
toDmChannel userId id serverMsg model =
    if userId == id.otherUserId then
        toUser Nothing Nothing userId (serverMsg id |> ServerChange) model

    else
        Command.batch
            [ toUser Nothing Nothing userId (serverMsg id |> ServerChange) model
            , toUser Nothing Nothing id.otherUserId (serverMsg { otherUserId = userId } |> ServerChange) model
            ]


type alias PushNotification =
    { endpoint : String
    , p256dh : String
    , auth : String
    , privateKey : PrivateVapidKey
    , title : String
    , body : String
    , encryptedBody : Maybe String
    , sentBy : Maybe Int
    , icon : String
    , navigate : String
    , data : Maybe String
    , mutable : Bool
    , isDeclarative : Bool
    }


pushNotificationCodec : Codec PushNotification
pushNotificationCodec =
    Codec.object PushNotification
        |> Codec.field "endpoint" .endpoint Codec.string
        |> Codec.field "p256dh" .p256dh Codec.string
        |> Codec.field "auth" .auth Codec.string
        |> Codec.field "private_key" .privateKey privateVapidKeyCodec
        |> Codec.field "title" .title Codec.string
        |> Codec.field "body" .body Codec.string
        |> Codec.field "encrypted_body" .encryptedBody (Codec.nullable Codec.string)
        |> Codec.field "sent_by" .sentBy (Codec.nullable Codec.int)
        |> Codec.field "icon" .icon Codec.string
        |> Codec.field "navigate" .navigate Codec.string
        |> Codec.field "data" .data (Codec.nullable Codec.string)
        |> Codec.field "mutable" .mutable Codec.bool
        |> Codec.field "is_declarative" .isDeclarative Codec.bool
        |> Codec.buildObject


privateVapidKeyCodec : Codec PrivateVapidKey
privateVapidKeyCodec =
    Codec.map PrivateVapidKey (\(PrivateVapidKey a) -> a) Codec.string


type PushNotificationBody
    = UnencryptedBody String
    | EncryptedBody (Id UserId) (EncryptedData String)


pushNotification :
    SessionId
    -> Id UserId
    -> Time.Posix
    -> String
    -> PushNotificationBody
    -> String
    -> Maybe Route
    -> SubscribeData
    -> { a | serverSecret : SecretId ServerSecret, privateVapidKey : PrivateVapidKey }
    -> Command restriction toFrontend BackendMsg
pushNotification sessionId userId time title body icon navigateTo subscribeData model =
    let
        link : Maybe String
        link =
            case navigateTo of
                Just navigateTo2 ->
                    Env.domain ++ Route.encode navigateTo2 |> Just

                Nothing ->
                    Nothing
    in
    Http.task
        { method = "POST"
        , headers = [ FileStatus.secretKeyHeader model.serverSecret ]
        , url = FileStatus.domain ++ "/file/internal/push-notification"
        , body =
            Codec.encodeToValue
                pushNotificationCodec
                { endpoint = Url.toString subscribeData.endpoint
                , p256dh = subscribeData.keys.p256dh
                , auth = subscribeData.keys.auth
                , privateKey = model.privateVapidKey
                , title = title
                , -- Always readable. A device that never agreed a key for the conversation,
                  -- or whose browser can't reach one from a service worker, shows this
                  -- instead of the message.
                  body =
                    case body of
                        UnencryptedBody text ->
                            UserSession.truncatePushNotificationText text

                        EncryptedBody _ _ ->
                            encryptedDmText
                , encryptedBody =
                    case body of
                        UnencryptedBody _ ->
                            Nothing

                        EncryptedBody _ bytes ->
                            Encryption.toBase64 bytes |> Just
                , sentBy =
                    case body of
                        UnencryptedBody _ ->
                            Nothing

                        EncryptedBody senderId _ ->
                            Id.toInt senderId |> Just
                , icon = icon
                , navigate = Maybe.withDefault Env.domain link
                , data = link
                , mutable = False
                , isDeclarative = False
                }
                |> Http.jsonBody
        , resolver =
            Http.stringResolver
                (\response ->
                    case response of
                        Http.BadUrl_ url ->
                            Http.BadUrl url |> Err

                        Http.Timeout_ ->
                            Err Http.Timeout

                        Http.NetworkError_ ->
                            Err Http.NetworkError

                        Http.BadStatus_ metadata text ->
                            Http.BadBody (String.fromInt metadata.statusCode ++ " " ++ text) |> Err

                        Http.GoodStatus_ _ _ ->
                            Ok ()
                )
        , timeout = Duration.seconds 30 |> Just
        }
        |> retryOnTimeout 4
        |> Task.attempt (SentNotification sessionId userId time subscribeData)


retryOnTimeout : Int -> Task restriction Http.Error a -> Task restriction Http.Error a
retryOnTimeout retriesLeft task =
    Task.onError
        (\error ->
            case error of
                Http.Timeout ->
                    if retriesLeft > 0 then
                        retryOnTimeout (retriesLeft - 1) task

                    else
                        Task.fail error

                _ ->
                    Task.fail error
        )
        task


toEveryoneWhoCanSeeUser :
    ClientId
    -> Id UserId
    -> LocalMsg
    -> BackendModel
    -> Command BackendOnly ToFrontend msg
toEveryoneWhoCanSeeUser clientId userId change model =
    SeqDict.foldl
        (\_ guild state ->
            case MembersAndOwner.isMember userId guild.membersAndOwner of
                IsNotMember ->
                    state

                _ ->
                    MembersAndOwner.membersAndOwner guild.membersAndOwner |> List.foldl SeqSet.insert state
        )
        SeqSet.empty
        model.guilds
        |> SeqSet.foldl (\userId2 cmds -> toUser (Just clientId) Nothing userId2 change model :: cmds) []
        |> Command.batch


toEveryoneWhoCanSeeUserIncludingUser :
    Id UserId
    -> LocalMsg
    -> BackendModel
    -> Command BackendOnly ToFrontend msg
toEveryoneWhoCanSeeUserIncludingUser userId change model =
    SeqDict.foldl
        (\_ guild state ->
            case MembersAndOwner.isMember userId guild.membersAndOwner of
                IsNotMember ->
                    state

                _ ->
                    MembersAndOwner.membersAndOwner guild.membersAndOwner |> List.foldl SeqSet.insert state
        )
        SeqSet.empty
        model.guilds
        |> SeqSet.foldl (\userId2 cmds -> toUser Nothing Nothing userId2 change model :: cmds) []
        |> Command.batch


{-| Broadcast to all users who have a shared Discord guild or Discord DM with this discord user.
-}
toEveryoneWhoCanSeeDiscordUser : Discord.Id Discord.UserId -> ServerChange -> BackendModel -> Command BackendOnly ToFrontend msg
toEveryoneWhoCanSeeDiscordUser discordUserId serverChange model =
    let
        sharesAGuildWith : SeqSet (Discord.Id Discord.UserId)
        sharesAGuildWith =
            SeqDict.foldl
                (\_ guild state ->
                    case MembersAndOwner.isMember discordUserId guild.membersAndOwner of
                        IsNotMember ->
                            state

                        _ ->
                            MembersAndOwner.membersAndOwner guild.membersAndOwner
                                |> List.foldl SeqSet.insert state
                )
                SeqSet.empty
                model.discordGuilds

        sharesADmWith : SeqSet (Discord.Id Discord.UserId)
        sharesADmWith =
            SeqDict.foldl
                (\_ channel state ->
                    if NonemptyDict.member discordUserId channel.members then
                        NonemptyDict.keys channel.members |> List.Nonempty.foldl SeqSet.insert state

                    else
                        state
                )
                SeqSet.empty
                model.discordDmChannels
    in
    SeqSet.union sharesAGuildWith sharesADmWith
        |> SeqSet.foldl
            (\discordUserId2 state ->
                case SeqDict.get discordUserId2 model.discordUsers of
                    Just (FullData discordUser) ->
                        SeqSet.insert discordUser.linkedTo state

                    _ ->
                        state
            )
            SeqSet.empty
        |> SeqSet.foldl
            (\userId cmds -> toUser Nothing Nothing userId (ServerChange serverChange) model :: cmds)
            []
        |> Command.batch


repliedToData :
    DmChannelId.GuildOrFullDmId
    -> OneToOne (SecretId GamePublicId) ( DmChannelId.GuildOrFullDmId, Id ChannelMessageId )
    ->
        { a
            | messages : IdArray ChannelMessageId (Message ChannelMessageId (Id UserId) (Id ChannelId))
            , threads : SeqDict (Id ChannelMessageId) BackendThread
            , games : SeqDict (Id ChannelMessageId) Game.BackendGameData
        }
    -> ThreadRouteWithRepliedTo
    -> RepliedToData
repliedToData guildOrDmId goMatchPublicIds channel threadRoute =
    case threadRoute of
        NoThreadWithRepliedTo (Message.RepliedToMessage messageId) ->
            case IdArray.get messageId channel.messages of
                Just message ->
                    RepliedToMessage message

                Nothing ->
                    NoReplyData

        NoThreadWithRepliedTo (Message.RepliedToGame matchId _) ->
            case DmChannel.loadRepliedToMatch guildOrDmId goMatchPublicIds channel matchId of
                Just match ->
                    RepliedToGame match

                Nothing ->
                    NoReplyData

        NoThreadWithRepliedTo Message.NoReply ->
            NoReplyData

        ViewThreadWithRepliedTo threadId (Just messageId) ->
            case SeqDict.get threadId channel.threads |> Maybe.andThen (\thread -> IdArray.get messageId thread.messages) of
                Just message ->
                    RepliedToThreadMessage message

                Nothing ->
                    NoReplyData

        ViewThreadWithRepliedTo _ Nothing ->
            NoReplyData


broadcastDm :
    ChangeId
    -> Time.Posix
    -> Time.Zone
    -> ClientId
    -> Id UserId
    -> FrontendUser
    -> Id UserId
    -> NonemptyString
    -> UserTextMessageData messageId (Id UserId) (Id ChannelId)
    -> ThreadRouteWithRepliedTo
    -> SeqDict (Id FileId) Attachment
    -> List EmojiOrCustomEmoji
    -> SeqDict (Id StickerId) StickerData
    -> BackendModel
    -> ( SeqDict SessionId UserSession, Command BackendOnly ToFrontend BackendMsg )
broadcastDm changeId time timezone clientId userId senderFrontendUser otherUserId text message threadRouteWithReplyTo attachedFiles emojis stickers model =
    let
        dmChannelId : DmChannelId.DmChannelId
        dmChannelId =
            DmChannelId.fromUserIds userId otherUserId

        repliedToData2 : RepliedToData
        repliedToData2 =
            case SeqDict.get dmChannelId model.dmChannels of
                Just dmChannel ->
                    repliedToData
                        (DmChannelId.GuildOrFullDmId_Dm dmChannelId)
                        model.goMatchPublicIds
                        dmChannel
                        threadRouteWithReplyTo

                Nothing ->
                    NoReplyData

        isViewing : Bool
        isViewing =
            List.any
                (\connection ->
                    case ( connection.currentlyViewing, threadRouteWithReplyTo ) of
                        ( UserSession.Viewing_Dm data, NoThreadWithRepliedTo _ ) ->
                            data.id.otherUserId == userId

                        ( UserSession.Viewing_DmThread data, ViewThreadWithRepliedTo threadIdB _ ) ->
                            data.id.otherUserId == userId && data.id.threadId == threadIdB

                        _ ->
                            False
                )
                (userGetAllConnections otherUserId model)

        ( sessions, cmds ) =
            if userId == otherUserId || isViewing then
                ( model.sessions, [] )

            else
                case NonemptyDict.get userId model.users of
                    Just sender ->
                        notification
                            time
                            otherUserId
                            (PersonName.toString sender.name)
                            sender.icon
                            (\userId2 ->
                                case NonemptyDict.get userId2 model.users of
                                    Just user ->
                                        PersonName.toString user.name

                                    Nothing ->
                                        User.missingName
                            )
                            SeqDict.empty
                            (String.Nonempty.toString text)
                            (UserTextMessage message)
                            (DmRoute
                                { channelId = DmChannelId.fromUserIds userId otherUserId
                                , threadRoute =
                                    case threadRouteWithReplyTo of
                                        NoThreadWithRepliedTo _ ->
                                            NoThreadWithFriends Nothing HideChannelSettings

                                        ViewThreadWithRepliedTo threadId _ ->
                                            ViewThreadWithFriends threadId Nothing HideChannelSettings
                                , tab = Nothing
                                , channelsVisible = ChannelsHiddenOnMobile
                                , overlay = Nothing
                                }
                                |> Just
                            )
                            model.sessions
                            model

                    Nothing ->
                        ( model.sessions, [] )
    in
    ( sessions
    , Command.batch
        [ LocalChangeResponse
            changeId
            (Local_SendMessage time timezone (GuildOrDmId_Dm { otherUserId = otherUserId }) text threadRouteWithReplyTo attachedFiles emojis)
            |> Lamdera.sendToFrontend clientId
        , toDmChannelExcludingOne
            clientId
            userId
            { otherUserId = otherUserId }
            (\otherUserId2 ->
                Server_SendMessage
                    { senderId = userId
                    , sender = senderFrontendUser
                    , sentAt = time
                    , guildOrDmId = GuildOrDmId_Dm otherUserId2
                    , content = message.content.content
                    , threadRoute = threadRouteWithReplyTo
                    , attachedFiles = attachedFiles
                    , stickers = stickers
                    , repliedToData = repliedToData2
                    }
            )
            model
        , Command.batch cmds
        ]
    )


{-| Like `broadcastDm`, but for a message the backend sends on a user's behalf. No client sent it,
so there's no change to confirm and nobody to leave out of the broadcast.
-}
backendSentDm :
    Time.Posix
    -> Id UserId
    -> BackendUser
    -> Id UserId
    -> NonemptyString
    -> UserTextMessageData messageId (Id UserId) (Id ChannelId)
    -> SeqDict (Id StickerId) StickerData
    -> BackendModel
    -> ( SeqDict SessionId UserSession, Command BackendOnly ToFrontend BackendMsg )
backendSentDm time userId sender otherUserId text message stickers model =
    let
        isViewing : Bool
        isViewing =
            List.any
                (\connection ->
                    case connection.currentlyViewing of
                        UserSession.Viewing_Dm data ->
                            data.id.otherUserId == userId

                        _ ->
                            False
                )
                (userGetAllConnections otherUserId model)

        ( sessions, cmds ) =
            if isViewing then
                ( model.sessions, [] )

            else
                notification
                    time
                    otherUserId
                    (PersonName.toString sender.name)
                    sender.icon
                    (\userId2 ->
                        case NonemptyDict.get userId2 model.users of
                            Just user ->
                                PersonName.toString user.name

                            Nothing ->
                                User.missingName
                    )
                    SeqDict.empty
                    (String.Nonempty.toString text)
                    (UserTextMessage message)
                    (DmRoute
                        { channelId = DmChannelId.fromUserIds userId otherUserId
                        , threadRoute = NoThreadWithFriends Nothing HideChannelSettings
                        , tab = Nothing
                        , channelsVisible = ChannelsHiddenOnMobile
                        , overlay = Nothing
                        }
                        |> Just
                    )
                    model.sessions
                    model
    in
    ( sessions
    , Command.batch
        [ toDmChannel
            userId
            { otherUserId = otherUserId }
            (\otherUserId2 ->
                Server_SendMessage
                    { senderId = userId
                    , sender = User.backendToFrontendForUser sender
                    , sentAt = time
                    , guildOrDmId = GuildOrDmId_Dm otherUserId2
                    , content = message.content.content
                    , threadRoute = NoThreadWithRepliedTo Message.NoReply
                    , attachedFiles = SeqDict.empty
                    , stickers = stickers
                    , repliedToData = NoReplyData
                    }
            )
            model
        , Command.batch cmds
        ]
    )


{-| Notify the other participant of a DM when a game is started in it, unless they're already
looking at the DM. `GameStarted` messages don't flow through the normal text-message broadcast,
so this mirrors `broadcastDm`'s notification handling for the game-start case.
-}
gameStartedDmNotification :
    Time.Posix
    -> Id UserId
    -> Viewing_DmId
    -> Message.GameType
    -> BackendModel
    -> ( SeqDict SessionId UserSession, Command BackendOnly ToFrontend BackendMsg )
gameStartedDmNotification time senderId { otherUserId } gameType model =
    let
        isViewing : Bool
        isViewing =
            List.any
                (\connection ->
                    case connection.currentlyViewing of
                        UserSession.Viewing_Dm data ->
                            data.id.otherUserId == senderId

                        _ ->
                            False
                )
                (userGetAllConnections otherUserId model)
    in
    if senderId == otherUserId || isViewing then
        ( model.sessions, Command.none )

    else
        case NonemptyDict.get senderId model.users of
            Just senderUser ->
                notification
                    time
                    otherUserId
                    (PersonName.toString senderUser.name)
                    senderUser.icon
                    (\userId2 ->
                        case NonemptyDict.get userId2 model.users of
                            Just user ->
                                PersonName.toString user.name

                            Nothing ->
                                User.missingName
                    )
                    SeqDict.empty
                    (LocalState.gameStartedText gameType)
                    (GameStarted
                        { startedAt = time
                        , startedBy = senderId
                        , reactions = SeqDict.empty
                        , gameType = gameType
                        , timestampDrawings = Drawing.emptyDrawing
                        , cardDrawings = Drawing.emptyDrawing
                        }
                    )
                    (DmRoute
                        { channelId = DmChannelId.fromUserIds senderId otherUserId
                        , threadRoute = NoThreadWithFriends Nothing HideChannelSettings
                        , tab = Nothing
                        , channelsVisible = ChannelsHiddenOnMobile
                        , overlay = Nothing
                        }
                        |> Just
                    )
                    model.sessions
                    model
                    |> Tuple.mapSecond Command.batch

            Nothing ->
                ( model.sessions, Command.none )


{-| Tell the other person a message arrived. The server cannot read it, so unlike a plain
message notification this can only say that there was one.
-}
encryptedDmNotification :
    Time.Posix
    -> Id UserId
    -> Viewing_DmId
    -> EncryptedData String
    -> BackendModel
    -> ( SeqDict SessionId UserSession, Command BackendOnly ToFrontend BackendMsg )
encryptedDmNotification time senderId { otherUserId } notificationText model =
    let
        isViewing : Bool
        isViewing =
            List.any
                (\connection ->
                    case connection.currentlyViewing of
                        UserSession.Viewing_Dm data ->
                            data.id.otherUserId == senderId

                        _ ->
                            False
                )
                (userGetAllConnections otherUserId model)
    in
    if senderId == otherUserId || isViewing then
        ( model.sessions, Command.none )

    else
        case NonemptyDict.get senderId model.users of
            Just senderUser ->
                notificationAlt
                    time
                    otherUserId
                    (PersonName.toNonemptyString senderUser.name)
                    (case senderUser.icon of
                        Just icon ->
                            FileStatus.fileUrl FileStatus.pngContent icon

                        Nothing ->
                            Env.domain ++ "/cacheable/at-logo-no-background.png"
                    )
                    (EncryptedBody senderId notificationText)
                    encryptedDmText
                    (Email.Html.text encryptedDmText)
                    (DmRoute
                        { channelId = DmChannelId.fromUserIds senderId otherUserId
                        , threadRoute = NoThreadWithFriends Nothing HideChannelSettings
                        , tab = Nothing
                        , channelsVisible = ChannelsHiddenOnMobile
                        , overlay = Nothing
                        }
                        |> Just
                    )
                    model.sessions
                    model
                    |> Tuple.mapSecond Command.batch

            Nothing ->
                ( model.sessions, Command.none )


encryptedDmText : String
encryptedDmText =
    "Sent you an encrypted message"


{-| Let the other person in a DM know that they've been asked to start end-to-end
encrypting it. Unlike a message notification this is sent even when they're looking at
the DM, since the only thing marking the request in the conversation is a dot on the
channel settings button, which is easy to miss.
-}
e2eeRequestNotification :
    Time.Posix
    -> Id UserId
    -> Viewing_DmId
    -> BackendModel
    -> ( SeqDict SessionId UserSession, Command BackendOnly ToFrontend BackendMsg )
e2eeRequestNotification time requestedBy { otherUserId } model =
    if requestedBy == otherUserId then
        ( model.sessions, Command.none )

    else
        case NonemptyDict.get requestedBy model.users of
            Just requestedByUser ->
                notificationAlt
                    time
                    otherUserId
                    (PersonName.toNonemptyString requestedByUser.name)
                    (case requestedByUser.icon of
                        Just icon ->
                            FileStatus.fileUrl FileStatus.pngContent icon

                        Nothing ->
                            Env.domain ++ "/cacheable/at-logo-no-background.png"
                    )
                    (UnencryptedBody e2eeRequestText)
                    e2eeRequestText
                    (Email.Html.text e2eeRequestText)
                    (DmRoute
                        { channelId = DmChannelId.fromUserIds requestedBy otherUserId
                        , threadRoute = NoThreadWithFriends Nothing ShowChannelSettings
                        , tab = Nothing
                        , channelsVisible = ChannelsHiddenOnMobile
                        , overlay = Nothing
                        }
                        |> Just
                    )
                    model.sessions
                    model
                    |> Tuple.mapSecond Command.batch

            Nothing ->
                ( model.sessions, Command.none )


e2eeRequestText : String
e2eeRequestText =
    "Wants to start end-to-end encryption"


{-| Notify the members of a guild channel when a game is started in it, skipping anyone who is
already viewing the channel. Like `gameStartedDmNotification`, this exists because `GameStarted`
messages don't flow through the normal text-message broadcast. Unlike a plain chat message (which
only notifies mentioned or notify-on-everything members), a game start is an invitation, so every
member not currently looking at the channel is notified.
-}
gameStartedGuildNotification :
    Time.Posix
    -> Id UserId
    -> Viewing_ChannelId
    -> Message.GameType
    -> List (Id UserId)
    -> BackendModel
    -> ( SeqDict SessionId UserSession, Command BackendOnly ToFrontend BackendMsg )
gameStartedGuildNotification time sender id gameType members model =
    let
        plainText : String
        plainText =
            LocalState.gameStartedText gameType

        message : Message messageId (Id UserId) (Id ChannelId)
        message =
            GameStarted
                { startedAt = time
                , startedBy = sender
                , reactions = SeqDict.empty
                , gameType = gameType
                , timestampDrawings = Drawing.emptyDrawing
                , cardDrawings = Drawing.emptyDrawing
                }
    in
    SeqSet.fromList members
        |> SeqSet.remove sender
        |> SeqSet.foldl
            (\userId2 ( sessions, cmds ) ->
                let
                    isViewing : Bool
                    isViewing =
                        List.any
                            (\connection ->
                                case connection.currentlyViewing of
                                    UserSession.Viewing_Channel data ->
                                        data.id == id

                                    _ ->
                                        False
                            )
                            (userGetAllConnections userId2 model)
                in
                if isViewing then
                    ( sessions, cmds )

                else
                    case NonemptyDict.get sender model.users of
                        Just senderUser ->
                            notification
                                time
                                userId2
                                (PersonName.toString senderUser.name)
                                senderUser.icon
                                (\userId3 ->
                                    case NonemptyDict.get userId3 model.users of
                                        Just user3 ->
                                            PersonName.toString user3.name

                                        Nothing ->
                                            User.missingName
                                )
                                SeqDict.empty
                                plainText
                                message
                                (GuildRoute
                                    id.guildId
                                    (ChannelRoute id.channelId (NoThreadWithFriends Nothing HideChannelSettings) Nothing)
                                    ChannelsHiddenOnMobile
                                    Nothing
                                    |> Just
                                )
                                sessions
                                model
                                |> Tuple.mapSecond (\a -> Command.batch a :: cmds)

                        Nothing ->
                            ( sessions, cmds )
            )
            ( model.sessions, [] )
        |> Tuple.mapSecond Command.batch
