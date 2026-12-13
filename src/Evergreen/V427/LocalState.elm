module Evergreen.V427.LocalState exposing (..)

import Array
import Date
import Effect.Http
import Effect.Lamdera
import Effect.Time
import Effect.Websocket
import Evergreen.V427.BackendMsgLog
import Evergreen.V427.Call
import Evergreen.V427.ChannelDescription
import Evergreen.V427.ChannelName
import Evergreen.V427.Discord
import Evergreen.V427.DiscordUserData
import Evergreen.V427.DmChannel
import Evergreen.V427.DmChannelId
import Evergreen.V427.Drawing
import Evergreen.V427.FileStatus
import Evergreen.V427.Game
import Evergreen.V427.GuildName
import Evergreen.V427.Id
import Evergreen.V427.IdArray
import Evergreen.V427.Log
import Evergreen.V427.MembersAndOwner
import Evergreen.V427.Message
import Evergreen.V427.MessageArray
import Evergreen.V427.NonemptyDict
import Evergreen.V427.NonemptySet
import Evergreen.V427.OneToOne
import Evergreen.V427.Pagination
import Evergreen.V427.PeerToPeer
import Evergreen.V427.Postmark
import Evergreen.V427.SecretId
import Evergreen.V427.SessionIdHash
import Evergreen.V427.Slack
import Evergreen.V427.TextEditor
import Evergreen.V427.Thread
import Evergreen.V427.ToBackendLog
import Evergreen.V427.User
import Evergreen.V427.UserSession
import Evergreen.V427.VisibleMessages
import SeqDict
import SeqSet


type PrivateVapidKey
    = PrivateVapidKey String


type LoadingDiscordChannelStep messages
    = LoadingDiscordChannelMessages
    | LoadingDiscordChannelMessagesFailed Evergreen.V427.Discord.HttpError
    | LoadingDiscordChannelAttachments Effect.Time.Posix messages


type LoadingDiscordChannel messages
    = LoadingDiscordDmChannel Effect.Time.Posix (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) (LoadingDiscordChannelStep messages)
    | LoadingDiscordGuildChannel Effect.Time.Posix (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) (LoadingDiscordChannelStep messages)


type alias LogWithTime =
    { time : Effect.Time.Posix
    , log : Evergreen.V427.Log.Log
    }


type LastRequest
    = NoRequestsMade
    | LastRequest Effect.Time.Posix


type CallStatus
    = NotInCall
    | ConnectedToCall Evergreen.V427.Call.CallId


type alias ConnectionData =
    { lastRequest : LastRequest
    , call : CallStatus
    , remoteCallData : Evergreen.V427.Call.RemoteCallData
    , currentlyViewing : Evergreen.V427.UserSession.Viewing
    , peerToPeerFiles : SeqDict.SeqDict Evergreen.V427.FileStatus.PeerToPeerId Evergreen.V427.PeerToPeer.SharedFile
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
    , archivedBy : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
    }


type alias FrontendChannel =
    { createdAt : Effect.Time.Posix
    , createdBy : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
    , name : Evergreen.V427.ChannelName.ChannelName
    , description : Evergreen.V427.ChannelDescription.ChannelDescription
    , messages : Evergreen.V427.MessageArray.MessageArray Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId)
    , visibleMessages : Evergreen.V427.VisibleMessages.VisibleMessages Evergreen.V427.Id.ChannelMessageId
    , isArchived : Maybe Archived
    , threads : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.Thread.FrontendThread
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V427.Drawing.Drawing (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId))
    , games : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.Game.MatchData
    }


type alias GuildMember =
    { joinedAt : Effect.Time.Posix
    , lastPostedAt : Maybe Effect.Time.Posix
    }


type alias FrontendGuild =
    { createdAt : Effect.Time.Posix
    , createdBy : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
    , name : Evergreen.V427.GuildName.GuildName
    , icon : Maybe Evergreen.V427.FileStatus.FileHash
    , channels : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId) FrontendChannel
    , membersAndOwner : Evergreen.V427.MembersAndOwner.MembersAndOwner (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) GuildMember
    , invites :
        SeqDict.SeqDict
            (Evergreen.V427.SecretId.SecretId Evergreen.V427.Id.InviteLinkId)
            { createdAt : Effect.Time.Posix
            , createdBy : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
            }
    , lastTypedAt : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Thread.LastTypedAt (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId))
    }


type alias DiscordFrontendChannel =
    { name : Evergreen.V427.ChannelName.ChannelName
    , description : Evergreen.V427.ChannelDescription.ChannelDescription
    , isForum : Bool
    , messages : Evergreen.V427.MessageArray.MessageArray Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId)
    , visibleMessages : Evergreen.V427.VisibleMessages.VisibleMessages Evergreen.V427.Id.ChannelMessageId
    , threads : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.Thread.DiscordFrontendThread
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V427.Drawing.Drawing (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId))
    , permissionOverwrites : List Evergreen.V427.Discord.Overwrite
    , position : Int
    , parentId : Maybe (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId)
    }


type alias DiscordCategory =
    { name : Evergreen.V427.ChannelName.ChannelName
    , position : Int
    }


type alias DiscordRole =
    { name : String
    , description : Maybe String
    , permissions : Evergreen.V427.Discord.Permissions
    }


type alias DiscordFrontendGuild =
    { name : Evergreen.V427.GuildName.GuildName
    , icon : Maybe Evergreen.V427.FileStatus.FileHash
    , channels : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) DiscordFrontendChannel
    , categories : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) DiscordCategory
    , membersAndOwner :
        Evergreen.V427.MembersAndOwner.MembersAndOwner
            (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
            { joinedAt : Maybe Effect.Time.Posix
            , roles : SeqSet.SeqSet (Evergreen.V427.Discord.Id Evergreen.V427.Discord.RoleId)
            }
    , stickers : SeqSet.SeqSet (Evergreen.V427.Id.Id Evergreen.V427.Id.StickerId)
    , customEmojis : SeqSet.SeqSet (Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId)
    , roles : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.RoleId) DiscordRole
    , lastTypedAt : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Thread.LastTypedAt (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId))
    }


type alias SlackFrontendChannel =
    { name : Evergreen.V427.ChannelName.ChannelName
    , isPrivate : Bool
    , messages : Evergreen.V427.MessageArray.MessageArray Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId)
    , visibleMessages : Evergreen.V427.VisibleMessages.VisibleMessages Evergreen.V427.Id.ChannelMessageId
    , threads : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.Thread.SlackFrontendThread
    }


type alias SlackFrontendWorkspace =
    { name : String
    , icon : Maybe Evergreen.V427.FileStatus.FileHash
    , channels : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId) SlackFrontendChannel
    , customEmojis : SeqSet.SeqSet (Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId)
    }


type alias SlackFrontendDmChannel =
    { teamId : Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId
    , members : Evergreen.V427.NonemptySet.NonemptySet (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId)
    , messages : Evergreen.V427.MessageArray.MessageArray Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId)
    , visibleMessages : Evergreen.V427.VisibleMessages.VisibleMessages Evergreen.V427.Id.ChannelMessageId
    , threads : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.Thread.SlackFrontendThread
    }


type alias AdminData_GuildChannel =
    { name : Evergreen.V427.ChannelName.ChannelName
    , messageCount : Int
    }


type alias AdminData_Guild =
    { name : Evergreen.V427.GuildName.GuildName
    , channels : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId) AdminData_GuildChannel
    , memberCount : Int
    , owner : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
    }


type alias AdminData_DeletedGuild =
    { name : Evergreen.V427.GuildName.GuildName
    , owner : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
    , memberCount : Int
    , deletedAt : Effect.Time.Posix
    }


type alias AdminData_DmChannel =
    { messageCount : Int
    , threadCount : Int
    }


type alias AdminData_DiscordChannel =
    { name : Evergreen.V427.ChannelName.ChannelName
    , messageCount : Int
    , threadCount : Int
    , firstMessage : Maybe (Evergreen.V427.Message.Message Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId))
    , permissionOverwrites : List Evergreen.V427.Discord.Overwrite
    }


type alias AdminData_DiscordGuild =
    { name : Evergreen.V427.GuildName.GuildName
    , channels : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) AdminData_DiscordChannel
    , membersAndOwner :
        Evergreen.V427.MembersAndOwner.MembersAndOwner
            (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
            { joinedAt : Maybe Effect.Time.Posix
            , roles : SeqSet.SeqSet (Evergreen.V427.Discord.Id Evergreen.V427.Discord.RoleId)
            }
    , roles : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.RoleId) DiscordRole
    }


type alias AdminData_DiscordDmChannel =
    { members :
        Evergreen.V427.NonemptyDict.NonemptyDict
            (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
            { messagesSent : Int
            }
    , messageCount : Int
    , firstMessage : Maybe (Evergreen.V427.Message.Message Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId))
    }


type alias DiscordGatewayStatus =
    { websocketIsOpen : Bool
    , failedReconnectAttempts : Int
    }


type DiscordUserData_ForAdmin
    = BasicData_ForAdmin
        { user : Evergreen.V427.Discord.PartialUser
        , icon : Maybe Evergreen.V427.FileStatus.FileHash
        }
    | FullData_ForAdmin
        { user : Evergreen.V427.Discord.User
        , linkedTo : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
        , icon : Maybe Evergreen.V427.FileStatus.FileHash
        , linkedAt : Effect.Time.Posix
        , isLoadingData : Evergreen.V427.DiscordUserData.DiscordUserLoadingData
        , gateway : DiscordGatewayStatus
        }
    | NeedsAuthAgain_ForAdmin
        { user : Evergreen.V427.Discord.User
        , linkedTo : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
        , icon : Maybe Evergreen.V427.FileStatus.FileHash
        , linkedAt : Effect.Time.Posix
        }


type alias AdminData_SlackWorkspace =
    { name : String
    , domain : String
    , channels :
        SeqDict.SeqDict
            (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId)
            { name : Evergreen.V427.ChannelName.ChannelName
            , isPrivate : Bool
            , linkedMembers : SeqSet.SeqSet (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId)
            , messageCount : Int
            , firstMessage : Maybe (Evergreen.V427.Message.Message Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId))
            }
    , linkedUsers :
        SeqDict.SeqDict
            (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId)
            { name : String
            , linkedTo : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
            }
    , userCount : Int
    }


type alias AdminData_SlackDmChannel =
    { teamId : Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId
    , members :
        List
            { id : Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId
            , name : String
            }
    , messageCount : Int
    , firstMessage : Maybe (Evergreen.V427.Message.Message Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId))
    }


type WebsocketClosedEvent
    = WebsocketClosed_CloseAndReopenForUser (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) Effect.Time.Posix
    | WebsocketClosed_UnlinkDiscordUser (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) Effect.Time.Posix
    | WebsocketClosed_ClosedByBackendForUser (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) Effect.Time.Posix
    | WebsocketClosed_ListenCloseEvent (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) Effect.Websocket.CloseEventCode String Effect.Time.Posix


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
    { users : AdminDataStatus (Evergreen.V427.NonemptyDict.NonemptyDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.User.BackendUser)
    , emailNotificationsEnabled : Bool
    , twoFactorAuthentication : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Effect.Time.Posix
    , privateVapidKey : PrivateVapidKey
    , openRouterKey : Maybe String
    , notifyAdminsToken : Maybe String
    , notifyAdminsBotUserId : Maybe (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    , postmarkKey : Evergreen.V427.Postmark.ApiKey
    , dmChannels : AdminDataStatus (SeqDict.SeqDict Evergreen.V427.DmChannelId.DmChannelId AdminData_DmChannel)
    , discordDmChannels : AdminDataStatus (SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) AdminData_DiscordDmChannel)
    , discordUsers : AdminDataStatus (SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) DiscordUserData_ForAdmin)
    , discordGuilds : AdminDataStatus (SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) AdminData_DiscordGuild)
    , slackWorkspaces : AdminDataStatus (SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) AdminData_SlackWorkspace)
    , slackDmChannels : AdminDataStatus (SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.DmChannelId) AdminData_SlackDmChannel)
    , guilds : AdminDataStatus (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) AdminData_Guild)
    , deletedGuilds : AdminDataStatus (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) AdminData_DeletedGuild)
    , loadingDiscordChannels : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (LoadingDiscordChannel Int)
    , signupsEnabled : Bool
    , discordLinkingEnabled : Bool
    , discordLinkLimit : Maybe Int
    , slackLinkingEnabled : Bool
    , slackLinkLimit : Maybe Int
    , logs : Evergreen.V427.Pagination.Pagination LogWithTime
    , connections : List ( Evergreen.V427.SessionIdHash.SessionIdHash, Evergreen.V427.NonemptyDict.NonemptyDict Effect.Lamdera.ClientId ConnectionData )
    , filesCount : Int
    , toBackendLogs : AdminDataStatus (Array.Array Evergreen.V427.ToBackendLog.ToBackendLogData)
    , backendMsgLogs : AdminDataStatus (Array.Array Evergreen.V427.BackendMsgLog.BackendMsgLogData)
    , vulnerabilityChecks : String
    , serverSecretRefreshedAt : ServerSecretStatus
    , lastBackup : Maybe LastBackup
    , websocketCloseEvents : AdminDataStatus (Array.Array WebsocketClosedEvent)
    , orphanedFiles : AdminDataStatus (SeqDict.SeqDict Evergreen.V427.FileStatus.FileHash Evergreen.V427.FileStatus.BackendFileData)
    , deleteOrphanedFiles : DeleteOrphanedFilesStatus
    , sessions : AdminDataStatus (SeqDict.SeqDict Evergreen.V427.SessionIdHash.SessionIdHash Evergreen.V427.UserSession.UserSession)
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
    , guilds : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) FrontendGuild
    , discordGuilds : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) DiscordFrontendGuild
    , dmChannels : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.DmChannel.FrontendDmChannel
    , discordDmChannels : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) Evergreen.V427.DmChannel.DiscordFrontendDmChannel
    , slackWorkspaces : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) SlackFrontendWorkspace
    , slackDmChannels : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.DmChannelId) SlackFrontendDmChannel
    , joinGuildError : Maybe JoinGuildError
    , localUser : Evergreen.V427.User.LocalUser
    , otherSessions : SeqDict.SeqDict Evergreen.V427.SessionIdHash.SessionIdHash Evergreen.V427.UserSession.FrontendUserSession
    , publicVapidKey : String
    , textEditor : Evergreen.V427.TextEditor.LocalState
    , calls : Evergreen.V427.Call.Local
    }


type ChannelStatus
    = ChannelActive
    | ChannelDeleted
        { deletedAt : Effect.Time.Posix
        , deletedBy : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
        }


type alias BackendChannel =
    { createdAt : Effect.Time.Posix
    , createdBy : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
    , name : Evergreen.V427.ChannelName.ChannelName
    , description : Evergreen.V427.ChannelDescription.ChannelDescription
    , messages : Evergreen.V427.IdArray.IdArray Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Message.Message Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId))
    , status : ChannelStatus
    , threads : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.Thread.BackendThread
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V427.Drawing.Drawing (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId))
    , games : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.Game.BackendGameData
    }


type alias BackendGuild =
    { createdAt : Effect.Time.Posix
    , createdBy : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
    , name : Evergreen.V427.GuildName.GuildName
    , icon : Maybe Evergreen.V427.FileStatus.FileHash
    , channels : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId) BackendChannel
    , membersAndOwner : Evergreen.V427.MembersAndOwner.MembersAndOwner (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) GuildMember
    , bannedUsers : SeqSet.SeqSet (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    , invites :
        SeqDict.SeqDict
            (Evergreen.V427.SecretId.SecretId Evergreen.V427.Id.InviteLinkId)
            { createdAt : Effect.Time.Posix
            , createdBy : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
            }
    , lastTypedAt : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Thread.LastTypedAt (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId))
    }


type alias DeletedBackendGuild =
    { guild : BackendGuild
    , deletedAt : Effect.Time.Posix
    }


type alias DiscordBackendChannel =
    { name : Evergreen.V427.ChannelName.ChannelName
    , description : Evergreen.V427.ChannelDescription.ChannelDescription
    , isForum : Bool
    , messages : Evergreen.V427.IdArray.IdArray Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Message.Message Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId))
    , status : ChannelStatus
    , linkedMessageIds : Evergreen.V427.OneToOne.OneToOne (Evergreen.V427.Discord.Id Evergreen.V427.Discord.MessageId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId)
    , threads : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.Thread.DiscordBackendThread
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V427.Drawing.Drawing (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId))
    , permissionOverwrites : List Evergreen.V427.Discord.Overwrite
    , position : Int
    , parentId : Maybe (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId)
    }


type alias DiscordBackendGuild =
    { name : Evergreen.V427.GuildName.GuildName
    , icon : Maybe Evergreen.V427.FileStatus.FileHash
    , channels : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) DiscordBackendChannel
    , categories : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) DiscordCategory
    , membersAndOwner :
        Evergreen.V427.MembersAndOwner.MembersAndOwner
            (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
            { joinedAt : Maybe Effect.Time.Posix
            , roles : SeqSet.SeqSet (Evergreen.V427.Discord.Id Evergreen.V427.Discord.RoleId)
            }
    , stickers : SeqSet.SeqSet (Evergreen.V427.Id.Id Evergreen.V427.Id.StickerId)
    , customEmojis : SeqSet.SeqSet (Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId)
    , roles : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.RoleId) DiscordRole
    , lastTypedAt : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Thread.LastTypedAt (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId))
    }


type alias DiscordThreadReload =
    { threadId : Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId
    , messages : List Evergreen.V427.Discord.Message
    }


type alias DiscordChannelReload =
    { messages : List Evergreen.V427.Discord.Message
    , threads : List DiscordThreadReload
    }
