module Evergreen.V428.LocalState exposing (..)

import Array
import Date
import Effect.Http
import Effect.Lamdera
import Effect.Time
import Effect.Websocket
import Evergreen.V428.BackendMsgLog
import Evergreen.V428.Call
import Evergreen.V428.ChannelDescription
import Evergreen.V428.ChannelName
import Evergreen.V428.Discord
import Evergreen.V428.DiscordUserData
import Evergreen.V428.DmChannel
import Evergreen.V428.DmChannelId
import Evergreen.V428.Drawing
import Evergreen.V428.FileStatus
import Evergreen.V428.Game
import Evergreen.V428.GuildName
import Evergreen.V428.Id
import Evergreen.V428.IdArray
import Evergreen.V428.Log
import Evergreen.V428.MembersAndOwner
import Evergreen.V428.Message
import Evergreen.V428.MessageArray
import Evergreen.V428.NonemptyDict
import Evergreen.V428.NonemptySet
import Evergreen.V428.OneToOne
import Evergreen.V428.Pagination
import Evergreen.V428.PeerToPeer
import Evergreen.V428.Postmark
import Evergreen.V428.SecretId
import Evergreen.V428.SessionIdHash
import Evergreen.V428.Slack
import Evergreen.V428.TextEditor
import Evergreen.V428.Thread
import Evergreen.V428.ToBackendLog
import Evergreen.V428.User
import Evergreen.V428.UserSession
import Evergreen.V428.VisibleMessages
import SeqDict
import SeqSet


type PrivateVapidKey
    = PrivateVapidKey String


type LoadingDiscordChannelStep messages
    = LoadingDiscordChannelMessages
    | LoadingDiscordChannelMessagesFailed Evergreen.V428.Discord.HttpError
    | LoadingDiscordChannelAttachments Effect.Time.Posix messages


type LoadingDiscordChannel messages
    = LoadingDiscordDmChannel Effect.Time.Posix (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) (LoadingDiscordChannelStep messages)
    | LoadingDiscordGuildChannel Effect.Time.Posix (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) (LoadingDiscordChannelStep messages)


type alias LogWithTime =
    { time : Effect.Time.Posix
    , log : Evergreen.V428.Log.Log
    }


type LastRequest
    = NoRequestsMade
    | LastRequest Effect.Time.Posix


type CallStatus
    = NotInCall
    | ConnectedToCall Evergreen.V428.Call.CallId


type alias ConnectionData =
    { lastRequest : LastRequest
    , call : CallStatus
    , remoteCallData : Evergreen.V428.Call.RemoteCallData
    , currentlyViewing : Evergreen.V428.UserSession.Viewing
    , peerToPeerFiles : SeqDict.SeqDict Evergreen.V428.FileStatus.PeerToPeerId Evergreen.V428.PeerToPeer.SharedFile
    }


type BackupContents
    = FullBackup
    | SubsetBackup


type alias LastBackup =
    { createdAt : Effect.Time.Posix
    , contents : BackupContents
    }


type WordSpellingGameStatus
    = WordSpellingGameStatus_NotLoaded
    | WordSpellingGameStatus_Loading
    | WordSpellingGameStatus_Error Effect.Http.Error
    | WordSpellingGameStatus_Loaded


type alias Archived =
    { archivedAt : Effect.Time.Posix
    , archivedBy : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
    }


type alias FrontendChannel =
    { createdAt : Effect.Time.Posix
    , createdBy : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
    , name : Evergreen.V428.ChannelName.ChannelName
    , description : Evergreen.V428.ChannelDescription.ChannelDescription
    , messages : Evergreen.V428.MessageArray.MessageArray Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId)
    , visibleMessages : Evergreen.V428.VisibleMessages.VisibleMessages Evergreen.V428.Id.ChannelMessageId
    , isArchived : Maybe Archived
    , threads : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.Thread.FrontendThread
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V428.Drawing.Drawing (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId))
    , games : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.Game.MatchData
    }


type alias GuildMember =
    { joinedAt : Effect.Time.Posix
    , lastPostedAt : Maybe Effect.Time.Posix
    }


type alias FrontendGuild =
    { createdAt : Effect.Time.Posix
    , createdBy : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
    , name : Evergreen.V428.GuildName.GuildName
    , icon : Maybe Evergreen.V428.FileStatus.FileHash
    , channels : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId) FrontendChannel
    , membersAndOwner : Evergreen.V428.MembersAndOwner.MembersAndOwner (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) GuildMember
    , invites :
        SeqDict.SeqDict
            (Evergreen.V428.SecretId.SecretId Evergreen.V428.Id.InviteLinkId)
            { createdAt : Effect.Time.Posix
            , createdBy : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
            }
    , lastTypedAt : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Thread.LastTypedAt (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId))
    }


type alias DiscordFrontendChannel =
    { name : Evergreen.V428.ChannelName.ChannelName
    , description : Evergreen.V428.ChannelDescription.ChannelDescription
    , isForum : Bool
    , messages : Evergreen.V428.MessageArray.MessageArray Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId)
    , visibleMessages : Evergreen.V428.VisibleMessages.VisibleMessages Evergreen.V428.Id.ChannelMessageId
    , threads : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.Thread.DiscordFrontendThread
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V428.Drawing.Drawing (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId))
    , permissionOverwrites : List Evergreen.V428.Discord.Overwrite
    , position : Int
    , parentId : Maybe (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId)
    }


type alias DiscordCategory =
    { name : Evergreen.V428.ChannelName.ChannelName
    , position : Int
    }


type alias DiscordRole =
    { name : String
    , description : Maybe String
    , permissions : Evergreen.V428.Discord.Permissions
    }


type alias DiscordFrontendGuild =
    { name : Evergreen.V428.GuildName.GuildName
    , icon : Maybe Evergreen.V428.FileStatus.FileHash
    , channels : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) DiscordFrontendChannel
    , categories : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) DiscordCategory
    , membersAndOwner :
        Evergreen.V428.MembersAndOwner.MembersAndOwner
            (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
            { joinedAt : Maybe Effect.Time.Posix
            , roles : SeqSet.SeqSet (Evergreen.V428.Discord.Id Evergreen.V428.Discord.RoleId)
            }
    , stickers : SeqSet.SeqSet (Evergreen.V428.Id.Id Evergreen.V428.Id.StickerId)
    , customEmojis : SeqSet.SeqSet (Evergreen.V428.Id.Id Evergreen.V428.Id.CustomEmojiId)
    , roles : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.RoleId) DiscordRole
    , lastTypedAt : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Thread.LastTypedAt (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId))
    }


type alias SlackFrontendChannel =
    { name : Evergreen.V428.ChannelName.ChannelName
    , isPrivate : Bool
    , messages : Evergreen.V428.MessageArray.MessageArray Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId)
    , visibleMessages : Evergreen.V428.VisibleMessages.VisibleMessages Evergreen.V428.Id.ChannelMessageId
    , threads : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.Thread.SlackFrontendThread
    }


type alias SlackFrontendWorkspace =
    { name : String
    , icon : Maybe Evergreen.V428.FileStatus.FileHash
    , channels : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId) SlackFrontendChannel
    , customEmojis : SeqSet.SeqSet (Evergreen.V428.Id.Id Evergreen.V428.Id.CustomEmojiId)
    }


type alias SlackFrontendDmChannel =
    { teamId : Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId
    , members : Evergreen.V428.NonemptySet.NonemptySet (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId)
    , messages : Evergreen.V428.MessageArray.MessageArray Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId)
    , visibleMessages : Evergreen.V428.VisibleMessages.VisibleMessages Evergreen.V428.Id.ChannelMessageId
    , threads : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.Thread.SlackFrontendThread
    }


type alias AdminData_GuildChannel =
    { name : Evergreen.V428.ChannelName.ChannelName
    , messageCount : Int
    }


type alias AdminData_Guild =
    { name : Evergreen.V428.GuildName.GuildName
    , channels : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId) AdminData_GuildChannel
    , memberCount : Int
    , owner : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
    }


type alias AdminData_DeletedGuild =
    { name : Evergreen.V428.GuildName.GuildName
    , owner : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
    , memberCount : Int
    , deletedAt : Effect.Time.Posix
    }


type alias AdminData_DmChannel =
    { messageCount : Int
    , threadCount : Int
    }


type alias AdminData_DiscordChannel =
    { name : Evergreen.V428.ChannelName.ChannelName
    , messageCount : Int
    , threadCount : Int
    , threadMessageCount : Int
    , firstMessage : Maybe (Evergreen.V428.Message.Message Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId))
    , permissionOverwrites : List Evergreen.V428.Discord.Overwrite
    }


type alias AdminData_DiscordGuild =
    { name : Evergreen.V428.GuildName.GuildName
    , channels : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) AdminData_DiscordChannel
    , membersAndOwner :
        Evergreen.V428.MembersAndOwner.MembersAndOwner
            (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
            { joinedAt : Maybe Effect.Time.Posix
            , roles : SeqSet.SeqSet (Evergreen.V428.Discord.Id Evergreen.V428.Discord.RoleId)
            }
    , roles : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.RoleId) DiscordRole
    }


type alias AdminData_DiscordDmChannel =
    { members :
        Evergreen.V428.NonemptyDict.NonemptyDict
            (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
            { messagesSent : Int
            }
    , messageCount : Int
    , firstMessage : Maybe (Evergreen.V428.Message.Message Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId))
    }


type alias DiscordGatewayStatus =
    { websocketIsOpen : Bool
    , failedReconnectAttempts : Int
    }


type DiscordUserData_ForAdmin
    = BasicData_ForAdmin
        { user : Evergreen.V428.Discord.PartialUser
        , icon : Maybe Evergreen.V428.FileStatus.FileHash
        }
    | FullData_ForAdmin
        { user : Evergreen.V428.Discord.User
        , linkedTo : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
        , icon : Maybe Evergreen.V428.FileStatus.FileHash
        , linkedAt : Effect.Time.Posix
        , isLoadingData : Evergreen.V428.DiscordUserData.DiscordUserLoadingData
        , gateway : DiscordGatewayStatus
        }
    | NeedsAuthAgain_ForAdmin
        { user : Evergreen.V428.Discord.User
        , linkedTo : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
        , icon : Maybe Evergreen.V428.FileStatus.FileHash
        , linkedAt : Effect.Time.Posix
        }


type alias AdminData_SlackWorkspace =
    { name : String
    , domain : String
    , channels :
        SeqDict.SeqDict
            (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId)
            { name : Evergreen.V428.ChannelName.ChannelName
            , isPrivate : Bool
            , linkedMembers : SeqSet.SeqSet (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId)
            , messageCount : Int
            , firstMessage : Maybe (Evergreen.V428.Message.Message Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId))
            }
    , linkedUsers :
        SeqDict.SeqDict
            (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId)
            { name : String
            , linkedTo : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
            }
    , userCount : Int
    }


type alias AdminData_SlackDmChannel =
    { teamId : Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId
    , members :
        List
            { id : Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId
            , name : String
            }
    , messageCount : Int
    , firstMessage : Maybe (Evergreen.V428.Message.Message Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId))
    }


type WebsocketClosedEvent
    = WebsocketClosed_CloseAndReopenForUser (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) Effect.Time.Posix
    | WebsocketClosed_UnlinkDiscordUser (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) Effect.Time.Posix
    | WebsocketClosed_ClosedByBackendForUser (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) Effect.Time.Posix
    | WebsocketClosed_ListenCloseEvent (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) Effect.Websocket.CloseEventCode String Effect.Time.Posix


type JoinGuildError
    = AlreadyJoined
    | InviteIsInvalid
    | YouAreBanned


type AdminDataStatus a
    = AdminDataNotLoaded
    | AdminDataLoading
    | AdminDataLoaded a


type ServerSecretStatus
    = NotBeingRegenerated (Maybe Effect.Time.Posix)
    | BeingRegenerated
    | RegenerationFailed Effect.Http.Error


type DeleteOrphanedFilesStatus
    = NotDeletingOrphanedFiles
    | DeletingOrphanedFiles
    | DeletingOrphanedFilesFailed Effect.Http.Error


type alias AdminData =
    { users : AdminDataStatus (Evergreen.V428.NonemptyDict.NonemptyDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.User.BackendUser)
    , emailNotificationsEnabled : Bool
    , twoFactorAuthentication : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Effect.Time.Posix
    , privateVapidKey : PrivateVapidKey
    , openRouterKey : Maybe String
    , notifyAdminsToken : Maybe String
    , notifyAdminsBotUserId : Maybe (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    , postmarkKey : Evergreen.V428.Postmark.ApiKey
    , dmChannels : AdminDataStatus (SeqDict.SeqDict Evergreen.V428.DmChannelId.DmChannelId AdminData_DmChannel)
    , discordDmChannels : AdminDataStatus (SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) AdminData_DiscordDmChannel)
    , discordUsers : AdminDataStatus (SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) DiscordUserData_ForAdmin)
    , discordGuilds : AdminDataStatus (SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) AdminData_DiscordGuild)
    , slackWorkspaces : AdminDataStatus (SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) AdminData_SlackWorkspace)
    , slackDmChannels : AdminDataStatus (SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.DmChannelId) AdminData_SlackDmChannel)
    , guilds : AdminDataStatus (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) AdminData_Guild)
    , deletedGuilds : AdminDataStatus (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) AdminData_DeletedGuild)
    , loadingDiscordChannels : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (LoadingDiscordChannel Int)
    , signupsEnabled : Bool
    , discordLinkingEnabled : Bool
    , discordLinkLimit : Maybe Int
    , slackLinkingEnabled : Bool
    , slackLinkLimit : Maybe Int
    , logs : Evergreen.V428.Pagination.Pagination LogWithTime
    , connections : List ( Evergreen.V428.SessionIdHash.SessionIdHash, Evergreen.V428.NonemptyDict.NonemptyDict Effect.Lamdera.ClientId ConnectionData )
    , filesCount : Int
    , toBackendLogs : AdminDataStatus (Array.Array Evergreen.V428.ToBackendLog.ToBackendLogData)
    , backendMsgLogs : AdminDataStatus (Array.Array Evergreen.V428.BackendMsgLog.BackendMsgLogData)
    , vulnerabilityChecks : String
    , serverSecretRefreshedAt : ServerSecretStatus
    , lastBackup : Maybe LastBackup
    , websocketCloseEvents : AdminDataStatus (Array.Array WebsocketClosedEvent)
    , orphanedFiles : AdminDataStatus (SeqDict.SeqDict Evergreen.V428.FileStatus.FileHash Evergreen.V428.FileStatus.BackendFileData)
    , deleteOrphanedFiles : DeleteOrphanedFilesStatus
    , sessions : AdminDataStatus (SeqDict.SeqDict Evergreen.V428.SessionIdHash.SessionIdHash Evergreen.V428.UserSession.UserSession)
    , wordSpellingGameEnglish : WordSpellingGameStatus
    , wordSpellingGameSwedish : WordSpellingGameStatus
    , seqDictWorks : List ( String, Int )
    }


type AdminStatus
    = IsAdmin AdminData
    | IsAdminButDataNotLoaded
    | IsNotAdmin


type alias LocalState =
    { adminData : AdminStatus
    , guilds : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) FrontendGuild
    , discordGuilds : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) DiscordFrontendGuild
    , dmChannels : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.DmChannel.FrontendDmChannel
    , discordDmChannels : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) Evergreen.V428.DmChannel.DiscordFrontendDmChannel
    , slackWorkspaces : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) SlackFrontendWorkspace
    , slackDmChannels : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.DmChannelId) SlackFrontendDmChannel
    , joinGuildError : Maybe JoinGuildError
    , localUser : Evergreen.V428.User.LocalUser
    , otherSessions : SeqDict.SeqDict Evergreen.V428.SessionIdHash.SessionIdHash Evergreen.V428.UserSession.FrontendUserSession
    , publicVapidKey : String
    , textEditor : Evergreen.V428.TextEditor.LocalState
    , calls : Evergreen.V428.Call.Local
    }


type ChannelStatus
    = ChannelActive
    | ChannelDeleted
        { deletedAt : Effect.Time.Posix
        , deletedBy : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
        }


type alias BackendChannel =
    { createdAt : Effect.Time.Posix
    , createdBy : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
    , name : Evergreen.V428.ChannelName.ChannelName
    , description : Evergreen.V428.ChannelDescription.ChannelDescription
    , messages : Evergreen.V428.IdArray.IdArray Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Message.Message Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId))
    , status : ChannelStatus
    , threads : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.Thread.BackendThread
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V428.Drawing.Drawing (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId))
    , games : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.Game.BackendGameData
    }


type alias BackendGuild =
    { createdAt : Effect.Time.Posix
    , createdBy : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
    , name : Evergreen.V428.GuildName.GuildName
    , icon : Maybe Evergreen.V428.FileStatus.FileHash
    , channels : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId) BackendChannel
    , membersAndOwner : Evergreen.V428.MembersAndOwner.MembersAndOwner (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) GuildMember
    , bannedUsers : SeqSet.SeqSet (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    , invites :
        SeqDict.SeqDict
            (Evergreen.V428.SecretId.SecretId Evergreen.V428.Id.InviteLinkId)
            { createdAt : Effect.Time.Posix
            , createdBy : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
            }
    , lastTypedAt : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Thread.LastTypedAt (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId))
    }


type alias DeletedBackendGuild =
    { guild : BackendGuild
    , deletedAt : Effect.Time.Posix
    }


type alias DiscordBackendChannel =
    { name : Evergreen.V428.ChannelName.ChannelName
    , description : Evergreen.V428.ChannelDescription.ChannelDescription
    , isForum : Bool
    , messages : Evergreen.V428.IdArray.IdArray Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Message.Message Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId))
    , status : ChannelStatus
    , linkedMessageIds : Evergreen.V428.OneToOne.OneToOne (Evergreen.V428.Discord.Id Evergreen.V428.Discord.MessageId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId)
    , threads : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.Thread.DiscordBackendThread
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V428.Drawing.Drawing (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId))
    , permissionOverwrites : List Evergreen.V428.Discord.Overwrite
    , position : Int
    , parentId : Maybe (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId)
    }


type alias DiscordBackendGuild =
    { name : Evergreen.V428.GuildName.GuildName
    , icon : Maybe Evergreen.V428.FileStatus.FileHash
    , channels : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) DiscordBackendChannel
    , categories : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) DiscordCategory
    , membersAndOwner :
        Evergreen.V428.MembersAndOwner.MembersAndOwner
            (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
            { joinedAt : Maybe Effect.Time.Posix
            , roles : SeqSet.SeqSet (Evergreen.V428.Discord.Id Evergreen.V428.Discord.RoleId)
            }
    , stickers : SeqSet.SeqSet (Evergreen.V428.Id.Id Evergreen.V428.Id.StickerId)
    , customEmojis : SeqSet.SeqSet (Evergreen.V428.Id.Id Evergreen.V428.Id.CustomEmojiId)
    , roles : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.RoleId) DiscordRole
    , lastTypedAt : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Thread.LastTypedAt (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId))
    }


type alias DiscordThreadReload =
    { threadId : Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId
    , messages : List Evergreen.V428.Discord.Message
    }


type alias DiscordChannelReload =
    { messages : List Evergreen.V428.Discord.Message
    , threads : List DiscordThreadReload
    }
