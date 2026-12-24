module LocalState exposing
    ( AdminData
    , AdminDataStatus(..)
    , AdminData_DeletedGuild
    , AdminData_DiscordChannel
    , AdminData_DiscordDmChannel
    , AdminData_DiscordGuild
    , AdminData_DmChannel
    , AdminData_Guild
    , AdminData_GuildChannel
    , AdminData_SlackDmChannel
    , AdminData_SlackWorkspace
    , AdminStatus(..)
    , Archived
    , BackendChannel
    , BackendGuild
    , BackupContents(..)
    , CallStatus(..)
    , ChannelStatus(..)
    , ConnectionData
    , DeleteOrphanedFilesStatus(..)
    , DeletedBackendGuild
    , DiscordBackendChannel
    , DiscordBackendGuild
    , DiscordCategory
    , DiscordChannelGroups
    , DiscordChannelReload
    , DiscordFrontendChannel
    , DiscordFrontendGuild
    , DiscordGatewayStatus
    , DiscordMessageAlreadyExists(..)
    , DiscordRole
    , DiscordThreadReload
    , DiscordUserData_ForAdmin(..)
    , FrontendChannel
    , FrontendGuild
    , GuildMember
    , JoinGuildError(..)
    , LastBackup
    , LastRequest(..)
    , LoadingDiscordChannel(..)
    , LoadingDiscordChannelStep(..)
    , LocalState
    , LogWithTime
    , PrivateVapidKey(..)
    , ServerSecretStatus(..)
    , SlackFrontendChannel
    , SlackFrontendDmChannel
    , SlackFrontendWorkspace
    , WebsocketClosedEvent(..)
    , WordSpellingGameStatus(..)
    , addEmbedBackend
    , addEmbedFrontend
    , addInvite
    , addMemberBackend
    , addMemberFrontend
    , addReactionEmoji
    , addReactionEmojiFrontend
    , addReactionEmojiFrontendHelper
    , announcementChannel
    , banMember
    , callEndedText
    , callRecordingBackend
    , callRecordingUploadProgressBackend
    , callRecordingUploadProgressFrontend
    , callRecordingZipBuiltBackend
    , callRecordingZipBuiltFrontend
    , callStartedText
    , canDeleteCallMessage
    , canSendDiscordMessage
    , canViewDiscordChannel
    , canViewDiscordGuild
    , channelMentions
    , channelToFrontend
    , createChannel
    , createChannelFrontend
    , createChannelMessageBackend
    , createChannelMessageFrontend
    , createDiscordChannelMessageBackend
    , createDiscordDmChannelMessageBackend
    , createDiscordDmMessageFrontend
    , createDiscordThreadMessageBackend
    , createGuild
    , createThreadMessageBackend
    , createThreadMessageFrontend
    , defaultChannelName
    , deleteChannel
    , deleteChannelFrontend
    , deleteForumPostFrontend
    , deleteMessageBackend
    , deleteMessageBackendHelper
    , deleteMessageFrontend
    , deleteMessageFrontendHelper
    , deleteMessageFrontendNoThread
    , discordAddEmbedBackend
    , discordAddReactionEmoji
    , discordAddReactionEmojiHelper
    , discordAnnouncementChannel
    , discordCategoriesInUse
    , discordChannelMentions
    , discordChannelReloadAttachmentCount
    , discordChannelReloadMessages
    , discordChannelToFrontend
    , discordChannelsInDiscordOrder
    , discordDeleteMessageBackend
    , discordDeleteMessageBackendHelperNoThread
    , discordDmChannelWithUser
    , discordDmForgetEditTyping
    , discordDmMemberIsEditTypingBackend
    , discordDmMemberIsEditTypingFrontend
    , discordDmMemberIsTyping
    , discordDrawingHandleChangeHelperBackend
    , discordDrawingHandleChangeNoThreadBackend
    , discordEditMessageHelper
    , discordEditMessageHelperNoThread
    , discordGuildAvailableStickersAndCustomEmojis
    , discordGuildChannelMentions
    , discordGuildChannelNames
    , discordGuildOrDmIdToLatestMessages
    , discordGuildOrDmIdToMessage
    , discordMemberIsEditTypingBackend
    , discordRemoveReactionEmoji
    , discordRemoveReactionEmojiHelper
    , discordTopicToDescription
    , discordTypingIn
    , discordUsersMentionedOrRepliedToBackend
    , dmForgetEditTyping
    , dmMemberIsEditTypingBackend
    , dmMemberIsEditTypingFrontend
    , dmMemberIsTyping
    , drawingHandleChangeFrontend
    , drawingHandleChangeHelperBackend
    , drawingHandleDateDivider
    , editChannel
    , editEncryptedMessageFrontendHelper
    , editEncryptedMessageHelper
    , editGuildName
    , editMessageFrontendHelper
    , editMessageFrontendHelperNoThread
    , editMessageHelper
    , finishedUploadingCallRecordingBackend
    , finishedUploadingCallRecordingFrontend
    , forgetEditTyping
    , gameStartedText
    , getAdminData
    , getDiscordGuildAndChannel
    , getGuildAndChannel
    , getSlackWorkspaceAndChannel
    , guildChannelMentions
    , guildChannelNames
    , guildChannels
    , guildOrDmIdToLatestMessages
    , guildOrDmIdToMessage
    , guildOrDmIdToMessagesCount
    , guildOrder
    , guildToFrontend
    , guildToFrontendForUser
    , incrementLastViewedMessageBackend
    , incrementLastViewedMessageFrontend
    , isDiscordDmChannelReloading
    , isDiscordGuildChannelReloading
    , joinedCallMessageBackend
    , joinedCallMessageFrontend
    , loadingDiscordChannelMap
    , markAllChannelsAndThreadsAsViewedBackend
    , markAllChannelsAndThreadsAsViewedFrontend
    , markAllDiscordChannelsAndThreadsAsViewedBackend
    , markAllDiscordChannelsAndThreadsAsViewedFrontend
    , markCallMessageAsEndedBackend
    , markCallMessageAsEndedFrontend
    , markDiscordDmAsViewedBackend
    , markDiscordDmAsViewedFrontend
    , memberIsEditTypingBackend
    , memberIsEditTypingFrontend
    , memberIsTyping
    , memberPosted
    , messageDeleted
    , messageReactions
    , messageReactionsHelper
    , messageReactionsNoThread
    , messageToString
    , notEnoughDiscordMessagesError
    , ownMessageIsReadFrontend
    , removeInvite
    , removeReactionEmoji
    , removeReactionEmojiFrontend
    , removeReactionEmojiFrontendHelper
    , routeToViewing
    , sentEnoughDiscordDmMessages
    , setDmE2ee
    , slackAnnouncementChannel
    , slackChannelMentions
    , slackGuildOrDmIdToLatestMessages
    , slackGuildOrDmIdToMessage
    , slackThreadMentionName
    , startCallRecordingBackend
    , startCallRecordingFrontend
    , typingIn
    , updateAdminData
    , updateChannel
    , userIsLoadingDiscordChannel
    , usersMentionedOrRepliedToBackend
    , usersMentionedOrRepliedToFrontend
    )

import Array exposing (Array)
import BackendMsgLog exposing (BackendMsgLogData)
import Call
import ChannelDescription exposing (ChannelDescription)
import ChannelName exposing (ChannelName)
import Date exposing (Date)
import Discord exposing (OptionalData)
import DiscordMessageArray exposing (DiscordMessageArray)
import DiscordMessageLinks exposing (DiscordMessageLinks)
import DiscordUserData exposing (DiscordUserLoadingData)
import DmChannel exposing (DiscordDmChannel, DiscordFrontendDmChannel, FrontendDmChannel)
import DmChannelId exposing (DmChannelId, GuildOrFullDmId(..))
import Drawing exposing (Drawing)
import Effect.Http as Http
import Effect.Lamdera exposing (ClientId)
import Effect.Time as Time
import Effect.Websocket as Websocket
import Embed exposing (EmbedData)
import Emoji exposing (EmojiOrCustomEmoji)
import Encryption exposing (BytesHash, EncryptedData)
import FileStatus exposing (BackendFileData, FileHash, PeerToPeerId)
import Game
import GuildName exposing (GuildName)
import Id exposing (AnyGuildId(..), AnyGuildOrDmId(..), ChannelId, ChannelMessageId, CustomEmojiId, DiscordGuildOrDmId(..), GamePublicId, GuildId, GuildOrDmId(..), Id, InviteLinkId, SlackGuildOrDmId(..), StickerId, ThreadMessageId, ThreadRoute(..), ThreadRouteWithMaybeMessage(..), ThreadRouteWithMessage(..), UserId, Viewing_ChannelId, Viewing_DiscordChannelId, Viewing_DmId, Viewing_SlackChannelId, Viewing_SlackDmId)
import IdArray exposing (IdArray)
import LinkedAndOtherDiscordUsers
import List.Extra
import List.Nonempty exposing (Nonempty)
import Log exposing (Log)
import Maybe.Extra
import MembersAndOwner exposing (IsMember(..), MembersAndOwner)
import Message exposing (CallRecording, CallRecordingFile, CallRecordingZip, CallStartedData, ChangeAttachments, Message(..), MessageContent, MessageNoReply(..), ThreadRouteWithRepliedTo(..), UserTextMessageDataNoReply)
import MessageArray exposing (MessageArray)
import NonemptyDict exposing (NonemptyDict)
import NonemptySet exposing (NonemptySet)
import OneToOne exposing (OneToOne)
import Pagination exposing (Pagination)
import PeerToPeer
import PersonName exposing (PersonName)
import Postmark
import RichText exposing (RichText)
import Route exposing (ChannelRoute(..), ChannelsVisibleOnMobile(..), DiscordChannelRoute(..), Route(..), SlackChannelRoute(..), ThreadRouteWithFriends(..))
import SecretId exposing (SecretId)
import SeqDict exposing (SeqDict)
import SeqDictHelper
import SeqSet exposing (SeqSet)
import SessionIdHash exposing (SessionIdHash)
import SetViewing exposing (SetViewing(..))
import Slack
import TextEditor
import Thread exposing (BackendThread, DiscordBackendThread, DiscordFrontendThread, FrontendGenericThread, FrontendThread, LastTypedAt, SlackFrontendThread)
import ToBackendLog exposing (ToBackendLogData)
import UInt64
import Unsafe
import Url exposing (Url)
import User exposing (BackendUser, FrontendCurrentUser, LocalUser)
import UserSession exposing (ChannelHeaderTab, FrontendUserSession, PreviouslyLastViewedMessage(..), ToBeFilledInByBackend(..), UserSession)
import VisibleMessages exposing (VisibleMessages)


callEndedText : String
callEndedText =
    "Call ended"


notEnoughDiscordMessagesError : String
notEnoughDiscordMessagesError =
    "Send at least 4 messages using Discord first"


type alias LocalState =
    { adminData : AdminStatus
    , guilds : SeqDict (Id GuildId) FrontendGuild
    , discordGuilds : SeqDict (Discord.Id Discord.GuildId) DiscordFrontendGuild
    , dmChannels : SeqDict (Id UserId) FrontendDmChannel
    , discordDmChannels : SeqDict (Discord.Id Discord.PrivateChannelId) DiscordFrontendDmChannel
    , slackWorkspaces : SeqDict (Slack.Id Slack.TeamId) SlackFrontendWorkspace
    , slackDmChannels : SeqDict (Slack.Id Slack.DmChannelId) SlackFrontendDmChannel
    , joinGuildError : Maybe JoinGuildError
    , localUser : LocalUser
    , otherSessions : SeqDict SessionIdHash FrontendUserSession
    , publicVapidKey : String
    , textEditor : TextEditor.LocalState
    , calls : Call.Local
    }


type JoinGuildError
    = AlreadyJoined
    | InviteIsInvalid
    | YouAreBanned


type alias BackendGuild =
    { createdAt : Time.Posix
    , createdBy : Id UserId
    , name : GuildName
    , icon : Maybe FileHash
    , channels : SeqDict (Id ChannelId) BackendChannel
    , membersAndOwner : MembersAndOwner (Id UserId) GuildMember
    , bannedUsers : SeqSet (Id UserId)
    , invites : SeqDict (SecretId InviteLinkId) { createdAt : Time.Posix, createdBy : Id UserId }
    , lastTypedAt : SeqDict (Id UserId) (LastTypedAt (Id ChannelId))
    }


{-| `lastPostedAt` is `Nothing` for a member who joined and never wrote anything.
-}
type alias GuildMember =
    { joinedAt : Time.Posix, lastPostedAt : Maybe Time.Posix }


type alias DeletedBackendGuild =
    { guild : BackendGuild, deletedAt : Time.Posix }


type alias DiscordBackendGuild =
    { name : GuildName
    , icon : Maybe FileHash
    , channels : SeqDict (Discord.Id Discord.ChannelId) DiscordBackendChannel
    , categories : SeqDict (Discord.Id Discord.ChannelId) DiscordCategory
    , membersAndOwner : MembersAndOwner (Discord.Id Discord.UserId) { joinedAt : Maybe Time.Posix, roles : SeqSet (Discord.Id Discord.RoleId) }
    , stickers : SeqSet (Id StickerId)
    , customEmojis : SeqSet (Id CustomEmojiId)
    , roles : SeqDict (Discord.Id Discord.RoleId) DiscordRole
    , lastTypedAt : SeqDict (Discord.Id Discord.UserId) (LastTypedAt (Discord.Id Discord.ChannelId))
    }


type alias FrontendGuild =
    { createdAt : Time.Posix
    , createdBy : Id UserId
    , name : GuildName
    , icon : Maybe FileHash
    , channels : SeqDict (Id ChannelId) FrontendChannel
    , membersAndOwner : MembersAndOwner (Id UserId) GuildMember
    , invites : SeqDict (SecretId InviteLinkId) { createdAt : Time.Posix, createdBy : Id UserId }
    , lastTypedAt : SeqDict (Id UserId) (LastTypedAt (Id ChannelId))
    }


type alias DiscordFrontendGuild =
    { name : GuildName
    , icon : Maybe FileHash
    , channels : SeqDict (Discord.Id Discord.ChannelId) DiscordFrontendChannel
    , categories : SeqDict (Discord.Id Discord.ChannelId) DiscordCategory
    , membersAndOwner : MembersAndOwner (Discord.Id Discord.UserId) { joinedAt : Maybe Time.Posix, roles : SeqSet (Discord.Id Discord.RoleId) }
    , stickers : SeqSet (Id StickerId)
    , customEmojis : SeqSet (Id CustomEmojiId)
    , roles : SeqDict (Discord.Id Discord.RoleId) DiscordRole
    , lastTypedAt : SeqDict (Discord.Id Discord.UserId) (LastTypedAt (Discord.Id Discord.ChannelId))
    }


type alias DiscordCategory =
    { name : ChannelName
    , position : Int
    }


type alias DiscordRole =
    { name : String
    , description : Maybe String
    , permissions : Discord.Permissions
    }


guildToFrontendForUser :
    Id GuildId
    -> Maybe ( Id ChannelId, ( ThreadRoute, Maybe ChannelHeaderTab ) )
    -> Id UserId
    -> OneToOne (SecretId GamePublicId) ( GuildOrFullDmId, Id ChannelMessageId )
    -> BackendGuild
    -> Maybe FrontendGuild
guildToFrontendForUser guildId requestMessagesFor userId goMatchPublicIds guild =
    case MembersAndOwner.isMember userId guild.membersAndOwner of
        IsNotMember ->
            Nothing

        _ ->
            { createdAt = guild.createdAt
            , createdBy = guild.createdBy
            , name = guild.name
            , icon = guild.icon
            , channels =
                SeqDict.filterMap
                    (\channelId channel ->
                        channelToFrontend
                            guildId
                            channelId
                            (case requestMessagesFor of
                                Just ( channelIdB, threadRoute ) ->
                                    if channelId == channelIdB then
                                        Just threadRoute

                                    else
                                        Nothing

                                _ ->
                                    Nothing
                            )
                            goMatchPublicIds
                            channel
                    )
                    guild.channels
            , membersAndOwner = guild.membersAndOwner
            , invites = guild.invites
            , lastTypedAt = guild.lastTypedAt
            }
                |> Just


guildToFrontend :
    Id GuildId
    -> Maybe ( Id ChannelId, ( ThreadRoute, Maybe ChannelHeaderTab ) )
    -> OneToOne (SecretId GamePublicId) ( GuildOrFullDmId, Id ChannelMessageId )
    -> BackendGuild
    -> FrontendGuild
guildToFrontend guildId requestMessagesFor goMatchPublicIds guild =
    { createdAt = guild.createdAt
    , createdBy = guild.createdBy
    , name = guild.name
    , icon = guild.icon
    , channels =
        SeqDict.filterMap
            (\channelId channel ->
                channelToFrontend
                    guildId
                    channelId
                    (case requestMessagesFor of
                        Just ( channelIdB, threadRoute ) ->
                            if channelId == channelIdB then
                                Just threadRoute

                            else
                                Nothing

                        _ ->
                            Nothing
                    )
                    goMatchPublicIds
                    channel
            )
            guild.channels
    , membersAndOwner = guild.membersAndOwner
    , invites = guild.invites
    , lastTypedAt = guild.lastTypedAt
    }


type alias BackendChannel =
    { createdAt : Time.Posix
    , createdBy : Id UserId
    , name : ChannelName
    , description : ChannelDescription
    , messages : IdArray ChannelMessageId (Message ChannelMessageId (Id UserId) (Id ChannelId))
    , status : ChannelStatus
    , threads : SeqDict (Id ChannelMessageId) BackendThread
    , dateDividerDrawings : SeqDict Date (Drawing (Id UserId))
    , games : SeqDict (Id ChannelMessageId) Game.BackendGameData
    }


type alias DiscordBackendChannel =
    { name : ChannelName
    , description : ChannelDescription
    , isForum : Bool
    , messages : DiscordMessageArray ChannelMessageId
    , status : ChannelStatus
    , linkedMessageIds : DiscordMessageLinks ChannelMessageId
    , threads : SeqDict (Id ChannelMessageId) DiscordBackendThread
    , dateDividerDrawings : SeqDict Date (Drawing (Discord.Id Discord.UserId))
    , permissionOverwrites : List Discord.Overwrite
    , position : Int
    , parentId : Maybe (Discord.Id Discord.ChannelId)
    }


type alias FrontendChannel =
    { createdAt : Time.Posix
    , createdBy : Id UserId
    , name : ChannelName
    , description : ChannelDescription
    , messages : MessageArray ChannelMessageId (Id UserId) (Id ChannelId)
    , visibleMessages : VisibleMessages ChannelMessageId
    , isArchived : Maybe Archived
    , threads : SeqDict (Id ChannelMessageId) FrontendThread
    , dateDividerDrawings : SeqDict Date (Drawing (Id UserId))
    , games : SeqDict (Id ChannelMessageId) Game.MatchData
    }


type alias SlackFrontendWorkspace =
    { name : String
    , icon : Maybe FileHash
    , channels : SeqDict (Slack.Id Slack.ChannelId) SlackFrontendChannel
    , customEmojis : SeqSet (Id CustomEmojiId)
    }


type alias SlackFrontendChannel =
    { name : ChannelName
    , isPrivate : Bool
    , messages : MessageArray ChannelMessageId (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId)
    , visibleMessages : VisibleMessages ChannelMessageId
    , threads : SeqDict (Id ChannelMessageId) SlackFrontendThread
    }


type alias SlackFrontendDmChannel =
    { teamId : Slack.Id Slack.TeamId
    , members : NonemptySet (Slack.Id Slack.UserId)
    , messages : MessageArray ChannelMessageId (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId)
    , visibleMessages : VisibleMessages ChannelMessageId
    , threads : SeqDict (Id ChannelMessageId) SlackFrontendThread
    }


type alias DiscordFrontendChannel =
    { name : ChannelName
    , description : ChannelDescription
    , isForum : Bool
    , messages : MessageArray ChannelMessageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId)
    , visibleMessages : VisibleMessages ChannelMessageId
    , threads : SeqDict (Id ChannelMessageId) DiscordFrontendThread
    , dateDividerDrawings : SeqDict Date (Drawing (Discord.Id Discord.UserId))
    , permissionOverwrites : List Discord.Overwrite
    , position : Int
    , parentId : Maybe (Discord.Id Discord.ChannelId)
    }


messageReactions : GuildOrDmId -> ThreadRouteWithMessage -> LocalState -> SeqDict EmojiOrCustomEmoji (NonemptySet (Id UserId))
messageReactions guildOrDmId threadRoute local =
    case guildOrDmId of
        GuildOrDmId_Guild id ->
            case getGuildAndChannel id local of
                Just ( _, channel ) ->
                    messageReactionsHelper channel threadRoute

                Nothing ->
                    SeqDict.empty

        GuildOrDmId_Dm { otherUserId } ->
            case SeqDict.get otherUserId local.dmChannels of
                Just channel ->
                    messageReactionsHelper channel threadRoute

                Nothing ->
                    SeqDict.empty


setDmE2ee : Viewing_DmId -> DmChannel.E2eeStatus -> LocalState -> LocalState
setDmE2ee { otherUserId } e2ee local =
    let
        emptyDmChannel : FrontendDmChannel
        emptyDmChannel =
            DmChannel.frontendInit
    in
    { local
        | dmChannels =
            SeqDict.update
                otherUserId
                (\maybeDmChannel ->
                    (case maybeDmChannel of
                        Just dmChannel ->
                            { dmChannel | e2ee = e2ee }

                        Nothing ->
                            { emptyDmChannel | e2ee = e2ee }
                    )
                        |> Just
                )
                local.dmChannels
    }


messageReactionsHelper :
    { a
        | messages : MessageArray ChannelMessageId userId channelId
        , threads : SeqDict (Id ChannelMessageId) { b | messages : MessageArray ThreadMessageId userId channelId }
    }
    -> ThreadRouteWithMessage
    -> SeqDict EmojiOrCustomEmoji (NonemptySet userId)
messageReactionsHelper channel threadRoute2 =
    case threadRoute2 of
        NoThreadWithMessage messageId ->
            messageReactionsNoThread messageId channel

        ViewThreadWithMessage threadId messageId ->
            case SeqDict.get threadId channel.threads of
                Just thread ->
                    messageReactionsNoThread messageId thread

                Nothing ->
                    SeqDict.empty


messageReactionsNoThread :
    Id messageId
    -> { a | messages : MessageArray messageId userId channelId }
    -> SeqDict EmojiOrCustomEmoji (NonemptySet userId)
messageReactionsNoThread messageId channel =
    case MessageArray.get messageId channel.messages of
        Just message ->
            Message.reactionEmojis message

        _ ->
            SeqDict.empty


typingIn : GuildOrDmId -> LocalState -> SeqDict (Id UserId) { threadRoute : ThreadRouteWithMaybeMessage, time : Time.Posix }
typingIn guildOrDmId local =
    case guildOrDmId of
        GuildOrDmId_Guild { guildId, channelId } ->
            case SeqDict.get guildId local.guilds of
                Just guild ->
                    SeqDict.filterMap
                        (\_ typing ->
                            if typing.channelId == channelId then
                                Just { threadRoute = typing.threadRoute, time = typing.time }

                            else
                                Nothing
                        )
                        guild.lastTypedAt

                Nothing ->
                    SeqDict.empty

        GuildOrDmId_Dm { otherUserId } ->
            case SeqDict.get otherUserId local.dmChannels of
                Just dmChannel ->
                    dmChannel.lastTypedAt

                Nothing ->
                    SeqDict.empty


discordTypingIn :
    DiscordGuildOrDmId
    -> LocalState
    -> SeqDict (Discord.Id Discord.UserId) { threadRoute : ThreadRouteWithMaybeMessage, time : Time.Posix }
discordTypingIn guildOrDmId local =
    case guildOrDmId of
        DiscordGuildOrDmId_Guild { guildId, channelId } ->
            case SeqDict.get guildId local.discordGuilds of
                Just guild ->
                    SeqDict.filterMap
                        (\_ typing ->
                            if typing.channelId == channelId then
                                Just { threadRoute = typing.threadRoute, time = typing.time }

                            else
                                Nothing
                        )
                        guild.lastTypedAt

                Nothing ->
                    SeqDict.empty

        DiscordGuildOrDmId_Dm { channelId } ->
            case SeqDict.get channelId local.discordDmChannels of
                Just dmChannel ->
                    SeqDict.map
                        (\_ typing -> { threadRoute = NoThreadWithMaybeMessage typing.messageIndex, time = typing.time })
                        dmChannel.lastTypedAt

                Nothing ->
                    SeqDict.empty


channelMentions : GuildOrDmId -> LocalState -> SeqDict ( Id ChannelId, Maybe (Id ChannelMessageId) ) { name : String }
channelMentions guildOrDmId local =
    guildChannelMentions local.localUser (guildChannels guildOrDmId local)


guildChannels : GuildOrDmId -> LocalState -> SeqDict (Id ChannelId) FrontendChannel
guildChannels guildOrDmId local =
    case guildOrDmId of
        GuildOrDmId_Guild { guildId } ->
            case SeqDict.get guildId local.guilds of
                Just guild ->
                    guild.channels

                Nothing ->
                    SeqDict.empty

        GuildOrDmId_Dm _ ->
            SeqDict.empty


slackChannelMentions : SlackGuildOrDmId -> LocalState -> SeqDict ( Slack.Id Slack.ChannelId, Maybe (Id ChannelMessageId) ) { name : String }
slackChannelMentions guildOrDmId local =
    case guildOrDmId of
        SlackGuildOrDmId_Workspace { teamId } ->
            case SeqDict.get teamId local.slackWorkspaces of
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


discordChannelMentions : DiscordGuildOrDmId -> LocalState -> SeqDict ( Discord.Id Discord.ChannelId, Maybe (Id ChannelMessageId) ) { name : String }
discordChannelMentions guildOrDmId local =
    case guildOrDmId of
        DiscordGuildOrDmId_Guild { guildId } ->
            case SeqDict.get guildId local.discordGuilds of
                Just guild ->
                    discordGuildChannelMentions local.localUser guild.channels

                Nothing ->
                    SeqDict.empty

        DiscordGuildOrDmId_Dm _ ->
            SeqDict.empty


threadMentionName :
    Id ChannelMessageId
    -> { a | name : ChannelName, messages : MessageArray ChannelMessageId (Id UserId) (Id ChannelId) }
    -> LocalUser
    -> String
threadMentionName threadId channel localUser =
    threadName
        channel.name
        (case MessageArray.get threadId channel.messages of
            Just message ->
                messageToString
                    localUser.timezone
                    (User.allUsers localUser)
                    SeqDict.empty
                    localUser.decryptedMessages
                    message

            Nothing ->
                "<missing>"
        )


discordThreadMentionName :
    Id ChannelMessageId
    -> { a | name : ChannelName, messages : MessageArray ChannelMessageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId) }
    -> LocalUser
    -> String
discordThreadMentionName threadId channel localUser =
    threadName
        channel.name
        (case MessageArray.get threadId channel.messages of
            Just message ->
                messageToString
                    localUser.timezone
                    (LinkedAndOtherDiscordUsers.allDiscordUsers localUser.discordUsers)
                    SeqDict.empty
                    SeqDict.empty
                    message

            Nothing ->
                "<missing>"
        )


slackThreadMentionName :
    Id ChannelMessageId
    -> { a | name : ChannelName, messages : MessageArray ChannelMessageId (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId) }
    -> LocalUser
    -> String
slackThreadMentionName threadId channel localUser =
    threadName
        channel.name
        (case MessageArray.get threadId channel.messages of
            Just message ->
                messageToString
                    localUser.timezone
                    localUser.slackUsers
                    SeqDict.empty
                    SeqDict.empty
                    message

            Nothing ->
                "<missing>"
        )


guildChannelMentions :
    LocalUser
    -> SeqDict (Id ChannelId) FrontendChannel
    -> SeqDict ( Id ChannelId, Maybe (Id ChannelMessageId) ) { name : String }
guildChannelMentions localUser channels =
    SeqDict.foldl
        (\channelId channel dict ->
            SeqDict.foldl
                (\threadId _ dict2 ->
                    SeqDict.insert
                        ( channelId, Just threadId )
                        { name = threadMentionName threadId channel localUser }
                        dict2
                )
                (SeqDict.insert ( channelId, Nothing ) { name = ChannelName.toString channel.name } dict)
                channel.threads
        )
        SeqDict.empty
        channels


discordGuildChannelMentions :
    LocalUser
    -> SeqDict (Discord.Id Discord.ChannelId) DiscordFrontendChannel
    -> SeqDict ( Discord.Id Discord.ChannelId, Maybe (Id ChannelMessageId) ) { name : String }
discordGuildChannelMentions localUser channels =
    SeqDict.foldl
        (\channelId channel dict ->
            SeqDict.foldl
                (\threadId _ dict2 ->
                    SeqDict.insert
                        ( channelId, Just threadId )
                        { name = discordThreadMentionName threadId channel localUser }
                        dict2
                )
                (SeqDict.insert ( channelId, Nothing ) { name = ChannelName.toString channel.name } dict)
                channel.threads
        )
        SeqDict.empty
        channels


{-| How a thread is written in a #mention: the name of its channel and the start of the message
the thread hangs off of. The backend reads mentions with these names, so they have to come out the
same there as they do on the frontend.
-}
threadName : ChannelName -> String -> String
threadName channelName threadMessage =
    ChannelName.toString channelName ++ "/" ++ String.left 50 threadMessage


{-| The names that #mentions of a guild's channels and threads are read with on the backend.
-}
guildChannelNames :
    Time.Zone
    -> SeqDict userId { a | name : PersonName }
    ->
        SeqDict
            channelId
            { b
                | name : ChannelName
                , messages : IdArray ChannelMessageId (Message ChannelMessageId userId channelId)
                , threads : SeqDict (Id ChannelMessageId) c
            }
    -> SeqDict ( channelId, Maybe (Id ChannelMessageId) ) { name : String }
guildChannelNames timezone users channels =
    SeqDict.foldl
        (\channelId channel dict ->
            SeqDict.foldl
                (\threadId _ dict2 ->
                    SeqDict.insert
                        ( channelId, Just threadId )
                        { name =
                            threadName
                                channel.name
                                (case IdArray.get threadId channel.messages of
                                    Just message ->
                                        messageToString timezone users SeqDict.empty SeqDict.empty message

                                    Nothing ->
                                        "<missing>"
                                )
                        }
                        dict2
                )
                (SeqDict.insert ( channelId, Nothing ) { name = ChannelName.toString channel.name } dict)
                channel.threads
        )
        SeqDict.empty
        channels


discordGuildChannelNames :
    Time.Zone
    -> SeqDict (Discord.Id Discord.UserId) { a | name : PersonName }
    ->
        SeqDict
            (Discord.Id Discord.ChannelId)
            { b
                | name : ChannelName
                , messages : DiscordMessageArray ChannelMessageId
                , threads : SeqDict (Id ChannelMessageId) c
            }
    -> SeqDict ( Discord.Id Discord.ChannelId, Maybe (Id ChannelMessageId) ) { name : String }
discordGuildChannelNames timezone users channels =
    SeqDict.foldl
        (\channelId channel dict ->
            SeqDict.foldl
                (\threadId _ dict2 ->
                    SeqDict.insert
                        ( channelId, Just threadId )
                        { name =
                            threadName
                                channel.name
                                (case DiscordMessageArray.get threadId channel.messages of
                                    Just message ->
                                        messageToString timezone users SeqDict.empty SeqDict.empty message

                                    Nothing ->
                                        "<missing>"
                                )
                        }
                        dict2
                )
                (SeqDict.insert ( channelId, Nothing ) { name = ChannelName.toString channel.name } dict)
                channel.threads
        )
        SeqDict.empty
        channels


messageToString :
    Time.Zone
    -> SeqDict userId { a | name : PersonName }
    -> SeqDict ( channelId, Maybe (Id ChannelMessageId) ) { b | name : String }
    -> SeqDict BytesHash (Result () (MessageContent userId channelId))
    -> Message messageId userId channelId
    -> String
messageToString timezone allUsers3 channels decrypted message =
    case message of
        UserTextMessage a ->
            RichText.toString timezone False allUsers3 channels a.content.content

        EncryptedUserTextMessage a ->
            case SeqDict.get (Encryption.hash a.content) decrypted of
                Just result ->
                    case result of
                        Ok ok ->
                            RichText.toString timezone False allUsers3 channels ok.content

                        Err () ->
                            RichText.failedToDecryptMessageText

                Nothing ->
                    ""

        UserJoinedMessage _ userId _ _ ->
            User.toString userId allUsers3
                ++ " joined!"

        DeletedMessage _ ->
            messageDeleted

        CallStarted callStarted ->
            callStartedText callStarted.endedAt

        GameStarted gameStarted ->
            gameStartedText gameStarted.gameType


callStartedText : Maybe Time.Posix -> String
callStartedText endedAt =
    case endedAt of
        Just _ ->
            callEndedText

        Nothing ->
            "Call started"


gameStartedText : Message.GameType -> String
gameStartedText game =
    case game of
        Message.GameType_Go ->
            "Go match started"

        Message.GameType_WordSpellingGame ->
            "Word Spelling Game started"

        Message.GameType_SheepGame ->
            "Sheep Game started"


messageDeleted : String
messageDeleted =
    "Message deleted"


channelToFrontend :
    Id GuildId
    -> Id ChannelId
    -> Maybe ( ThreadRoute, Maybe ChannelHeaderTab )
    -> OneToOne (SecretId GamePublicId) ( GuildOrFullDmId, Id ChannelMessageId )
    -> BackendChannel
    -> Maybe FrontendChannel
channelToFrontend guildId channelId threadRoute goMatchPublicIds channel =
    case channel.status of
        ChannelActive ->
            let
                preloadMessages =
                    Just NoThread == Maybe.map Tuple.first threadRoute

                messages : MessageArray ChannelMessageId (Id UserId) (Id ChannelId)
                messages =
                    DmChannel.toFrontendHelper preloadMessages channel
            in
            { createdAt = channel.createdAt
            , createdBy = channel.createdBy
            , name = channel.name
            , description = channel.description
            , messages = messages
            , visibleMessages = VisibleMessages.init preloadMessages (IdArray.length channel.messages)
            , isArchived = Nothing
            , threads =
                SeqDict.map
                    (\threadId thread ->
                        Thread.toFrontend (Just (ViewThread threadId) == Maybe.map Tuple.first threadRoute) thread
                    )
                    channel.threads
            , dateDividerDrawings = channel.dateDividerDrawings
            , games =
                DmChannel.gamesToFrontend
                    (GuildOrFullDmId_Guild guildId channelId)
                    threadRoute
                    goMatchPublicIds
                    messages
                    channel
            }
                |> Just

        ChannelDeleted _ ->
            Nothing


{-| We can only see a Discord guild for as long as one of our linked Discord accounts is
still a member of it.
-}
canViewDiscordGuild :
    SeqDict (Discord.Id Discord.UserId) a
    -> MembersAndOwner (Discord.Id Discord.UserId) b
    -> Bool
canViewDiscordGuild linkedDiscordUsers membersAndOwner =
    SeqDict.member (MembersAndOwner.owner membersAndOwner) linkedDiscordUsers
        || not (SeqDict.isEmpty (SeqDict.intersect (MembersAndOwner.members membersAndOwner) linkedDiscordUsers))


{-| Only the categories that hold at least one of the given channels. This keeps the names of
categories someone can't see any channel in from reaching them.
-}
discordCategoriesInUse :
    SeqDict (Discord.Id Discord.ChannelId) { a | parentId : Maybe (Discord.Id Discord.ChannelId) }
    -> SeqDict (Discord.Id Discord.ChannelId) DiscordCategory
    -> SeqDict (Discord.Id Discord.ChannelId) DiscordCategory
discordCategoriesInUse channels categories =
    let
        parentIds : SeqSet (Discord.Id Discord.ChannelId)
        parentIds =
            SeqDict.foldl
                (\_ channel set ->
                    case channel.parentId of
                        Just parentId ->
                            SeqSet.insert parentId set

                        Nothing ->
                            set
                )
                SeqSet.empty
                channels
    in
    SeqDict.filter (\categoryId _ -> SeqSet.member categoryId parentIds) categories


canViewDiscordChannel :
    Discord.Id Discord.GuildId
    -> { a | permissionOverwrites : List Discord.Overwrite }
    ->
        { b
            | membersAndOwner : MembersAndOwner (Discord.Id Discord.UserId) { c | roles : SeqSet (Discord.Id Discord.RoleId) }
            , roles : SeqDict (Discord.Id Discord.RoleId) DiscordRole
        }
    -> Discord.Id Discord.UserId
    -> Bool
canViewDiscordChannel guildId channel guild userId =
    Discord.memberHasChannelPermission
        .viewChannel
        guildId
        (MembersAndOwner.owner guild.membersAndOwner)
        (List.map
            (\( roleId, role ) -> { id = roleId, permissions = role.permissions })
            (SeqDict.toList guild.roles)
        )
        { userId = userId
        , roles =
            case SeqDict.get userId (MembersAndOwner.members guild.membersAndOwner) of
                Just memberData ->
                    SeqSet.toList memberData.roles

                Nothing ->
                    []
        }
        channel.permissionOverwrites


discordChannelToFrontend :
    Discord.Id Discord.GuildId
    -> DiscordBackendGuild
    -> SeqDict (Discord.Id Discord.UserId) a
    -> Maybe ThreadRoute
    -> DiscordBackendChannel
    -> Maybe DiscordFrontendChannel
discordChannelToFrontend guildId guild linkedDiscordUsers threadRoute channel =
    let
        canView =
            List.any
                (canViewDiscordChannel guildId channel guild)
                (SeqDict.keys linkedDiscordUsers)
    in
    case ( canView, channel.status ) of
        ( True, ChannelActive ) ->
            let
                preloadMessages =
                    Just NoThread == threadRoute
            in
            { name = channel.name
            , description = channel.description
            , isForum = channel.isForum
            , messages = DmChannel.toDiscordFrontendHelper preloadMessages channel
            , visibleMessages = VisibleMessages.init preloadMessages (DiscordMessageArray.length channel.messages)
            , threads =
                SeqDict.map
                    (\threadId thread -> Thread.discordToFrontend (Just (ViewThread threadId) == threadRoute) thread)
                    channel.threads
            , dateDividerDrawings = channel.dateDividerDrawings
            , permissionOverwrites = channel.permissionOverwrites
            , position = channel.position
            , parentId = channel.parentId
            }
                |> Just

        _ ->
            Nothing


type alias Archived =
    { archivedAt : Time.Posix, archivedBy : Id UserId }


type ChannelStatus
    = ChannelActive
    | ChannelDeleted { deletedAt : Time.Posix, deletedBy : Id UserId }


type AdminStatus
    = IsAdmin AdminData
    | IsAdminButDataNotLoaded
    | IsNotAdmin


type alias LogWithTime =
    { time : Time.Posix, log : Log }


type alias AdminData =
    { users : AdminDataStatus (NonemptyDict (Id UserId) BackendUser)
    , emailNotificationsEnabled : Bool
    , twoFactorAuthentication : SeqDict (Id UserId) Time.Posix
    , privateVapidKey : PrivateVapidKey
    , openRouterKey : Maybe String
    , notifyAdminsToken : Maybe String
    , notifyAdminsBotUserId : Maybe (Id UserId)
    , postmarkKey : Postmark.ApiKey
    , dmChannels : AdminDataStatus (SeqDict DmChannelId AdminData_DmChannel)
    , discordDmChannels :
        AdminDataStatus
            (SeqDict
                (Discord.Id Discord.PrivateChannelId)
                AdminData_DiscordDmChannel
            )
    , discordUsers : AdminDataStatus (SeqDict (Discord.Id Discord.UserId) DiscordUserData_ForAdmin)
    , discordGuilds : AdminDataStatus (SeqDict (Discord.Id Discord.GuildId) AdminData_DiscordGuild)
    , slackWorkspaces : AdminDataStatus (SeqDict (Slack.Id Slack.TeamId) AdminData_SlackWorkspace)
    , slackDmChannels : AdminDataStatus (SeqDict (Slack.Id Slack.DmChannelId) AdminData_SlackDmChannel)
    , guilds : AdminDataStatus (SeqDict (Id GuildId) AdminData_Guild)
    , deletedGuilds : AdminDataStatus (SeqDict (Id GuildId) AdminData_DeletedGuild)
    , loadingDiscordChannels : SeqDict (Discord.Id Discord.UserId) (LoadingDiscordChannel Int)
    , signupsEnabled : Bool
    , discordLinkingEnabled : Bool
    , discordLinkLimit : Maybe Int
    , slackLinkingEnabled : Bool
    , slackLinkLimit : Maybe Int
    , logs : Pagination LogWithTime
    , connections : List ( SessionIdHash, NonemptyDict ClientId ConnectionData )
    , filesCount : Int
    , toBackendLogs : AdminDataStatus (Array ToBackendLogData)
    , backendMsgLogs : AdminDataStatus (Array BackendMsgLogData)
    , vulnerabilityChecks : String
    , serverSecretRefreshedAt : ServerSecretStatus
    , lastBackup : Maybe LastBackup
    , websocketCloseEvents : AdminDataStatus (Array WebsocketClosedEvent)
    , orphanedFiles : AdminDataStatus (SeqDict FileHash BackendFileData)
    , deleteOrphanedFiles : DeleteOrphanedFilesStatus
    , sessions : AdminDataStatus (SeqDict SessionIdHash UserSession)
    , wordSpellingGameEnglish : WordSpellingGameStatus
    , wordSpellingGameSwedish : WordSpellingGameStatus
    , seqDictWorks : List ( String, Int )
    }


{-| Admin data that isn't sent when the admin page loads. These are the parts that grow with
how much the backend has stored, so they're only asked for once the admin opens a section
that shows them.
-}
type AdminDataStatus a
    = AdminDataNotLoaded
    | AdminDataLoading
    | AdminDataLoaded a


{-| Look something up in admin data that only gets loaded when a section needs it. Data that
hasn't arrived reads as missing, which the admin page falls back to showing raw ids for.
-}
getAdminData : k -> AdminDataStatus (SeqDict k v) -> Maybe v
getAdminData key adminDataStatus =
    case adminDataStatus of
        AdminDataLoaded dict ->
            SeqDict.get key dict

        AdminDataLoading ->
            Nothing

        AdminDataNotLoaded ->
            Nothing


{-| Apply a change to admin data that has arrived. Data that hasn't been asked for yet is
left alone, since it gets built from scratch by the backend when it is.
-}
updateAdminData : (a -> a) -> AdminDataStatus a -> AdminDataStatus a
updateAdminData updateFunc adminDataStatus =
    case adminDataStatus of
        AdminDataLoaded data ->
            AdminDataLoaded (updateFunc data)

        AdminDataLoading ->
            AdminDataLoading

        AdminDataNotLoaded ->
            AdminDataNotLoaded


{-| A summary of the backend's word spelling game word list state, suitable for showing in the
admin page without sending the entire word list to the frontend.
-}
type WordSpellingGameStatus
    = WordSpellingGameStatus_NotLoaded
    | WordSpellingGameStatus_Loading
    | WordSpellingGameStatus_Error Http.Error
    | WordSpellingGameStatus_Loaded


type WebsocketClosedEvent
    = WebsocketClosed_CloseAndReopenForUser (Discord.Id Discord.UserId) Time.Posix
    | WebsocketClosed_UnlinkDiscordUser (Discord.Id Discord.UserId) Time.Posix
    | WebsocketClosed_ClosedByBackendForUser (Discord.Id Discord.UserId) Time.Posix
    | WebsocketClosed_ListenCloseEvent (Discord.Id Discord.UserId) Websocket.CloseEventCode String Time.Posix


type alias ConnectionData =
    { lastRequest : LastRequest
    , call : CallStatus
    , remoteCallData : Call.RemoteCallData
    , currentlyViewing : UserSession.Viewing
    , peerToPeerFiles : SeqDict PeerToPeerId PeerToPeer.SharedFile
    }


type CallStatus
    = NotInCall
    | ConnectedToCall Call.CallId


{-| What the backend knows about the most recent backup it generated. The bytes stay on
the backend until the admin asks for them, so this is only enough to label the download
button with.
-}
type alias LastBackup =
    { createdAt : Time.Posix
    , contents : BackupContents
    }


type BackupContents
    = FullBackup
    | SubsetBackup


type DeleteOrphanedFilesStatus
    = NotDeletingOrphanedFiles
    | DeletingOrphanedFiles
    | DeletingOrphanedFilesFailed Http.Error


type ServerSecretStatus
    = NotBeingRegenerated (Maybe Time.Posix)
    | BeingRegenerated
    | RegenerationFailed Http.Error


type LastRequest
    = NoRequestsMade
    | LastRequest Time.Posix


type LoadingDiscordChannel messages
    = LoadingDiscordDmChannel Time.Posix (Discord.Id Discord.PrivateChannelId) (LoadingDiscordChannelStep messages)
    | LoadingDiscordGuildChannel Time.Posix (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) (LoadingDiscordChannelStep messages)


type LoadingDiscordChannelStep messages
    = LoadingDiscordChannelMessages
    | LoadingDiscordChannelMessagesFailed Discord.HttpError
    | LoadingDiscordChannelAttachments Time.Posix messages


{-| Everything that was loaded from Discord when a channel gets reloaded. `messages` and
each thread's messages are in the order Discord returns them, newest first. DM channels
have no threads.
-}
type alias DiscordChannelReload =
    { messages : List Discord.Message
    , threads : List DiscordThreadReload
    }


{-| The messages of a thread that hangs off the message with the same id as `threadId`.
-}
type alias DiscordThreadReload =
    { threadId : Discord.Id Discord.ChannelId
    , messages : List Discord.Message
    }


{-| Every message that was loaded, so that the attachments of a channel and its threads can
be uploaded in one go.
-}
discordChannelReloadMessages : DiscordChannelReload -> List Discord.Message
discordChannelReloadMessages reload =
    reload.messages ++ List.concatMap .messages reload.threads


{-| How many attachments have to be uploaded for everything that was loaded when a Discord
channel is reloaded. The admin page shows it while it waits for the uploads to finish.
-}
discordChannelReloadAttachmentCount : DiscordChannelReload -> Int
discordChannelReloadAttachmentCount reload =
    List.foldl
        (\message count -> count + List.length message.attachments)
        0
        (discordChannelReloadMessages reload)


userIsLoadingDiscordChannel : Discord.Id Discord.UserId -> SeqDict (Discord.Id Discord.UserId) (LoadingDiscordChannel a) -> Bool
userIsLoadingDiscordChannel userId loadingDiscordChannels =
    case SeqDict.get userId loadingDiscordChannels of
        Just (LoadingDiscordGuildChannel _ _ _ step) ->
            case step of
                LoadingDiscordChannelMessages ->
                    True

                LoadingDiscordChannelMessagesFailed _ ->
                    False

                LoadingDiscordChannelAttachments _ _ ->
                    True

        Just (LoadingDiscordDmChannel _ _ step) ->
            case step of
                LoadingDiscordChannelMessages ->
                    True

                LoadingDiscordChannelMessagesFailed _ ->
                    False

                LoadingDiscordChannelAttachments _ _ ->
                    True

        Nothing ->
            False


isDiscordGuildChannelReloading :
    Discord.Id Discord.ChannelId
    -> SeqDict (Discord.Id Discord.UserId) (LoadingDiscordChannel a)
    -> Maybe (LoadingDiscordChannelStep a)
isDiscordGuildChannelReloading channelId loadingDiscordChannels =
    List.Extra.findMap
        (\( _, loading ) ->
            case loading of
                LoadingDiscordGuildChannel _ _ otherChannelId step ->
                    if channelId == otherChannelId then
                        Just step

                    else
                        Nothing

                LoadingDiscordDmChannel _ _ _ ->
                    Nothing
        )
        (SeqDict.toList loadingDiscordChannels)


{-| The one-on-one Discord DM channel we share with the given user, paired with whichever
of our linked Discord accounts that channel belongs to. Group DMs are skipped since they
aren't a conversation with just that user.
-}
discordDmChannelWithUser :
    Discord.Id Discord.UserId
    -> LocalState
    -> Maybe ( Discord.Id Discord.UserId, Discord.Id Discord.PrivateChannelId )
discordDmChannelWithUser otherUserId local =
    List.Extra.findMap
        (\( channelId, channel ) ->
            if NonemptyDict.size channel.members == 2 && NonemptyDict.member otherUserId channel.members then
                List.Extra.findMap
                    (\currentUserId ->
                        if currentUserId /= otherUserId && NonemptyDict.member currentUserId channel.members then
                            Just ( currentUserId, channelId )

                        else
                            Nothing
                    )
                    (SeqDict.keys (LinkedAndOtherDiscordUsers.linkedUsers local.localUser.discordUsers))

            else
                Nothing
        )
        (SeqDict.toList local.discordDmChannels)


isDiscordDmChannelReloading :
    Discord.Id Discord.PrivateChannelId
    -> SeqDict (Discord.Id Discord.UserId) (LoadingDiscordChannel a)
    -> Maybe (LoadingDiscordChannelStep a)
isDiscordDmChannelReloading channelId loadingDiscordChannels =
    List.Extra.findMap
        (\( _, loading ) ->
            case loading of
                LoadingDiscordGuildChannel _ _ _ _ ->
                    Nothing

                LoadingDiscordDmChannel _ otherChannelId step ->
                    if channelId == otherChannelId then
                        Just step

                    else
                        Nothing
        )
        (SeqDict.toList loadingDiscordChannels)


loadingDiscordChannelMap : (a -> b) -> LoadingDiscordChannel a -> LoadingDiscordChannel b
loadingDiscordChannelMap mapFunc channel =
    case channel of
        LoadingDiscordDmChannel startTime channelId step ->
            (case step of
                LoadingDiscordChannelMessages ->
                    LoadingDiscordChannelMessages

                LoadingDiscordChannelMessagesFailed error ->
                    LoadingDiscordChannelMessagesFailed error

                LoadingDiscordChannelAttachments time messages ->
                    LoadingDiscordChannelAttachments time (mapFunc messages)
            )
                |> LoadingDiscordDmChannel startTime channelId

        LoadingDiscordGuildChannel startTime guildId channelId step ->
            (case step of
                LoadingDiscordChannelMessages ->
                    LoadingDiscordChannelMessages

                LoadingDiscordChannelMessagesFailed error ->
                    LoadingDiscordChannelMessagesFailed error

                LoadingDiscordChannelAttachments time messages ->
                    LoadingDiscordChannelAttachments time (mapFunc messages)
            )
                |> LoadingDiscordGuildChannel startTime guildId channelId


type alias AdminData_DiscordDmChannel =
    { members : NonemptyDict (Discord.Id Discord.UserId) { messagesSent : Int }
    , messageCount : Int
    , firstMessage : Maybe (Message ChannelMessageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId))
    }


type alias AdminData_DmChannel =
    { messageCount : Int
    , threadCount : Int
    }


type alias AdminData_Guild =
    { name : GuildName
    , channels : SeqDict (Id ChannelId) AdminData_GuildChannel
    , memberCount : Int
    , owner : Id UserId
    }


type alias AdminData_DeletedGuild =
    { name : GuildName
    , owner : Id UserId
    , memberCount : Int
    , deletedAt : Time.Posix
    }


type alias AdminData_GuildChannel =
    { name : ChannelName
    , messageCount : Int
    }


type alias AdminData_DiscordGuild =
    { name : GuildName
    , channels : SeqDict (Discord.Id Discord.ChannelId) AdminData_DiscordChannel
    , membersAndOwner :
        MembersAndOwner
            (Discord.Id Discord.UserId)
            { joinedAt : Maybe Time.Posix
            , roles : SeqSet (Discord.Id Discord.RoleId)
            }
    , roles : SeqDict (Discord.Id Discord.RoleId) DiscordRole
    }


type alias AdminData_SlackWorkspace =
    { name : String
    , domain : String
    , channels :
        SeqDict
            (Slack.Id Slack.ChannelId)
            { name : ChannelName
            , isPrivate : Bool
            , linkedMembers : SeqSet (Slack.Id Slack.UserId)
            , messageCount : Int
            , firstMessage : Maybe (Message ChannelMessageId (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId))
            }
    , linkedUsers : SeqDict (Slack.Id Slack.UserId) { name : String, linkedTo : Id UserId }
    , userCount : Int
    }


type alias AdminData_SlackDmChannel =
    { teamId : Slack.Id Slack.TeamId
    , members : List { id : Slack.Id Slack.UserId, name : String }
    , messageCount : Int
    , firstMessage : Maybe (Message ChannelMessageId (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId))
    }


type alias AdminData_DiscordChannel =
    { name : ChannelName
    , messageCount : Int
    , threadCount : Int
    , threadMessageCount : Int
    , firstMessage : Maybe (Message ChannelMessageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId))
    , permissionOverwrites : List Discord.Overwrite
    }


type DiscordUserData_ForAdmin
    = BasicData_ForAdmin { user : Discord.PartialUser, icon : Maybe FileHash }
    | FullData_ForAdmin
        { user : Discord.User
        , linkedTo : Id UserId
        , icon : Maybe FileHash
        , linkedAt : Time.Posix
        , isLoadingData : DiscordUserLoadingData
        , gateway : DiscordGatewayStatus
        }
    | NeedsAuthAgain_ForAdmin
        { user : Discord.User
        , linkedTo : Id UserId
        , icon : Maybe FileHash
        , linkedAt : Time.Posix
        }


{-| What the backend's gateway websocket for a Discord user is currently up to.
`failedReconnectAttempts` is how many reconnects in a row have been started without the connection
getting as far as ready or resumed, which is what `Discord.nextReconnectDelay` backs off on.
-}
type alias DiscordGatewayStatus =
    { websocketIsOpen : Bool
    , failedReconnectAttempts : Int
    }


type PrivateVapidKey
    = PrivateVapidKey String



--getMessages : GuildOrDmId -> LocalState -> Maybe ( ThreadRoute, IdArray messageId (Message messageId) )
--getMessages ( guildOrDmId, threadRoute ) local =
--    case guildOrDmId of
--        GuildOrDmId_Guild_NoThread guildId channelId ->
--            case getGuildAndChannel { guildId = guildId, channelId = channelId } local of
--                Just ( _, channel ) ->
--                    case threadRoute of
--                        ViewThread threadMessageIndex ->
--                            case SeqDict.get threadMessageIndex channel.threads of
--                                Just thread ->
--                                    Just ( threadRoute, thread.messages )
--
--                                Nothing ->
--                                    Nothing
--
--                        NoThread ->
--                            Just ( threadRoute, channel.messages )
--
--                Nothing ->
--                    Nothing
--
--        GuildOrDmId_Dm_NoThread otherUserId ->
--            case SeqDict.get otherUserId local.dmChannels of
--                Just dmChannel ->
--                    case threadRoute of
--                        ViewThread threadMessageIndex ->
--                            case SeqDict.get threadMessageIndex dmChannel.threads of
--                                Just thread ->
--                                    Just ( threadRoute, thread.messages )
--
--                                Nothing ->
--                                    Nothing
--
--                        NoThread ->
--                            Just ( threadRoute, dmChannel.messages )
--
--                Nothing ->
--                    Nothing


createThreadMessageBackend :
    Id ChannelMessageId
    -> Message ThreadMessageId (Id UserId) (Id ChannelId)
    ->
        { d
            | messages : IdArray messageId (Message messageId (Id UserId) (Id ChannelId))
            , threads : SeqDict (Id ChannelMessageId) BackendThread
        }
    ->
        ( Id ThreadMessageId
        , { d
            | messages : IdArray messageId (Message messageId (Id UserId) (Id ChannelId))
            , threads : SeqDict (Id ChannelMessageId) BackendThread
          }
        )
createThreadMessageBackend threadId message channel =
    let
        thread =
            SeqDict.get threadId channel.threads |> Maybe.withDefault Thread.backendInit

        ( messageId, thread2 ) =
            createMessageBackend message thread
    in
    ( messageId, { channel | threads = SeqDict.insert threadId thread2 channel.threads } )


createChannelMessageBackend :
    Message ChannelMessageId (Id UserId) (Id ChannelId)
    ->
        { d
            | messages : IdArray ChannelMessageId (Message ChannelMessageId (Id UserId) (Id ChannelId))
        }
    ->
        ( Id ChannelMessageId
        , { d
            | messages : IdArray ChannelMessageId (Message ChannelMessageId (Id UserId) (Id ChannelId))
          }
        )
createChannelMessageBackend message channel =
    createMessageBackend message channel


createMessageBackend :
    Message messageId (Id UserId) (Id ChannelId)
    ->
        { d
            | messages : IdArray messageId (Message messageId (Id UserId) (Id ChannelId))
        }
    ->
        ( Id messageId
        , { d
            | messages : IdArray messageId (Message messageId (Id UserId) (Id ChannelId))
          }
        )
createMessageBackend message channel =
    ( IdArray.length channel.messages |> Id.fromInt
    , { channel
        | messages = IdArray.push message channel.messages
      }
    )


type DiscordMessageAlreadyExists
    = DiscordMessageAlreadyExists


createDiscordChannelMessageBackend :
    Discord.Id Discord.MessageId
    -> Message ChannelMessageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId)
    -> DiscordBackendChannel
    -> Result DiscordMessageAlreadyExists ( Id ChannelMessageId, DiscordBackendChannel )
createDiscordChannelMessageBackend messageId message channel =
    createDiscordMessageBackend messageId message channel


createDiscordThreadMessageBackend :
    Discord.Id Discord.MessageId
    -> Id ChannelMessageId
    -> Message ThreadMessageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId)
    -> DiscordBackendChannel
    -> Result DiscordMessageAlreadyExists ( Id ThreadMessageId, DiscordBackendChannel )
createDiscordThreadMessageBackend messageId threadId message channel =
    let
        thread : DiscordBackendThread
        thread =
            SeqDict.get threadId channel.threads |> Maybe.withDefault Thread.discordBackendInit
    in
    case createDiscordMessageBackend messageId message thread of
        Ok ( messageId2, thread2 ) ->
            Ok ( messageId2, { channel | threads = SeqDict.insert threadId thread2 channel.threads } )

        Err err ->
            Err err


createDiscordDmChannelMessageBackend :
    Discord.Id Discord.MessageId
    -> Message ChannelMessageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId)
    -> DiscordDmChannel
    -> Result DiscordMessageAlreadyExists ( Id ChannelMessageId, DiscordDmChannel )
createDiscordDmChannelMessageBackend messageId message channel =
    case createDiscordMessageBackend messageId message channel of
        Ok ( messageId2, channel2 ) ->
            case message of
                UserTextMessage message2 ->
                    ( messageId2
                    , { channel2
                        | members =
                            NonemptyDict.updateIfExists
                                message2.createdBy
                                (\a -> { a | messagesSent = a.messagesSent + 1 })
                                channel2.members
                      }
                    )
                        |> Ok

                EncryptedUserTextMessage message2 ->
                    ( messageId2
                    , { channel2
                        | members =
                            NonemptyDict.updateIfExists
                                message2.createdBy
                                (\a -> { a | messagesSent = a.messagesSent + 1 })
                                channel2.members
                      }
                    )
                        |> Ok

                UserJoinedMessage _ _ _ _ ->
                    Ok ( messageId2, channel2 )

                DeletedMessage _ ->
                    Ok ( messageId2, channel2 )

                CallStarted _ ->
                    Ok ( messageId2, channel2 )

                GameStarted _ ->
                    Ok ( messageId2, channel2 )

        Err error ->
            Err error


createDiscordMessageBackend :
    Discord.Id Discord.MessageId
    -> DiscordMessageArray.DiscordMessage messageId
    ->
        { d
            | messages : DiscordMessageArray messageId
            , linkedMessageIds : DiscordMessageLinks messageId
        }
    ->
        Result
            DiscordMessageAlreadyExists
            ( Id messageId
            , { d
                | messages : DiscordMessageArray messageId
                , linkedMessageIds : DiscordMessageLinks messageId
              }
            )
createDiscordMessageBackend messageId message channel =
    if DiscordMessageLinks.memberFirst messageId channel.linkedMessageIds then
        Err DiscordMessageAlreadyExists

    else
        ( DiscordMessageArray.nextId channel.messages
        , { channel
            | messages = DiscordMessageArray.push message channel.messages
            , linkedMessageIds =
                DiscordMessageLinks.insert messageId (DiscordMessageArray.nextId channel.messages) channel.linkedMessageIds
          }
        )
            |> Ok


createThreadMessageFrontend :
    Id ChannelMessageId
    -> Message ThreadMessageId userId channelId
    ->
        { d
            | messages : MessageArray ChannelMessageId userId channelId
            , visibleMessages : VisibleMessages ChannelMessageId
            , threads : SeqDict (Id ChannelMessageId) (FrontendGenericThread userId channelId)
        }
    ->
        { d
            | messages : MessageArray ChannelMessageId userId channelId
            , visibleMessages : VisibleMessages ChannelMessageId
            , threads : SeqDict (Id ChannelMessageId) (FrontendGenericThread userId channelId)
        }
createThreadMessageFrontend threadId message channel =
    { channel
        | threads =
            SeqDict.update
                threadId
                (\maybe ->
                    Maybe.withDefault Thread.frontendInit maybe
                        |> createMessageFrontend [] message
                        |> Just
                )
                channel.threads
    }


createChannelMessageFrontend :
    Message ChannelMessageId userId channelId
    ->
        { d
            | messages : MessageArray ChannelMessageId userId channelId
            , visibleMessages : VisibleMessages ChannelMessageId
            , threads : SeqDict (Id ChannelMessageId) thread
        }
    ->
        { d
            | messages : MessageArray ChannelMessageId userId channelId
            , visibleMessages : VisibleMessages ChannelMessageId
            , threads : SeqDict (Id ChannelMessageId) thread
        }
createChannelMessageFrontend message channel =
    createMessageFrontend (SeqDict.keys channel.threads) message channel


{-| Discord DMs don't have threads, so there are no thread starters to hold on to.
-}
createDiscordDmMessageFrontend :
    Message ChannelMessageId userId channelId
    ->
        { d
            | messages : MessageArray ChannelMessageId userId channelId
            , visibleMessages : VisibleMessages ChannelMessageId
        }
    ->
        { d
            | messages : MessageArray ChannelMessageId userId channelId
            , visibleMessages : VisibleMessages ChannelMessageId
        }
createDiscordDmMessageFrontend message channel =
    createMessageFrontend [] message channel


{-| `keep` is the messages to hold on to if the new message pushes the oldest visible message out,
see `VisibleMessages.unloadHidden`.
-}
createMessageFrontend :
    List (Id messageId)
    -> Message messageId userId channelId
    ->
        { d
            | messages : MessageArray messageId userId channelId
            , visibleMessages : VisibleMessages messageId
        }
    ->
        { d
            | messages : MessageArray messageId userId channelId
            , visibleMessages : VisibleMessages messageId
        }
createMessageFrontend keep message channel =
    let
        visibleMessages : VisibleMessages messageId
        visibleMessages =
            VisibleMessages.increment (MessageArray.length channel.messages) channel.visibleMessages
    in
    if visibleMessages.oldest == channel.visibleMessages.oldest then
        { channel
            | messages = MessageArray.push message channel.messages
            , visibleMessages = visibleMessages
        }

    else
        { channel
            | messages = MessageArray.push message channel.messages
            , visibleMessages = visibleMessages
        }
            |> VisibleMessages.unloadHidden keep


createGuild : Time.Posix -> Id UserId -> GuildName -> BackendGuild
createGuild time userId guildName =
    { createdAt = time
    , createdBy = userId
    , name = guildName
    , icon = Nothing
    , channels =
        SeqDict.fromList
            [ ( Id.fromInt 0
              , { createdAt = time
                , createdBy = userId
                , name = defaultChannelName
                , description = ChannelDescription.empty
                , messages = IdArray.empty
                , status = ChannelActive
                , threads = SeqDict.empty
                , dateDividerDrawings = SeqDict.empty
                , games = SeqDict.empty
                }
              )
            ]
    , membersAndOwner = MembersAndOwner.init SeqDict.empty userId
    , bannedUsers = SeqSet.empty
    , invites = SeqDict.empty
    , lastTypedAt = SeqDict.empty
    }


defaultChannelName : ChannelName
defaultChannelName =
    Unsafe.channelName "general"


createChannel : Time.Posix -> Id UserId -> ChannelName -> ChannelDescription -> BackendGuild -> BackendGuild
createChannel time userId channelName channelDescription guild =
    let
        channelId : Id ChannelId
        channelId =
            Id.nextId guild.channels
    in
    { guild
        | channels =
            SeqDict.insert
                channelId
                { createdAt = time
                , createdBy = userId
                , name = channelName
                , description = channelDescription
                , messages = IdArray.empty
                , status = ChannelActive
                , threads = SeqDict.empty
                , dateDividerDrawings = SeqDict.empty
                , games = SeqDict.empty
                }
                guild.channels
    }


discordTopicToDescription : OptionalData (Maybe String) -> ChannelDescription -> ChannelDescription
discordTopicToDescription topic existingDescription =
    case topic of
        Discord.Included (Just topic2) ->
            ChannelDescription.fromStringLossy topic2

        Discord.Included Nothing ->
            ChannelDescription.empty

        Discord.Missing ->
            existingDescription


createChannelFrontend : Time.Posix -> Id UserId -> ChannelName -> ChannelDescription -> FrontendGuild -> FrontendGuild
createChannelFrontend time userId channelName channelDescription guild =
    { guild
        | channels =
            SeqDict.insert
                (Id.nextId guild.channels)
                { createdAt = time
                , createdBy = userId
                , name = channelName
                , description = channelDescription
                , messages = MessageArray.empty
                , visibleMessages = VisibleMessages.empty
                , isArchived = Nothing
                , threads = SeqDict.empty
                , dateDividerDrawings = SeqDict.empty
                , games = SeqDict.empty
                }
                guild.channels
    }


editChannel :
    ChannelName
    -> ChannelDescription
    -> Id ChannelId
    -> { c | channels : SeqDict (Id ChannelId) { d | name : ChannelName, description : ChannelDescription } }
    -> { c | channels : SeqDict (Id ChannelId) { d | name : ChannelName, description : ChannelDescription } }
editChannel channelName channelDescription channelId guild =
    updateChannel (\channel -> { channel | name = channelName, description = channelDescription }) channelId guild


editGuildName : GuildName -> { a | name : GuildName } -> { a | name : GuildName }
editGuildName guildName guild =
    { guild | name = guildName }


deleteChannel : Time.Posix -> Id UserId -> Id ChannelId -> BackendGuild -> BackendGuild
deleteChannel time userId channelId guild =
    updateChannel
        (\channel -> { channel | status = ChannelDeleted { deletedAt = time, deletedBy = userId } })
        channelId
        guild


deleteChannelFrontend : Id ChannelId -> FrontendGuild -> FrontendGuild
deleteChannelFrontend channelId guild =
    { guild | channels = SeqDict.remove channelId guild.channels }


memberIsTyping :
    userId
    -> Time.Posix
    -> channelId
    -> ThreadRoute
    -> { a | lastTypedAt : SeqDict userId (LastTypedAt channelId) }
    -> { a | lastTypedAt : SeqDict userId (LastTypedAt channelId) }
memberIsTyping userId time channelId threadRoute guild =
    { guild
        | lastTypedAt =
            SeqDict.insert
                userId
                { channelId = channelId, threadRoute = Id.threadRouteWithNoMessage threadRoute, time = time }
                guild.lastTypedAt
    }


dmMemberIsTyping :
    userId
    -> Time.Posix
    -> ThreadRoute
    -> { a | lastTypedAt : SeqDict userId { threadRoute : ThreadRouteWithMaybeMessage, time : Time.Posix } }
    -> { a | lastTypedAt : SeqDict userId { threadRoute : ThreadRouteWithMaybeMessage, time : Time.Posix } }
dmMemberIsTyping userId time threadRoute dmChannel =
    { dmChannel
        | lastTypedAt =
            SeqDict.insert
                userId
                { threadRoute = Id.threadRouteWithNoMessage threadRoute, time = time }
                dmChannel.lastTypedAt
    }


discordDmMemberIsTyping :
    userId
    -> Time.Posix
    -> { a | lastTypedAt : SeqDict userId { time : Time.Posix, messageIndex : Maybe (Id messageId) } }
    -> { a | lastTypedAt : SeqDict userId { time : Time.Posix, messageIndex : Maybe (Id messageId) } }
discordDmMemberIsTyping userId time dmChannel =
    { dmChannel
        | lastTypedAt =
            SeqDict.insert userId { time = time, messageIndex = Nothing } dmChannel.lastTypedAt
    }


memberIsEditTypingBackend :
    userId
    -> Time.Posix
    -> channelId
    -> ThreadRouteWithMessage
    ->
        { d
            | channels :
                SeqDict
                    channelId
                    { e
                        | messages : IdArray ChannelMessageId (Message ChannelMessageId userId channelId)
                        , threads :
                            SeqDict
                                (Id ChannelMessageId)
                                { f | messages : IdArray ThreadMessageId (Message ThreadMessageId userId channelId) }
                    }
            , lastTypedAt : SeqDict userId (LastTypedAt channelId)
        }
    ->
        Result
            ()
            { d
                | channels :
                    SeqDict
                        channelId
                        { e
                            | messages : IdArray ChannelMessageId (Message ChannelMessageId userId channelId)
                            , threads :
                                SeqDict
                                    (Id ChannelMessageId)
                                    { f | messages : IdArray ThreadMessageId (Message ThreadMessageId userId channelId) }
                        }
                , lastTypedAt : SeqDict userId (LastTypedAt channelId)
            }
memberIsEditTypingBackend userId time channelId threadRoute guild =
    case SeqDict.get channelId guild.channels of
        Just channel ->
            if isOwnMessageBackend userId threadRoute channel then
                { guild
                    | lastTypedAt =
                        SeqDict.insert
                            userId
                            { channelId = channelId, threadRoute = Id.threadRouteWithJustMessage threadRoute, time = time }
                            guild.lastTypedAt
                }
                    |> Ok

            else
                Err ()

        Nothing ->
            Err ()


discordMemberIsEditTypingBackend :
    Discord.Id Discord.UserId
    -> Time.Posix
    -> Discord.Id Discord.ChannelId
    -> ThreadRouteWithMessage
    ->
        { d
            | channels :
                SeqDict
                    (Discord.Id Discord.ChannelId)
                    { e
                        | messages : DiscordMessageArray ChannelMessageId
                        , threads :
                            SeqDict
                                (Id ChannelMessageId)
                                { f | messages : DiscordMessageArray ThreadMessageId }
                    }
            , lastTypedAt : SeqDict (Discord.Id Discord.UserId) (LastTypedAt (Discord.Id Discord.ChannelId))
        }
    ->
        Result
            ()
            { d
                | channels :
                    SeqDict
                        (Discord.Id Discord.ChannelId)
                        { e
                            | messages : DiscordMessageArray ChannelMessageId
                            , threads :
                                SeqDict
                                    (Id ChannelMessageId)
                                    { f | messages : DiscordMessageArray ThreadMessageId }
                        }
                , lastTypedAt : SeqDict (Discord.Id Discord.UserId) (LastTypedAt (Discord.Id Discord.ChannelId))
            }
discordMemberIsEditTypingBackend userId time channelId threadRoute guild =
    case SeqDict.get channelId guild.channels of
        Just channel ->
            if discordIsOwnMessageBackend userId threadRoute channel then
                { guild
                    | lastTypedAt =
                        SeqDict.insert
                            userId
                            { channelId = channelId, threadRoute = Id.threadRouteWithJustMessage threadRoute, time = time }
                            guild.lastTypedAt
                }
                    |> Ok

            else
                Err ()

        Nothing ->
            Err ()


memberIsEditTypingFrontend :
    userId
    -> Time.Posix
    -> channelId
    -> ThreadRouteWithMessage
    ->
        { d
            | channels :
                SeqDict
                    channelId
                    { e
                        | messages : MessageArray ChannelMessageId userId channelId
                        , threads : SeqDict (Id ChannelMessageId) (FrontendGenericThread userId channelId)
                    }
            , lastTypedAt : SeqDict userId (LastTypedAt channelId)
        }
    ->
        Result
            ()
            { d
                | channels :
                    SeqDict
                        channelId
                        { e
                            | messages : MessageArray ChannelMessageId userId channelId
                            , threads : SeqDict (Id ChannelMessageId) (FrontendGenericThread userId channelId)
                        }
                , lastTypedAt : SeqDict userId (LastTypedAt channelId)
            }
memberIsEditTypingFrontend userId time channelId threadRoute guild =
    case SeqDict.get channelId guild.channels of
        Just channel ->
            if isOwnMessageFrontend userId threadRoute channel then
                { guild
                    | lastTypedAt =
                        SeqDict.insert
                            userId
                            { channelId = channelId, threadRoute = Id.threadRouteWithJustMessage threadRoute, time = time }
                            guild.lastTypedAt
                }
                    |> Ok

            else
                Err ()

        Nothing ->
            Err ()


dmMemberIsEditTypingBackend :
    Time.Posix
    -> userId
    -> ThreadRouteWithMessage
    ->
        { a
            | messages : IdArray ChannelMessageId (Message ChannelMessageId userId channelId)
            , threads :
                SeqDict
                    (Id ChannelMessageId)
                    { f | messages : IdArray ThreadMessageId (Message ThreadMessageId userId channelId) }
            , lastTypedAt : SeqDict userId { threadRoute : ThreadRouteWithMaybeMessage, time : Time.Posix }
        }
    ->
        Result
            ()
            { a
                | messages : IdArray ChannelMessageId (Message ChannelMessageId userId channelId)
                , threads :
                    SeqDict
                        (Id ChannelMessageId)
                        { f | messages : IdArray ThreadMessageId (Message ThreadMessageId userId channelId) }
                , lastTypedAt : SeqDict userId { threadRoute : ThreadRouteWithMaybeMessage, time : Time.Posix }
            }
dmMemberIsEditTypingBackend time userId threadRoute dmChannel =
    if isOwnMessageBackend userId threadRoute dmChannel then
        { dmChannel
            | lastTypedAt =
                SeqDict.insert
                    userId
                    { threadRoute = Id.threadRouteWithJustMessage threadRoute, time = time }
                    dmChannel.lastTypedAt
        }
            |> Ok

    else
        Err ()


dmMemberIsEditTypingFrontend :
    Time.Posix
    -> userId
    -> ThreadRouteWithMessage
    ->
        { a
            | messages : MessageArray ChannelMessageId userId channelId
            , threads : SeqDict (Id ChannelMessageId) (FrontendGenericThread userId channelId)
            , lastTypedAt : SeqDict userId { threadRoute : ThreadRouteWithMaybeMessage, time : Time.Posix }
        }
    ->
        Result
            ()
            { a
                | messages : MessageArray ChannelMessageId userId channelId
                , threads : SeqDict (Id ChannelMessageId) (FrontendGenericThread userId channelId)
                , lastTypedAt : SeqDict userId { threadRoute : ThreadRouteWithMaybeMessage, time : Time.Posix }
            }
dmMemberIsEditTypingFrontend time userId threadRoute dmChannel =
    if isOwnMessageFrontend userId threadRoute dmChannel then
        { dmChannel
            | lastTypedAt =
                SeqDict.insert
                    userId
                    { threadRoute = Id.threadRouteWithJustMessage threadRoute, time = time }
                    dmChannel.lastTypedAt
        }
            |> Ok

    else
        Err ()


discordDmMemberIsEditTypingBackend :
    Time.Posix
    -> Discord.Id Discord.UserId
    -> Id messageId
    ->
        { c
            | messages : DiscordMessageArray messageId
            , lastTypedAt : SeqDict (Discord.Id Discord.UserId) { time : Time.Posix, messageIndex : Maybe (Id messageId) }
        }
    ->
        Result
            ()
            { c
                | messages : DiscordMessageArray messageId
                , lastTypedAt : SeqDict (Discord.Id Discord.UserId) { time : Time.Posix, messageIndex : Maybe (Id messageId) }
            }
discordDmMemberIsEditTypingBackend time userId messageId dmChannel =
    if isAuthor userId (DiscordMessageArray.get messageId dmChannel.messages) then
        { dmChannel
            | lastTypedAt =
                SeqDict.insert userId { time = time, messageIndex = Just messageId } dmChannel.lastTypedAt
        }
            |> Ok

    else
        Err ()


discordDmMemberIsEditTypingFrontend :
    Time.Posix
    -> userId
    -> Id messageId
    ->
        { c
            | messages : MessageArray messageId userId channelId
            , lastTypedAt : SeqDict userId { time : Time.Posix, messageIndex : Maybe (Id messageId) }
        }
    ->
        Result
            ()
            { c
                | messages : MessageArray messageId userId channelId
                , lastTypedAt : SeqDict userId { time : Time.Posix, messageIndex : Maybe (Id messageId) }
            }
discordDmMemberIsEditTypingFrontend time userId messageId dmChannel =
    if isAuthor userId (MessageArray.get messageId dmChannel.messages) then
        { dmChannel
            | lastTypedAt =
                SeqDict.insert userId { time = time, messageIndex = Just messageId } dmChannel.lastTypedAt
        }
            |> Ok

    else
        Err ()


isOwnMessageBackend :
    userId
    -> ThreadRouteWithMessage
    ->
        { a
            | messages : IdArray ChannelMessageId (Message ChannelMessageId userId channelId)
            , threads :
                SeqDict
                    (Id ChannelMessageId)
                    { f | messages : IdArray ThreadMessageId (Message ThreadMessageId userId channelId) }
        }
    -> Bool
isOwnMessageBackend userId threadRoute channel =
    case threadRoute of
        ViewThreadWithMessage threadId messageId ->
            case SeqDict.get threadId channel.threads of
                Just thread ->
                    isAuthor userId (IdArray.get messageId thread.messages)

                Nothing ->
                    False

        NoThreadWithMessage messageId ->
            isAuthor userId (IdArray.get messageId channel.messages)


discordIsOwnMessageBackend :
    Discord.Id Discord.UserId
    -> ThreadRouteWithMessage
    ->
        { a
            | messages : DiscordMessageArray ChannelMessageId
            , threads :
                SeqDict
                    (Id ChannelMessageId)
                    { f | messages : DiscordMessageArray ThreadMessageId }
        }
    -> Bool
discordIsOwnMessageBackend userId threadRoute channel =
    case threadRoute of
        ViewThreadWithMessage threadId messageId ->
            case SeqDict.get threadId channel.threads of
                Just thread ->
                    isAuthor userId (DiscordMessageArray.get messageId thread.messages)

                Nothing ->
                    False

        NoThreadWithMessage messageId ->
            isAuthor userId (DiscordMessageArray.get messageId channel.messages)


isOwnMessageFrontend :
    userId
    -> ThreadRouteWithMessage
    ->
        { a
            | messages : MessageArray ChannelMessageId userId channelId
            , threads : SeqDict (Id ChannelMessageId) (FrontendGenericThread userId channelId)
        }
    -> Bool
isOwnMessageFrontend userId threadRoute channel =
    case threadRoute of
        ViewThreadWithMessage threadId messageId ->
            case SeqDict.get threadId channel.threads of
                Just thread ->
                    isAuthor userId (MessageArray.get messageId thread.messages)

                Nothing ->
                    False

        NoThreadWithMessage messageId ->
            isAuthor userId (MessageArray.get messageId channel.messages)


isAuthor : userId -> Maybe (Message messageId userId channelId) -> Bool
isAuthor userId maybeMessage =
    case maybeMessage of
        Just (UserTextMessage data) ->
            data.createdBy == userId

        Just (EncryptedUserTextMessage data) ->
            data.createdBy == userId

        _ ->
            False


addInvite :
    SecretId InviteLinkId
    -> Id UserId
    -> Time.Posix
    -> { d | invites : SeqDict (SecretId InviteLinkId) { createdBy : Id UserId, createdAt : Time.Posix } }
    -> { d | invites : SeqDict (SecretId InviteLinkId) { createdBy : Id UserId, createdAt : Time.Posix } }
addInvite inviteId userId time guild =
    { guild | invites = SeqDict.insert inviteId { createdBy = userId, createdAt = time } guild.invites }


removeInvite :
    SecretId InviteLinkId
    -> { d | invites : SeqDict (SecretId InviteLinkId) { createdBy : Id UserId, createdAt : Time.Posix } }
    -> { d | invites : SeqDict (SecretId InviteLinkId) { createdBy : Id UserId, createdAt : Time.Posix } }
removeInvite inviteId guild =
    { guild | invites = SeqDict.remove inviteId guild.invites }


addMemberBackend : Time.Posix -> Id UserId -> BackendGuild -> Result () BackendGuild
addMemberBackend time userId guild =
    case MembersAndOwner.addMember userId { joinedAt = time, lastPostedAt = Nothing } guild.membersAndOwner of
        Ok membersAndOwner ->
            { guild
                | membersAndOwner = membersAndOwner
                , channels =
                    SeqDict.updateIfExists
                        (announcementChannel guild)
                        (\channel ->
                            createChannelMessageBackend (Message.userJoined time userId) channel
                                |> Tuple.second
                        )
                        guild.channels
            }
                |> Ok

        Err () ->
            Err ()


addMemberFrontend : Time.Posix -> Id UserId -> FrontendGuild -> Result () FrontendGuild
addMemberFrontend time userId guild =
    case MembersAndOwner.addMember userId { joinedAt = time, lastPostedAt = Nothing } guild.membersAndOwner of
        Ok membersAndOwner ->
            { guild
                | membersAndOwner = membersAndOwner
                , channels =
                    SeqDict.updateIfExists
                        (announcementChannel guild)
                        (createChannelMessageFrontend (Message.userJoined time userId))
                        guild.channels
            }
                |> Ok

        Err () ->
            Err ()


{-| Banning drops the member from the guild and remembers them, so the invite link they
still have can't be used to walk straight back in.
-}
banMember : Id UserId -> BackendGuild -> BackendGuild
banMember userId guild =
    { guild
        | membersAndOwner = MembersAndOwner.removeMember userId guild.membersAndOwner
        , bannedUsers = SeqSet.insert userId guild.bannedUsers
    }


memberPosted :
    Id UserId
    -> Time.Posix
    -> { a | membersAndOwner : MembersAndOwner (Id UserId) GuildMember, lastTypedAt : SeqDict (Id UserId) b }
    -> { a | membersAndOwner : MembersAndOwner (Id UserId) GuildMember, lastTypedAt : SeqDict (Id UserId) b }
memberPosted userId time guild =
    { guild
        | membersAndOwner =
            MembersAndOwner.updateMember
                userId
                (\member -> { member | lastPostedAt = Just time })
                guild.membersAndOwner
        , lastTypedAt = SeqDict.remove userId guild.lastTypedAt
    }


{-| The guilds, Discord guilds and Slack workspaces in the order the guild column shows them.
The user's chosen order comes first, then anything it doesn't mention (such as a guild joined
since) in the order they were added.
-}
guildOrder : LocalState -> List AnyGuildId
guildOrder local =
    let
        allGuilds : List AnyGuildId
        allGuilds =
            List.map AnyGuild_Guild (SeqDict.keys local.guilds)
                ++ List.map AnyGuild_Slack (SeqDict.keys local.slackWorkspaces)
                ++ List.map AnyGuild_Discord (SeqDict.keys local.discordGuilds)

        allGuildsSet : SeqSet AnyGuildId
        allGuildsSet =
            SeqSet.fromList allGuilds

        ordered : SeqSet AnyGuildId
        ordered =
            List.filter (\guildId -> SeqSet.member guildId allGuildsSet) local.localUser.user.guildOrder
                |> SeqSet.fromList
    in
    SeqSet.toList ordered ++ List.filter (\guildId -> not (SeqSet.member guildId ordered)) allGuilds


announcementChannel : { a | channels : SeqDict (Id ChannelId) b } -> Id ChannelId
announcementChannel guild =
    SeqDict.keys guild.channels |> List.head |> Maybe.withDefault (Id.fromInt 0)


{-| The channel at the top of the guild's channel list.
-}
discordAnnouncementChannel :
    { a
        | channels : SeqDict (Discord.Id Discord.ChannelId) { b | position : Int, parentId : Maybe (Discord.Id Discord.ChannelId) }
        , categories : SeqDict (Discord.Id Discord.ChannelId) DiscordCategory
    }
    -> Discord.Id Discord.ChannelId
discordAnnouncementChannel guild =
    let
        groups : DiscordChannelGroups { b | position : Int, parentId : Maybe (Discord.Id Discord.ChannelId) }
        groups =
            discordChannelsInDiscordOrder guild
    in
    case groups.uncategorized ++ List.concatMap .channels groups.categories of
        ( channelId, _ ) :: _ ->
            channelId

        [] ->
            Discord.idFromUInt64 (UInt64.fromInt 0)


type alias DiscordChannelGroups channel =
    { uncategorized : List ( Discord.Id Discord.ChannelId, channel )
    , categories :
        List
            { categoryId : Discord.Id Discord.ChannelId
            , category : DiscordCategory
            , channels : List ( Discord.Id Discord.ChannelId, channel )
            }
    }


{-| Orders a guild's channels the way Discord's channel list does: channels outside any category
first, then each category, both by position with ties broken by id. A channel whose category we
don't have is treated as outside any category. Categories with none of the channels in them are left
out.
-}
discordChannelsInDiscordOrder :
    { a
        | channels : SeqDict (Discord.Id Discord.ChannelId) { b | position : Int, parentId : Maybe (Discord.Id Discord.ChannelId) }
        , categories : SeqDict (Discord.Id Discord.ChannelId) DiscordCategory
    }
    -> DiscordChannelGroups { b | position : Int, parentId : Maybe (Discord.Id Discord.ChannelId) }
discordChannelsInDiscordOrder guild =
    let
        byCategory : SeqDict (Maybe (Discord.Id Discord.ChannelId)) (List ( Discord.Id Discord.ChannelId, { b | position : Int, parentId : Maybe (Discord.Id Discord.ChannelId) } ))
        byCategory =
            SeqDict.foldr
                (\channelId channel dict ->
                    let
                        categoryId : Maybe (Discord.Id Discord.ChannelId)
                        categoryId =
                            case channel.parentId of
                                Just parentId ->
                                    if SeqDict.member parentId guild.categories then
                                        Just parentId

                                    else
                                        Nothing

                                Nothing ->
                                    Nothing
                    in
                    SeqDict.update
                        categoryId
                        (\maybeList -> ( channelId, channel ) :: Maybe.withDefault [] maybeList |> Just)
                        dict
                )
                SeqDict.empty
                guild.channels
    in
    { uncategorized =
        SeqDict.get Nothing byCategory
            |> Maybe.withDefault []
            |> List.sortWith (\( idA, a ) ( idB, b ) -> compareDiscordPosition idA a.position idB b.position)
    , categories =
        SeqDict.toList guild.categories
            |> List.sortWith (\( idA, a ) ( idB, b ) -> compareDiscordPosition idA a.position idB b.position)
            |> List.filterMap
                (\( categoryId, category ) ->
                    case SeqDict.get (Just categoryId) byCategory of
                        Just channels ->
                            { categoryId = categoryId
                            , category = category
                            , channels =
                                List.sortWith
                                    (\( idA, a ) ( idB, b ) -> compareDiscordPosition idA a.position idB b.position)
                                    channels
                            }
                                |> Just

                        Nothing ->
                            Nothing
                )
    }


compareDiscordPosition : Discord.Id Discord.ChannelId -> Int -> Discord.Id Discord.ChannelId -> Int -> Order
compareDiscordPosition idA positionA idB positionB =
    case compare positionA positionB of
        EQ ->
            UInt64.compare (Discord.idToUInt64 idA) (Discord.idToUInt64 idB)

        LT ->
            LT

        GT ->
            GT


slackAnnouncementChannel : { a | channels : SeqDict (Slack.Id Slack.ChannelId) b } -> Maybe (Slack.Id Slack.ChannelId)
slackAnnouncementChannel guild =
    SeqDict.keys guild.channels |> List.head


addReactionEmoji :
    EmojiOrCustomEmoji
    -> userId
    -> ThreadRouteWithMessage
    ->
        { b
            | messages : IdArray ChannelMessageId (Message ChannelMessageId userId channelId)
            , threads : SeqDict (Id ChannelMessageId) { c | messages : IdArray ThreadMessageId (Message ThreadMessageId userId channelId) }
        }
    ->
        { b
            | messages : IdArray ChannelMessageId (Message ChannelMessageId userId channelId)
            , threads : SeqDict (Id ChannelMessageId) { c | messages : IdArray ThreadMessageId (Message ThreadMessageId userId channelId) }
        }
addReactionEmoji emoji userId threadRoute channel =
    case threadRoute of
        ViewThreadWithMessage threadId messageId ->
            { channel
                | threads =
                    SeqDict.updateIfExists threadId (addReactionEmojiHelper emoji userId messageId) channel.threads
            }

        NoThreadWithMessage messageId ->
            addReactionEmojiHelper emoji userId messageId channel


discordAddReactionEmoji :
    EmojiOrCustomEmoji
    -> Discord.Id Discord.UserId
    -> ThreadRouteWithMessage
    ->
        { b
            | messages : DiscordMessageArray ChannelMessageId
            , threads : SeqDict (Id ChannelMessageId) { c | messages : DiscordMessageArray ThreadMessageId }
        }
    ->
        { b
            | messages : DiscordMessageArray ChannelMessageId
            , threads : SeqDict (Id ChannelMessageId) { c | messages : DiscordMessageArray ThreadMessageId }
        }
discordAddReactionEmoji emoji userId threadRoute channel =
    case threadRoute of
        ViewThreadWithMessage threadId messageId ->
            { channel
                | threads =
                    SeqDict.updateIfExists threadId (discordAddReactionEmojiHelper emoji userId messageId) channel.threads
            }

        NoThreadWithMessage messageId ->
            discordAddReactionEmojiHelper emoji userId messageId channel


addReactionEmojiHelper :
    EmojiOrCustomEmoji
    -> userId
    -> Id messageId
    -> { a | messages : IdArray messageId (Message messageId userId channelId) }
    -> { a | messages : IdArray messageId (Message messageId userId channelId) }
addReactionEmojiHelper emoji userId messageId channel =
    { channel | messages = DmChannel.updateArray messageId (Message.addReactionEmoji userId emoji) channel.messages }


discordAddReactionEmojiHelper :
    EmojiOrCustomEmoji
    -> Discord.Id Discord.UserId
    -> Id messageId
    -> { a | messages : DiscordMessageArray messageId }
    -> { a | messages : DiscordMessageArray messageId }
discordAddReactionEmojiHelper emoji userId messageId channel =
    { channel | messages = DiscordMessageArray.update messageId (Message.addReactionEmoji userId emoji) channel.messages }


addReactionEmojiFrontend :
    EmojiOrCustomEmoji
    -> userId
    -> ThreadRouteWithMessage
    ->
        { b
            | messages : MessageArray ChannelMessageId userId channelId
            , threads : SeqDict (Id ChannelMessageId) { c | messages : MessageArray ThreadMessageId userId channelId }
        }
    ->
        { b
            | messages : MessageArray ChannelMessageId userId channelId
            , threads : SeqDict (Id ChannelMessageId) { c | messages : MessageArray ThreadMessageId userId channelId }
        }
addReactionEmojiFrontend emoji userId threadRoute channel =
    case threadRoute of
        ViewThreadWithMessage threadId messageId ->
            { channel
                | threads =
                    SeqDict.updateIfExists
                        threadId
                        (addReactionEmojiFrontendHelper emoji userId messageId)
                        channel.threads
            }

        NoThreadWithMessage messageId ->
            addReactionEmojiFrontendHelper emoji userId messageId channel


addReactionEmojiFrontendHelper :
    EmojiOrCustomEmoji
    -> userId
    -> Id messageId
    -> { a | messages : MessageArray messageId userId channelId }
    -> { a | messages : MessageArray messageId userId channelId }
addReactionEmojiFrontendHelper emoji userId messageId channel =
    { channel
        | messages =
            MessageArray.updateIfExists
                messageId
                (Message.addReactionEmoji userId emoji)
                channel.messages
    }


updateChannel :
    (v -> v)
    -> channelId
    -> { a | channels : SeqDict channelId v }
    -> { a | channels : SeqDict channelId v }
updateChannel updateFunc channelId guild =
    { guild | channels = SeqDict.updateIfExists channelId updateFunc guild.channels }


editMessageHelper :
    Time.Posix
    -> userId
    -> Nonempty (RichText userId channelId)
    -> ChangeAttachments
    -> ThreadRouteWithMessage
    ->
        { b
            | messages : IdArray ChannelMessageId (Message ChannelMessageId userId channelId)
            , threads :
                SeqDict
                    (Id ChannelMessageId)
                    { c
                        | messages : IdArray ThreadMessageId (Message ThreadMessageId userId channelId)
                    }
        }
    ->
        Result
            ()
            { b
                | messages : IdArray ChannelMessageId (Message ChannelMessageId userId channelId)
                , threads :
                    SeqDict
                        (Id ChannelMessageId)
                        { c
                            | messages : IdArray ThreadMessageId (Message ThreadMessageId userId channelId)
                        }
            }
editMessageHelper time editedBy newContent attachedFiles threadRoute channel =
    case threadRoute of
        ViewThreadWithMessage threadMessageIndex messageId ->
            case SeqDict.get threadMessageIndex channel.threads of
                Just thread ->
                    case editMessageHelperNoThread time editedBy newContent attachedFiles messageId thread of
                        Ok thread2 ->
                            Ok { channel | threads = SeqDict.insert threadMessageIndex thread2 channel.threads }

                        Err () ->
                            Err ()

                Nothing ->
                    Err ()

        NoThreadWithMessage messageId ->
            editMessageHelperNoThread time editedBy newContent attachedFiles messageId channel


discordEditMessageHelper :
    Time.Posix
    -> Discord.Id Discord.UserId
    -> Nonempty (RichText (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId))
    -> ChangeAttachments
    -> ThreadRouteWithMessage
    ->
        { b
            | messages : DiscordMessageArray ChannelMessageId
            , threads :
                SeqDict
                    (Id ChannelMessageId)
                    { c
                        | messages : DiscordMessageArray ThreadMessageId
                    }
        }
    ->
        Result
            ()
            { b
                | messages : DiscordMessageArray ChannelMessageId
                , threads :
                    SeqDict
                        (Id ChannelMessageId)
                        { c
                            | messages : DiscordMessageArray ThreadMessageId
                        }
            }
discordEditMessageHelper time editedBy newContent attachedFiles threadRoute channel =
    case threadRoute of
        ViewThreadWithMessage threadMessageIndex messageId ->
            case SeqDict.get threadMessageIndex channel.threads of
                Just thread ->
                    case discordEditMessageHelperNoThread time editedBy newContent attachedFiles messageId thread of
                        Ok thread2 ->
                            Ok { channel | threads = SeqDict.insert threadMessageIndex thread2 channel.threads }

                        Err () ->
                            Err ()

                Nothing ->
                    Err ()

        NoThreadWithMessage messageId ->
            discordEditMessageHelperNoThread time editedBy newContent attachedFiles messageId channel


editMessageHelperNoThread :
    Time.Posix
    -> userId
    -> Nonempty (RichText userId channelId)
    -> ChangeAttachments
    -> Id messageId
    -> { b | messages : IdArray messageId (Message messageId userId channelId) }
    -> Result () { b | messages : IdArray messageId (Message messageId userId channelId) }
editMessageHelperNoThread time editedBy newContent attachedFiles messageIndex channel =
    case IdArray.get messageIndex channel.messages of
        Just (UserTextMessage data) ->
            if data.createdBy == editedBy && data.content.content /= newContent then
                { channel
                    | messages =
                        IdArray.set
                            messageIndex
                            (UserTextMessage (Message.editUserTextMessage time newContent attachedFiles data))
                            channel.messages
                }
                    |> Ok

            else
                Err ()

        _ ->
            Err ()


discordEditMessageHelperNoThread :
    Time.Posix
    -> Discord.Id Discord.UserId
    -> Nonempty (RichText (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId))
    -> ChangeAttachments
    -> Id messageId
    -> { b | messages : DiscordMessageArray messageId }
    -> Result () { b | messages : DiscordMessageArray messageId }
discordEditMessageHelperNoThread time editedBy newContent attachedFiles messageIndex channel =
    case DiscordMessageArray.get messageIndex channel.messages of
        Just (UserTextMessage data) ->
            if data.createdBy == editedBy && data.content.content /= newContent then
                { channel
                    | messages =
                        DiscordMessageArray.set
                            messageIndex
                            (UserTextMessage (Message.editUserTextMessage time newContent attachedFiles data))
                            channel.messages
                }
                    |> Ok

            else
                Err ()

        _ ->
            Err ()


editMessageFrontendHelper :
    Time.Posix
    -> userId
    -> Nonempty (RichText userId channelId)
    -> ChangeAttachments
    -> ThreadRouteWithMessage
    -> { b | messages : MessageArray ChannelMessageId userId channelId, threads : SeqDict (Id ChannelMessageId) (FrontendGenericThread userId channelId) }
    -> Result () { b | messages : MessageArray ChannelMessageId userId channelId, threads : SeqDict (Id ChannelMessageId) (FrontendGenericThread userId channelId) }
editMessageFrontendHelper time editedBy newContent attachedFiles threadRoute channel =
    case threadRoute of
        ViewThreadWithMessage threadMessageIndex messageId ->
            case SeqDict.get threadMessageIndex channel.threads of
                Just thread ->
                    case editMessageFrontendHelperNoThread time editedBy newContent attachedFiles messageId thread of
                        Ok thread2 ->
                            Ok { channel | threads = SeqDict.insert threadMessageIndex thread2 channel.threads }

                        Err () ->
                            Err ()

                Nothing ->
                    Err ()

        NoThreadWithMessage messageId ->
            editMessageFrontendHelperNoThread time editedBy newContent attachedFiles messageId channel


editMessageFrontendHelperNoThread :
    Time.Posix
    -> userId
    -> Nonempty (RichText userId channelId)
    -> ChangeAttachments
    -> Id messageId
    -> { b | messages : MessageArray messageId userId channelId }
    -> Result () { b | messages : MessageArray messageId userId channelId }
editMessageFrontendHelperNoThread time editedBy newContent attachedFiles messageIndex channel =
    case MessageArray.get messageIndex channel.messages of
        Just (UserTextMessage data) ->
            if data.createdBy == editedBy && data.content.content /= newContent then
                { channel
                    | messages =
                        MessageArray.set
                            messageIndex
                            (UserTextMessage (Message.editUserTextMessage time newContent attachedFiles data))
                            channel.messages
                }
                    |> Ok

            else
                Err ()

        _ ->
            Err ()


{-| The encrypted counterpart of `editMessageHelper`. What is being replaced is ciphertext
rather than rich text, so there is nothing to compare the new content against and nothing
shared with the plain version beyond the shape of the walk to the message.
-}
editEncryptedMessageHelper :
    Time.Posix
    -> userId
    -> SeqSet FileHash
    -> EncryptedData (MessageContent userId (Id ChannelId))
    -> ThreadRouteWithMessage
    ->
        { b
            | messages : IdArray ChannelMessageId (Message ChannelMessageId userId channelId)
            , threads :
                SeqDict
                    (Id ChannelMessageId)
                    { c
                        | messages : IdArray ThreadMessageId (Message ThreadMessageId userId channelId)
                    }
        }
    ->
        Result
            ()
            { b
                | messages : IdArray ChannelMessageId (Message ChannelMessageId userId channelId)
                , threads :
                    SeqDict
                        (Id ChannelMessageId)
                        { c
                            | messages : IdArray ThreadMessageId (Message ThreadMessageId userId channelId)
                        }
            }
editEncryptedMessageHelper time editedBy fileHashes newContent threadRoute channel =
    case threadRoute of
        ViewThreadWithMessage threadMessageIndex messageId ->
            case SeqDict.get threadMessageIndex channel.threads of
                Just thread ->
                    case editEncryptedMessageHelperNoThread time editedBy fileHashes newContent messageId thread of
                        Ok thread2 ->
                            Ok { channel | threads = SeqDict.insert threadMessageIndex thread2 channel.threads }

                        Err () ->
                            Err ()

                Nothing ->
                    Err ()

        NoThreadWithMessage messageId ->
            editEncryptedMessageHelperNoThread time editedBy fileHashes newContent messageId channel


editEncryptedMessageHelperNoThread :
    Time.Posix
    -> userId
    -> SeqSet FileHash
    -> EncryptedData (MessageContent userId (Id ChannelId))
    -> Id messageId
    -> { b | messages : IdArray messageId (Message messageId userId channelId) }
    -> Result () { b | messages : IdArray messageId (Message messageId userId channelId) }
editEncryptedMessageHelperNoThread time editedBy fileHashes newContent messageIndex channel =
    case IdArray.get messageIndex channel.messages of
        Just (EncryptedUserTextMessage data) ->
            if data.createdBy == editedBy then
                { channel
                    | messages =
                        IdArray.set
                            messageIndex
                            (EncryptedUserTextMessage
                                (Message.editEncryptedUserTextMessage time fileHashes newContent data)
                            )
                            channel.messages
                }
                    |> Ok

            else
                Err ()

        Just (UserTextMessage data) ->
            if data.createdBy == editedBy then
                { channel
                    | messages =
                        IdArray.set
                            messageIndex
                            (EncryptedUserTextMessage
                                (Message.editAndEncryptUserTextMessage time fileHashes newContent data)
                            )
                            channel.messages
                }
                    |> Ok

            else
                Err ()

        _ ->
            Err ()


editEncryptedMessageFrontendHelper :
    Time.Posix
    -> userId
    -> SeqSet FileHash
    -> EncryptedData (MessageContent userId (Id ChannelId))
    -> ThreadRouteWithMessage
    -> { b | messages : MessageArray ChannelMessageId userId channelId, threads : SeqDict (Id ChannelMessageId) (FrontendGenericThread userId channelId) }
    -> Result () { b | messages : MessageArray ChannelMessageId userId channelId, threads : SeqDict (Id ChannelMessageId) (FrontendGenericThread userId channelId) }
editEncryptedMessageFrontendHelper time editedBy fileHashes newContent threadRoute channel =
    case threadRoute of
        ViewThreadWithMessage threadMessageIndex messageId ->
            case SeqDict.get threadMessageIndex channel.threads of
                Just thread ->
                    case editEncryptedMessageFrontendHelperNoThread time editedBy fileHashes newContent messageId thread of
                        Ok thread2 ->
                            Ok { channel | threads = SeqDict.insert threadMessageIndex thread2 channel.threads }

                        Err () ->
                            Err ()

                Nothing ->
                    Err ()

        NoThreadWithMessage messageId ->
            editEncryptedMessageFrontendHelperNoThread time editedBy fileHashes newContent messageId channel


editEncryptedMessageFrontendHelperNoThread :
    Time.Posix
    -> userId
    -> SeqSet FileHash
    -> EncryptedData (MessageContent userId (Id ChannelId))
    -> Id messageId
    -> { b | messages : MessageArray messageId userId channelId }
    -> Result () { b | messages : MessageArray messageId userId channelId }
editEncryptedMessageFrontendHelperNoThread time editedBy fileHashes newContent messageIndex channel =
    case MessageArray.get messageIndex channel.messages of
        Just (EncryptedUserTextMessage data) ->
            if data.createdBy == editedBy then
                { channel
                    | messages =
                        MessageArray.set
                            messageIndex
                            (EncryptedUserTextMessage
                                (Message.editEncryptedUserTextMessage time fileHashes newContent data)
                            )
                            channel.messages
                }
                    |> Ok

            else
                Err ()

        Just (UserTextMessage data) ->
            if data.createdBy == editedBy then
                { channel
                    | messages =
                        MessageArray.set
                            messageIndex
                            (EncryptedUserTextMessage
                                (Message.editAndEncryptUserTextMessage time fileHashes newContent data)
                            )
                            channel.messages
                }
                    |> Ok

            else
                Err ()

        _ ->
            Err ()


forgetEditTyping :
    userId
    -> channelId
    -> ThreadRouteWithMessage
    -> SeqDict userId (LastTypedAt channelId)
    -> SeqDict userId (LastTypedAt channelId)
forgetEditTyping editedBy channelId threadRoute lastTypedAt =
    case SeqDict.get editedBy lastTypedAt of
        Just typing ->
            if typing.channelId == channelId && typing.threadRoute == Id.threadRouteWithJustMessage threadRoute then
                SeqDict.remove editedBy lastTypedAt

            else
                lastTypedAt

        Nothing ->
            lastTypedAt


dmForgetEditTyping :
    userId
    -> ThreadRouteWithMessage
    -> SeqDict userId { threadRoute : ThreadRouteWithMaybeMessage, time : Time.Posix }
    -> SeqDict userId { threadRoute : ThreadRouteWithMaybeMessage, time : Time.Posix }
dmForgetEditTyping editedBy threadRoute lastTypedAt =
    case SeqDict.get editedBy lastTypedAt of
        Just typing ->
            if typing.threadRoute == Id.threadRouteWithJustMessage threadRoute then
                SeqDict.remove editedBy lastTypedAt

            else
                lastTypedAt

        Nothing ->
            lastTypedAt


discordDmForgetEditTyping :
    userId
    -> Id messageId
    -> SeqDict userId { time : Time.Posix, messageIndex : Maybe (Id messageId) }
    -> SeqDict userId { time : Time.Posix, messageIndex : Maybe (Id messageId) }
discordDmForgetEditTyping editedBy messageIndex lastTypedAt =
    case SeqDict.get editedBy lastTypedAt of
        Just typing ->
            if typing.messageIndex == Just messageIndex then
                SeqDict.remove editedBy lastTypedAt

            else
                lastTypedAt

        Nothing ->
            lastTypedAt


removeReactionEmoji :
    EmojiOrCustomEmoji
    -> userId
    -> ThreadRouteWithMessage
    ->
        { b
            | messages : IdArray ChannelMessageId (Message ChannelMessageId userId channelId)
            , threads : SeqDict (Id ChannelMessageId) { c | messages : IdArray ThreadMessageId (Message ThreadMessageId userId channelId) }
        }
    ->
        { b
            | messages : IdArray ChannelMessageId (Message ChannelMessageId userId channelId)
            , threads : SeqDict (Id ChannelMessageId) { c | messages : IdArray ThreadMessageId (Message ThreadMessageId userId channelId) }
        }
removeReactionEmoji emoji userId threadRoute channel =
    case threadRoute of
        ViewThreadWithMessage threadMessageIndex messageId ->
            { channel
                | threads =
                    SeqDict.updateIfExists
                        threadMessageIndex
                        (removeReactionEmojiHelper emoji userId messageId)
                        channel.threads
            }

        NoThreadWithMessage messageId ->
            removeReactionEmojiHelper emoji userId messageId channel


discordRemoveReactionEmoji :
    EmojiOrCustomEmoji
    -> Discord.Id Discord.UserId
    -> ThreadRouteWithMessage
    ->
        { b
            | messages : DiscordMessageArray ChannelMessageId
            , threads : SeqDict (Id ChannelMessageId) { c | messages : DiscordMessageArray ThreadMessageId }
        }
    ->
        { b
            | messages : DiscordMessageArray ChannelMessageId
            , threads : SeqDict (Id ChannelMessageId) { c | messages : DiscordMessageArray ThreadMessageId }
        }
discordRemoveReactionEmoji emoji userId threadRoute channel =
    case threadRoute of
        ViewThreadWithMessage threadMessageIndex messageId ->
            { channel
                | threads =
                    SeqDict.updateIfExists
                        threadMessageIndex
                        (discordRemoveReactionEmojiHelper emoji userId messageId)
                        channel.threads
            }

        NoThreadWithMessage messageId ->
            discordRemoveReactionEmojiHelper emoji userId messageId channel


removeReactionEmojiHelper :
    EmojiOrCustomEmoji
    -> userId
    -> Id messageId
    -> { a | messages : IdArray messageId (Message messageId userId channelId) }
    -> { a | messages : IdArray messageId (Message messageId userId channelId) }
removeReactionEmojiHelper emoji userId messageId channel =
    { channel | messages = DmChannel.updateArray messageId (Message.removeReactionEmoji userId emoji) channel.messages }


discordRemoveReactionEmojiHelper :
    EmojiOrCustomEmoji
    -> Discord.Id Discord.UserId
    -> Id messageId
    -> { a | messages : DiscordMessageArray messageId }
    -> { a | messages : DiscordMessageArray messageId }
discordRemoveReactionEmojiHelper emoji userId messageId channel =
    { channel | messages = DiscordMessageArray.update messageId (Message.removeReactionEmoji userId emoji) channel.messages }


removeReactionEmojiFrontend :
    EmojiOrCustomEmoji
    -> userId
    -> ThreadRouteWithMessage
    ->
        { b
            | messages : MessageArray ChannelMessageId userId channelId
            , threads : SeqDict (Id ChannelMessageId) { c | messages : MessageArray ThreadMessageId userId channelId }
        }
    ->
        { b
            | messages : MessageArray ChannelMessageId userId channelId
            , threads : SeqDict (Id ChannelMessageId) { c | messages : MessageArray ThreadMessageId userId channelId }
        }
removeReactionEmojiFrontend emoji userId threadRoute channel =
    case threadRoute of
        ViewThreadWithMessage threadId messageId ->
            { channel
                | threads =
                    SeqDict.updateIfExists
                        threadId
                        (removeReactionEmojiFrontendHelper emoji userId messageId)
                        channel.threads
            }

        NoThreadWithMessage messageId ->
            removeReactionEmojiFrontendHelper emoji userId messageId channel


removeReactionEmojiFrontendHelper :
    EmojiOrCustomEmoji
    -> userId
    -> Id messageId
    -> { a | messages : MessageArray messageId userId channelId }
    -> { a | messages : MessageArray messageId userId channelId }
removeReactionEmojiFrontendHelper emoji userId messageId channel =
    { channel
        | messages =
            MessageArray.updateIfExists
                messageId
                (Message.removeReactionEmoji userId emoji)
                channel.messages
    }


markAllChannelsAndThreadsAsViewedBackend : Id GuildId -> BackendGuild -> BackendUser -> BackendUser
markAllChannelsAndThreadsAsViewedBackend guildId guild user =
    { user
        | lastViewedMessage =
            SeqDict.foldl
                (\channelId channel state ->
                    SeqDict.insert
                        (GuildOrDmId (GuildOrDmId_Guild { guildId = guildId, channelId = channelId }))
                        (DmChannel.latestMessageId channel)
                        state
                )
                user.lastViewedMessage
                guild.channels
        , lastViewedThreadMessage =
            SeqDict.foldl
                (\channelId channel state ->
                    SeqDict.foldl
                        (\threadId thread state2 ->
                            SeqDict.insert
                                ( GuildOrDmId (GuildOrDmId_Guild { guildId = guildId, channelId = channelId }), threadId )
                                (DmChannel.latestThreadMessageId thread)
                                state2
                        )
                        state
                        channel.threads
                )
                user.lastViewedThreadMessage
                guild.channels
    }


markAllChannelsAndThreadsAsViewedFrontend : Id GuildId -> FrontendGuild -> FrontendCurrentUser -> FrontendCurrentUser
markAllChannelsAndThreadsAsViewedFrontend guildId guild user =
    { user
        | lastViewedMessage =
            SeqDict.foldl
                (\channelId channel state ->
                    SeqDict.insert
                        (GuildOrDmId (GuildOrDmId_Guild { guildId = guildId, channelId = channelId }))
                        (DmChannel.latestFrontendMessageId channel)
                        state
                )
                user.lastViewedMessage
                guild.channels
        , lastViewedThreadMessage =
            SeqDict.foldl
                (\channelId channel state ->
                    SeqDict.foldl
                        (\threadId thread state2 ->
                            SeqDict.insert
                                ( GuildOrDmId (GuildOrDmId_Guild { guildId = guildId, channelId = channelId }), threadId )
                                (DmChannel.latestFrontendThreadMessageId thread)
                                state2
                        )
                        state
                        channel.threads
                )
                user.lastViewedThreadMessage
                guild.channels
    }


{-| Discord content that a user has never had access to before should start out read.
Otherwise linking a Discord account or joining a Discord guild floods the app with unread
markers for messages that were written long before the user could see them.
-}
markAllDiscordChannelsAndThreadsAsViewedBackend :
    Discord.Id Discord.UserId
    -> Discord.Id Discord.GuildId
    -> DiscordBackendGuild
    -> BackendUser
    -> BackendUser
markAllDiscordChannelsAndThreadsAsViewedBackend currentUserId guildId guild user =
    SeqDict.foldl
        (\channelId channel user2 ->
            if canViewDiscordChannel guildId channel guild currentUserId then
                let
                    guildOrDmId : AnyGuildOrDmId
                    guildOrDmId =
                        DiscordGuildOrDmId
                            (DiscordGuildOrDmId_Guild
                                { guildId = guildId, channelId = channelId, currentUserId = currentUserId }
                            )
                in
                { user2
                    | lastViewedMessage =
                        SeqDict.insert guildOrDmId (DmChannel.discordLatestMessageId channel) user2.lastViewedMessage
                    , lastViewedThreadMessage =
                        SeqDict.foldl
                            (\threadId thread state ->
                                SeqDict.insert
                                    ( guildOrDmId, threadId )
                                    (DmChannel.discordLatestThreadMessageId thread)
                                    state
                            )
                            user2.lastViewedThreadMessage
                            channel.threads
                }

            else
                user2
        )
        user
        guild.channels


markAllDiscordChannelsAndThreadsAsViewedFrontend :
    Discord.Id Discord.UserId
    -> Discord.Id Discord.GuildId
    -> DiscordFrontendGuild
    -> FrontendCurrentUser
    -> FrontendCurrentUser
markAllDiscordChannelsAndThreadsAsViewedFrontend currentUserId guildId guild user =
    SeqDict.foldl
        (\channelId channel user2 ->
            let
                guildOrDmId : AnyGuildOrDmId
                guildOrDmId =
                    DiscordGuildOrDmId
                        (DiscordGuildOrDmId_Guild
                            { guildId = guildId, channelId = channelId, currentUserId = currentUserId }
                        )
            in
            { user2
                | lastViewedMessage =
                    SeqDict.insert guildOrDmId (DmChannel.latestFrontendMessageId channel) user2.lastViewedMessage
                , lastViewedThreadMessage =
                    SeqDict.foldl
                        (\threadId thread state ->
                            SeqDict.insert
                                ( guildOrDmId, threadId )
                                (DmChannel.latestFrontendThreadMessageId thread)
                                state
                        )
                        user2.lastViewedThreadMessage
                        channel.threads
            }
        )
        user
        guild.channels


markDiscordDmAsViewedBackend :
    Discord.Id Discord.UserId
    -> Discord.Id Discord.PrivateChannelId
    -> DiscordDmChannel
    -> BackendUser
    -> BackendUser
markDiscordDmAsViewedBackend currentUserId channelId dmChannel user =
    { user
        | lastViewedMessage =
            SeqDict.insert
                (DiscordGuildOrDmId (DiscordGuildOrDmId_Dm { currentUserId = currentUserId, channelId = channelId }))
                (DmChannel.discordLatestMessageId dmChannel)
                user.lastViewedMessage
    }


markDiscordDmAsViewedFrontend :
    Discord.Id Discord.UserId
    -> Discord.Id Discord.PrivateChannelId
    -> DiscordFrontendDmChannel
    -> FrontendCurrentUser
    -> FrontendCurrentUser
markDiscordDmAsViewedFrontend currentUserId channelId dmChannel user =
    { user
        | lastViewedMessage =
            SeqDict.insert
                (DiscordGuildOrDmId (DiscordGuildOrDmId_Dm { currentUserId = currentUserId, channelId = channelId }))
                (DmChannel.latestFrontendMessageId dmChannel)
                user.lastViewedMessage
    }


deleteMessageBackend :
    userId
    -> channelId
    -> ThreadRouteWithMessage
    ->
        { a
            | channels :
                SeqDict
                    channelId
                    { c
                        | messages : IdArray ChannelMessageId (Message ChannelMessageId userId channelId)
                        , threads : SeqDict (Id ChannelMessageId) { thread | messages : IdArray ThreadMessageId (Message ThreadMessageId userId channelId) }
                    }
        }
    ->
        Result
            ()
            ( { a
                | channels :
                    SeqDict
                        channelId
                        { c
                            | messages : IdArray ChannelMessageId (Message ChannelMessageId userId channelId)
                            , threads : SeqDict (Id ChannelMessageId) { thread | messages : IdArray ThreadMessageId (Message ThreadMessageId userId channelId) }
                        }
              }
            , { c
                | messages : IdArray ChannelMessageId (Message ChannelMessageId userId channelId)
                , threads : SeqDict (Id ChannelMessageId) { thread | messages : IdArray ThreadMessageId (Message ThreadMessageId userId channelId) }
              }
            )
deleteMessageBackend userId channelId threadRoute guild =
    case SeqDict.get channelId guild.channels of
        Just channel ->
            case deleteMessageBackendHelper userId threadRoute channel of
                Ok channel2 ->
                    Ok ( { guild | channels = SeqDict.insert channelId channel2 guild.channels }, channel2 )

                _ ->
                    Err ()

        Nothing ->
            Err ()


discordDeleteMessageBackend :
    Discord.Id Discord.UserId
    -> Discord.Id Discord.ChannelId
    -> ThreadRouteWithMessage
    ->
        { a
            | channels :
                SeqDict
                    (Discord.Id Discord.ChannelId)
                    { c
                        | messages : DiscordMessageArray ChannelMessageId
                        , threads : SeqDict (Id ChannelMessageId) { thread | messages : DiscordMessageArray ThreadMessageId }
                    }
        }
    ->
        Result
            ()
            ( { a
                | channels :
                    SeqDict
                        (Discord.Id Discord.ChannelId)
                        { c
                            | messages : DiscordMessageArray ChannelMessageId
                            , threads : SeqDict (Id ChannelMessageId) { thread | messages : DiscordMessageArray ThreadMessageId }
                        }
              }
            , { c
                | messages : DiscordMessageArray ChannelMessageId
                , threads : SeqDict (Id ChannelMessageId) { thread | messages : DiscordMessageArray ThreadMessageId }
              }
            )
discordDeleteMessageBackend userId channelId threadRoute guild =
    case SeqDict.get channelId guild.channels of
        Just channel ->
            case discordDeleteMessageBackendHelper userId threadRoute channel of
                Ok channel2 ->
                    Ok ( { guild | channels = SeqDict.insert channelId channel2 guild.channels }, channel2 )

                _ ->
                    Err ()

        Nothing ->
            Err ()


deleteMessageBackendHelper :
    userId
    -> ThreadRouteWithMessage
    ->
        { a
            | messages : IdArray ChannelMessageId (Message ChannelMessageId userId channelId)
            , threads : SeqDict (Id ChannelMessageId) { thread | messages : IdArray ThreadMessageId (Message ThreadMessageId userId channelId) }
        }
    ->
        Result
            ()
            { a
                | messages : IdArray ChannelMessageId (Message ChannelMessageId userId channelId)
                , threads : SeqDict (Id ChannelMessageId) { thread | messages : IdArray ThreadMessageId (Message ThreadMessageId userId channelId) }
            }
deleteMessageBackendHelper userId threadRoute channel =
    case threadRoute of
        ViewThreadWithMessage threadId messageId ->
            case SeqDict.get threadId channel.threads of
                Just thread ->
                    case deleteMessageBackendHelperNoThread userId messageId thread of
                        Ok thread2 ->
                            { channel
                                | threads =
                                    SeqDict.insert
                                        threadId
                                        thread2
                                        channel.threads
                            }
                                |> Ok

                        Err () ->
                            Err ()

                Nothing ->
                    Err ()

        NoThreadWithMessage messageId ->
            deleteMessageBackendHelperNoThread userId messageId channel


discordDeleteMessageBackendHelper :
    Discord.Id Discord.UserId
    -> ThreadRouteWithMessage
    ->
        { a
            | messages : DiscordMessageArray ChannelMessageId
            , threads : SeqDict (Id ChannelMessageId) { thread | messages : DiscordMessageArray ThreadMessageId }
        }
    ->
        Result
            ()
            { a
                | messages : DiscordMessageArray ChannelMessageId
                , threads : SeqDict (Id ChannelMessageId) { thread | messages : DiscordMessageArray ThreadMessageId }
            }
discordDeleteMessageBackendHelper userId threadRoute channel =
    case threadRoute of
        ViewThreadWithMessage threadId messageId ->
            case SeqDict.get threadId channel.threads of
                Just thread ->
                    case discordDeleteMessageBackendHelperNoThread userId messageId thread of
                        Ok thread2 ->
                            { channel
                                | threads =
                                    SeqDict.insert
                                        threadId
                                        thread2
                                        channel.threads
                            }
                                |> Ok

                        Err () ->
                            Err ()

                Nothing ->
                    Err ()

        NoThreadWithMessage messageId ->
            discordDeleteMessageBackendHelperNoThread userId messageId channel


deleteMessageBackendHelperNoThread :
    userId
    -> Id messageId
    -> { b | messages : IdArray messageId (Message messageId userId channelId) }
    -> Result () { b | messages : IdArray messageId (Message messageId userId channelId) }
deleteMessageBackendHelperNoThread userId messageId channel =
    case IdArray.get messageId channel.messages of
        Just message ->
            case message of
                UserTextMessage message2 ->
                    if message2.createdBy == userId then
                        { channel | messages = IdArray.set messageId (DeletedMessage message2.createdAt) channel.messages }
                            |> Ok

                    else
                        Err ()

                EncryptedUserTextMessage message2 ->
                    if message2.createdBy == userId then
                        { channel | messages = IdArray.set messageId (DeletedMessage message2.createdAt) channel.messages }
                            |> Ok

                    else
                        Err ()

                UserJoinedMessage _ _ _ _ ->
                    Err ()

                DeletedMessage _ ->
                    Err ()

                CallStarted callStarted ->
                    if canDeleteCallMessage userId callStarted then
                        { channel | messages = IdArray.set messageId (DeletedMessage callStarted.startedAt) channel.messages }
                            |> Ok

                    else
                        Err ()

                GameStarted _ ->
                    Err ()

        Nothing ->
            Err ()


discordDeleteMessageBackendHelperNoThread :
    Discord.Id Discord.UserId
    -> Id messageId
    -> { b | messages : DiscordMessageArray messageId }
    -> Result () { b | messages : DiscordMessageArray messageId }
discordDeleteMessageBackendHelperNoThread userId messageId channel =
    case DiscordMessageArray.get messageId channel.messages of
        Just message ->
            case message of
                UserTextMessage message2 ->
                    if message2.createdBy == userId then
                        { channel | messages = DiscordMessageArray.set messageId (DeletedMessage message2.createdAt) channel.messages }
                            |> Ok

                    else
                        Err ()

                EncryptedUserTextMessage message2 ->
                    if message2.createdBy == userId then
                        { channel | messages = DiscordMessageArray.set messageId (DeletedMessage message2.createdAt) channel.messages }
                            |> Ok

                    else
                        Err ()

                UserJoinedMessage _ _ _ _ ->
                    Err ()

                DeletedMessage _ ->
                    Err ()

                CallStarted callStarted ->
                    if canDeleteCallMessage userId callStarted then
                        { channel | messages = DiscordMessageArray.set messageId (DeletedMessage callStarted.startedAt) channel.messages }
                            |> Ok

                    else
                        Err ()

                GameStarted _ ->
                    Err ()

        Nothing ->
            Err ()


{-| Anyone who was in a call can delete its card once it's over. Its recording's files are
left on the server with nothing pointing at them.
-}
canDeleteCallMessage : userId -> CallStartedData userId -> Bool
canDeleteCallMessage userId callStarted =
    callStarted.endedAt /= Nothing && (callStarted.startedBy == userId || SeqSet.member userId callStarted.joinedBy)


deleteMessageFrontend :
    channelId
    -> ThreadRouteWithMessage
    ->
        { a
            | channels :
                SeqDict
                    channelId
                    { c
                        | messages : MessageArray ChannelMessageId userId channelId
                        , threads : SeqDict (Id ChannelMessageId) (FrontendGenericThread userId channelId)
                    }
        }
    ->
        { a
            | channels :
                SeqDict
                    channelId
                    { c
                        | messages : MessageArray ChannelMessageId userId channelId
                        , threads : SeqDict (Id ChannelMessageId) (FrontendGenericThread userId channelId)
                    }
        }
deleteMessageFrontend channelId threadRoute guild =
    case SeqDict.get channelId guild.channels of
        Just channel ->
            { guild
                | channels =
                    SeqDict.insert
                        channelId
                        (deleteMessageFrontendHelper threadRoute channel)
                        guild.channels
            }

        Nothing ->
            guild


deleteMessageFrontendHelper :
    ThreadRouteWithMessage
    ->
        { a
            | messages : MessageArray ChannelMessageId userId channelId
            , threads : SeqDict (Id ChannelMessageId) (FrontendGenericThread userId channelId)
        }
    ->
        { a
            | messages : MessageArray ChannelMessageId userId channelId
            , threads : SeqDict (Id ChannelMessageId) (FrontendGenericThread userId channelId)
        }
deleteMessageFrontendHelper threadRoute channel =
    case threadRoute of
        ViewThreadWithMessage threadId messageId ->
            case SeqDict.get threadId channel.threads of
                Just thread ->
                    case MessageArray.get messageId thread.messages of
                        Just message ->
                            case message of
                                UserTextMessage message2 ->
                                    { channel
                                        | threads =
                                            SeqDict.insert
                                                threadId
                                                { thread
                                                    | messages =
                                                        MessageArray.set
                                                            messageId
                                                            (DeletedMessage message2.createdAt)
                                                            thread.messages
                                                }
                                                channel.threads
                                    }

                                EncryptedUserTextMessage message2 ->
                                    { channel
                                        | threads =
                                            SeqDict.insert
                                                threadId
                                                { thread
                                                    | messages =
                                                        MessageArray.set
                                                            messageId
                                                            (DeletedMessage message2.createdAt)
                                                            thread.messages
                                                }
                                                channel.threads
                                    }

                                UserJoinedMessage _ _ _ _ ->
                                    channel

                                DeletedMessage _ ->
                                    channel

                                CallStarted _ ->
                                    channel

                                GameStarted _ ->
                                    channel

                        _ ->
                            channel

                Nothing ->
                    channel

        NoThreadWithMessage messageId ->
            deleteMessageFrontendNoThread messageId channel


{-| Deleting a post in a guild forum deletes the post's title along with everything written
in it. Deleting the message a thread in a normal channel hangs off of leaves the thread
alone instead, which is why this isn't the same as deleting the title on its own.
-}
deleteForumPostFrontend :
    channelId
    -> Id ChannelMessageId
    ->
        { a
            | channels :
                SeqDict
                    channelId
                    { c
                        | messages : MessageArray ChannelMessageId userId channelId
                        , threads : SeqDict (Id ChannelMessageId) (FrontendGenericThread userId channelId)
                    }
        }
    ->
        { a
            | channels :
                SeqDict
                    channelId
                    { c
                        | messages : MessageArray ChannelMessageId userId channelId
                        , threads : SeqDict (Id ChannelMessageId) (FrontendGenericThread userId channelId)
                    }
        }
deleteForumPostFrontend channelId messageId guild =
    case SeqDict.get channelId guild.channels of
        Just channel ->
            let
                channel2 :
                    { c
                        | messages : MessageArray ChannelMessageId userId channelId
                        , threads : SeqDict (Id ChannelMessageId) (FrontendGenericThread userId channelId)
                    }
                channel2 =
                    deleteMessageFrontendNoThread messageId channel
            in
            { guild
                | channels =
                    SeqDict.insert
                        channelId
                        { channel2 | threads = SeqDict.remove messageId channel2.threads }
                        guild.channels
            }

        Nothing ->
            guild


deleteMessageFrontendNoThread :
    Id messageId
    -> { a | messages : MessageArray messageId userId channelId }
    -> { a | messages : MessageArray messageId userId channelId }
deleteMessageFrontendNoThread messageId channel =
    case MessageArray.get messageId channel.messages of
        Just message ->
            case message of
                UserTextMessage message2 ->
                    { channel
                        | messages = MessageArray.set messageId (DeletedMessage message2.createdAt) channel.messages
                    }

                EncryptedUserTextMessage message2 ->
                    { channel
                        | messages = MessageArray.set messageId (DeletedMessage message2.createdAt) channel.messages
                    }

                UserJoinedMessage _ _ _ _ ->
                    channel

                DeletedMessage _ ->
                    channel

                CallStarted callStarted ->
                    { channel
                        | messages = MessageArray.set messageId (DeletedMessage callStarted.startedAt) channel.messages
                    }

                GameStarted _ ->
                    channel

        _ ->
            channel


getGuildAndChannel : Viewing_ChannelId -> LocalState -> Maybe ( FrontendGuild, FrontendChannel )
getGuildAndChannel { guildId, channelId } local =
    case SeqDict.get guildId local.guilds of
        Just guild ->
            case SeqDict.get channelId guild.channels of
                Just channel ->
                    Just ( guild, channel )

                Nothing ->
                    Nothing

        Nothing ->
            Nothing


getDiscordGuildAndChannel :
    Discord.Id Discord.GuildId
    -> Discord.Id Discord.ChannelId
    ->
        { a
            | discordGuilds :
                SeqDict
                    (Discord.Id Discord.GuildId)
                    { b | channels : SeqDict (Discord.Id Discord.ChannelId) channel }
        }
    -> Maybe ( { b | channels : SeqDict (Discord.Id Discord.ChannelId) channel }, channel )
getDiscordGuildAndChannel guildId channelId local =
    case SeqDict.get guildId local.discordGuilds of
        Just guild ->
            case SeqDict.get channelId guild.channels of
                Just channel ->
                    Just ( guild, channel )

                Nothing ->
                    Nothing

        Nothing ->
            Nothing


slackGuildOrDmIdToMessage :
    SlackGuildOrDmId
    -> ThreadRouteWithMessage
    -> LocalState
    -> Maybe (UserTextMessageDataNoReply (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId))
slackGuildOrDmIdToMessage guildOrDmId threadRoute local =
    let
        helper : { a | messages : MessageArray messageId (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId) } -> Id messageId -> Maybe (UserTextMessageDataNoReply (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId))
        helper thread messageId =
            case MessageArray.get messageId thread.messages of
                Just (UserTextMessage data) ->
                    { createdAt = data.createdAt
                    , createdBy = data.createdBy
                    , content = data.content
                    , reactions = data.reactions
                    , editedAt = data.editedAt
                    }
                        |> Just

                Just (EncryptedUserTextMessage _) ->
                    Nothing

                Just (UserJoinedMessage _ _ _ _) ->
                    Nothing

                Just (DeletedMessage _) ->
                    Nothing

                Just (CallStarted _) ->
                    Nothing

                Just (GameStarted _) ->
                    Nothing

                Nothing ->
                    Nothing

        conversationHelper :
            { a
                | messages : MessageArray ChannelMessageId (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId)
                , threads : SeqDict (Id ChannelMessageId) SlackFrontendThread
            }
            -> Maybe (UserTextMessageDataNoReply (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId))
        conversationHelper conversation =
            case threadRoute of
                ViewThreadWithMessage threadId messageId ->
                    SeqDict.get threadId conversation.threads |> Maybe.andThen (\thread -> helper thread messageId)

                NoThreadWithMessage messageId ->
                    helper conversation messageId
    in
    case guildOrDmId of
        SlackGuildOrDmId_Workspace { teamId, channelId } ->
            getSlackWorkspaceAndChannel teamId channelId local |> Maybe.andThen (\( _, channel ) -> conversationHelper channel)

        SlackGuildOrDmId_Dm { channelId } ->
            SeqDict.get channelId local.slackDmChannels |> Maybe.andThen conversationHelper


getSlackWorkspaceAndChannel :
    Slack.Id Slack.TeamId
    -> Slack.Id Slack.ChannelId
    ->
        { a
            | slackWorkspaces :
                SeqDict
                    (Slack.Id Slack.TeamId)
                    { b | channels : SeqDict (Slack.Id Slack.ChannelId) channel }
        }
    -> Maybe ( { b | channels : SeqDict (Slack.Id Slack.ChannelId) channel }, channel )
getSlackWorkspaceAndChannel teamId channelId local =
    case SeqDict.get teamId local.slackWorkspaces of
        Just workspace ->
            case SeqDict.get channelId workspace.channels of
                Just channel ->
                    Just ( workspace, channel )

                Nothing ->
                    Nothing

        Nothing ->
            Nothing


{-| True when the reader had seen every message in a conversation and the one that just
arrived is the only one they haven't. `Nothing` means they have never opened it, so the
message sitting at index 0 is the only unseen one.
-}
onlyNewMessageIsUnread : Maybe (Id messageId) -> Id messageId -> Bool
onlyNewMessageIsUnread maybeLastViewed newMessageId =
    Id.toInt (Maybe.withDefault (Id.fromInt -1) maybeLastViewed) + 1 == Id.toInt newMessageId


{-| A message arriving in a conversation someone is looking at shouldn't leave them with
something unread, so their last viewed message moves onto it. Someone who was behind keeps
where they were, which is what stops a message they marked as unread from quietly being
marked as read again.
-}
incrementLastViewedMessageBackend : AnyGuildOrDmId -> ThreadRouteWithMessage -> BackendUser -> BackendUser
incrementLastViewedMessageBackend guildOrDmId threadRoute user =
    if hasCaughtUp guildOrDmId threadRoute user then
        User.setLastViewedMessage guildOrDmId threadRoute user

    else
        user


{-| The same as `incrementLastViewedMessageBackend`, plus the unread divider of the
conversation on screen, which moves onto the new message so that nothing appears unread
while the reader is still sitting in it.
-}
incrementLastViewedMessageFrontend :
    AnyGuildOrDmId
    -> ThreadRouteWithMessage
    -> ( UserSession.Viewing, FrontendCurrentUser )
    -> ( UserSession.Viewing, FrontendCurrentUser )
incrementLastViewedMessageFrontend guildOrDmId threadRoute ( viewing, user ) =
    if hasCaughtUp guildOrDmId threadRoute user then
        ( case threadRoute of
            NoThreadWithMessage messageId ->
                UserSession.setPreviouslyLastViewedChannelMessage messageId viewing

            ViewThreadWithMessage _ messageId ->
                UserSession.setPreviouslyLastViewedThreadMessage messageId viewing
        , User.setLastViewedMessage guildOrDmId threadRoute user
        )

    else
        ( viewing, user )


{-| A message the user made themselves is read the moment it exists, whether that's a
message they wrote or the card left behind by a call or a game they started. The unread
divider follows it down only when they had nothing unread above it, so that making one
doesn't quietly clear a divider they still have messages to read under.
-}
ownMessageIsReadFrontend :
    AnyGuildOrDmId
    -> ThreadRouteWithMessage
    -> ( UserSession.Viewing, FrontendCurrentUser )
    -> ( UserSession.Viewing, FrontendCurrentUser )
ownMessageIsReadFrontend guildOrDmId threadRoute ( viewing, user ) =
    ( if hasCaughtUp guildOrDmId threadRoute user then
        case threadRoute of
            NoThreadWithMessage messageId ->
                UserSession.setPreviouslyLastViewedChannelMessage messageId viewing

            ViewThreadWithMessage _ messageId ->
                UserSession.setPreviouslyLastViewedThreadMessage messageId viewing

      else
        viewing
    , User.setLastViewedMessage guildOrDmId threadRoute user
    )


hasCaughtUp :
    AnyGuildOrDmId
    -> ThreadRouteWithMessage
    ->
        { a
            | lastViewedMessage : SeqDict AnyGuildOrDmId (Id ChannelMessageId)
            , lastViewedThreadMessage : SeqDict ( AnyGuildOrDmId, Id ChannelMessageId ) (Id ThreadMessageId)
        }
    -> Bool
hasCaughtUp guildOrDmId threadRoute user =
    case threadRoute of
        NoThreadWithMessage messageId ->
            onlyNewMessageIsUnread (SeqDict.get guildOrDmId user.lastViewedMessage) messageId

        ViewThreadWithMessage threadId messageId ->
            onlyNewMessageIsUnread
                (SeqDict.get ( guildOrDmId, threadId ) user.lastViewedThreadMessage)
                messageId


addEmbedBackend :
    Id messageId
    -> ( Url, Result e EmbedData )
    -> { a | messages : IdArray messageId (Message messageId userId channelId) }
    -> { a | messages : IdArray messageId (Message messageId userId channelId) }
addEmbedBackend messageId embed channel =
    { channel | messages = DmChannel.updateArray messageId (Message.addEmbed embed) channel.messages }


discordAddEmbedBackend :
    Id messageId
    -> ( Url, Result e EmbedData )
    -> { a | messages : DiscordMessageArray messageId }
    -> { a | messages : DiscordMessageArray messageId }
discordAddEmbedBackend messageId embed channel =
    { channel | messages = DiscordMessageArray.update messageId (Message.addEmbed embed) channel.messages }


addEmbedFrontend :
    Id messageId
    -> ( Url, Result e EmbedData )
    -> { a | messages : MessageArray messageId userId channelId }
    -> { a | messages : MessageArray messageId userId channelId }
addEmbedFrontend messageId embed channel =
    { channel
        | messages =
            MessageArray.updateIfExists messageId
                (Message.addEmbed embed)
                channel.messages
    }


usersMentionedOrRepliedToBackend :
    ThreadRouteWithMaybeMessage
    -> Nonempty (RichText userId channelId)
    -> List userId
    ->
        { a
            | threads : SeqDict (Id ChannelMessageId) { b | messages : IdArray ThreadMessageId (Message ThreadMessageId userId channelId) }
            , messages : IdArray ChannelMessageId (Message ChannelMessageId userId channelId)
        }
    -> SeqSet userId
usersMentionedOrRepliedToBackend threadRouteWithRepliedTo content members channel =
    let
        userIds : SeqSet userId
        userIds =
            (case threadRouteWithRepliedTo of
                ViewThreadWithMaybeMessage threadId maybeRepliedTo ->
                    (case SeqDict.get threadId channel.threads of
                        Just thread ->
                            repliedToUserId maybeRepliedTo thread |> Maybe.Extra.toList

                        Nothing ->
                            []
                    )
                        ++ (case IdArray.get threadId channel.messages of
                                Just (UserTextMessage data) ->
                                    [ data.createdBy ]

                                Just (EncryptedUserTextMessage data) ->
                                    [ data.createdBy ]

                                Just (UserJoinedMessage _ userJoined _ _) ->
                                    [ userJoined ]

                                Just (DeletedMessage _) ->
                                    []

                                Just (CallStarted { startedBy }) ->
                                    [ startedBy ]

                                Just (GameStarted { startedBy }) ->
                                    [ startedBy ]

                                Nothing ->
                                    []
                           )

                NoThreadWithMaybeMessage maybeRepliedTo ->
                    repliedToUserId maybeRepliedTo channel |> Maybe.Extra.toList
            )
                |> List.foldl SeqSet.insert (RichText.mentionsUser content)
    in
    List.foldl
        (\userId validUserIds ->
            if SeqSet.member userId userIds then
                SeqSet.insert userId validUserIds

            else
                validUserIds
        )
        SeqSet.empty
        members


discordUsersMentionedOrRepliedToBackend :
    ThreadRouteWithMaybeMessage
    -> Nonempty (RichText (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId))
    -> List (Discord.Id Discord.UserId)
    ->
        { a
            | threads : SeqDict (Id ChannelMessageId) { b | messages : DiscordMessageArray ThreadMessageId }
            , messages : DiscordMessageArray ChannelMessageId
        }
    -> SeqSet (Discord.Id Discord.UserId)
discordUsersMentionedOrRepliedToBackend threadRouteWithRepliedTo content members channel =
    let
        userIds : SeqSet (Discord.Id Discord.UserId)
        userIds =
            (case threadRouteWithRepliedTo of
                ViewThreadWithMaybeMessage threadId maybeRepliedTo ->
                    (case SeqDict.get threadId channel.threads of
                        Just thread ->
                            discordRepliedToUserId maybeRepliedTo thread |> Maybe.Extra.toList

                        Nothing ->
                            []
                    )
                        ++ (case DiscordMessageArray.get threadId channel.messages of
                                Just (UserTextMessage data) ->
                                    [ data.createdBy ]

                                Just (EncryptedUserTextMessage data) ->
                                    [ data.createdBy ]

                                Just (UserJoinedMessage _ userJoined _ _) ->
                                    [ userJoined ]

                                Just (DeletedMessage _) ->
                                    []

                                Just (CallStarted { startedBy }) ->
                                    [ startedBy ]

                                Just (GameStarted { startedBy }) ->
                                    [ startedBy ]

                                Nothing ->
                                    []
                           )

                NoThreadWithMaybeMessage maybeRepliedTo ->
                    discordRepliedToUserId maybeRepliedTo channel |> Maybe.Extra.toList
            )
                |> List.foldl SeqSet.insert (RichText.mentionsUser content)
    in
    List.foldl
        (\userId validUserIds ->
            if SeqSet.member userId userIds then
                SeqSet.insert userId validUserIds

            else
                validUserIds
        )
        SeqSet.empty
        members


usersMentionedOrRepliedToFrontend :
    ThreadRouteWithMaybeMessage
    -> Nonempty (RichText userId channelId)
    ->
        { a
            | messages : MessageArray ChannelMessageId userId channelId
            , threads : SeqDict (Id ChannelMessageId) (FrontendGenericThread userId channelId)
        }
    -> SeqSet userId
usersMentionedOrRepliedToFrontend threadRouteWithRepliedTo content channel =
    (case threadRouteWithRepliedTo of
        ViewThreadWithMaybeMessage threadId maybeRepliedTo ->
            (case SeqDict.get threadId channel.threads of
                Just thread ->
                    repliedToUserIdFrontend maybeRepliedTo thread |> Maybe.Extra.toList

                Nothing ->
                    []
            )
                ++ (case MessageArray.get threadId channel.messages of
                        Just message ->
                            case message of
                                UserTextMessage data ->
                                    [ data.createdBy ]

                                EncryptedUserTextMessage data ->
                                    [ data.createdBy ]

                                UserJoinedMessage _ userJoined _ _ ->
                                    [ userJoined ]

                                DeletedMessage _ ->
                                    []

                                CallStarted { startedBy } ->
                                    [ startedBy ]

                                GameStarted { startedBy } ->
                                    [ startedBy ]

                        _ ->
                            []
                   )

        NoThreadWithMaybeMessage maybeRepliedTo ->
            repliedToUserIdFrontend maybeRepliedTo channel |> Maybe.Extra.toList
    )
        |> List.foldl SeqSet.insert (RichText.mentionsUser content)


repliedToUserId : Maybe (Id messageId) -> { a | messages : IdArray messageId (Message messageId userId channelId) } -> Maybe userId
repliedToUserId maybeRepliedTo channel =
    case maybeRepliedTo of
        Just repliedTo ->
            case IdArray.get repliedTo channel.messages of
                Just message ->
                    case message of
                        UserTextMessage repliedToData ->
                            Just repliedToData.createdBy

                        EncryptedUserTextMessage repliedToData ->
                            Just repliedToData.createdBy

                        UserJoinedMessage _ joinedUser _ _ ->
                            Just joinedUser

                        DeletedMessage _ ->
                            Nothing

                        CallStarted { startedBy } ->
                            Just startedBy

                        GameStarted { startedBy } ->
                            Just startedBy

                Nothing ->
                    Nothing

        Nothing ->
            Nothing


discordRepliedToUserId : Maybe (Id messageId) -> { a | messages : DiscordMessageArray messageId } -> Maybe (Discord.Id Discord.UserId)
discordRepliedToUserId maybeRepliedTo channel =
    case maybeRepliedTo of
        Just repliedTo ->
            case DiscordMessageArray.get repliedTo channel.messages of
                Just message ->
                    case message of
                        UserTextMessage repliedToData ->
                            Just repliedToData.createdBy

                        EncryptedUserTextMessage repliedToData ->
                            Just repliedToData.createdBy

                        UserJoinedMessage _ joinedUser _ _ ->
                            Just joinedUser

                        DeletedMessage _ ->
                            Nothing

                        CallStarted { startedBy } ->
                            Just startedBy

                        GameStarted { startedBy } ->
                            Just startedBy

                Nothing ->
                    Nothing

        Nothing ->
            Nothing


repliedToUserIdFrontend : Maybe (Id messageId) -> { a | messages : MessageArray messageId userId channelId } -> Maybe userId
repliedToUserIdFrontend maybeRepliedTo channel =
    case maybeRepliedTo of
        Just repliedTo ->
            case MessageArray.get repliedTo channel.messages of
                Just message ->
                    case message of
                        UserTextMessage repliedToData ->
                            Just repliedToData.createdBy

                        EncryptedUserTextMessage repliedToData ->
                            Just repliedToData.createdBy

                        UserJoinedMessage _ joinedUser _ _ ->
                            Just joinedUser

                        DeletedMessage _ ->
                            Nothing

                        CallStarted { startedBy } ->
                            Just startedBy

                        GameStarted { startedBy } ->
                            Just startedBy

                _ ->
                    Nothing

        Nothing ->
            Nothing


{-| False if Discord's spam bot heuristics is likely to get triggered by sending a message
-}
canSendDiscordMessage : LocalState -> DiscordGuildOrDmId -> Result String ()
canSendDiscordMessage local guildOrDmId =
    case guildOrDmId of
        DiscordGuildOrDmId_Guild _ ->
            Ok ()

        DiscordGuildOrDmId_Dm data ->
            case LinkedAndOtherDiscordUsers.getLinkedUser data.currentUserId local.localUser.discordUsers of
                Just linkedUser ->
                    if linkedUser.needsAuthAgain then
                        Err "Please link your Discord account again"

                    else
                        case SeqDict.get data.channelId local.discordDmChannels of
                            Just channel ->
                                if sentEnoughDiscordDmMessages data.currentUserId channel then
                                    Ok ()

                                else
                                    Err notEnoughDiscordMessagesError

                            Nothing ->
                                Err "Channel not found"

                Nothing ->
                    Err "This Discord user isn't linked to your account"


{-| Discord's spam bot heuristics are likely to trigger if we send messages on behalf of a
linked account in a DM channel it has barely used, so we require a few messages to have
been sent with Discord itself first.
-}
sentEnoughDiscordDmMessages :
    Discord.Id Discord.UserId
    -> { a | members : NonemptyDict (Discord.Id Discord.UserId) { messagesSent : Int } }
    -> Bool
sentEnoughDiscordDmMessages currentUserId channel =
    case NonemptyDict.get currentUserId channel.members of
        Just member ->
            member.messagesSent >= 4

        Nothing ->
            False


{-| Where the last viewed message of a channel sat before the user opened it. Entering a
channel marks it as read, so this is what keeps its unread messages visible while the user is
still looking at them.

A channel with no entry has never been opened, so the reader has seen nothing in it and the
divider belongs above everything rather than nowhere.

-}
previouslyLastViewedMessage : AnyGuildOrDmId -> LocalState -> PreviouslyLastViewedMessage ChannelMessageId
previouslyLastViewedMessage guildOrDmId local =
    SeqDict.get guildOrDmId local.localUser.user.lastViewedMessage
        |> Maybe.withDefault (Id.fromInt -1)
        |> PreviouslyLastViewedMessage


previouslyLastViewedThreadMessage :
    AnyGuildOrDmId
    -> Id ChannelMessageId
    -> LocalState
    -> PreviouslyLastViewedMessage ThreadMessageId
previouslyLastViewedThreadMessage guildOrDmId threadId local =
    SeqDict.get ( guildOrDmId, threadId ) local.localUser.user.lastViewedThreadMessage
        |> Maybe.withDefault (Id.fromInt -1)
        |> PreviouslyLastViewedMessage


routeToViewing : Bool -> Route -> LocalState -> SetViewing
routeToViewing isMobile route local =
    case route of
        HomePageRoute _ ->
            -- The home page shows the unread overview when no DM is selected
            ViewOverview EmptyPlaceholder

        AdminRoute _ ->
            StopViewingChannel

        NewGuildRoute ->
            StopViewingChannel

        GuildRoute guildId channelRoute channelsVisible _ ->
            -- Only mobile puts the channel list over the conversation, so only mobile can
            -- leave the reader looking at something other than the channel the route names
            if SeqDict.member guildId local.guilds && not (isMobile && channelsVisible == ChannelsVisibleOnMobile) then
                case channelRoute of
                    ChannelRoute channelId threadRoute tab ->
                        let
                            id =
                                { guildId = guildId, channelId = channelId }
                        in
                        case threadRoute of
                            NoThreadWithFriends _ _ ->
                                ViewChannel
                                    { id = id
                                    , channelHeaderTab = tab
                                    , previouslyLastViewedMessage =
                                        previouslyLastViewedMessage (GuildOrDmId (GuildOrDmId_Guild id)) local
                                    }
                                    EmptyPlaceholder

                            ViewThreadWithFriends threadId _ _ ->
                                ViewChannelThread
                                    { id = { guildId = guildId, channelId = channelId, threadId = threadId }
                                    , previouslyLastViewedMessage =
                                        previouslyLastViewedThreadMessage
                                            (GuildOrDmId (GuildOrDmId_Guild id))
                                            threadId
                                            local
                                    }
                                    EmptyPlaceholder

                    NewChannelRoute ->
                        StopViewingChannel

                    GuildSettingsRoute ->
                        StopViewingChannel

                    JoinRoute _ ->
                        StopViewingChannel

            else
                StopViewingChannel

        DiscordGuildRoute { currentDiscordUserId, guildId, channelRoute, channelsVisible } ->
            if SeqDict.member guildId local.discordGuilds && not (isMobile && channelsVisible == ChannelsVisibleOnMobile) then
                case channelRoute of
                    DiscordChannel_ChannelRoute channelId threadRoute _ ->
                        let
                            id : Viewing_DiscordChannelId
                            id =
                                { guildId = guildId
                                , channelId = channelId
                                , currentUserId = currentDiscordUserId
                                }
                        in
                        case threadRoute of
                            NoThreadWithFriends _ _ ->
                                ViewDiscordChannel
                                    { id = id
                                    , previouslyLastViewedMessage =
                                        previouslyLastViewedMessage
                                            (DiscordGuildOrDmId (DiscordGuildOrDmId_Guild id))
                                            local
                                    }
                                    EmptyPlaceholder

                            ViewThreadWithFriends threadId _ _ ->
                                ViewDiscordChannelThread
                                    { id =
                                        { guildId = guildId
                                        , channelId = channelId
                                        , currentUserId = currentDiscordUserId
                                        , threadId = threadId
                                        }
                                    , previouslyLastViewedMessage =
                                        previouslyLastViewedThreadMessage
                                            (DiscordGuildOrDmId (DiscordGuildOrDmId_Guild id))
                                            threadId
                                            local
                                    }
                                    EmptyPlaceholder

                    DiscordChannel_NewChannelRoute ->
                        StopViewingChannel

                    DiscordChannel_GuildSettingsRoute ->
                        StopViewingChannel

            else
                StopViewingChannel

        DmRoute { channelId, threadRoute, tab, channelsVisible } ->
            case DmChannelId.otherUserId local.localUser.session.userId channelId of
                Just otherUserId ->
                    -- We don't check `SeqDict.members otherUserId local.dmChannels` since it might not have any messages in it yet but still be valid
                    if isMobile && channelsVisible == ChannelsVisibleOnMobile then
                        StopViewingChannel

                    else
                        let
                            id =
                                { otherUserId = otherUserId }
                        in
                        case threadRoute of
                            NoThreadWithFriends _ _ ->
                                ViewDm
                                    { id = id
                                    , channelHeaderTab = tab
                                    , previouslyLastViewedMessage =
                                        previouslyLastViewedMessage (GuildOrDmId (GuildOrDmId_Dm id)) local
                                    }
                                    EmptyPlaceholder

                            ViewThreadWithFriends threadId _ _ ->
                                ViewDmThread
                                    { id = { otherUserId = otherUserId, threadId = threadId }
                                    , previouslyLastViewedMessage =
                                        previouslyLastViewedThreadMessage
                                            (GuildOrDmId (GuildOrDmId_Dm id))
                                            threadId
                                            local
                                    }
                                    EmptyPlaceholder

                Nothing ->
                    StopViewingChannel

        DiscordDmRoute data ->
            if SeqDict.member data.channelId local.discordDmChannels && not (isMobile && data.channelsVisible == ChannelsVisibleOnMobile) then
                ViewDiscordDm
                    { id = { currentUserId = data.currentDiscordUserId, channelId = data.channelId }
                    , previouslyLastViewedMessage =
                        previouslyLastViewedMessage
                            (DiscordGuildOrDmId
                                (DiscordGuildOrDmId_Dm
                                    { currentUserId = data.currentDiscordUserId, channelId = data.channelId }
                                )
                            )
                            local
                    }
                    EmptyPlaceholder

            else
                StopViewingChannel

        AiChatRoute ->
            StopViewingChannel

        TextEditorRoute ->
            StopViewingChannel

        PrivacyRoute ->
            StopViewingChannel

        LinkDiscord _ ->
            StopViewingChannel

        PublicGoMatchRoute _ ->
            StopViewingChannel

        SlackWorkspaceRoute data ->
            case data.channelRoute of
                SlackChannel_ChannelRoute channelId threadRoute _ ->
                    let
                        id : Viewing_SlackChannelId
                        id =
                            { currentUserId = data.currentSlackUserId, teamId = data.teamId, channelId = channelId }
                    in
                    case getSlackWorkspaceAndChannel data.teamId channelId local of
                        Just _ ->
                            if isMobile && data.channelsVisible == ChannelsVisibleOnMobile then
                                StopViewingChannel

                            else
                                case threadRoute of
                                    NoThreadWithMaybeMessage _ ->
                                        ViewSlackChannel
                                            { id = id
                                            , previouslyLastViewedMessage =
                                                previouslyLastViewedMessage (SlackGuildOrDmId (SlackGuildOrDmId_Workspace id)) local
                                            }
                                            EmptyPlaceholder

                                    ViewThreadWithMaybeMessage threadId _ ->
                                        ViewSlackChannelThread
                                            { id = id
                                            , threadId = threadId
                                            , previouslyLastViewedMessage =
                                                previouslyLastViewedThreadMessage (SlackGuildOrDmId (SlackGuildOrDmId_Workspace id)) threadId local
                                            }
                                            EmptyPlaceholder

                        Nothing ->
                            StopViewingChannel

                SlackChannel_WorkspaceSettingsRoute ->
                    StopViewingChannel

        SlackDmRoute data ->
            let
                id : Viewing_SlackDmId
                id =
                    { currentUserId = data.currentSlackUserId, channelId = data.channelId }
            in
            if SeqDict.member data.channelId local.slackDmChannels && not (isMobile && data.channelsVisible == ChannelsVisibleOnMobile) then
                case data.threadRoute of
                    NoThreadWithMaybeMessage _ ->
                        ViewSlackDm
                            { id = id
                            , previouslyLastViewedMessage =
                                previouslyLastViewedMessage (SlackGuildOrDmId (SlackGuildOrDmId_Dm id)) local
                            }
                            EmptyPlaceholder

                    ViewThreadWithMaybeMessage threadId _ ->
                        ViewSlackDmThread
                            { id = id
                            , threadId = threadId
                            , previouslyLastViewedMessage =
                                previouslyLastViewedThreadMessage (SlackGuildOrDmId (SlackGuildOrDmId_Dm id)) threadId local
                            }
                            EmptyPlaceholder

            else
                StopViewingChannel


guildOrDmIdToMessage :
    GuildOrDmId
    -> ThreadRouteWithMessage
    -> LocalState
    -> Maybe ( UserTextMessageDataNoReply (Id UserId) (Id ChannelId), ThreadRouteWithRepliedTo )
guildOrDmIdToMessage guildOrDmId threadRoute local =
    let
        helper :
            { a | messages : MessageArray ChannelMessageId (Id UserId) (Id ChannelId), threads : SeqDict (Id ChannelMessageId) FrontendThread }
            -> Maybe ( UserTextMessageDataNoReply (Id UserId) (Id ChannelId), ThreadRouteWithRepliedTo )
        helper channel =
            case threadRoute of
                ViewThreadWithMessage threadId messageId ->
                    case
                        SeqDict.get threadId channel.threads
                            |> Maybe.withDefault Thread.frontendInit
                            |> .messages
                            |> MessageArray.get messageId
                    of
                        Just message ->
                            case message of
                                UserTextMessage data ->
                                    ( { createdAt = data.createdAt
                                      , createdBy = data.createdBy
                                      , content = data.content
                                      , reactions = data.reactions
                                      , editedAt = data.editedAt
                                      }
                                    , ViewThreadWithRepliedTo threadId (Message.replyToMaybe data.repliedTo)
                                    )
                                        |> Just

                                EncryptedUserTextMessage data ->
                                    case SeqDict.get (Encryption.hash data.content) local.localUser.decryptedMessages of
                                        Just (Ok content) ->
                                            ( { createdAt = data.createdAt
                                              , createdBy = data.createdBy
                                              , content = content
                                              , reactions = data.reactions
                                              , editedAt = data.editedAt
                                              }
                                            , ViewThreadWithRepliedTo threadId (Message.replyToMaybe data.repliedTo)
                                            )
                                                |> Just

                                        _ ->
                                            Nothing

                                UserJoinedMessage _ _ _ _ ->
                                    Nothing

                                DeletedMessage _ ->
                                    Nothing

                                CallStarted _ ->
                                    Nothing

                                GameStarted _ ->
                                    Nothing

                        Nothing ->
                            Nothing

                NoThreadWithMessage messageId ->
                    case MessageArray.get messageId channel.messages of
                        Just message ->
                            case message of
                                UserTextMessage data ->
                                    ( { createdAt = data.createdAt
                                      , createdBy = data.createdBy
                                      , content = data.content
                                      , reactions = data.reactions
                                      , editedAt = data.editedAt
                                      }
                                    , NoThreadWithRepliedTo data.repliedTo
                                    )
                                        |> Just

                                EncryptedUserTextMessage data ->
                                    case SeqDict.get (Encryption.hash data.content) local.localUser.decryptedMessages of
                                        Just (Ok content) ->
                                            ( { createdAt = data.createdAt
                                              , createdBy = data.createdBy
                                              , content = content
                                              , reactions = data.reactions
                                              , editedAt = data.editedAt
                                              }
                                            , NoThreadWithRepliedTo data.repliedTo
                                            )
                                                |> Just

                                        _ ->
                                            Nothing

                                UserJoinedMessage _ _ _ _ ->
                                    Nothing

                                DeletedMessage _ ->
                                    Nothing

                                CallStarted _ ->
                                    Nothing

                                GameStarted _ ->
                                    Nothing

                        Nothing ->
                            Nothing
    in
    case guildOrDmId of
        GuildOrDmId_Guild id ->
            case getGuildAndChannel id local of
                Just ( _, channel ) ->
                    helper channel

                Nothing ->
                    Nothing

        GuildOrDmId_Dm { otherUserId } ->
            case SeqDict.get otherUserId local.dmChannels of
                Just dmChannel ->
                    helper dmChannel

                Nothing ->
                    Nothing


discordGuildOrDmIdToMessage :
    DiscordGuildOrDmId
    -> ThreadRouteWithMessage
    -> LocalState
    -> Maybe ( UserTextMessageDataNoReply (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId), ThreadRouteWithMaybeMessage )
discordGuildOrDmIdToMessage guildOrDmId threadRoute local =
    let
        helper messageId channel =
            case MessageArray.get messageId channel.messages of
                Just message ->
                    case message of
                        UserTextMessage data ->
                            ( { createdAt = data.createdAt
                              , createdBy = data.createdBy
                              , content = data.content
                              , reactions = data.reactions
                              , editedAt = data.editedAt
                              }
                            , NoThreadWithMaybeMessage (Message.replyToMaybe data.repliedTo)
                            )
                                |> Just

                        EncryptedUserTextMessage _ ->
                            Nothing

                        UserJoinedMessage _ _ _ _ ->
                            Nothing

                        DeletedMessage _ ->
                            Nothing

                        CallStarted _ ->
                            Nothing

                        GameStarted _ ->
                            Nothing

                Nothing ->
                    Nothing
    in
    case guildOrDmId of
        DiscordGuildOrDmId_Guild id ->
            case getDiscordGuildAndChannel id.guildId id.channelId local of
                Just ( _, channel ) ->
                    case threadRoute of
                        ViewThreadWithMessage threadId messageId ->
                            case
                                SeqDict.get threadId channel.threads
                                    |> Maybe.withDefault Thread.discordFrontendInit
                                    |> .messages
                                    |> MessageArray.get messageId
                            of
                                Just message ->
                                    case message of
                                        UserTextMessage data ->
                                            ( { createdAt = data.createdAt
                                              , createdBy = data.createdBy
                                              , content = data.content
                                              , reactions = data.reactions
                                              , editedAt = data.editedAt
                                              }
                                            , ViewThreadWithMaybeMessage threadId (Message.replyToMaybe data.repliedTo)
                                            )
                                                |> Just

                                        EncryptedUserTextMessage _ ->
                                            Nothing

                                        UserJoinedMessage _ _ _ _ ->
                                            Nothing

                                        DeletedMessage _ ->
                                            Nothing

                                        CallStarted _ ->
                                            Nothing

                                        GameStarted _ ->
                                            Nothing

                                Nothing ->
                                    Nothing

                        NoThreadWithMessage messageId ->
                            helper messageId channel

                Nothing ->
                    Nothing

        DiscordGuildOrDmId_Dm data ->
            case ( SeqDict.get data.channelId local.discordDmChannels, threadRoute ) of
                ( Just channel, NoThreadWithMessage messageId ) ->
                    helper messageId channel

                _ ->
                    Nothing


{-| The most recently sent messages in a channel or thread, oldest first.
`count` is how many of the newest message indices to look at. Messages within
that range which aren't loaded are left out.
-}
guildOrDmIdToLatestMessages :
    Int
    -> ( GuildOrDmId, ThreadRoute )
    -> LocalState
    -> Maybe (List ( Int, MessageNoReply (Id UserId) (Id ChannelId) ))
guildOrDmIdToLatestMessages count ( guildOrDmId, threadRoute ) local =
    let
        helper channel =
            case threadRoute of
                ViewThread threadMessageIndex ->
                    SeqDict.get threadMessageIndex channel.threads
                        |> Maybe.withDefault Thread.frontendInit
                        |> latestMessagesHelper count
                        |> Just

                NoThread ->
                    latestMessagesHelper count channel |> Just
    in
    case guildOrDmId of
        GuildOrDmId_Guild id ->
            case getGuildAndChannel id local of
                Just ( _, channel ) ->
                    helper channel

                Nothing ->
                    Nothing

        GuildOrDmId_Dm { otherUserId } ->
            case SeqDict.get otherUserId local.dmChannels of
                Just dmChannel ->
                    helper dmChannel

                Nothing ->
                    Nothing


latestMessagesHelper :
    Int
    -> { a | messages : MessageArray messageId userId channelId }
    -> List ( Int, MessageNoReply userId channelId )
latestMessagesHelper count channel =
    let
        messageCount : Int
        messageCount =
            MessageArray.length channel.messages
    in
    MessageArray.slice
        (messageCount - count |> max 0 |> Id.fromInt)
        (Id.fromInt messageCount)
        channel.messages
        |> MessageArray.toList
        |> List.map (\( messageId, message ) -> ( Id.toInt messageId, toMessageNoReply message ))


toMessageNoReply : Message messageId userId channelId -> MessageNoReply userId channelId
toMessageNoReply message =
    case message of
        UserTextMessage data ->
            { createdAt = data.createdAt
            , createdBy = data.createdBy
            , content = data.content
            , reactions = data.reactions
            , editedAt = data.editedAt
            }
                |> UserTextMessage_NoReply

        EncryptedUserTextMessage data ->
            { content = data.content
            , createdAt = data.createdAt
            , createdBy = data.createdBy
            , reactions = data.reactions
            , editedAt = data.editedAt
            }
                |> EncryptedUserTextMessage_NoReply

        UserJoinedMessage time userId reactions _ ->
            UserJoinedMessage_NoReply time userId reactions

        DeletedMessage time ->
            DeletedMessage_NoReply time

        CallStarted { startedAt, startedBy, reactions } ->
            CallStarted_NoReply startedAt startedBy reactions

        GameStarted { startedAt, reactions } ->
            GoMatchStarted_NoReply startedAt reactions


discordGuildOrDmIdToLatestMessages :
    Int
    -> DiscordGuildOrDmId
    -> ThreadRoute
    -> LocalState
    -> Maybe (List ( Int, MessageNoReply (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId) ))
discordGuildOrDmIdToLatestMessages count guildOrDmId threadRoute local =
    let
        helper2 :
            { a | messages : MessageArray messageId userId channelId }
            -> Maybe (List ( Int, MessageNoReply userId channelId ))
        helper2 channel =
            latestMessagesHelper count channel |> Just
    in
    case guildOrDmId of
        DiscordGuildOrDmId_Guild id ->
            case getDiscordGuildAndChannel id.guildId id.channelId local of
                Just ( _, channel ) ->
                    case threadRoute of
                        ViewThread threadMessageIndex ->
                            case SeqDict.get threadMessageIndex channel.threads of
                                Just thread ->
                                    helper2 thread

                                Nothing ->
                                    Nothing

                        NoThread ->
                            helper2 channel

                Nothing ->
                    Nothing

        DiscordGuildOrDmId_Dm id ->
            case SeqDict.get id.channelId local.discordDmChannels of
                Just dmChannel ->
                    helper2 dmChannel

                Nothing ->
                    Nothing


slackGuildOrDmIdToLatestMessages :
    Int
    -> SlackGuildOrDmId
    -> ThreadRoute
    -> LocalState
    -> Maybe (List ( Int, MessageNoReply (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId) ))
slackGuildOrDmIdToLatestMessages count guildOrDmId threadRoute local =
    let
        helper :
            { a
                | messages : MessageArray ChannelMessageId (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId)
                , threads : SeqDict (Id ChannelMessageId) SlackFrontendThread
            }
            -> Maybe (List ( Int, MessageNoReply (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId) ))
        helper conversation =
            case threadRoute of
                ViewThread threadMessageIndex ->
                    SeqDict.get threadMessageIndex conversation.threads |> Maybe.map (latestMessagesHelper count)

                NoThread ->
                    latestMessagesHelper count conversation |> Just
    in
    case guildOrDmId of
        SlackGuildOrDmId_Workspace { teamId, channelId } ->
            getSlackWorkspaceAndChannel teamId channelId local |> Maybe.andThen (\( _, channel ) -> helper channel)

        SlackGuildOrDmId_Dm { channelId } ->
            SeqDict.get channelId local.slackDmChannels |> Maybe.andThen helper


guildOrDmIdToMessagesCount : AnyGuildOrDmId -> ThreadRoute -> LocalState -> Maybe Int
guildOrDmIdToMessagesCount guildOrDmId threadRoute local =
    case guildOrDmId of
        GuildOrDmId (GuildOrDmId_Guild id) ->
            case getGuildAndChannel id local of
                Just ( _, channel ) ->
                    case threadRoute of
                        ViewThread threadMessageIndex ->
                            SeqDict.get threadMessageIndex channel.threads
                                |> Maybe.withDefault Thread.frontendInit
                                |> .messages
                                |> MessageArray.length
                                |> Just

                        NoThread ->
                            Just (MessageArray.length channel.messages)

                Nothing ->
                    Nothing

        GuildOrDmId (GuildOrDmId_Dm { otherUserId }) ->
            case SeqDict.get otherUserId local.dmChannels of
                Just dmChannel ->
                    case threadRoute of
                        ViewThread threadMessageIndex ->
                            SeqDict.get threadMessageIndex dmChannel.threads
                                |> Maybe.withDefault Thread.frontendInit
                                |> .messages
                                |> MessageArray.length
                                |> Just

                        NoThread ->
                            Just (MessageArray.length dmChannel.messages)

                Nothing ->
                    Nothing

        DiscordGuildOrDmId (DiscordGuildOrDmId_Guild id) ->
            case getDiscordGuildAndChannel id.guildId id.channelId local of
                Just ( _, channel ) ->
                    case threadRoute of
                        ViewThread threadMessageIndex ->
                            SeqDict.get threadMessageIndex channel.threads
                                |> Maybe.withDefault Thread.discordFrontendInit
                                |> .messages
                                |> MessageArray.length
                                |> Just

                        NoThread ->
                            Just (MessageArray.length channel.messages)

                Nothing ->
                    Nothing

        DiscordGuildOrDmId (DiscordGuildOrDmId_Dm data) ->
            case SeqDict.get data.channelId local.discordDmChannels of
                Just dmChannel ->
                    Just (MessageArray.length dmChannel.messages)

                Nothing ->
                    Nothing

        SlackGuildOrDmId (SlackGuildOrDmId_Workspace id) ->
            case getSlackWorkspaceAndChannel id.teamId id.channelId local of
                Just ( _, channel ) ->
                    Just (MessageArray.length channel.messages)

                Nothing ->
                    Nothing

        SlackGuildOrDmId (SlackGuildOrDmId_Dm data) ->
            case SeqDict.get data.channelId local.slackDmChannels of
                Just dmChannel ->
                    Just (MessageArray.length dmChannel.messages)

                Nothing ->
                    Nothing


discordGuildAvailableStickersAndCustomEmojis : LocalUser -> DiscordFrontendGuild -> ( SeqSet (Id CustomEmojiId), SeqSet (Id StickerId) )
discordGuildAvailableStickersAndCustomEmojis localUser guild =
    ( SeqSet.intersect localUser.user.availableCustomEmojis guild.customEmojis
    , SeqSet.intersect localUser.user.availableStickers guild.stickers
    )


drawingHandleChangeFrontend :
    AnyGuildOrDmId
    -> Drawing.AnchorType
    -> Id UserId
    -> Drawing.LocalChange
    -> LocalState
    -> LocalState
drawingHandleChangeFrontend guildOrDmId anchor changedBy change local =
    case guildOrDmId of
        GuildOrDmId (GuildOrDmId_Guild { guildId, channelId }) ->
            { local
                | guilds =
                    SeqDict.updateIfExists
                        guildId
                        (updateChannel
                            (\channel ->
                                case anchor of
                                    Drawing.MessageAnchor threadRoute anchor2 ->
                                        case threadRoute of
                                            NoThreadWithMessage messageId ->
                                                drawingHandleChangeNoThreadFrontend changedBy anchor2 change messageId channel

                                            ViewThreadWithMessage threadId messageId ->
                                                { channel
                                                    | threads =
                                                        SeqDict.updateIfExists
                                                            threadId
                                                            (drawingHandleChangeNoThreadFrontend changedBy anchor2 change messageId)
                                                            channel.threads
                                                }

                                    Drawing.DateDividerAnchor threadRoute date ->
                                        drawingHandleDateDivider threadRoute date changedBy change channel
                            )
                            channelId
                        )
                        local.guilds
            }

        GuildOrDmId (GuildOrDmId_Dm { otherUserId }) ->
            { local
                | dmChannels =
                    SeqDict.updateIfExists
                        otherUserId
                        (\dmChannel ->
                            case anchor of
                                Drawing.MessageAnchor threadRoute anchor2 ->
                                    drawingHandleChangeHelperFrontend changedBy anchor2 change threadRoute dmChannel

                                Drawing.DateDividerAnchor threadRoute date ->
                                    drawingHandleDateDivider threadRoute date changedBy change dmChannel
                        )
                        local.dmChannels
            }

        DiscordGuildOrDmId (DiscordGuildOrDmId_Guild { currentUserId, guildId, channelId }) ->
            { local
                | discordGuilds =
                    SeqDict.updateIfExists
                        guildId
                        (updateChannel
                            (\channel ->
                                case anchor of
                                    Drawing.MessageAnchor threadRoute anchor2 ->
                                        drawingHandleChangeHelperFrontend currentUserId anchor2 change threadRoute channel

                                    Drawing.DateDividerAnchor threadRoute date ->
                                        drawingHandleDateDivider threadRoute date currentUserId change channel
                            )
                            channelId
                        )
                        local.discordGuilds
            }

        DiscordGuildOrDmId (DiscordGuildOrDmId_Dm data) ->
            { local
                | discordDmChannels =
                    SeqDict.updateIfExists
                        data.channelId
                        (\channel ->
                            case anchor of
                                Drawing.MessageAnchor (NoThreadWithMessage messageId) anchor2 ->
                                    drawingHandleChangeNoThreadFrontend data.currentUserId anchor2 change messageId channel

                                Drawing.DateDividerAnchor NoThread date ->
                                    { channel
                                        | dateDividerDrawings =
                                            SeqDictHelper.updateOrInsert
                                                date
                                                (\maybe ->
                                                    Maybe.withDefault Drawing.emptyDrawing maybe
                                                        |> Drawing.handleLocalChange data.currentUserId change
                                                )
                                                channel.dateDividerDrawings
                                    }

                                _ ->
                                    channel
                        )
                        local.discordDmChannels
            }

        SlackGuildOrDmId _ ->
            local


drawingHandleDateDivider :
    ThreadRoute
    -> Date
    -> userId
    -> Drawing.LocalChange
    ->
        { a
            | dateDividerDrawings : SeqDict Date (Drawing userId)
            , threads : SeqDict (Id ChannelMessageId) { d | dateDividerDrawings : SeqDict Date (Drawing userId) }
        }
    ->
        { a
            | dateDividerDrawings : SeqDict Date (Drawing userId)
            , threads : SeqDict (Id ChannelMessageId) { d | dateDividerDrawings : SeqDict Date (Drawing userId) }
        }
drawingHandleDateDivider threadRoute date changedBy change channel =
    case threadRoute of
        NoThread ->
            { channel
                | dateDividerDrawings =
                    SeqDictHelper.updateOrInsert
                        date
                        (\maybe ->
                            Maybe.withDefault Drawing.emptyDrawing maybe
                                |> Drawing.handleLocalChange changedBy change
                        )
                        channel.dateDividerDrawings
            }

        ViewThread threadId ->
            { channel
                | threads =
                    SeqDict.updateIfExists
                        threadId
                        (\thread ->
                            { thread
                                | dateDividerDrawings =
                                    SeqDictHelper.updateOrInsert
                                        date
                                        (\maybe ->
                                            Maybe.withDefault Drawing.emptyDrawing maybe
                                                |> Drawing.handleLocalChange changedBy change
                                        )
                                        thread.dateDividerDrawings
                            }
                        )
                        channel.threads
            }


drawingHandleChangeHelperFrontend :
    userId
    -> Drawing.MessageAnchor
    -> Drawing.LocalChange
    -> ThreadRouteWithMessage
    -> { b | messages : MessageArray ChannelMessageId userId channelId, threads : SeqDict (Id ChannelMessageId) (FrontendGenericThread userId channelId) }
    -> { b | messages : MessageArray ChannelMessageId userId channelId, threads : SeqDict (Id ChannelMessageId) (FrontendGenericThread userId channelId) }
drawingHandleChangeHelperFrontend changeBy anchor change threadRoute channel =
    case threadRoute of
        NoThreadWithMessage messageId ->
            drawingHandleChangeNoThreadFrontend changeBy anchor change messageId channel

        ViewThreadWithMessage threadId messageId ->
            { channel
                | threads =
                    SeqDict.updateIfExists
                        threadId
                        (drawingHandleChangeNoThreadFrontend changeBy anchor change messageId)
                        channel.threads
            }


drawingHandleChangeNoThreadFrontend :
    userId
    -> Drawing.MessageAnchor
    -> Drawing.LocalChange
    -> Id messageId
    -> { b | messages : MessageArray messageId userId channelId }
    -> { b | messages : MessageArray messageId userId channelId }
drawingHandleChangeNoThreadFrontend changedBy anchor change messageId channel =
    { channel
        | messages =
            MessageArray.updateIfExists
                messageId
                (Message.handleDrawingChange changedBy anchor change)
                channel.messages
    }


drawingHandleChangeHelperBackend :
    userId
    -> Drawing.LocalChange
    -> ThreadRouteWithMessage
    -> Drawing.MessageAnchor
    ->
        { b
            | messages : IdArray ChannelMessageId (Message ChannelMessageId userId channelId)
            , threads : SeqDict (Id ChannelMessageId) { c | messages : IdArray ThreadMessageId (Message ThreadMessageId userId channelId) }
        }
    ->
        { b
            | messages : IdArray ChannelMessageId (Message ChannelMessageId userId channelId)
            , threads : SeqDict (Id ChannelMessageId) { c | messages : IdArray ThreadMessageId (Message ThreadMessageId userId channelId) }
        }
drawingHandleChangeHelperBackend changeBy change threadRoute anchor channel =
    case threadRoute of
        NoThreadWithMessage messageId ->
            drawingHandleChangeNoThreadBackend changeBy anchor change messageId channel

        ViewThreadWithMessage threadId messageId ->
            { channel
                | threads =
                    SeqDict.updateIfExists
                        threadId
                        (drawingHandleChangeNoThreadBackend changeBy anchor change messageId)
                        channel.threads
            }


discordDrawingHandleChangeHelperBackend :
    Discord.Id Discord.UserId
    -> Drawing.LocalChange
    -> ThreadRouteWithMessage
    -> Drawing.MessageAnchor
    ->
        { b
            | messages : DiscordMessageArray ChannelMessageId
            , threads : SeqDict (Id ChannelMessageId) { c | messages : DiscordMessageArray ThreadMessageId }
        }
    ->
        { b
            | messages : DiscordMessageArray ChannelMessageId
            , threads : SeqDict (Id ChannelMessageId) { c | messages : DiscordMessageArray ThreadMessageId }
        }
discordDrawingHandleChangeHelperBackend changeBy change threadRoute anchor channel =
    case threadRoute of
        NoThreadWithMessage messageId ->
            discordDrawingHandleChangeNoThreadBackend changeBy anchor change messageId channel

        ViewThreadWithMessage threadId messageId ->
            { channel
                | threads =
                    SeqDict.updateIfExists
                        threadId
                        (discordDrawingHandleChangeNoThreadBackend changeBy anchor change messageId)
                        channel.threads
            }


drawingHandleChangeNoThreadBackend :
    userId
    -> Drawing.MessageAnchor
    -> Drawing.LocalChange
    -> Id messageId
    -> { b | messages : IdArray messageId (Message messageId userId channelId) }
    -> { b | messages : IdArray messageId (Message messageId userId channelId) }
drawingHandleChangeNoThreadBackend changedBy anchor change messageId channel =
    { channel
        | messages = DmChannel.updateArray messageId (Message.handleDrawingChange changedBy anchor change) channel.messages
    }


discordDrawingHandleChangeNoThreadBackend :
    Discord.Id Discord.UserId
    -> Drawing.MessageAnchor
    -> Drawing.LocalChange
    -> Id messageId
    -> { b | messages : DiscordMessageArray messageId }
    -> { b | messages : DiscordMessageArray messageId }
discordDrawingHandleChangeNoThreadBackend changedBy anchor change messageId channel =
    { channel
        | messages = DiscordMessageArray.update messageId (Message.handleDrawingChange changedBy anchor change) channel.messages
    }


arrayFindIndexRight : (a -> Bool) -> IdArray k a -> Maybe ( Int, a )
arrayFindIndexRight selectFunc array =
    arrayFindIndexRightHelper (IdArray.length array - 1) selectFunc array


arrayFindIndexRightHelper : Int -> (a -> Bool) -> IdArray k a -> Maybe ( Int, a )
arrayFindIndexRightHelper index selectFunc array =
    case IdArray.get (Id.fromInt index) array of
        Just value ->
            if selectFunc value then
                Just ( index, value )

            else
                arrayFindIndexRightHelper (index - 1) selectFunc array

        Nothing ->
            Nothing


markCallMessageAsEndedBackend :
    Time.Posix
    -> { a | messages : IdArray messageId (Message messageId userId channelId) }
    -> { a | messages : IdArray messageId (Message messageId userId channelId) }
markCallMessageAsEndedBackend time channel =
    let
        lastCallIndex : Maybe ( Int, Message messageId userId channelId )
        lastCallIndex =
            arrayFindIndexRight
                (\message ->
                    case message of
                        CallStarted _ ->
                            True

                        _ ->
                            False
                )
                channel.messages
    in
    case lastCallIndex of
        Just ( lastCallIndex2, message ) ->
            case message of
                CallStarted callStarted ->
                    case callStarted.endedAt of
                        Nothing ->
                            { channel
                                | messages =
                                    IdArray.set (Id.fromInt lastCallIndex2) (CallStarted { callStarted | endedAt = Just time }) channel.messages
                            }

                        Just _ ->
                            channel

                _ ->
                    channel

        Nothing ->
            channel


{-| Puts a new recording on the call that's going on. Gives back the call message's id,
unless there's no call going on or it already has a recording.
-}
startCallRecordingBackend :
    Time.Posix
    -> NonemptySet userId
    -> { a | messages : IdArray messageId (Message messageId userId channelId) }
    -> Maybe ( Id messageId, { a | messages : IdArray messageId (Message messageId userId channelId) } )
startCallRecordingBackend startedAt participants channel =
    case
        arrayFindIndexRight
            (\message ->
                case message of
                    CallStarted _ ->
                        True

                    _ ->
                        False
            )
            channel.messages
    of
        Just ( callIndex, CallStarted callStarted ) ->
            case ( callStarted.endedAt, callStarted.recordings ) of
                ( Nothing, Nothing ) ->
                    Just
                        ( Id.fromInt callIndex
                        , { channel
                            | messages =
                                IdArray.set
                                    (Id.fromInt callIndex)
                                    (CallStarted
                                        { callStarted
                                            | recordings =
                                                Just
                                                    { startedAt = startedAt
                                                    , participants = participants
                                                    , files = []
                                                    , finishedUploading = SeqSet.empty
                                                    , zip = Nothing
                                                    }
                                        }
                                    )
                                    channel.messages
                          }
                        )

                ( Nothing, Just _ ) ->
                    Nothing

                ( Just _, Nothing ) ->
                    Nothing

                ( Just _, Just _ ) ->
                    Nothing

        _ ->
            Nothing


startCallRecordingFrontend :
    Id messageId
    -> Time.Posix
    -> NonemptySet userId
    -> { a | messages : MessageArray messageId userId channelId }
    -> { a | messages : MessageArray messageId userId channelId }
startCallRecordingFrontend messageId startedAt participants channel =
    { channel
        | messages =
            MessageArray.updateIfExists
                messageId
                (\message ->
                    case message of
                        CallStarted callStarted ->
                            CallStarted
                                { callStarted
                                    | recordings =
                                        Just
                                            { startedAt = startedAt
                                            , participants = participants
                                            , files = []
                                            , finishedUploading = SeqSet.empty
                                            , zip = Nothing
                                            }
                                }

                        _ ->
                            message
                )
                channel.messages
    }


{-| Gives back the call message's id, unless there's no such recording or this doesn't
change how much of the file has been uploaded.
-}
callRecordingUploadProgressBackend :
    Time.Posix
    -> CallRecordingFile userId
    -> { a | messages : IdArray messageId (Message messageId userId channelId) }
    -> Maybe ( Id messageId, { a | messages : IdArray messageId (Message messageId userId channelId) } )
callRecordingUploadProgressBackend recordingStartedAt file channel =
    case
        arrayFindIndexRight
            (\message ->
                case message of
                    CallStarted callStarted ->
                        isCallWithRecording recordingStartedAt callStarted

                    _ ->
                        False
            )
            channel.messages
    of
        Just ( callIndex, CallStarted callStarted ) ->
            case callStarted.recordings of
                Just recording ->
                    let
                        files : List (CallRecordingFile userId)
                        files =
                            addRecordingFileProgress file recording.files
                    in
                    if files == recording.files then
                        Nothing

                    else
                        Just
                            ( Id.fromInt callIndex
                            , { channel
                                | messages =
                                    IdArray.set
                                        (Id.fromInt callIndex)
                                        (CallStarted { callStarted | recordings = Just { recording | files = files } })
                                        channel.messages
                              }
                            )

                Nothing ->
                    Nothing

        _ ->
            Nothing


callRecordingUploadProgressFrontend :
    Id messageId
    -> CallRecordingFile userId
    -> { a | messages : MessageArray messageId userId channelId }
    -> { a | messages : MessageArray messageId userId channelId }
callRecordingUploadProgressFrontend messageId file channel =
    { channel
        | messages =
            MessageArray.updateIfExists
                messageId
                (\message ->
                    case message of
                        CallStarted callStarted ->
                            case callStarted.recordings of
                                Just recording ->
                                    CallStarted
                                        { callStarted
                                            | recordings = Just { recording | files = addRecordingFileProgress file recording.files }
                                        }

                                Nothing ->
                                    message

                        _ ->
                            message
                )
                channel.messages
    }


finishedUploadingCallRecordingBackend :
    Time.Posix
    -> userId
    -> { a | messages : IdArray messageId (Message messageId userId channelId) }
    -> Maybe ( Id messageId, { a | messages : IdArray messageId (Message messageId userId channelId) } )
finishedUploadingCallRecordingBackend recordingStartedAt userId channel =
    case callWithRecordingBackend recordingStartedAt channel of
        Just ( callIndex, callStarted, recording ) ->
            if SeqSet.member userId recording.finishedUploading then
                Nothing

            else
                Just
                    ( Id.fromInt callIndex
                    , { channel
                        | messages =
                            IdArray.set
                                (Id.fromInt callIndex)
                                (CallStarted
                                    { callStarted
                                        | recordings =
                                            Just { recording | finishedUploading = SeqSet.insert userId recording.finishedUploading }
                                    }
                                )
                                channel.messages
                      }
                    )

        Nothing ->
            Nothing


finishedUploadingCallRecordingFrontend :
    Id messageId
    -> userId
    -> { a | messages : MessageArray messageId userId channelId }
    -> { a | messages : MessageArray messageId userId channelId }
finishedUploadingCallRecordingFrontend messageId userId channel =
    { channel
        | messages =
            MessageArray.updateIfExists
                messageId
                (\message ->
                    case message of
                        CallStarted callStarted ->
                            case callStarted.recordings of
                                Just recording ->
                                    CallStarted
                                        { callStarted
                                            | recordings =
                                                Just { recording | finishedUploading = SeqSet.insert userId recording.finishedUploading }
                                        }

                                Nothing ->
                                    message

                        _ ->
                            message
                )
                channel.messages
    }


{-| A zip made from fewer files than the one already there was started before it and
finished after, and is left out.
-}
callRecordingZipBuiltBackend :
    Time.Posix
    -> CallRecordingZip
    -> { a | messages : IdArray messageId (Message messageId userId channelId) }
    -> Maybe ( Id messageId, { a | messages : IdArray messageId (Message messageId userId channelId) } )
callRecordingZipBuiltBackend recordingStartedAt zip channel =
    case callWithRecordingBackend recordingStartedAt channel of
        Just ( callIndex, callStarted, recording ) ->
            let
                isNewer : Bool
                isNewer =
                    case recording.zip of
                        Just existing ->
                            zip.fileCount > existing.fileCount

                        Nothing ->
                            True
            in
            if isNewer then
                Just
                    ( Id.fromInt callIndex
                    , { channel
                        | messages =
                            IdArray.set
                                (Id.fromInt callIndex)
                                (CallStarted { callStarted | recordings = Just { recording | zip = Just zip } })
                                channel.messages
                      }
                    )

            else
                Nothing

        Nothing ->
            Nothing


callRecordingZipBuiltFrontend :
    Id messageId
    -> CallRecordingZip
    -> { a | messages : MessageArray messageId userId channelId }
    -> { a | messages : MessageArray messageId userId channelId }
callRecordingZipBuiltFrontend messageId zip channel =
    { channel
        | messages =
            MessageArray.updateIfExists
                messageId
                (\message ->
                    case message of
                        CallStarted callStarted ->
                            case callStarted.recordings of
                                Just recording ->
                                    CallStarted { callStarted | recordings = Just { recording | zip = Just zip } }

                                Nothing ->
                                    message

                        _ ->
                            message
                )
                channel.messages
    }


callWithRecordingBackend :
    Time.Posix
    -> { a | messages : IdArray messageId (Message messageId userId channelId) }
    -> Maybe ( Int, CallStartedData userId, CallRecording userId )
callWithRecordingBackend recordingStartedAt channel =
    case
        arrayFindIndexRight
            (\message ->
                case message of
                    CallStarted callStarted ->
                        isCallWithRecording recordingStartedAt callStarted

                    _ ->
                        False
            )
            channel.messages
    of
        Just ( callIndex, CallStarted callStarted ) ->
            case callStarted.recordings of
                Just recording ->
                    Just ( callIndex, callStarted, recording )

                Nothing ->
                    Nothing

        _ ->
            Nothing


addRecordingFileProgress : CallRecordingFile userId -> List (CallRecordingFile userId) -> List (CallRecordingFile userId)
addRecordingFileProgress file files =
    if List.any (\existing -> existing.recordedBy == file.recordedBy && existing.name == file.name) files then
        List.map
            (\existing ->
                if existing.recordedBy == file.recordedBy && existing.name == file.name then
                    { existing | uploaded = max file.uploaded existing.uploaded }

                else
                    existing
            )
            files

    else
        files ++ [ file ]


isCallWithRecording : Time.Posix -> CallStartedData userId -> Bool
isCallWithRecording recordingStartedAt callStarted =
    case callStarted.recordings of
        Just recording ->
            recording.startedAt == recordingStartedAt

        Nothing ->
            False


callRecordingBackend : Time.Posix -> { a | messages : IdArray messageId (Message messageId userId channelId) } -> Maybe (CallRecording userId)
callRecordingBackend recordingStartedAt channel =
    case
        arrayFindIndexRight
            (\message ->
                case message of
                    CallStarted callStarted ->
                        isCallWithRecording recordingStartedAt callStarted

                    _ ->
                        False
            )
            channel.messages
    of
        Just ( _, CallStarted callStarted ) ->
            callStarted.recordings

        _ ->
            Nothing


markCallMessageAsEndedFrontend : Time.Posix -> { a | messages : MessageArray messageId userId channelId } -> { a | messages : MessageArray messageId userId channelId }
markCallMessageAsEndedFrontend time channel =
    let
        lastCallIndex : Maybe ( Id messageId, Message messageId userId channelId )
        lastCallIndex =
            MessageArray.findRight
                (\message ->
                    case message of
                        CallStarted _ ->
                            True

                        _ ->
                            False
                )
                channel.messages
    in
    case lastCallIndex of
        Just ( lastCallIndex2, message ) ->
            case message of
                CallStarted callStarted ->
                    case callStarted.endedAt of
                        Nothing ->
                            { channel
                                | messages =
                                    MessageArray.set lastCallIndex2 (CallStarted { callStarted | endedAt = Just time }) channel.messages
                            }

                        Just _ ->
                            channel

                _ ->
                    channel

        Nothing ->
            channel


{-| A recording lasts until its call ends, so joining a call that has one is joining the
recording, and agreeing to it.
-}
joinedCallRecording : userId -> Maybe (CallRecording userId) -> Maybe (CallRecording userId)
joinedCallRecording userId maybeRecording =
    case maybeRecording of
        Just recording ->
            Just
                { recording
                    | participants = NonemptySet.insert userId recording.participants
                    , finishedUploading = SeqSet.remove userId recording.finishedUploading
                }

        Nothing ->
            Nothing


joinedCallMessageBackend :
    userId
    -> { a | messages : IdArray messageId (Message messageId userId channelId) }
    -> { a | messages : IdArray messageId (Message messageId userId channelId) }
joinedCallMessageBackend userId channel =
    case
        arrayFindIndexRight
            (\message ->
                case message of
                    CallStarted _ ->
                        True

                    _ ->
                        False
            )
            channel.messages
    of
        Just ( lastCallIndex, CallStarted callStarted ) ->
            case callStarted.endedAt of
                Nothing ->
                    { channel
                        | messages =
                            IdArray.set
                                (Id.fromInt lastCallIndex)
                                (CallStarted
                                    { callStarted
                                        | joinedBy = joinedCallBy userId callStarted
                                        , recordings = joinedCallRecording userId callStarted.recordings
                                    }
                                )
                                channel.messages
                    }

                Just _ ->
                    channel

        _ ->
            channel


joinedCallBy : userId -> CallStartedData userId -> SeqSet userId
joinedCallBy userId callStarted =
    if callStarted.startedBy == userId then
        callStarted.joinedBy

    else
        SeqSet.insert userId callStarted.joinedBy


joinedCallMessageFrontend : userId -> { a | messages : MessageArray messageId userId channelId } -> { a | messages : MessageArray messageId userId channelId }
joinedCallMessageFrontend userId channel =
    case
        MessageArray.findRight
            (\message ->
                case message of
                    CallStarted _ ->
                        True

                    _ ->
                        False
            )
            channel.messages
    of
        Just ( lastCallIndex, CallStarted callStarted ) ->
            case callStarted.endedAt of
                Nothing ->
                    { channel
                        | messages =
                            MessageArray.set
                                lastCallIndex
                                (CallStarted
                                    { callStarted
                                        | joinedBy = joinedCallBy userId callStarted
                                        , recordings = joinedCallRecording userId callStarted.recordings
                                    }
                                )
                                channel.messages
                    }

                Just _ ->
                    channel

        _ ->
            channel
