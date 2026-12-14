module Evergreen.V428.Pages.Admin exposing (..)

import Array
import Bytes
import Effect.File
import Effect.Http
import Effect.Lamdera
import Effect.Time
import Evergreen.V428.BackendMsgLog
import Evergreen.V428.Discord
import Evergreen.V428.DmChannelId
import Evergreen.V428.Editable
import Evergreen.V428.FileStatus
import Evergreen.V428.Id
import Evergreen.V428.LocalState
import Evergreen.V428.NonemptyDict
import Evergreen.V428.Pagination
import Evergreen.V428.Postmark
import Evergreen.V428.SessionIdHash
import Evergreen.V428.Slack
import Evergreen.V428.Table
import Evergreen.V428.ToBackendLog
import Evergreen.V428.User
import Evergreen.V428.UserSession
import SeqDict
import SeqSet


type AdminUiSection
    = UsersSection
    | LogSection
    | DmChannelsSection
    | DiscordDmChannelsSection
    | DiscordUsersSection
    | DiscordGuildsSection
    | SlackWorkspacesSection
    | SlackDmChannelsSection
    | GuildsSection
    | DeletedGuildsSection
    | ApiKeysSection
    | ExportSection
    | ConnectionsSection
    | FilesSection
    | UpdateLogsSection
    | StickersAndEmojisSection
    | WebsocketCloseEventsSection
    | SessionsSection
    | WordSpellingGameSwedishSection


type UserTableId
    = ExistingUserId (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    | NewUserId Int


type UserColumn
    = NameColumn
    | EmailAddressColumn


type Msg
    = PressedLogPage (Evergreen.V428.Id.Id Evergreen.V428.Pagination.PageId)
    | PressedCopyLogLink (Evergreen.V428.Id.Id Evergreen.V428.Pagination.ItemId)
    | PressedExpandSection AdminUiSection
    | PressedEditCell UserTableId UserColumn
    | TypedEditCell String
    | EditCellLostFocus UserTableId UserColumn
    | FocusedOnEditCell
    | EnterKeyInEditCell UserTableId UserColumn
    | PressedSaveUserChanges
    | TabKeyInEditCell Bool
    | PressedResetUserChanges
    | EscapeKeyInEditCell
    | PressedAddUserRow
    | PressedDeleteUser UserTableId
    | PressedResetUser (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    | UserTableMsg Evergreen.V428.Table.Msg
    | ToggledEmailNotifications Bool
    | ToggledSignupsEnabled Bool
    | ToggledDiscordLinkingEnabled Bool
    | DiscordLinkLimitEditableMsg (Evergreen.V428.Editable.Msg (Maybe Int))
    | ToggledSlackLinkingEnabled Bool
    | SlackLinkLimitEditableMsg (Evergreen.V428.Editable.Msg (Maybe Int))
    | ToggleIsAdmin UserTableId Bool
    | PressedDeleteDiscordDmChannel (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId)
    | PressedDeleteDiscordGuild (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId)
    | PressedExpandDiscordGuild (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId)
    | PressedDeleteSlackWorkspace (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId)
    | PressedExpandSlackWorkspace (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId)
    | PressedDeleteSlackDmChannel (Evergreen.V428.Slack.Id Evergreen.V428.Slack.DmChannelId)
    | PressedExpandGuild (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId)
    | PressedDeleteGuild (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId)
    | PressedRestoreGuild (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId)
    | PublicVapidKeyEditableMsg (Evergreen.V428.Editable.Msg String)
    | PrivateVapidKeyEditableMsg (Evergreen.V428.Editable.Msg Evergreen.V428.LocalState.PrivateVapidKey)
    | OpenRouterKeyEditableMsg (Evergreen.V428.Editable.Msg (Maybe String))
    | NotifyAdminsTokenEditableMsg (Evergreen.V428.Editable.Msg (Maybe String))
    | NotifyAdminsBotUserIdEditableMsg (Evergreen.V428.Editable.Msg (Maybe (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)))
    | PostmarkKeyEditableMsg (Evergreen.V428.Editable.Msg Evergreen.V428.Postmark.ApiKey)
    | PressedHomepageLink
    | PressedReloadDiscordChannel (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId)
    | PressedReloadDiscordDmChannel (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId)
    | PressedReloadDiscordGuild (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId)
    | PressedCopyText String
    | TypedInReadOnlyTextInput
    | PressedExportBackend
    | PressedExportSubsetBackend
    | PressedDownloadLastBackup
    | ToggledExportSubsetGuild (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) Bool
    | ToggledExportSubsetDmChannel Evergreen.V428.DmChannelId.DmChannelId Bool
    | ToggledExportSubsetDiscordGuild (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) Bool
    | ToggledExportSubsetDiscordDmChannel (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) Bool
    | PressedConfirmExportSubset
    | PressedCancelExportSubset
    | PressedImportBackend
    | ImportBackendFileSelected Effect.File.File
    | GotImportBackendFileContent Bytes.Bytes
    | PressedDisconnectClient Evergreen.V428.SessionIdHash.SessionIdHash Effect.Lamdera.ClientId
    | PressedDeleteSession Evergreen.V428.SessionIdHash.SessionIdHash
    | PressedRegenerateServerSecret
    | PressedDeleteOrphanedFiles
    | PressedWebsocketCloseEventsPage Int
    | PressedSendTypeThatIsAlwaysInvalid


type TypeThatIsAlwaysInvalid
    = TypeThatIsAlwaysInvalid


type alias InitAdminData =
    { emailNotificationsEnabled : Bool
    , twoFactorAuthentication : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Effect.Time.Posix
    , privateVapidKey : Evergreen.V428.LocalState.PrivateVapidKey
    , openRouterKey : Maybe String
    , notifyAdminsToken : Maybe String
    , notifyAdminsBotUserId : Maybe (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    , postmarkApiKey : Evergreen.V428.Postmark.ApiKey
    , loadingDiscordChannels : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.LocalState.LoadingDiscordChannel Int)
    , signupsEnabled : Bool
    , discordLinkingEnabled : Bool
    , discordLinkLimit : Maybe Int
    , slackLinkingEnabled : Bool
    , slackLinkLimit : Maybe Int
    , logs : Evergreen.V428.Pagination.Pagination Evergreen.V428.LocalState.LogWithTime
    , connections : List ( Evergreen.V428.SessionIdHash.SessionIdHash, Evergreen.V428.NonemptyDict.NonemptyDict Effect.Lamdera.ClientId Evergreen.V428.LocalState.ConnectionData )
    , filesCount : Int
    , vulnerabilityChecks : String
    , checkToFrontendValidation : TypeThatIsAlwaysInvalid
    , serverSecretRegeneratedAt : Maybe Effect.Time.Posix
    , lastBackup : Maybe Evergreen.V428.LocalState.LastBackup
    , wordSpellingGameEnglish : Evergreen.V428.LocalState.WordSpellingGameStatus
    , wordSpellingGameSwedish : Evergreen.V428.LocalState.WordSpellingGameStatus
    , seqDictWorks : List ( String, Int )
    }


type alias EditedBackendUser =
    { name : String
    , email : String
    , isAdmin : Bool
    , createdAt : Effect.Time.Posix
    , deleteAccountAt : Maybe Effect.Time.Posix
    }


type AdminChange
    = ChangeUsers
        { time : Effect.Time.Posix
        , changedUsers : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) EditedBackendUser
        , newUsers : Array.Array EditedBackendUser
        , deletedUsers : SeqSet.SeqSet (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
        }
    | LogPageChanged (Evergreen.V428.Id.Id Evergreen.V428.Pagination.PageId) (Evergreen.V428.UserSession.ToBeFilledInByBackend (Array.Array Evergreen.V428.LocalState.LogWithTime))
    | LoadUsers (Evergreen.V428.UserSession.ToBeFilledInByBackend (Evergreen.V428.NonemptyDict.NonemptyDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.User.BackendUser))
    | LoadGuilds (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) Evergreen.V428.LocalState.AdminData_Guild))
    | LoadDeletedGuilds (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) Evergreen.V428.LocalState.AdminData_DeletedGuild))
    | LoadDmChannels (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict Evergreen.V428.DmChannelId.DmChannelId Evergreen.V428.LocalState.AdminData_DmChannel))
    | LoadDiscordGuilds (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) Evergreen.V428.LocalState.AdminData_DiscordGuild))
    | LoadDiscordDmChannels (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) Evergreen.V428.LocalState.AdminData_DiscordDmChannel))
    | LoadDiscordUsers (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) Evergreen.V428.LocalState.DiscordUserData_ForAdmin))
    | LoadSlackWorkspaces (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) Evergreen.V428.LocalState.AdminData_SlackWorkspace))
    | LoadSlackDmChannels (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.DmChannelId) Evergreen.V428.LocalState.AdminData_SlackDmChannel))
    | LoadSessions (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict Evergreen.V428.SessionIdHash.SessionIdHash Evergreen.V428.UserSession.UserSession))
    | LoadWebsocketCloseEvents (Evergreen.V428.UserSession.ToBeFilledInByBackend (Array.Array Evergreen.V428.LocalState.WebsocketClosedEvent))
    | LoadOrphanedFiles (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict Evergreen.V428.FileStatus.FileHash Evergreen.V428.FileStatus.BackendFileData))
    | LoadToBackendLogs (Evergreen.V428.UserSession.ToBeFilledInByBackend (Array.Array Evergreen.V428.ToBackendLog.ToBackendLogData))
    | LoadBackendMsgLogs (Evergreen.V428.UserSession.ToBeFilledInByBackend (Array.Array Evergreen.V428.BackendMsgLog.BackendMsgLogData))
    | SetEmailNotificationsEnabled Bool
    | SetSignupsEnabled Bool
    | SetDiscordLinkingEnabled Bool
    | SetDiscordLinkLimit (Maybe Int)
    | SetSlackLinkingEnabled Bool
    | SetSlackLinkLimit (Maybe Int)
    | SetPrivateVapidKey Evergreen.V428.LocalState.PrivateVapidKey
    | SetPublicVapidKey String
    | SetOpenRouterKey (Maybe String)
    | SetNotifyAdminsToken (Maybe String)
    | SetNotifyAdminsBotUserId (Maybe (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId))
    | SetPostmarkKey Evergreen.V428.Postmark.ApiKey
    | DeleteDiscordDmChannel (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId)
    | DeleteDiscordGuild (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId)
    | DeleteSlackWorkspace (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId)
    | DeleteSlackDmChannel (Evergreen.V428.Slack.Id Evergreen.V428.Slack.DmChannelId)
    | DeleteGuild (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId)
    | RestoreGuild (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId)
    | StartReloadingDiscordGuildChannel Effect.Time.Posix (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId)
    | StartReloadingDiscordDmChannel Effect.Time.Posix (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId)
    | ReloadDiscordGuild (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.UserSession.ToBeFilledInByBackend (Result Evergreen.V428.Discord.HttpError (List Evergreen.V428.Discord.Role)))
    | DisconnectClient Evergreen.V428.SessionIdHash.SessionIdHash Effect.Lamdera.ClientId
    | DeleteSession Evergreen.V428.SessionIdHash.SessionIdHash
    | RegenerateServerSecret (Evergreen.V428.UserSession.ToBeFilledInByBackend (Result Effect.Http.Error Effect.Time.Posix))
    | DeleteOrphanedFiles (Evergreen.V428.UserSession.ToBeFilledInByBackend (Result Effect.Http.Error (List Evergreen.V428.FileStatus.FileHash)))


type alias EditingCell =
    { userId : UserTableId
    , column : UserColumn
    , text : String
    }


type alias UserTable =
    { table : Evergreen.V428.Table.Model
    , changedUsers : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) EditedBackendUser
    , editingCell : Maybe EditingCell
    , newUsers : Array.Array EditedBackendUser
    , deletedUsers : SeqSet.SeqSet (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    }


type UsersChangeError
    = EmailAddressesAreNotUnique
    | InvalidChangesToUser
    | ChangesAppliedToNonExistentUser (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    | CantRemoveAdminRoleFromYourself
    | CantDeleteYourself
    | InvalidNewUser


type ImportBackendStatus
    = NotImportingBackend
    | ImportBackendFailed
    | ImportingBackend
        { remainingBytes : Bytes.Bytes
        , sentBytes : Int
        , totalBytes : Int
        }
    | ImportedBackendSuccessfully


type ExportProgress
    = ExportStarting
    | ExportingGuilds
        { channelsRemaining : Int
        , encoded : Int
        , total : Int
        }
    | ExportingDmChannels
        { encoded : Int
        , total : Int
        }
    | ExportingDiscordGuilds
        { channelsRemaining : Int
        , encoded : Int
        , total : Int
        }
    | ExportingDiscordDmChannels
        { encoded : Int
        , total : Int
        }


type alias ExportSubsetSelection =
    { guilds : SeqSet.SeqSet (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId)
    , dmChannels : SeqSet.SeqSet Evergreen.V428.DmChannelId.DmChannelId
    , discordGuilds : SeqSet.SeqSet (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId)
    , discordDmChannels : SeqSet.SeqSet (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId)
    }


type alias DownloadingBackup =
    { totalBytes : Int
    , receivedBytes : Int
    , chunks : List Bytes.Bytes
    }


type alias Model =
    { highlightLog : Maybe (Evergreen.V428.Id.Id Evergreen.V428.Pagination.ItemId)
    , copiedLogLink : Maybe (Evergreen.V428.Id.Id Evergreen.V428.Pagination.ItemId)
    , expandedSections : SeqSet.SeqSet AdminUiSection
    , expandedGuilds : SeqSet.SeqSet (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId)
    , expandedDiscordGuilds : SeqSet.SeqSet (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId)
    , expandedSlackWorkspaces : SeqSet.SeqSet (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId)
    , userTable : UserTable
    , submitError : Maybe UsersChangeError
    , publicVapidKey : Evergreen.V428.Editable.Model
    , privateVapidKey : Evergreen.V428.Editable.Model
    , openRouterKey : Evergreen.V428.Editable.Model
    , notifyAdminsToken : Evergreen.V428.Editable.Model
    , notifyAdminsBotUserId : Evergreen.V428.Editable.Model
    , postmarkKey : Evergreen.V428.Editable.Model
    , discordLinkLimit : Evergreen.V428.Editable.Model
    , slackLinkLimit : Evergreen.V428.Editable.Model
    , importBackendStatus : ImportBackendStatus
    , exportProgress : Maybe ExportProgress
    , exportSubsetSelection : Maybe ExportSubsetSelection
    , websocketCloseEventsPage : Int
    , downloadingBackup : Maybe DownloadingBackup
    }


type ExportSubset
    = ExportSubset ExportSubsetSelection
    | ExportAll


type ToFrontend
    = ImportBackendResponse (Result () ())
    | ImportBackendChunkReceived Int
    | ExportBackendProgress ExportSubset ExportProgress
    | ExportBackendFinished
    | DownloadLastBackupChunk Evergreen.V428.LocalState.BackupContents Int Bytes.Bytes


type ToBackend
    = ExportBackendRequest ExportSubset
    | DownloadLastBackupRequest
    | ImportBackendChunkRequest
        { totalBytes : Int
        , offset : Int
        }
        Bytes.Bytes
    | TypeThatIsAlwaysInvalidRequest TypeThatIsAlwaysInvalid
