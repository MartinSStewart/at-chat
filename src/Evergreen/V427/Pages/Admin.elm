module Evergreen.V427.Pages.Admin exposing (..)

import Array
import Bytes
import Effect.File
import Effect.Http
import Effect.Lamdera
import Effect.Time
import Evergreen.V427.BackendMsgLog
import Evergreen.V427.Discord
import Evergreen.V427.DmChannelId
import Evergreen.V427.Editable
import Evergreen.V427.FileStatus
import Evergreen.V427.Id
import Evergreen.V427.LocalState
import Evergreen.V427.NonemptyDict
import Evergreen.V427.Pagination
import Evergreen.V427.Postmark
import Evergreen.V427.SessionIdHash
import Evergreen.V427.Slack
import Evergreen.V427.Table
import Evergreen.V427.ToBackendLog
import Evergreen.V427.User
import Evergreen.V427.UserSession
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
    = ExistingUserId (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    | NewUserId Int


type UserColumn
    = NameColumn
    | EmailAddressColumn


type Msg
    = PressedLogPage (Evergreen.V427.Id.Id Evergreen.V427.Pagination.PageId)
    | PressedCopyLogLink (Evergreen.V427.Id.Id Evergreen.V427.Pagination.ItemId)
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
    | PressedResetUser (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    | UserTableMsg Evergreen.V427.Table.Msg
    | ToggledEmailNotifications Bool
    | ToggledSignupsEnabled Bool
    | ToggledDiscordLinkingEnabled Bool
    | DiscordLinkLimitEditableMsg (Evergreen.V427.Editable.Msg (Maybe Int))
    | ToggledSlackLinkingEnabled Bool
    | SlackLinkLimitEditableMsg (Evergreen.V427.Editable.Msg (Maybe Int))
    | ToggleIsAdmin UserTableId Bool
    | PressedDeleteDiscordDmChannel (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId)
    | PressedDeleteDiscordGuild (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId)
    | PressedExpandDiscordGuild (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId)
    | PressedDeleteSlackWorkspace (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId)
    | PressedExpandSlackWorkspace (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId)
    | PressedDeleteSlackDmChannel (Evergreen.V427.Slack.Id Evergreen.V427.Slack.DmChannelId)
    | PressedExpandGuild (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId)
    | PressedDeleteGuild (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId)
    | PressedRestoreGuild (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId)
    | PublicVapidKeyEditableMsg (Evergreen.V427.Editable.Msg String)
    | PrivateVapidKeyEditableMsg (Evergreen.V427.Editable.Msg Evergreen.V427.LocalState.PrivateVapidKey)
    | OpenRouterKeyEditableMsg (Evergreen.V427.Editable.Msg (Maybe String))
    | NotifyAdminsTokenEditableMsg (Evergreen.V427.Editable.Msg (Maybe String))
    | NotifyAdminsBotUserIdEditableMsg (Evergreen.V427.Editable.Msg (Maybe (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)))
    | PostmarkKeyEditableMsg (Evergreen.V427.Editable.Msg Evergreen.V427.Postmark.ApiKey)
    | PressedHomepageLink
    | PressedReloadDiscordChannel (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId)
    | PressedReloadDiscordDmChannel (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId)
    | PressedReloadDiscordGuild (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId)
    | PressedCopyText String
    | TypedInReadOnlyTextInput
    | PressedExportBackend
    | PressedExportSubsetBackend
    | PressedDownloadLastBackup
    | ToggledExportSubsetGuild (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) Bool
    | ToggledExportSubsetDmChannel Evergreen.V427.DmChannelId.DmChannelId Bool
    | ToggledExportSubsetDiscordGuild (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) Bool
    | ToggledExportSubsetDiscordDmChannel (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) Bool
    | PressedConfirmExportSubset
    | PressedCancelExportSubset
    | PressedImportBackend
    | ImportBackendFileSelected Effect.File.File
    | GotImportBackendFileContent Bytes.Bytes
    | PressedDisconnectClient Evergreen.V427.SessionIdHash.SessionIdHash Effect.Lamdera.ClientId
    | PressedDeleteSession Evergreen.V427.SessionIdHash.SessionIdHash
    | PressedRegenerateServerSecret
    | PressedDeleteOrphanedFiles
    | PressedWebsocketCloseEventsPage Int
    | PressedSendTypeThatIsAlwaysInvalid


type TypeThatIsAlwaysInvalid
    = TypeThatIsAlwaysInvalid


type alias InitAdminData =
    { emailNotificationsEnabled : Bool
    , twoFactorAuthentication : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Effect.Time.Posix
    , privateVapidKey : Evergreen.V427.LocalState.PrivateVapidKey
    , openRouterKey : Maybe String
    , notifyAdminsToken : Maybe String
    , notifyAdminsBotUserId : Maybe (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    , postmarkApiKey : Evergreen.V427.Postmark.ApiKey
    , loadingDiscordChannels : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.LocalState.LoadingDiscordChannel Int)
    , signupsEnabled : Bool
    , discordLinkingEnabled : Bool
    , discordLinkLimit : Maybe Int
    , slackLinkingEnabled : Bool
    , slackLinkLimit : Maybe Int
    , logs : Evergreen.V427.Pagination.Pagination Evergreen.V427.LocalState.LogWithTime
    , connections : List ( Evergreen.V427.SessionIdHash.SessionIdHash, Evergreen.V427.NonemptyDict.NonemptyDict Effect.Lamdera.ClientId Evergreen.V427.LocalState.ConnectionData )
    , filesCount : Int
    , vulnerabilityChecks : String
    , checkToFrontendValidation : TypeThatIsAlwaysInvalid
    , serverSecretRegeneratedAt : Maybe Effect.Time.Posix
    , lastBackup : Maybe Evergreen.V427.LocalState.LastBackup
    , wordSpellingGameEnglish : Evergreen.V427.LocalState.WordSpellingGameStatus
    , wordSpellingGameSwedish : Evergreen.V427.LocalState.WordSpellingGameStatus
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
        , changedUsers : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) EditedBackendUser
        , newUsers : Array.Array EditedBackendUser
        , deletedUsers : SeqSet.SeqSet (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
        }
    | LogPageChanged (Evergreen.V427.Id.Id Evergreen.V427.Pagination.PageId) (Evergreen.V427.UserSession.ToBeFilledInByBackend (Array.Array Evergreen.V427.LocalState.LogWithTime))
    | LoadUsers (Evergreen.V427.UserSession.ToBeFilledInByBackend (Evergreen.V427.NonemptyDict.NonemptyDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.User.BackendUser))
    | LoadGuilds (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) Evergreen.V427.LocalState.AdminData_Guild))
    | LoadDeletedGuilds (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) Evergreen.V427.LocalState.AdminData_DeletedGuild))
    | LoadDmChannels (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict Evergreen.V427.DmChannelId.DmChannelId Evergreen.V427.LocalState.AdminData_DmChannel))
    | LoadDiscordGuilds (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) Evergreen.V427.LocalState.AdminData_DiscordGuild))
    | LoadDiscordDmChannels (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) Evergreen.V427.LocalState.AdminData_DiscordDmChannel))
    | LoadDiscordUsers (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) Evergreen.V427.LocalState.DiscordUserData_ForAdmin))
    | LoadSlackWorkspaces (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) Evergreen.V427.LocalState.AdminData_SlackWorkspace))
    | LoadSlackDmChannels (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.DmChannelId) Evergreen.V427.LocalState.AdminData_SlackDmChannel))
    | LoadSessions (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict Evergreen.V427.SessionIdHash.SessionIdHash Evergreen.V427.UserSession.UserSession))
    | LoadWebsocketCloseEvents (Evergreen.V427.UserSession.ToBeFilledInByBackend (Array.Array Evergreen.V427.LocalState.WebsocketClosedEvent))
    | LoadOrphanedFiles (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict Evergreen.V427.FileStatus.FileHash Evergreen.V427.FileStatus.BackendFileData))
    | LoadToBackendLogs (Evergreen.V427.UserSession.ToBeFilledInByBackend (Array.Array Evergreen.V427.ToBackendLog.ToBackendLogData))
    | LoadBackendMsgLogs (Evergreen.V427.UserSession.ToBeFilledInByBackend (Array.Array Evergreen.V427.BackendMsgLog.BackendMsgLogData))
    | SetEmailNotificationsEnabled Bool
    | SetSignupsEnabled Bool
    | SetDiscordLinkingEnabled Bool
    | SetDiscordLinkLimit (Maybe Int)
    | SetSlackLinkingEnabled Bool
    | SetSlackLinkLimit (Maybe Int)
    | SetPrivateVapidKey Evergreen.V427.LocalState.PrivateVapidKey
    | SetPublicVapidKey String
    | SetOpenRouterKey (Maybe String)
    | SetNotifyAdminsToken (Maybe String)
    | SetNotifyAdminsBotUserId (Maybe (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId))
    | SetPostmarkKey Evergreen.V427.Postmark.ApiKey
    | DeleteDiscordDmChannel (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId)
    | DeleteDiscordGuild (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId)
    | DeleteSlackWorkspace (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId)
    | DeleteSlackDmChannel (Evergreen.V427.Slack.Id Evergreen.V427.Slack.DmChannelId)
    | DeleteGuild (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId)
    | RestoreGuild (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId)
    | StartReloadingDiscordGuildChannel Effect.Time.Posix (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId)
    | StartReloadingDiscordDmChannel Effect.Time.Posix (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId)
    | ReloadDiscordGuild (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.UserSession.ToBeFilledInByBackend (Result Evergreen.V427.Discord.HttpError (List Evergreen.V427.Discord.Role)))
    | DisconnectClient Evergreen.V427.SessionIdHash.SessionIdHash Effect.Lamdera.ClientId
    | DeleteSession Evergreen.V427.SessionIdHash.SessionIdHash
    | RegenerateServerSecret (Evergreen.V427.UserSession.ToBeFilledInByBackend (Result Effect.Http.Error Effect.Time.Posix))
    | DeleteOrphanedFiles (Evergreen.V427.UserSession.ToBeFilledInByBackend (Result Effect.Http.Error (List Evergreen.V427.FileStatus.FileHash)))


type alias EditingCell =
    { userId : UserTableId
    , column : UserColumn
    , text : String
    }


type alias UserTable =
    { table : Evergreen.V427.Table.Model
    , changedUsers : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) EditedBackendUser
    , editingCell : Maybe EditingCell
    , newUsers : Array.Array EditedBackendUser
    , deletedUsers : SeqSet.SeqSet (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    }


type UsersChangeError
    = EmailAddressesAreNotUnique
    | InvalidChangesToUser
    | ChangesAppliedToNonExistentUser (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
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
    { guilds : SeqSet.SeqSet (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId)
    , dmChannels : SeqSet.SeqSet Evergreen.V427.DmChannelId.DmChannelId
    , discordGuilds : SeqSet.SeqSet (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId)
    , discordDmChannels : SeqSet.SeqSet (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId)
    }


type alias DownloadingBackup =
    { totalBytes : Int
    , receivedBytes : Int
    , chunks : List Bytes.Bytes
    }


type alias Model =
    { highlightLog : Maybe (Evergreen.V427.Id.Id Evergreen.V427.Pagination.ItemId)
    , copiedLogLink : Maybe (Evergreen.V427.Id.Id Evergreen.V427.Pagination.ItemId)
    , expandedSections : SeqSet.SeqSet AdminUiSection
    , expandedGuilds : SeqSet.SeqSet (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId)
    , expandedDiscordGuilds : SeqSet.SeqSet (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId)
    , expandedSlackWorkspaces : SeqSet.SeqSet (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId)
    , userTable : UserTable
    , submitError : Maybe UsersChangeError
    , publicVapidKey : Evergreen.V427.Editable.Model
    , privateVapidKey : Evergreen.V427.Editable.Model
    , openRouterKey : Evergreen.V427.Editable.Model
    , notifyAdminsToken : Evergreen.V427.Editable.Model
    , notifyAdminsBotUserId : Evergreen.V427.Editable.Model
    , postmarkKey : Evergreen.V427.Editable.Model
    , discordLinkLimit : Evergreen.V427.Editable.Model
    , slackLinkLimit : Evergreen.V427.Editable.Model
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
    | DownloadLastBackupChunk Evergreen.V427.LocalState.BackupContents Int Bytes.Bytes


type ToBackend
    = ExportBackendRequest ExportSubset
    | DownloadLastBackupRequest
    | ImportBackendChunkRequest
        { totalBytes : Int
        , offset : Int
        }
        Bytes.Bytes
    | TypeThatIsAlwaysInvalidRequest TypeThatIsAlwaysInvalid
