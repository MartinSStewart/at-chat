module Pages.Admin exposing
    ( AdminChange(..)
    , AdminUiSection(..)
    , DownloadingBackup
    , EditedBackendUser
    , EditingCell
    , ExportProgress(..)
    , ExportSubset(..)
    , ExportSubsetSelection
    , ImportBackendStatus(..)
    , InitAdminData
    , Model
    , Msg(..)
    , OutMsg(..)
    , ToBackend(..)
    , ToFrontend(..)
    , TypeThatIsAlwaysInvalid(..)
    , UserColumn(..)
    , UserTable
    , UserTableId(..)
    , UsersChangeError(..)
    , applyChangesToBackendUsers
    , deleteOrphanedFilesButtonId
    , deleteSlackDmChannelButtonId
    , deleteSlackWorkspaceButtonId
    , disconnectClient
    , discordChannelReloadUser
    , discordLinkLimitId
    , discordLinkingEnabledText
    , expandSectionButtonId
    , expandSlackWorkspaceButtonId
    , importedText
    , initForAdmin
    , initForUser
    , lastRegeneratedAtText
    , logSectionId
    , noUpdateLogsText
    , notRegeneratedText
    , pendingChangesText
    , regeneratingText
    , rolesToDict
    , slackLinkLimitId
    , slackLinkingEnabledText
    , splitOffChunk
    , update
    , updateAdmin
    , updateFromBackend
    , view
    )

import Array exposing (Array)
import Array.Extra
import BackendMsgLog exposing (BackendMsgLogData, backendMsgLogToString)
import Bytes exposing (Bytes)
import Bytes.Decode
import Bytes.Encode
import ChannelName
import Codec
import Coord
import CustomEmoji
import Discord
import DmChannelId exposing (DmChannelId)
import Duration exposing (Duration)
import Editable
import Effect.Browser.Dom as Dom exposing (HtmlId)
import Effect.Browser.Navigation as BrowserNavigation
import Effect.Command as Command exposing (Command, FrontendOnly)
import Effect.File as File exposing (File)
import Effect.File.Download
import Effect.File.Select
import Effect.Http as Http
import Effect.Lamdera as Lamdera exposing (ClientId)
import Effect.Task as Task
import Effect.Time as Time
import Effect.Websocket exposing (CloseEventCode(..))
import EmailAddress
import Env
import FileStatus exposing (BackendFileData, FileHash)
import GuildName
import Html.Attributes
import Html.Events
import Icons
import Id exposing (ChannelId, GuildId, Id, UserId)
import Json.Decode
import List.Nonempty exposing (Nonempty)
import LocalState exposing (AdminData, AdminDataStatus(..), AdminData_DeletedGuild, AdminData_DiscordChannel, AdminData_DiscordDmChannel, AdminData_DiscordGuild, AdminData_DmChannel, AdminData_Guild, AdminData_SlackDmChannel, AdminData_SlackWorkspace, AdminStatus(..), BackupContents(..), ConnectionData, DeleteOrphanedFilesStatus(..), DiscordGatewayStatus, DiscordRole, DiscordUserData_ForAdmin(..), LastBackup, LastRequest(..), LoadingDiscordChannel(..), LoadingDiscordChannelStep(..), LocalState, LogWithTime, PrivateVapidKey(..), ServerSecretStatus(..), WebsocketClosedEvent(..), WordSpellingGameStatus(..))
import Log
import MembersAndOwner
import Message exposing (Message)
import MyUi
import NonemptyDict exposing (NonemptyDict)
import Pagination exposing (ItemId, PageId, Pagination)
import PersonName
import Ports
import Postmark
import Quantity
import RichText
import Route
import SeqDict exposing (SeqDict)
import SeqDictHelper
import SeqSet exposing (SeqSet)
import SessionIdHash exposing (SessionIdHash)
import Set exposing (Set)
import Slack
import Sticker
import String.Nonempty
import Svg
import Svg.Attributes
import Table
import ToBackendLog exposing (ToBackendLogData, toBackendLogToString)
import Toop exposing (T2(..), T3(..))
import Ui exposing (Element)
import Ui.Events
import Ui.Font
import Ui.Input
import Ui.Lazy
import Ui.Shadow
import Ui.Table
import User exposing (BackendUser, BackendUserStatus(..), EmailNotifications(..), LocalUser)
import UserAgent exposing (UserAgent)
import UserSession exposing (NotificationMode(..), PushSubscription(..), ToBeFilledInByBackend(..), UserSession, Viewing(..))


{-| Split off the first `chunkWidth` bytes, along with whatever is left over. Asking for
more bytes than there are gives back everything and an empty remainder.
-}
splitOffChunk : Int -> Bytes -> ( Bytes, Bytes )
splitOffChunk chunkWidth bytes =
    let
        width : Int
        width =
            min chunkWidth (Bytes.width bytes)
    in
    Bytes.Decode.decode
        (Bytes.Decode.map2 Tuple.pair
            (Bytes.Decode.bytes width)
            (Bytes.Decode.bytes (Bytes.width bytes - width))
        )
        bytes
        |> Maybe.withDefault ( bytes, Bytes.Encode.encode (Bytes.Encode.sequence []) )


{-| How much of a backup gets sent in each ToBackend message when importing it. The
frontend runtime drops a ToBackend over 4 MB without sending it.
-}
importBackendChunkSize : Int
importBackendChunkSize =
    3 * 1024 * 1024


importedText : String
importedText =
    "Imported!"


notRegeneratedText : String
notRegeneratedText =
    "Not regenerated"


regeneratingText : String
regeneratingText =
    "Regenerating"


lastRegeneratedAtText : String
lastRegeneratedAtText =
    "Last regenerated at "


discordLinkLimitId : HtmlId
discordLinkLimitId =
    Dom.id "Admin_discordLinkLimit"


discordLinkingEnabledText : String
discordLinkingEnabledText =
    "Discord account linking enabled"


slackLinkLimitId : HtmlId
slackLinkLimitId =
    Dom.id "Admin_slackLinkLimit"


slackLinkingEnabledText : String
slackLinkingEnabledText =
    "Slack account linking enabled"


noUpdateLogsText : String
noUpdateLogsText =
    "No ToBackend or BackendMsg logs"


type Msg
    = PressedLogPage (Id PageId)
    | PressedCopyLogLink (Id ItemId)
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
    | PressedResetUser (Id UserId)
    | UserTableMsg Table.Msg
    | ToggledEmailNotifications Bool
    | ToggledSignupsEnabled Bool
    | ToggledDiscordLinkingEnabled Bool
    | DiscordLinkLimitEditableMsg (Editable.Msg (Maybe Int))
    | ToggledSlackLinkingEnabled Bool
    | SlackLinkLimitEditableMsg (Editable.Msg (Maybe Int))
    | ToggleIsAdmin UserTableId Bool
    | PressedDeleteDiscordDmChannel (Discord.Id Discord.PrivateChannelId)
    | PressedDeleteDiscordGuild (Discord.Id Discord.GuildId)
    | PressedExpandDiscordGuild (Discord.Id Discord.GuildId)
    | PressedDeleteSlackWorkspace (Slack.Id Slack.TeamId)
    | PressedExpandSlackWorkspace (Slack.Id Slack.TeamId)
    | PressedDeleteSlackDmChannel (Slack.Id Slack.DmChannelId)
    | PressedExpandGuild (Id GuildId)
    | PressedDeleteGuild (Id GuildId)
    | PressedRestoreGuild (Id GuildId)
    | PublicVapidKeyEditableMsg (Editable.Msg String)
    | PrivateVapidKeyEditableMsg (Editable.Msg PrivateVapidKey)
    | OpenRouterKeyEditableMsg (Editable.Msg (Maybe String))
    | NotifyAdminsTokenEditableMsg (Editable.Msg (Maybe String))
    | NotifyAdminsBotUserIdEditableMsg (Editable.Msg (Maybe (Id UserId)))
    | PostmarkKeyEditableMsg (Editable.Msg Postmark.ApiKey)
    | PressedHomepageLink
    | PressedReloadDiscordChannel (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId)
    | PressedReloadDiscordDmChannel (Discord.Id Discord.UserId) (Discord.Id Discord.PrivateChannelId)
    | PressedReloadDiscordGuild (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId)
    | PressedCopyText String
    | TypedInReadOnlyTextInput
    | PressedExportBackend
    | PressedExportSubsetBackend
    | PressedDownloadLastBackup
    | ToggledExportSubsetGuild (Id GuildId) Bool
    | ToggledExportSubsetDmChannel DmChannelId Bool
    | ToggledExportSubsetDiscordGuild (Discord.Id Discord.GuildId) Bool
    | ToggledExportSubsetDiscordDmChannel (Discord.Id Discord.PrivateChannelId) Bool
    | PressedConfirmExportSubset
    | PressedCancelExportSubset
    | PressedImportBackend
    | ImportBackendFileSelected File
    | GotImportBackendFileContent Bytes
    | PressedDisconnectClient SessionIdHash ClientId
    | PressedDeleteSession SessionIdHash
    | PressedRegenerateServerSecret
    | PressedDeleteOrphanedFiles
    | PressedWebsocketCloseEventsPage Int
    | PressedSendTypeThatIsAlwaysInvalid


type ToBackend
    = ExportBackendRequest ExportSubset
    | DownloadLastBackupRequest
    | ImportBackendChunkRequest { totalBytes : Int, offset : Int } Bytes
    | TypeThatIsAlwaysInvalidRequest TypeThatIsAlwaysInvalid


type ExportSubset
    = ExportSubset ExportSubsetSelection
    | ExportAll


type alias ExportSubsetSelection =
    { guilds : SeqSet (Id GuildId)
    , dmChannels : SeqSet DmChannelId
    , discordGuilds : SeqSet (Discord.Id Discord.GuildId)
    , discordDmChannels : SeqSet (Discord.Id Discord.PrivateChannelId)
    }


type ToFrontend
    = ImportBackendResponse (Result () ())
    | ImportBackendChunkReceived Int
    | ExportBackendProgress ExportSubset ExportProgress
    | ExportBackendFinished
    | DownloadLastBackupChunk BackupContents Int Bytes


type ExportProgress
    = ExportStarting
    | ExportingGuilds { channelsRemaining : Int, encoded : Int, total : Int }
    | ExportingDmChannels { encoded : Int, total : Int }
    | ExportingDiscordGuilds { channelsRemaining : Int, encoded : Int, total : Int }
    | ExportingDiscordDmChannels { encoded : Int, total : Int }


type alias Model =
    { highlightLog : Maybe (Id ItemId)
    , copiedLogLink : Maybe (Id ItemId)
    , expandedSections : SeqSet AdminUiSection
    , expandedGuilds : SeqSet (Id GuildId)
    , expandedDiscordGuilds : SeqSet (Discord.Id Discord.GuildId)
    , expandedSlackWorkspaces : SeqSet (Slack.Id Slack.TeamId)
    , userTable : UserTable
    , submitError : Maybe UsersChangeError
    , publicVapidKey : Editable.Model
    , privateVapidKey : Editable.Model
    , openRouterKey : Editable.Model
    , notifyAdminsToken : Editable.Model
    , notifyAdminsBotUserId : Editable.Model
    , postmarkKey : Editable.Model
    , discordLinkLimit : Editable.Model
    , slackLinkLimit : Editable.Model
    , importBackendStatus : ImportBackendStatus
    , exportProgress : Maybe ExportProgress
    , exportSubsetSelection : Maybe ExportSubsetSelection
    , websocketCloseEventsPage : Int
    , downloadingBackup : Maybe DownloadingBackup
    }


{-| A backup that the backend is sending over in chunks. `chunks` holds what has arrived
so far, most recent first, and gets assembled into the downloaded file once `receivedBytes`
reaches `totalBytes`.
-}
type alias DownloadingBackup =
    { totalBytes : Int
    , receivedBytes : Int
    , chunks : List Bytes
    }


type ImportBackendStatus
    = NotImportingBackend
    | ImportBackendFailed
    | ImportingBackend { remainingBytes : Bytes, sentBytes : Int, totalBytes : Int }
    | ImportedBackendSuccessfully


type UserTableId
    = ExistingUserId (Id UserId)
    | NewUserId Int


type alias UserTable =
    { table : Table.Model
    , changedUsers : SeqDict (Id UserId) EditedBackendUser
    , editingCell : Maybe EditingCell
    , newUsers : Array EditedBackendUser
    , deletedUsers : SeqSet (Id UserId)
    }


type alias EditingCell =
    { userId : UserTableId, column : UserColumn, text : String }


type alias InitAdminData =
    { emailNotificationsEnabled : Bool
    , twoFactorAuthentication : SeqDict (Id UserId) Time.Posix
    , privateVapidKey : PrivateVapidKey
    , openRouterKey : Maybe String
    , notifyAdminsToken : Maybe String
    , notifyAdminsBotUserId : Maybe (Id UserId)
    , postmarkApiKey : Postmark.ApiKey
    , loadingDiscordChannels : SeqDict (Discord.Id Discord.UserId) (LoadingDiscordChannel Int)
    , signupsEnabled : Bool
    , discordLinkingEnabled : Bool
    , discordLinkLimit : Maybe Int
    , slackLinkingEnabled : Bool
    , slackLinkLimit : Maybe Int
    , logs : Pagination LogWithTime
    , connections : List ( SessionIdHash, NonemptyDict ClientId ConnectionData )
    , filesCount : Int
    , vulnerabilityChecks : String
    , checkToFrontendValidation : TypeThatIsAlwaysInvalid
    , serverSecretRegeneratedAt : Maybe Time.Posix
    , lastBackup : Maybe LastBackup
    , wordSpellingGameEnglish : WordSpellingGameStatus
    , wordSpellingGameSwedish : WordSpellingGameStatus
    , seqDictWorks : List ( String, Int )
    }


type TypeThatIsAlwaysInvalid
    = TypeThatIsAlwaysInvalid


w3_validate_TypeThatIsAlwaysInvalid : TypeThatIsAlwaysInvalid -> Result String ()
w3_validate_TypeThatIsAlwaysInvalid _ =
    Err "TypeThatIsAlwaysInvalid is always invalid"


type AdminChange
    = ChangeUsers
        { time : Time.Posix
        , changedUsers : SeqDict (Id UserId) EditedBackendUser
        , newUsers : Array EditedBackendUser
        , deletedUsers : SeqSet (Id UserId)
        }
    | LogPageChanged (Id PageId) (ToBeFilledInByBackend (Array LogWithTime))
    | LoadUsers (ToBeFilledInByBackend (NonemptyDict (Id UserId) BackendUser))
    | LoadGuilds (ToBeFilledInByBackend (SeqDict (Id GuildId) AdminData_Guild))
    | LoadDeletedGuilds (ToBeFilledInByBackend (SeqDict (Id GuildId) AdminData_DeletedGuild))
    | LoadDmChannels (ToBeFilledInByBackend (SeqDict DmChannelId AdminData_DmChannel))
    | LoadDiscordGuilds (ToBeFilledInByBackend (SeqDict (Discord.Id Discord.GuildId) AdminData_DiscordGuild))
    | LoadDiscordDmChannels (ToBeFilledInByBackend (SeqDict (Discord.Id Discord.PrivateChannelId) AdminData_DiscordDmChannel))
    | LoadDiscordUsers (ToBeFilledInByBackend (SeqDict (Discord.Id Discord.UserId) DiscordUserData_ForAdmin))
    | LoadSlackWorkspaces (ToBeFilledInByBackend (SeqDict (Slack.Id Slack.TeamId) AdminData_SlackWorkspace))
    | LoadSlackDmChannels (ToBeFilledInByBackend (SeqDict (Slack.Id Slack.DmChannelId) AdminData_SlackDmChannel))
    | LoadSessions (ToBeFilledInByBackend (SeqDict SessionIdHash UserSession))
    | LoadWebsocketCloseEvents (ToBeFilledInByBackend (Array WebsocketClosedEvent))
    | LoadOrphanedFiles (ToBeFilledInByBackend (SeqDict FileHash BackendFileData))
    | LoadToBackendLogs (ToBeFilledInByBackend (Array ToBackendLogData))
    | LoadBackendMsgLogs (ToBeFilledInByBackend (Array BackendMsgLogData))
    | SetEmailNotificationsEnabled Bool
    | SetSignupsEnabled Bool
    | SetDiscordLinkingEnabled Bool
    | SetDiscordLinkLimit (Maybe Int)
    | SetSlackLinkingEnabled Bool
    | SetSlackLinkLimit (Maybe Int)
    | SetPrivateVapidKey PrivateVapidKey
    | SetPublicVapidKey String
    | SetOpenRouterKey (Maybe String)
    | SetNotifyAdminsToken (Maybe String)
    | SetNotifyAdminsBotUserId (Maybe (Id UserId))
    | SetPostmarkKey Postmark.ApiKey
    | DeleteDiscordDmChannel (Discord.Id Discord.PrivateChannelId)
    | DeleteDiscordGuild (Discord.Id Discord.GuildId)
    | DeleteSlackWorkspace (Slack.Id Slack.TeamId)
    | DeleteSlackDmChannel (Slack.Id Slack.DmChannelId)
    | DeleteGuild (Id GuildId)
    | RestoreGuild (Id GuildId)
    | StartReloadingDiscordGuildChannel Time.Posix (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId)
    | StartReloadingDiscordDmChannel Time.Posix (Discord.Id Discord.UserId) (Discord.Id Discord.PrivateChannelId)
    | ReloadDiscordGuild (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId) (ToBeFilledInByBackend (Result Discord.HttpError (List Discord.Role)))
    | DisconnectClient SessionIdHash ClientId
    | DeleteSession SessionIdHash
    | RegenerateServerSecret (ToBeFilledInByBackend (Result Http.Error Time.Posix))
    | DeleteOrphanedFiles (ToBeFilledInByBackend (Result Http.Error (List FileHash)))


type alias EditedBackendUser =
    { name : String
    , email : String
    , isAdmin : Bool
    , createdAt : Time.Posix
    , deleteAccountAt : Maybe Time.Posix
    }


type UsersChangeError
    = EmailAddressesAreNotUnique
    | InvalidChangesToUser
    | ChangesAppliedToNonExistentUser (Id UserId)
    | CantRemoveAdminRoleFromYourself
    | CantDeleteYourself
    | InvalidNewUser


initForUser : Model
initForUser =
    { highlightLog = Nothing
    , copiedLogLink = Nothing
    , expandedSections = SeqSet.empty
    , expandedGuilds = SeqSet.empty
    , expandedDiscordGuilds = SeqSet.empty
    , expandedSlackWorkspaces = SeqSet.empty
    , userTable =
        { table = Table.init 1
        , changedUsers = SeqDict.empty
        , editingCell = Nothing
        , newUsers = Array.empty
        , deletedUsers = SeqSet.empty
        }
    , submitError = Nothing
    , publicVapidKey = Editable.init
    , privateVapidKey = Editable.init
    , openRouterKey = Editable.init
    , notifyAdminsToken = Editable.init
    , notifyAdminsBotUserId = Editable.init
    , postmarkKey = Editable.init
    , discordLinkLimit = Editable.init
    , slackLinkLimit = Editable.init
    , importBackendStatus = NotImportingBackend
    , exportProgress = Nothing
    , exportSubsetSelection = Nothing
    , websocketCloseEventsPage = 0
    , downloadingBackup = Nothing
    }


initForAdmin : { highlightLog : Maybe (Id ItemId) } -> Model
initForAdmin { highlightLog } =
    { highlightLog = highlightLog
    , copiedLogLink = Nothing
    , expandedSections = SeqSet.empty
    , expandedGuilds = SeqSet.empty
    , expandedDiscordGuilds = SeqSet.empty
    , expandedSlackWorkspaces = SeqSet.empty
    , userTable =
        { table = Table.init 1
        , changedUsers = SeqDict.empty
        , editingCell = Nothing
        , newUsers = Array.empty
        , deletedUsers = SeqSet.empty
        }
    , submitError = Nothing
    , publicVapidKey = Editable.init
    , privateVapidKey = Editable.init
    , openRouterKey = Editable.init
    , notifyAdminsToken = Editable.init
    , notifyAdminsBotUserId = Editable.init
    , postmarkKey = Editable.init
    , discordLinkLimit = Editable.init
    , slackLinkLimit = Editable.init
    , importBackendStatus = NotImportingBackend
    , exportProgress = Nothing
    , exportSubsetSelection = Nothing
    , websocketCloseEventsPage = 0
    , downloadingBackup = Nothing
    }


updateAdmin : Id UserId -> AdminChange -> AdminData -> LocalState -> LocalState
updateAdmin changedBy change adminData local =
    case change of
        ChangeUsers changes ->
            { local
                | adminData =
                    IsAdmin
                        { adminData
                            | users =
                                LocalState.updateAdminData
                                    (\users ->
                                        case applyChangesToBackendUsers changedBy changes users of
                                            Ok newUsers ->
                                                newUsers

                                            Err _ ->
                                                users
                                    )
                                    adminData.users
                        }
            }

        LogPageChanged pageIndex filledInByBackend ->
            { local
                | adminData =
                    IsAdmin
                        { adminData
                            | users =
                                LocalState.updateAdminData
                                    (NonemptyDict.updateIfExists
                                        changedBy
                                        (\user -> { user | lastLogPageViewed = pageIndex })
                                    )
                                    adminData.users
                            , logs = Pagination.setPage pageIndex filledInByBackend adminData.logs
                        }
            }

        LoadUsers filledInByBackend ->
            { local | adminData = IsAdmin { adminData | users = loadedAdminData filledInByBackend } }

        LoadGuilds filledInByBackend ->
            { local | adminData = IsAdmin { adminData | guilds = loadedAdminData filledInByBackend } }

        LoadDeletedGuilds filledInByBackend ->
            { local | adminData = IsAdmin { adminData | deletedGuilds = loadedAdminData filledInByBackend } }

        LoadDmChannels filledInByBackend ->
            { local | adminData = IsAdmin { adminData | dmChannels = loadedAdminData filledInByBackend } }

        LoadDiscordGuilds filledInByBackend ->
            { local | adminData = IsAdmin { adminData | discordGuilds = loadedAdminData filledInByBackend } }

        LoadDiscordDmChannels filledInByBackend ->
            { local | adminData = IsAdmin { adminData | discordDmChannels = loadedAdminData filledInByBackend } }

        LoadDiscordUsers filledInByBackend ->
            { local | adminData = IsAdmin { adminData | discordUsers = loadedAdminData filledInByBackend } }

        LoadSlackWorkspaces filledInByBackend ->
            { local | adminData = IsAdmin { adminData | slackWorkspaces = loadedAdminData filledInByBackend } }

        LoadSlackDmChannels filledInByBackend ->
            { local | adminData = IsAdmin { adminData | slackDmChannels = loadedAdminData filledInByBackend } }

        LoadSessions filledInByBackend ->
            { local | adminData = IsAdmin { adminData | sessions = loadedAdminData filledInByBackend } }

        LoadWebsocketCloseEvents filledInByBackend ->
            { local | adminData = IsAdmin { adminData | websocketCloseEvents = loadedAdminData filledInByBackend } }

        LoadOrphanedFiles filledInByBackend ->
            { local | adminData = IsAdmin { adminData | orphanedFiles = loadedAdminData filledInByBackend } }

        LoadToBackendLogs filledInByBackend ->
            { local | adminData = IsAdmin { adminData | toBackendLogs = loadedAdminData filledInByBackend } }

        LoadBackendMsgLogs filledInByBackend ->
            { local | adminData = IsAdmin { adminData | backendMsgLogs = loadedAdminData filledInByBackend } }

        SetEmailNotificationsEnabled isEnabled ->
            { local | adminData = IsAdmin { adminData | emailNotificationsEnabled = isEnabled } }

        SetSignupsEnabled isEnabled ->
            { local | adminData = IsAdmin { adminData | signupsEnabled = isEnabled } }

        SetDiscordLinkingEnabled isEnabled ->
            { local | adminData = IsAdmin { adminData | discordLinkingEnabled = isEnabled } }

        SetDiscordLinkLimit limit ->
            { local | adminData = IsAdmin { adminData | discordLinkLimit = limit } }

        SetSlackLinkingEnabled isEnabled ->
            { local | adminData = IsAdmin { adminData | slackLinkingEnabled = isEnabled } }

        SetSlackLinkLimit limit ->
            { local | adminData = IsAdmin { adminData | slackLinkLimit = limit } }

        SetPrivateVapidKey privateVapidKey ->
            { local | adminData = IsAdmin { adminData | privateVapidKey = privateVapidKey } }

        SetPublicVapidKey publicVapidKey ->
            { local | publicVapidKey = publicVapidKey }

        SetOpenRouterKey openRouterKey ->
            { local | adminData = IsAdmin { adminData | openRouterKey = openRouterKey } }

        SetNotifyAdminsToken notifyAdminsToken ->
            { local | adminData = IsAdmin { adminData | notifyAdminsToken = notifyAdminsToken } }

        SetNotifyAdminsBotUserId notifyAdminsBotUserId ->
            { local | adminData = IsAdmin { adminData | notifyAdminsBotUserId = notifyAdminsBotUserId } }

        SetPostmarkKey postmarkKey ->
            { local | adminData = IsAdmin { adminData | postmarkKey = postmarkKey } }

        DeleteDiscordDmChannel channelId ->
            { local
                | adminData =
                    IsAdmin
                        { adminData
                            | discordDmChannels =
                                LocalState.updateAdminData (SeqDict.remove channelId) adminData.discordDmChannels
                        }
            }

        DeleteDiscordGuild guildId ->
            { local
                | adminData =
                    IsAdmin
                        { adminData
                            | discordGuilds = LocalState.updateAdminData (SeqDict.remove guildId) adminData.discordGuilds
                        }
            }

        DeleteSlackWorkspace teamId ->
            { local
                | adminData =
                    IsAdmin
                        { adminData
                            | slackWorkspaces = LocalState.updateAdminData (SeqDict.remove teamId) adminData.slackWorkspaces
                        }
            }

        DeleteSlackDmChannel channelId ->
            { local
                | adminData =
                    IsAdmin
                        { adminData
                            | slackDmChannels = LocalState.updateAdminData (SeqDict.remove channelId) adminData.slackDmChannels
                        }
            }

        DeleteGuild guildId ->
            { local
                | adminData =
                    IsAdmin { adminData | guilds = LocalState.updateAdminData (SeqDict.remove guildId) adminData.guilds }
            }

        RestoreGuild guildId ->
            case adminData.deletedGuilds of
                AdminDataLoaded deletedGuilds ->
                    case SeqDict.get guildId deletedGuilds of
                        Just deletedGuild ->
                            { local
                                | adminData =
                                    IsAdmin
                                        { adminData
                                            | deletedGuilds = AdminDataLoaded (SeqDict.remove guildId deletedGuilds)
                                            , guilds =
                                                LocalState.updateAdminData
                                                    (SeqDict.insert
                                                        guildId
                                                        { name = deletedGuild.name
                                                        , channels = SeqDict.empty
                                                        , memberCount = deletedGuild.memberCount
                                                        , owner = deletedGuild.owner
                                                        }
                                                    )
                                                    adminData.guilds
                                        }
                            }

                        Nothing ->
                            local

                AdminDataLoading ->
                    local

                AdminDataNotLoaded ->
                    local

        StartReloadingDiscordGuildChannel time userId guildId channelId ->
            if LocalState.userIsLoadingDiscordChannel userId adminData.loadingDiscordChannels then
                local

            else
                { local
                    | adminData =
                        IsAdmin
                            { adminData
                                | loadingDiscordChannels =
                                    SeqDict.insert
                                        userId
                                        (LoadingDiscordGuildChannel
                                            time
                                            guildId
                                            channelId
                                            LoadingDiscordChannelMessages
                                        )
                                        adminData.loadingDiscordChannels
                            }
                }

        StartReloadingDiscordDmChannel time userId channelId ->
            if LocalState.userIsLoadingDiscordChannel userId adminData.loadingDiscordChannels then
                local

            else
                { local
                    | adminData =
                        IsAdmin
                            { adminData
                                | loadingDiscordChannels =
                                    SeqDict.insert
                                        userId
                                        (LoadingDiscordDmChannel time channelId LoadingDiscordChannelMessages)
                                        adminData.loadingDiscordChannels
                            }
                }

        ReloadDiscordGuild _ guildId toBeFilledInByBackend ->
            case toBeFilledInByBackend of
                FilledInByBackend (Ok roles) ->
                    { local
                        | adminData =
                            IsAdmin
                                { adminData
                                    | discordGuilds =
                                        LocalState.updateAdminData
                                            (SeqDict.updateIfExists
                                                guildId
                                                (\guild -> { guild | roles = rolesToDict roles })
                                            )
                                            adminData.discordGuilds
                                }
                    }

                _ ->
                    local

        DisconnectClient sessionIdHash clientId ->
            { local
                | adminData =
                    case disconnectClient sessionIdHash clientId (SeqDict.fromList adminData.connections) of
                        Ok ( _, connections ) ->
                            IsAdmin { adminData | connections = SeqDict.toList connections }

                        Err () ->
                            IsAdmin adminData
            }

        DeleteSession sessionIdHash ->
            { local
                | adminData =
                    IsAdmin
                        { adminData
                            | sessions = LocalState.updateAdminData (SeqDict.remove sessionIdHash) adminData.sessions
                        }
            }

        RegenerateServerSecret time ->
            { local
                | adminData =
                    IsAdmin
                        { adminData
                            | serverSecretRefreshedAt =
                                case time of
                                    EmptyPlaceholder ->
                                        BeingRegenerated

                                    FilledInByBackend result ->
                                        case result of
                                            Ok time2 ->
                                                NotBeingRegenerated (Just time2)

                                            Err error ->
                                                RegenerationFailed error
                        }
            }

        DeleteOrphanedFiles result ->
            { local
                | adminData =
                    IsAdmin
                        (case result of
                            EmptyPlaceholder ->
                                { adminData | deleteOrphanedFiles = DeletingOrphanedFiles }

                            FilledInByBackend (Ok deleted) ->
                                { adminData
                                    | deleteOrphanedFiles = NotDeletingOrphanedFiles
                                    , orphanedFiles =
                                        LocalState.updateAdminData
                                            (\orphanedFiles -> List.foldl SeqDict.remove orphanedFiles deleted)
                                            adminData.orphanedFiles
                                    , filesCount = adminData.filesCount - List.length deleted
                                }

                            FilledInByBackend (Err error) ->
                                { adminData | deleteOrphanedFiles = DeletingOrphanedFilesFailed error }
                        )
            }


rolesToDict : List Discord.Role -> SeqDict (Discord.Id Discord.RoleId) DiscordRole
rolesToDict roles =
    List.map
        (\role ->
            ( role.id
            , { name = role.name
              , description = role.description
              , permissions = role.permissions
              }
            )
        )
        roles
        |> SeqDict.fromList


disconnectClient :
    sessionId
    -> id
    -> SeqDict sessionId (NonemptyDict id v)
    -> Result () ( v, SeqDict sessionId (NonemptyDict id v) )
disconnectClient sessionId clientId connections =
    case SeqDict.get sessionId connections of
        Just clientIds ->
            case NonemptyDict.get clientId clientIds of
                Just connection ->
                    ( connection
                    , SeqDict.update
                        sessionId
                        (\_ -> NonemptyDict.toSeqDict clientIds |> SeqDict.remove clientId |> NonemptyDict.fromSeqDict)
                        connections
                    )
                        |> Ok

                Nothing ->
                    Err ()

        Nothing ->
            Err ()


{-| Admin data that the backend was asked for. The request itself is sent with an empty
placeholder, so seeing one here means the data is on its way.
-}
loadedAdminData : ToBeFilledInByBackend a -> AdminDataStatus a
loadedAdminData filledInByBackend =
    case filledInByBackend of
        FilledInByBackend data ->
            AdminDataLoaded data

        EmptyPlaceholder ->
            AdminDataLoading


type OutMsg
    = AdminChange AdminChange
    | AdminChanges (List AdminChange)
    | GoToHomepage
    | NoOutMsg
    | CopyToClipboard String


update :
    BrowserNavigation.Key
    -> Time.Posix
    -> AdminData
    -> LocalState
    -> Msg
    -> Model
    -> ( Model, Command FrontendOnly ToBackend Msg, OutMsg )
update navigationKey time adminData localState msg model =
    case msg of
        PressedLogPage index ->
            ( model, Command.none, LogPageChanged index EmptyPlaceholder |> AdminChange )

        PressedCopyLogLink logIndex ->
            let
                route : String
                route =
                    Env.domain ++ Route.encode (Route.AdminRoute { highlightLog = Just logIndex })
            in
            ( { model | copiedLogLink = Just logIndex }
            , Command.batch
                [ Ports.copyToClipboard route
                , BrowserNavigation.replaceUrl navigationKey route
                ]
            , NoOutMsg
            )

        PressedDisconnectClient sessionIdHash clientId ->
            ( model, Command.none, DisconnectClient sessionIdHash clientId |> AdminChange )

        PressedDeleteSession sessionIdHash ->
            ( model, Command.none, DeleteSession sessionIdHash |> AdminChange )

        PressedExpandSection section2 ->
            if SeqSet.member section2 model.expandedSections then
                ( { model | expandedSections = SeqSet.remove section2 model.expandedSections }
                , Command.none
                , NoOutMsg
                )

            else
                ( { model | expandedSections = SeqSet.insert section2 model.expandedSections }
                , Command.none
                , AdminChanges (sectionDataToLoad section2 adminData)
                )

        PressedEditCell userTableId column ->
            updateUserTable
                (\userTable ->
                    let
                        userTable2 : UserTable
                        userTable2 =
                            case userTable.editingCell of
                                Just editingCell ->
                                    applyEditCell userTable editingCell adminData

                                Nothing ->
                                    userTable

                        helper : EditedBackendUser -> ( UserTable, Command FrontendOnly ToBackend Msg, OutMsg )
                        helper change =
                            ( { userTable2
                                | editingCell =
                                    { userId = userTableId
                                    , column = column
                                    , text = localChangeToText column change
                                    }
                                        |> Just
                              }
                            , Dom.focus editCellTextInputId |> Task.attempt (\_ -> FocusedOnEditCell)
                            , NoOutMsg
                            )
                    in
                    case userTableId of
                        ExistingUserId userId ->
                            case SeqDict.get userId userTable2.changedUsers of
                                Just change ->
                                    helper change

                                Nothing ->
                                    case adminUser userId adminData of
                                        Just user ->
                                            userToEditUser user |> helper

                                        Nothing ->
                                            ( userTable2, Command.none, NoOutMsg )

                        NewUserId index ->
                            case Array.get index userTable2.newUsers of
                                Just change ->
                                    helper change

                                Nothing ->
                                    ( userTable2, Command.none, NoOutMsg )
                )
                model

        TypedEditCell text ->
            updateUserTable
                (\userTableState ->
                    ( case userTableState.editingCell of
                        Just editingCell ->
                            { userTableState | editingCell = Just { editingCell | text = text } }

                        Nothing ->
                            userTableState
                    , Command.none
                    , NoOutMsg
                    )
                )
                model

        EditCellLostFocus userId column ->
            updateUserTable
                (\userTable ->
                    ( case userTable.editingCell of
                        Just editingCell ->
                            if editingCell.userId == userId && editingCell.column == column then
                                applyEditCell userTable editingCell adminData

                            else
                                userTable

                        Nothing ->
                            userTable
                    , Command.none
                    , NoOutMsg
                    )
                )
                model

        FocusedOnEditCell ->
            ( model, Ports.textInputSelectAll editCellTextInputId, NoOutMsg )

        EnterKeyInEditCell userId column ->
            updateUserTable
                (\userTable ->
                    ( case userTable.editingCell of
                        Just editingCell ->
                            if editingCell.userId == userId && editingCell.column == column then
                                applyEditCell userTable editingCell adminData

                            else
                                userTable

                        Nothing ->
                            userTable
                    , Command.none
                    , NoOutMsg
                    )
                )
                model

        PressedSaveUserChanges ->
            let
                userTable2 : UserTable
                userTable2 =
                    case model.userTable.editingCell of
                        Just editingCell ->
                            applyEditCell model.userTable editingCell adminData

                        Nothing ->
                            model.userTable

                result : Result UsersChangeError (NonemptyDict (Id UserId) BackendUser)
                result =
                    case adminData.users of
                        AdminDataLoaded users ->
                            applyChangesToBackendUsers
                                localState.localUser.session.userId
                                { time = time
                                , newUsers = userTable2.newUsers
                                , deletedUsers = userTable2.deletedUsers
                                , changedUsers = userTable2.changedUsers
                                }
                                users

                        AdminDataLoading ->
                            Err InvalidChangesToUser

                        AdminDataNotLoaded ->
                            Err InvalidChangesToUser
            in
            case result of
                Ok _ ->
                    ( { model
                        | submitError = Nothing
                        , userTable =
                            { userTable2
                                | editingCell = Nothing
                                , changedUsers = SeqDict.empty
                                , newUsers = Array.empty
                                , deletedUsers = SeqSet.empty
                            }
                      }
                    , Command.none
                    , ChangeUsers
                        { time = time
                        , changedUsers = userTable2.changedUsers
                        , newUsers = userTable2.newUsers
                        , deletedUsers = userTable2.deletedUsers
                        }
                        |> AdminChange
                    )

                Err error ->
                    ( { model | submitError = Just error }, Command.none, NoOutMsg )

        TabKeyInEditCell shiftKeyHeld ->
            updateUserTable
                (\userTable ->
                    case userTable.editingCell of
                        Just editingCell ->
                            let
                                oldUserTable =
                                    userTable

                                userTable2 : UserTable
                                userTable2 =
                                    applyEditCell userTable editingCell adminData

                                column : UserColumn
                                column =
                                    if shiftKeyHeld then
                                        previousUserColumn editingCell.column

                                    else
                                        nextUserColumn editingCell.column
                            in
                            ( { userTable2
                                | editingCell =
                                    { userId = editingCell.userId
                                    , column = column
                                    , text =
                                        case editingCell.userId of
                                            ExistingUserId userId ->
                                                case adminUser userId adminData of
                                                    Just user ->
                                                        userToEditUser user
                                                            |> localChangeToText column

                                                    Nothing ->
                                                        ""

                                            NewUserId index ->
                                                case Array.get index oldUserTable.newUsers of
                                                    Just user ->
                                                        localChangeToText column user

                                                    Nothing ->
                                                        ""
                                    }
                                        |> Just
                              }
                            , Dom.focus editCellTextInputId |> Task.attempt (\_ -> FocusedOnEditCell)
                            , NoOutMsg
                            )

                        Nothing ->
                            ( userTable, Command.none, NoOutMsg )
                )
                model

        PressedResetUserChanges ->
            updateUserTable
                (\userTable ->
                    ( { userTable
                        | changedUsers = SeqDict.empty
                        , newUsers = Array.empty
                        , deletedUsers = SeqSet.empty
                      }
                    , Command.none
                    , NoOutMsg
                    )
                )
                model

        EscapeKeyInEditCell ->
            updateUserTable (\userTable -> ( { userTable | editingCell = Nothing }, Command.none, NoOutMsg )) model

        PressedAddUserRow ->
            updateUserTable
                (\userTable ->
                    ( { userTable
                        | newUsers =
                            Array.push
                                { name = ""
                                , email = ""
                                , isAdmin = False
                                , createdAt = time
                                , deleteAccountAt = Nothing
                                }
                                userTable.newUsers
                      }
                    , Command.none
                    , NoOutMsg
                    )
                )
                model

        PressedDeleteUser userTableId ->
            updateUserTable
                (\userTable ->
                    case userTableId of
                        ExistingUserId userId ->
                            ( { userTable
                                | deletedUsers = SeqSet.insert userId userTable.deletedUsers
                                , changedUsers = SeqDict.remove userId userTable.changedUsers
                              }
                            , Command.none
                            , NoOutMsg
                            )

                        NewUserId index ->
                            ( { userTable | newUsers = Array.Extra.removeAt index userTable.newUsers }
                            , Command.none
                            , NoOutMsg
                            )
                )
                model

        PressedResetUser userId ->
            updateUserTable
                (\userTable ->
                    ( { userTable
                        | changedUsers = SeqDict.remove userId userTable.changedUsers
                        , deletedUsers = SeqSet.remove userId userTable.deletedUsers
                      }
                    , Command.none
                    , NoOutMsg
                    )
                )
                model

        UserTableMsg tableMsg ->
            updateUserTable
                (\userTable -> ( { userTable | table = Table.update tableMsg userTable.table }, Command.none, NoOutMsg ))
                model

        ToggledEmailNotifications isChecked ->
            ( model, Command.none, AdminChange (SetEmailNotificationsEnabled isChecked) )

        ToggledSignupsEnabled isChecked ->
            ( model, Command.none, AdminChange (SetSignupsEnabled isChecked) )

        ToggledDiscordLinkingEnabled isChecked ->
            ( model, Command.none, AdminChange (SetDiscordLinkingEnabled isChecked) )

        ToggledSlackLinkingEnabled isChecked ->
            ( model, Command.none, AdminChange (SetSlackLinkingEnabled isChecked) )

        ToggleIsAdmin userTableId isAdmin ->
            updateUserTable
                (\userTableState ->
                    ( handleTogglingAdmin userTableId userTableState isAdmin adminData
                    , Command.none
                    , NoOutMsg
                    )
                )
                model

        PressedDeleteDiscordDmChannel channelId ->
            ( model, Command.none, AdminChange (DeleteDiscordDmChannel channelId) )

        PressedDeleteDiscordGuild guildId ->
            ( model, Command.none, AdminChange (DeleteDiscordGuild guildId) )

        PressedDeleteSlackWorkspace teamId ->
            ( model, Command.none, AdminChange (DeleteSlackWorkspace teamId) )

        PressedDeleteSlackDmChannel channelId ->
            ( model, Command.none, AdminChange (DeleteSlackDmChannel channelId) )

        PressedExpandSlackWorkspace teamId ->
            ( { model
                | expandedSlackWorkspaces =
                    if SeqSet.member teamId model.expandedSlackWorkspaces then
                        SeqSet.remove teamId model.expandedSlackWorkspaces

                    else
                        SeqSet.insert teamId model.expandedSlackWorkspaces
              }
            , Command.none
            , NoOutMsg
            )

        PressedExpandDiscordGuild guildId ->
            ( { model
                | expandedDiscordGuilds =
                    if SeqSet.member guildId model.expandedDiscordGuilds then
                        SeqSet.remove guildId model.expandedDiscordGuilds

                    else
                        SeqSet.insert guildId model.expandedDiscordGuilds
              }
            , Command.none
            , NoOutMsg
            )

        PressedExpandGuild guildId ->
            ( { model
                | expandedGuilds =
                    if SeqSet.member guildId model.expandedGuilds then
                        SeqSet.remove guildId model.expandedGuilds

                    else
                        SeqSet.insert guildId model.expandedGuilds
              }
            , Command.none
            , NoOutMsg
            )

        PressedDeleteGuild guildId ->
            ( model, Command.none, AdminChange (DeleteGuild guildId) )

        PressedRestoreGuild guildId ->
            ( model, Command.none, AdminChange (RestoreGuild guildId) )

        PublicVapidKeyEditableMsg editableMsg ->
            case editableMsg of
                Editable.Edit editable ->
                    ( { model | publicVapidKey = editable }, Command.none, NoOutMsg )

                Editable.PressedAcceptEdit value ->
                    ( model, Command.none, SetPublicVapidKey value |> AdminChange )

        PrivateVapidKeyEditableMsg editableMsg ->
            case editableMsg of
                Editable.Edit editable ->
                    ( { model | privateVapidKey = editable }, Command.none, NoOutMsg )

                Editable.PressedAcceptEdit value ->
                    ( model, Command.none, SetPrivateVapidKey value |> AdminChange )

        OpenRouterKeyEditableMsg editableMsg ->
            case editableMsg of
                Editable.Edit editable ->
                    ( { model | openRouterKey = editable }, Command.none, NoOutMsg )

                Editable.PressedAcceptEdit value ->
                    ( model, Command.none, SetOpenRouterKey value |> AdminChange )

        NotifyAdminsTokenEditableMsg editableMsg ->
            case editableMsg of
                Editable.Edit editable ->
                    ( { model | notifyAdminsToken = editable }, Command.none, NoOutMsg )

                Editable.PressedAcceptEdit value ->
                    ( model, Command.none, SetNotifyAdminsToken value |> AdminChange )

        NotifyAdminsBotUserIdEditableMsg editableMsg ->
            case editableMsg of
                Editable.Edit editable ->
                    ( { model | notifyAdminsBotUserId = editable }, Command.none, NoOutMsg )

                Editable.PressedAcceptEdit value ->
                    ( model, Command.none, SetNotifyAdminsBotUserId value |> AdminChange )

        PostmarkKeyEditableMsg editableMsg ->
            case editableMsg of
                Editable.Edit editable ->
                    ( { model | postmarkKey = editable }, Command.none, NoOutMsg )

                Editable.PressedAcceptEdit value ->
                    ( model, Command.none, SetPostmarkKey value |> AdminChange )

        DiscordLinkLimitEditableMsg editableMsg ->
            case editableMsg of
                Editable.Edit editable ->
                    ( { model | discordLinkLimit = editable }, Command.none, NoOutMsg )

                Editable.PressedAcceptEdit value ->
                    ( model, Command.none, SetDiscordLinkLimit value |> AdminChange )

        SlackLinkLimitEditableMsg editableMsg ->
            case editableMsg of
                Editable.Edit editable ->
                    ( { model | slackLinkLimit = editable }, Command.none, NoOutMsg )

                Editable.PressedAcceptEdit value ->
                    ( model, Command.none, SetSlackLinkLimit value |> AdminChange )

        PressedHomepageLink ->
            ( model, Command.none, GoToHomepage )

        PressedReloadDiscordChannel currentUserId guildId channelId ->
            ( model, Command.none, StartReloadingDiscordGuildChannel time currentUserId guildId channelId |> AdminChange )

        PressedReloadDiscordDmChannel currentUserId channelId ->
            ( model, Command.none, StartReloadingDiscordDmChannel time currentUserId channelId |> AdminChange )

        PressedReloadDiscordGuild currentUserId guildId ->
            ( model, Command.none, ReloadDiscordGuild currentUserId guildId EmptyPlaceholder |> AdminChange )

        PressedCopyText string ->
            ( model, Command.none, CopyToClipboard string )

        TypedInReadOnlyTextInput ->
            ( model, Command.none, NoOutMsg )

        PressedExportBackend ->
            ( { model | exportProgress = Just ExportStarting }
            , Lamdera.sendToBackend (ExportBackendRequest ExportAll)
            , NoOutMsg
            )

        PressedSendTypeThatIsAlwaysInvalid ->
            ( model
            , Lamdera.sendToBackend (TypeThatIsAlwaysInvalidRequest TypeThatIsAlwaysInvalid)
            , NoOutMsg
            )

        PressedDownloadLastBackup ->
            ( { model | downloadingBackup = Nothing }
            , Lamdera.sendToBackend DownloadLastBackupRequest
            , NoOutMsg
            )

        PressedExportSubsetBackend ->
            ( { model
                | exportSubsetSelection =
                    Just
                        { guilds = SeqSet.empty
                        , dmChannels = SeqSet.empty
                        , discordGuilds = SeqSet.empty
                        , discordDmChannels = SeqSet.empty
                        }
              }
            , Command.none
            , AdminChanges
                (loadIfNeeded adminData.users (LoadUsers EmptyPlaceholder)
                    ++ loadIfNeeded adminData.guilds (LoadGuilds EmptyPlaceholder)
                    ++ loadIfNeeded adminData.dmChannels (LoadDmChannels EmptyPlaceholder)
                    ++ loadIfNeeded adminData.discordGuilds (LoadDiscordGuilds EmptyPlaceholder)
                    ++ loadIfNeeded adminData.discordDmChannels (LoadDiscordDmChannels EmptyPlaceholder)
                    ++ loadIfNeeded adminData.discordUsers (LoadDiscordUsers EmptyPlaceholder)
                )
            )

        ToggledExportSubsetGuild guildId isChecked ->
            ( { model
                | exportSubsetSelection =
                    Maybe.map
                        (\selection ->
                            { selection | guilds = setMember isChecked guildId selection.guilds }
                        )
                        model.exportSubsetSelection
              }
            , Command.none
            , NoOutMsg
            )

        ToggledExportSubsetDmChannel channelId isChecked ->
            ( { model
                | exportSubsetSelection =
                    Maybe.map
                        (\selection ->
                            { selection | dmChannels = setMember isChecked channelId selection.dmChannels }
                        )
                        model.exportSubsetSelection
              }
            , Command.none
            , NoOutMsg
            )

        ToggledExportSubsetDiscordGuild guildId isChecked ->
            ( { model
                | exportSubsetSelection =
                    Maybe.map
                        (\selection ->
                            { selection | discordGuilds = setMember isChecked guildId selection.discordGuilds }
                        )
                        model.exportSubsetSelection
              }
            , Command.none
            , NoOutMsg
            )

        ToggledExportSubsetDiscordDmChannel channelId isChecked ->
            ( { model
                | exportSubsetSelection =
                    Maybe.map
                        (\selection ->
                            { selection | discordDmChannels = setMember isChecked channelId selection.discordDmChannels }
                        )
                        model.exportSubsetSelection
              }
            , Command.none
            , NoOutMsg
            )

        PressedConfirmExportSubset ->
            case model.exportSubsetSelection of
                Just selection ->
                    ( { model | exportProgress = Just ExportStarting, exportSubsetSelection = Nothing }
                    , Lamdera.sendToBackend (ExportBackendRequest (ExportSubset selection))
                    , NoOutMsg
                    )

                Nothing ->
                    ( model, Command.none, NoOutMsg )

        PressedCancelExportSubset ->
            ( { model | exportSubsetSelection = Nothing }, Command.none, NoOutMsg )

        PressedImportBackend ->
            case model.importBackendStatus of
                ImportingBackend _ ->
                    ( model, Command.none, NoOutMsg )

                _ ->
                    ( model, Effect.File.Select.file [] ImportBackendFileSelected, NoOutMsg )

        ImportBackendFileSelected file ->
            ( model
            , Task.perform GotImportBackendFileContent (File.toBytes file)
            , NoOutMsg
            )

        GotImportBackendFileContent content ->
            let
                ( chunk, remainingBytes ) =
                    splitOffChunk importBackendChunkSize content
            in
            ( { model
                | importBackendStatus =
                    ImportingBackend
                        { remainingBytes = remainingBytes
                        , sentBytes = Bytes.width chunk
                        , totalBytes = Bytes.width content
                        }
              }
            , Lamdera.sendToBackend (ImportBackendChunkRequest { totalBytes = Bytes.width content, offset = 0 } chunk)
            , NoOutMsg
            )

        PressedRegenerateServerSecret ->
            ( model, Command.none, AdminChange (RegenerateServerSecret EmptyPlaceholder) )

        PressedDeleteOrphanedFiles ->
            ( model, Command.none, AdminChange (DeleteOrphanedFiles EmptyPlaceholder) )

        PressedWebsocketCloseEventsPage page ->
            ( { model | websocketCloseEventsPage = page }, Command.none, NoOutMsg )


handleTogglingAdmin : UserTableId -> UserTable -> Bool -> AdminData -> UserTable
handleTogglingAdmin userTableId userTableState isAdmin adminData =
    case userTableId of
        ExistingUserId userId ->
            { userTableState
                | changedUsers =
                    SeqDict.update
                        userId
                        (\maybe ->
                            case maybe of
                                Just change ->
                                    Just { change | isAdmin = isAdmin }

                                Nothing ->
                                    case adminUser userId adminData of
                                        Just user ->
                                            let
                                                change : EditedBackendUser
                                                change =
                                                    userToEditUser user
                                            in
                                            Just { change | isAdmin = isAdmin }

                                        Nothing ->
                                            Nothing
                        )
                        userTableState.changedUsers
            }

        NewUserId index ->
            { userTableState
                | newUsers =
                    Array.Extra.update
                        index
                        (\newUser -> { newUser | isAdmin = isAdmin })
                        userTableState.newUsers
            }


applyEditCell : UserTable -> EditingCell -> AdminData -> UserTable
applyEditCell userTable editingCell adminData =
    case editingCell.userId of
        ExistingUserId userId ->
            case adminUser userId adminData of
                Just user ->
                    { userTable
                        | changedUsers =
                            SeqDict.update
                                userId
                                (\maybeChange ->
                                    let
                                        changeA : EditedBackendUser
                                        changeA =
                                            Maybe.withDefault
                                                (userToEditUser
                                                    user
                                                )
                                                maybeChange

                                        changeB : EditedBackendUser
                                        changeB =
                                            updateEditUserField editingCell.column editingCell.text changeA
                                    in
                                    if maybeChange == Nothing && changeB == changeA then
                                        Nothing

                                    else
                                        Just changeB
                                )
                                userTable.changedUsers
                        , editingCell = Nothing
                        , deletedUsers = SeqSet.remove userId userTable.deletedUsers
                    }

                Nothing ->
                    userTable

        NewUserId index ->
            { userTable
                | newUsers =
                    Array.Extra.update
                        index
                        (updateEditUserField editingCell.column editingCell.text)
                        userTable.newUsers
                , editingCell = Nothing
            }


updateEditUserField : UserColumn -> String -> EditedBackendUser -> EditedBackendUser
updateEditUserField userColumn text change =
    case userColumn of
        NameColumn ->
            { change | name = text }

        EmailAddressColumn ->
            { change | email = text }


nextUserColumn : UserColumn -> UserColumn
nextUserColumn column =
    case column of
        NameColumn ->
            EmailAddressColumn

        EmailAddressColumn ->
            NameColumn


previousUserColumn : UserColumn -> UserColumn
previousUserColumn column =
    case column of
        NameColumn ->
            EmailAddressColumn

        EmailAddressColumn ->
            NameColumn


{-| A user the admin page has been sent. The user table is what the rest of the page names
users from, so before it has been opened there is nothing to look them up in.
-}
adminUser : Id UserId -> AdminData -> Maybe BackendUser
adminUser userId adminData =
    case adminData.users of
        AdminDataLoaded users ->
            NonemptyDict.get userId users

        AdminDataLoading ->
            Nothing

        AdminDataNotLoaded ->
            Nothing


userToEditUser : BackendUser -> EditedBackendUser
userToEditUser user =
    { name = PersonName.toString user.name
    , email =
        case user.email of
            UserHasEmail email ->
                EmailAddress.toString email

            DeletedUser ->
                ""
    , isAdmin = user.isAdmin
    , createdAt = user.createdAt
    , deleteAccountAt = user.deleteAccountAt
    }


updateUserTable :
    (UserTable -> ( UserTable, Command FrontendOnly ToBackend Msg, OutMsg ))
    -> Model
    -> ( Model, Command FrontendOnly ToBackend Msg, OutMsg )
updateUserTable updateFunc model =
    let
        ( userTable, cmd, localChange ) =
            updateFunc model.userTable
    in
    ( { model | userTable = userTable }, cmd, localChange )


updateFromBackend : ToFrontend -> Model -> ( Model, Command FrontendOnly ToBackend Msg )
updateFromBackend toFrontend model =
    case toFrontend of
        ExportBackendProgress _ progress ->
            ( { model | exportProgress = Just progress }, Command.none )

        ExportBackendFinished ->
            ( { model | exportProgress = Nothing }, Command.none )

        DownloadLastBackupChunk contents totalBytes chunk ->
            let
                chunks : List Bytes
                chunks =
                    chunk
                        :: (case model.downloadingBackup of
                                Just downloading ->
                                    downloading.chunks

                                Nothing ->
                                    []
                           )

                receivedBytes : Int
                receivedBytes =
                    List.foldl (\bytes total -> Bytes.width bytes + total) 0 chunks
            in
            if receivedBytes >= totalBytes then
                ( { model | downloadingBackup = Nothing }
                , Effect.File.Download.bytes
                    (case contents of
                        FullBackup ->
                            "backend-export.bin"

                        SubsetBackup ->
                            "backend-export-subset.bin"
                    )
                    "application/octet-stream"
                    (List.reverse chunks
                        |> List.map Bytes.Encode.bytes
                        |> Bytes.Encode.sequence
                        |> Bytes.Encode.encode
                    )
                )

            else
                ( { model
                    | downloadingBackup =
                        Just
                            { totalBytes = totalBytes
                            , receivedBytes = receivedBytes
                            , chunks = chunks
                            }
                  }
                , Command.none
                )

        ImportBackendChunkReceived receivedBytes ->
            case model.importBackendStatus of
                ImportingBackend importing ->
                    if receivedBytes == importing.sentBytes then
                        let
                            ( chunk, remainingBytes ) =
                                splitOffChunk importBackendChunkSize importing.remainingBytes
                        in
                        ( { model
                            | importBackendStatus =
                                ImportingBackend
                                    { importing
                                        | remainingBytes = remainingBytes
                                        , sentBytes = importing.sentBytes + Bytes.width chunk
                                    }
                          }
                        , Lamdera.sendToBackend
                            (ImportBackendChunkRequest
                                { totalBytes = importing.totalBytes, offset = importing.sentBytes }
                                chunk
                            )
                        )

                    else
                        ( { model | importBackendStatus = ImportBackendFailed }, Command.none )

                _ ->
                    ( model, Command.none )

        ImportBackendResponse result ->
            case result of
                Ok () ->
                    ( { model | importBackendStatus = ImportedBackendSuccessfully }, Command.none )

                Err () ->
                    ( { model | importBackendStatus = ImportBackendFailed }, Command.none )


logSectionId : HtmlId
logSectionId =
    Dom.id "Pages.Admin_logSection"


deleteUserButtonId : UserTableId -> HtmlId
deleteUserButtonId userTableId =
    "Admin_deleteUserButton_" ++ userTableIdToDomId userTableId |> Dom.id


deleteGuildButtonId : Id GuildId -> HtmlId
deleteGuildButtonId guildId =
    "Admin_deleteGuildButton_" ++ Id.toString guildId |> Dom.id


restoreGuildButtonId : Id GuildId -> HtmlId
restoreGuildButtonId guildId =
    "Admin_restoreGuildButton_" ++ Id.toString guildId |> Dom.id


deleteDiscordGuildButtonId : Discord.Id Discord.GuildId -> HtmlId
deleteDiscordGuildButtonId guildId =
    "Admin_deleteDiscordGuildButton_" ++ Discord.idToString guildId |> Dom.id


deleteSlackDmChannelButtonId : Slack.Id Slack.DmChannelId -> HtmlId
deleteSlackDmChannelButtonId channelId =
    "Admin_deleteSlackDmChannelButton_" ++ Slack.idToString channelId |> Dom.id


expandSlackWorkspaceButtonId : Slack.Id Slack.TeamId -> HtmlId
expandSlackWorkspaceButtonId teamId =
    "Admin_expandSlackWorkspaceButton_" ++ Slack.idToString teamId |> Dom.id


deleteSlackWorkspaceButtonId : Slack.Id Slack.TeamId -> HtmlId
deleteSlackWorkspaceButtonId teamId =
    "Admin_deleteSlackWorkspaceButton_" ++ Slack.idToString teamId |> Dom.id


deleteDiscordDmChannelButtonId : Discord.Id Discord.PrivateChannelId -> HtmlId
deleteDiscordDmChannelButtonId channelId =
    "Admin_deleteDiscordDmChannelButton_" ++ Discord.idToString channelId |> Dom.id


pendingChangesText : AdminChange -> String
pendingChangesText change =
    case change of
        ChangeUsers _ ->
            "Changed users via admin page"

        LogPageChanged pageId _ ->
            "Switched to log page " ++ Id.toString pageId

        LoadUsers _ ->
            "Loading users in admin page"

        LoadGuilds _ ->
            "Loading guilds in admin page"

        LoadDeletedGuilds _ ->
            "Loading deleted guilds in admin page"

        LoadDmChannels _ ->
            "Loading DM channels in admin page"

        LoadDiscordGuilds _ ->
            "Loading Discord guilds in admin page"

        LoadDiscordDmChannels _ ->
            "Loading Discord DM channels in admin page"

        LoadDiscordUsers _ ->
            "Loading Discord users in admin page"

        LoadSlackWorkspaces _ ->
            "Loading Slack workspaces in admin page"

        LoadSlackDmChannels _ ->
            "Loading Slack DM channels in admin page"

        LoadSessions _ ->
            "Loading sessions in admin page"

        LoadWebsocketCloseEvents _ ->
            "Loading websocket close events in admin page"

        LoadOrphanedFiles _ ->
            "Loading orphaned files in admin page"

        LoadToBackendLogs _ ->
            "Loading toBackend logs in admin page"

        LoadBackendMsgLogs _ ->
            "Loading backendMsg logs in admin page"

        SetEmailNotificationsEnabled isEnabled ->
            if isEnabled then
                "Enabled email notifications"

            else
                "Disabled email notifications"

        SetSignupsEnabled isEnabled ->
            if isEnabled then
                "Enabled sign ups"

            else
                "Disabled sign ups"

        SetDiscordLinkingEnabled isEnabled ->
            if isEnabled then
                "Enabled Discord account linking"

            else
                "Disabled Discord account linking"

        SetDiscordLinkLimit (Just limit) ->
            "Set linked Discord user limit to " ++ String.fromInt limit

        SetDiscordLinkLimit Nothing ->
            "Removed linked Discord user limit"

        SetSlackLinkingEnabled isEnabled ->
            if isEnabled then
                "Enabled Slack account linking"

            else
                "Disabled Slack account linking"

        SetSlackLinkLimit (Just limit) ->
            "Set linked Slack user limit to " ++ String.fromInt limit

        SetSlackLinkLimit Nothing ->
            "Removed linked Slack user limit"

        SetPrivateVapidKey _ ->
            "Set private vapid key"

        SetPublicVapidKey _ ->
            "Set public vapid key"

        SetOpenRouterKey _ ->
            "Set OpenRouter key"

        SetNotifyAdminsToken _ ->
            "Set notify admins token"

        SetNotifyAdminsBotUserId _ ->
            "Set notify admins bot user id"

        SetPostmarkKey _ ->
            "Set Postmark key"

        DeleteDiscordDmChannel _ ->
            "Deleted Discord DM channel"

        DeleteDiscordGuild _ ->
            "Deleted Discord guild"

        DeleteSlackWorkspace _ ->
            "Deleted Slack workspace"

        DeleteSlackDmChannel _ ->
            "Deleted Slack DM channel"

        DeleteGuild _ ->
            "Deleted guild"

        RestoreGuild _ ->
            "Restored guild"

        StartReloadingDiscordGuildChannel _ _ _ _ ->
            "Reset Discord channel"

        StartReloadingDiscordDmChannel _ _ _ ->
            "Reset Discord DM channel"

        ReloadDiscordGuild _ _ _ ->
            "Reloaded Discord guild roles and channel permissions"

        DisconnectClient _ _ ->
            "Disconnect client"

        DeleteSession _ ->
            "Deleted session"

        RegenerateServerSecret _ ->
            "Regenerate server secret"

        DeleteOrphanedFiles _ ->
            "Delete orphaned files"


view : Bool -> Maybe Int -> Time.Posix -> LocalState -> AdminData -> Model -> Element Msg
view isMobile2 version time local adminData model =
    Ui.el
        [ Ui.scrollable
        , Ui.background MyUi.background3
        , Ui.paddingWith { left = 0, right = 0, top = local.localUser.safeAreaInsetTop, bottom = local.localUser.safeAreaInsetBottom }
        , Ui.heightMin 0
        ]
        (MyUi.column
            [ Ui.paddingWith { left = 8, right = 8, top = 16, bottom = 64 } ]
            [ Ui.row
                []
                [ MyUi.simpleButton (Dom.id "admin_goToHomepage") PressedHomepageLink (Ui.text "Go to homepage")
                , Ui.el
                    [ Ui.alignRight, Ui.width Ui.shrink ]
                    (case version of
                        Just version2 ->
                            Ui.text ("Version " ++ String.fromInt version2)

                        Nothing ->
                            Ui.text "Version unknown"
                    )
                ]
            , adminData.vulnerabilityChecks |> Ui.text
            , Ui.Lazy.lazy5 userSection isMobile2 local.localUser.timezone model.expandedSections adminData model
            , Ui.Lazy.lazy4 guildsSection isMobile2 model.expandedSections model.expandedGuilds adminData
            , Ui.Lazy.lazy3 deletedGuildsSection isMobile2 model.expandedSections adminData
            , Ui.Lazy.lazy4 discordGuildsSection isMobile2 model.expandedSections model.expandedDiscordGuilds adminData
            , Ui.Lazy.lazy4 slackWorkspacesSection isMobile2 model.expandedSections model.expandedSlackWorkspaces adminData
            , Ui.Lazy.lazy3 dmChannelsSection isMobile2 model.expandedSections adminData
            , Ui.Lazy.lazy3 discordDmChannelsSection isMobile2 model.expandedSections adminData
            , Ui.Lazy.lazy3 slackDmChannelsSection isMobile2 model.expandedSections adminData
            , Ui.Lazy.lazy3 discordUsersSection isMobile2 model.expandedSections adminData
            , Ui.Lazy.lazy5 logSection isMobile2 local.localUser model.expandedSections adminData model
            , Ui.Lazy.lazy5 apiKeysSection isMobile2 local model.expandedSections adminData model
            , Ui.Lazy.lazy4 connectionsSection isMobile2 local.localUser.timezone model.expandedSections adminData
            , Ui.Lazy.lazy4 sessionsSection isMobile2 local.localUser.timezone model.expandedSections adminData
            , websocketCloseEventsSection isMobile2 time local.localUser.timezone model.expandedSections adminData model
            , Ui.Lazy.lazy3 wordSpellingGameSwedishSection isMobile2 model.expandedSections adminData
            , Ui.Lazy.lazy3 filesSection isMobile2 model.expandedSections adminData
            , Ui.Lazy.lazy3 stickersAndEmojisSection isMobile2 local model.expandedSections
            , Ui.Lazy.lazy4 updateLogsSection isMobile2 time model.expandedSections adminData
            , Ui.Lazy.lazy5 exportSection isMobile2 local.localUser.timezone model.expandedSections adminData model
            ]
        )


connectionsSection : Bool -> Time.Zone -> SeqSet AdminUiSection -> AdminData -> Element Msg
connectionsSection isMobile timezone expandedSections adminData =
    section
        isMobile
        expandedSections
        ConnectionsSection
        [ if List.isEmpty adminData.connections then
            Ui.text "No connections"

          else
            Ui.column
                [ Ui.spacing 16 ]
                (List.map
                    (\( sessionIdHash, clients ) ->
                        Ui.column
                            [ Ui.spacing 2 ]
                            [ Ui.el [ Ui.Font.bold, Ui.Font.size 14 ] (Ui.text ("Session hash: " ++ SessionIdHash.toString sessionIdHash))
                            , Ui.column
                                [ Ui.paddingWith { left = 16, right = 0, top = 0, bottom = 0 }, Ui.spacing 2 ]
                                (List.map
                                    (\( clientId, data ) ->
                                        Ui.column
                                            [ Ui.spacing 2, Ui.Font.size 14, Ui.widthMax 600 ]
                                            [ Ui.row
                                                [ Ui.spacing 8 ]
                                                [ Ui.text ("Client: " ++ Lamdera.clientIdToString clientId)
                                                , (case data.lastRequest of
                                                    LastRequest time ->
                                                        "Last request: "
                                                            ++ MyUi.datestamp timezone time
                                                            ++ " "
                                                            ++ MyUi.timestamp time timezone
                                                            |> Ui.text

                                                    NoRequestsMade ->
                                                        Ui.text "No requests made"
                                                  )
                                                    |> Ui.el [ Ui.alignRight, Ui.width Ui.shrink ]
                                                , MyUi.deleteButton
                                                    (Dom.id ("admin_disconnectClient_" ++ Lamdera.clientIdToString clientId))
                                                    (PressedDisconnectClient sessionIdHash clientId)
                                                ]
                                            , Ui.text ("Viewing: " ++ viewingToString adminData data.currentlyViewing)
                                            ]
                                    )
                                    (NonemptyDict.toList clients)
                                )
                            ]
                    )
                    adminData.connections
                )
        ]


{-| What a connection currently has open, written out for the connections section. Ids are
resolved to guild, channel and user names where the admin data has them, and fall back to
the raw id when it doesn't (a guild that was deleted, a Discord user that was never loaded).
-}
viewingToString : AdminData -> Viewing -> String
viewingToString adminData viewing =
    case viewing of
        Viewing_Dm data ->
            "DM with " ++ viewingUserName adminData data.id.otherUserId

        Viewing_DmThread data ->
            "DM with "
                ++ viewingUserName adminData data.id.otherUserId
                ++ ", thread "
                ++ Id.toString data.id.threadId

        Viewing_DiscordDm data ->
            "Discord DM " ++ viewingDiscordDmName adminData data.id.currentUserId data.id.channelId

        Viewing_Channel data ->
            viewingChannelName adminData data.id.guildId data.id.channelId

        Viewing_ChannelThread data ->
            viewingChannelName adminData data.id.guildId data.id.channelId
                ++ ", thread "
                ++ Id.toString data.id.threadId

        Viewing_DiscordChannel data ->
            "Discord " ++ viewingDiscordChannelName adminData data.id.guildId data.id.channelId

        Viewing_DiscordChannelThread data ->
            "Discord "
                ++ viewingDiscordChannelName adminData data.id.guildId data.id.channelId
                ++ ", thread "
                ++ Id.toString data.id.threadId

        Viewing_SlackChannel data ->
            "Slack channel " ++ Slack.idToString data.id.channelId

        Viewing_SlackDm data ->
            "Slack DM " ++ Slack.idToString data.id.channelId

        Viewing_SlackChannelThread data ->
            "Slack channel " ++ Slack.idToString data.id.channelId ++ " thread " ++ Id.toString data.threadId

        Viewing_SlackDmThread data ->
            "Slack DM " ++ Slack.idToString data.id.channelId ++ " thread " ++ Id.toString data.threadId

        Viewing_None ->
            "Nothing"

        Viewing_Overview ->
            "Unread overview"


viewingUserName : AdminData -> Id UserId -> String
viewingUserName adminData userId =
    case adminUser userId adminData of
        Just user ->
            PersonName.toString user.name

        Nothing ->
            "user " ++ Id.toString userId


viewingDiscordUserName : AdminData -> Discord.Id Discord.UserId -> String
viewingDiscordUserName adminData discordUserId =
    case LocalState.getAdminData discordUserId adminData.discordUsers of
        Just (FullData_ForAdmin data) ->
            data.user.username

        Just (BasicData_ForAdmin data) ->
            data.user.username

        Just (NeedsAuthAgain_ForAdmin data) ->
            data.user.username

        Nothing ->
            "user " ++ Discord.idToString discordUserId


viewingChannelName : AdminData -> Id GuildId -> Id ChannelId -> String
viewingChannelName adminData guildId channelId =
    case LocalState.getAdminData guildId adminData.guilds of
        Just guild ->
            GuildName.toString guild.name
                ++ " #"
                ++ (case SeqDict.get channelId guild.channels of
                        Just channel ->
                            ChannelName.toString channel.name

                        Nothing ->
                            Id.toString channelId
                   )

        Nothing ->
            "guild " ++ Id.toString guildId ++ " #" ++ Id.toString channelId


viewingDiscordChannelName : AdminData -> Discord.Id Discord.GuildId -> Discord.Id Discord.ChannelId -> String
viewingDiscordChannelName adminData guildId channelId =
    case LocalState.getAdminData guildId adminData.discordGuilds of
        Just guild ->
            GuildName.toString guild.name
                ++ " #"
                ++ (case SeqDict.get channelId guild.channels of
                        Just channel ->
                            ChannelName.toString channel.name

                        Nothing ->
                            Discord.idToString channelId
                   )

        Nothing ->
            "guild " ++ Discord.idToString guildId ++ " #" ++ Discord.idToString channelId


{-| Names the Discord DM by whoever is in it besides the user looking at it, since Discord DM
channels don't have names of their own.
-}
viewingDiscordDmName : AdminData -> Discord.Id Discord.UserId -> Discord.Id Discord.PrivateChannelId -> String
viewingDiscordDmName adminData currentUserId channelId =
    case LocalState.getAdminData channelId adminData.discordDmChannels of
        Just channel ->
            case
                NonemptyDict.keys channel.members
                    |> List.Nonempty.toList
                    |> List.filter (\discordUserId -> discordUserId /= currentUserId)
                    |> List.map (viewingDiscordUserName adminData)
            of
                [] ->
                    Discord.idToString channelId

                names ->
                    "with " ++ String.join ", " names

        Nothing ->
            Discord.idToString channelId


sessionsSection : Bool -> Time.Zone -> SeqSet AdminUiSection -> AdminData -> Element Msg
sessionsSection isMobile timezone expandedSections adminData =
    section
        isMobile
        expandedSections
        SessionsSection
        [ case adminData.sessions of
            AdminDataNotLoaded ->
                Ui.text loadingText

            AdminDataLoading ->
                Ui.text loadingText

            AdminDataLoaded sessions ->
                if SeqDict.isEmpty sessions then
                    Ui.text "No sessions"

                else
                    Ui.column
                        [ Ui.spacing 8 ]
                        (List.map
                            (\( sessionIdHash, session ) ->
                                Ui.column
                                    [ Ui.spacing 2, Ui.Font.size 14, Ui.widthMax 600 ]
                                    [ Ui.row
                                        [ Ui.spacing 8 ]
                                        [ Ui.el [ Ui.Font.bold ] (Ui.text ("Session hash: " ++ SessionIdHash.toString sessionIdHash))
                                        , MyUi.deleteButton
                                            (Dom.id ("admin_deleteSession_" ++ SessionIdHash.toString sessionIdHash))
                                            (PressedDeleteSession sessionIdHash)
                                        ]
                                    , Ui.text ("User ID: " ++ Id.toString session.userId)
                                    , Ui.text ("Notifications: " ++ notificationModeToString session.notificationMode)
                                    , Ui.text ("Push subscription: " ++ pushSubscriptionToString timezone session.pushSubscription)
                                    , Ui.text ("User agent: " ++ userAgentToString session.userAgent)
                                    , Ui.text
                                        ("Signed in at: "
                                            ++ MyUi.datestamp timezone session.signedInAt
                                            ++ " "
                                            ++ MyUi.timestamp session.signedInAt timezone
                                        )
                                    ]
                            )
                            (SeqDict.toList sessions)
                        )
        ]


notificationModeToString : NotificationMode -> String
notificationModeToString mode =
    case mode of
        NoNotifications ->
            "None"

        NotifyWhenRunning ->
            "When running"

        PushNotifications ->
            "Push"


pushSubscriptionToString : Time.Zone -> PushSubscription -> String
pushSubscriptionToString timezone pushSubscription =
    case pushSubscription of
        NotSubscribed ->
            "Not subscribed"

        Subscribed subscribeData time ->
            "Subscribed, last notification sent at "
                ++ MyUi.datestamp timezone time
                ++ " "
                ++ MyUi.timestamp time timezone
                ++ ", Subscription: "
                ++ Codec.encodeToString 0 Ports.subscribeDataCodec subscribeData

        SubscriptionError subscribeData error ->
            Log.httpErrorToString error
                ++ ", Subscription: "
                ++ Codec.encodeToString 0 Ports.subscribeDataCodec subscribeData

        SubscriptionJsException jsError time ->
            "JS error at " ++ MyUi.datestamp timezone time ++ " " ++ MyUi.timestamp time timezone ++ ": " ++ jsError


userAgentToString : UserAgent -> String
userAgentToString userAgent =
    UserAgent.browserToString userAgent.browser
        ++ " ("
        ++ String.toLower (UserAgent.deviceToString userAgent.device)
        ++ ")"


websocketCloseEventToString : WebsocketClosedEvent -> ( ( String, String ), Time.Posix )
websocketCloseEventToString event =
    case event of
        WebsocketClosed_CloseAndReopenForUser _ time ->
            ( ( "CloseAndReopenForUser", "#e0625e" ), time )

        WebsocketClosed_UnlinkDiscordUser _ time ->
            ( ( "UnlinkDiscordUser", "#5e9be0" ), time )

        WebsocketClosed_ClosedByBackendForUser _ time ->
            ( ( "ClosedByBackendForUser", "#5ee07d" ), time )

        WebsocketClosed_ListenCloseEvent _ _ _ time ->
            ( ( "ListenCloseEvent", "#bb5ee0" ), time )


websocketCloseEventsSection : Bool -> Time.Posix -> Time.Zone -> SeqSet AdminUiSection -> AdminData -> Model -> Element Msg
websocketCloseEventsSection isMobile currentTime timezone expandedSections adminData model =
    section
        isMobile
        expandedSections
        WebsocketCloseEventsSection
        [ case adminData.websocketCloseEvents of
            AdminDataNotLoaded ->
                Ui.text loadingText

            AdminDataLoading ->
                Ui.text loadingText

            AdminDataLoaded events ->
                if Array.isEmpty events then
                    Ui.text "No websocket close events recorded"

                else
                    let
                        eventsByType : SeqDict ( String, String ) (Nonempty Time.Posix)
                        eventsByType =
                            Array.foldl
                                (\event dict ->
                                    let
                                        ( name, time ) =
                                            websocketCloseEventToString event
                                    in
                                    SeqDictHelper.addToList name time dict
                                )
                                SeqDict.empty
                                events
                    in
                    Ui.column
                        [ Ui.spacing 12 ]
                        (Ui.text ("Total recorded: " ++ String.fromInt (Array.length events))
                            :: List.map
                                (\( ( label, color ), times ) ->
                                    Ui.column
                                        [ Ui.spacing 4 ]
                                        [ Ui.el
                                            [ Ui.Font.bold, Ui.Font.size 14 ]
                                            (Ui.text (label ++ " (" ++ String.fromInt (List.Nonempty.length times) ++ ")"))
                                        , eventsPerHourLineGraph currentTime color (List.Nonempty.toList times)
                                        ]
                                )
                                (SeqDict.toList eventsByType)
                            ++ [ websocketCloseEventsList timezone model events ]
                        )
        ]


websocketCloseEventsPageSize : Int
websocketCloseEventsPageSize =
    20


websocketCloseEventsList : Time.Zone -> Model -> Array WebsocketClosedEvent -> Element Msg
websocketCloseEventsList timezone model events =
    let
        total : Int
        total =
            Array.length events

        pageCount : Int
        pageCount =
            ((websocketCloseEventsPageSize - 1) + total) // websocketCloseEventsPageSize

        currentPage : Int
        currentPage =
            model.websocketCloseEventsPage |> clamp 0 (max 0 (pageCount - 1))

        startIndex : Int
        startIndex =
            max 0 (total - (currentPage + 1) * websocketCloseEventsPageSize)

        endIndex : Int
        endIndex =
            total - currentPage * websocketCloseEventsPageSize

        pageItems : List ( Int, WebsocketClosedEvent )
        pageItems =
            Array.slice startIndex endIndex events
                |> Array.toIndexedList
                |> List.map (\( i, e ) -> ( startIndex + i, e ))
                |> List.reverse
    in
    Ui.column
        [ Ui.spacing 6 ]
        [ Ui.el [ Ui.Font.bold, Ui.Font.size 14 ] (Ui.text "All events")
        , Ui.column
            [ Ui.spacing 2, Ui.Font.size 13 ]
            (List.map (websocketCloseEventListItem timezone) pageItems)
        , if pageCount <= 1 then
            Ui.none

          else
            Ui.row
                [ Ui.spacing 8, Ui.Font.size 12 ]
                [ if currentPage + 1 >= pageCount then
                    Ui.none

                  else
                    MyUi.simpleButton
                        (Dom.id "admin_websocketCloseEventsPrev")
                        (PressedWebsocketCloseEventsPage (currentPage + 1))
                        (Ui.text "← Older")
                        |> Ui.el [ Ui.width Ui.shrink ]
                , Ui.el
                    [ Ui.width Ui.shrink, Ui.centerY ]
                    (Ui.text ("Page " ++ String.fromInt (currentPage + 1) ++ " of " ++ String.fromInt pageCount))
                , if currentPage <= 0 then
                    Ui.none

                  else
                    MyUi.simpleButton
                        (Dom.id "admin_websocketCloseEventsNext")
                        (PressedWebsocketCloseEventsPage (currentPage - 1))
                        (Ui.text "Newer →")
                        |> Ui.el [ Ui.width Ui.shrink ]
                ]
        ]


websocketCloseEventListItem : Time.Zone -> ( Int, WebsocketClosedEvent ) -> Element msg
websocketCloseEventListItem timezone ( index, event ) =
    let
        ( ( label, _ ), time ) =
            websocketCloseEventToString event

        details : String
        details =
            case event of
                WebsocketClosed_CloseAndReopenForUser userId _ ->
                    "user " ++ Discord.idToString userId

                WebsocketClosed_UnlinkDiscordUser userId _ ->
                    "user " ++ Discord.idToString userId

                WebsocketClosed_ClosedByBackendForUser userId _ ->
                    "user " ++ Discord.idToString userId

                WebsocketClosed_ListenCloseEvent userId code reason _ ->
                    "user "
                        ++ Discord.idToString userId
                        ++ ", code: "
                        ++ (case code of
                                NormalClosure ->
                                    "1000 Normal Closure"

                                GoingAway ->
                                    "1001 GoingAway"

                                ProtocolError ->
                                    "1002 ProtocolError"

                                UnsupportedData ->
                                    "1003 UnsupportedData"

                                NoStatusReceived ->
                                    "1005 NoStatusReceived"

                                AbnormalClosure ->
                                    "1006 AbnormalClosure"

                                InvalidFramePayloadData ->
                                    "1007 InvalidFramePayloadData"

                                PolicyViolation ->
                                    "1008 PolicyViolation"

                                MessageTooBig ->
                                    "1009 MessageTooBig"

                                MissingExtension ->
                                    "1010 MissingExtension"

                                InternalError ->
                                    "1011 InternalError"

                                ServiceRestart ->
                                    "1012 ServiceRestart"

                                TryAgainLater ->
                                    "1013 TryAgainLater"

                                BadGateway ->
                                    "1014 BadGateway"

                                TlsHandshake ->
                                    "1015 TlsHandshake"

                                UnknownCode int ->
                                    String.fromInt int ++ " Unknown code"
                           )
                        ++ ", reason: "
                        ++ reason
    in
    Ui.row
        [ Ui.spacing 8 ]
        [ Ui.el [ Ui.width Ui.shrink ]
            (Ui.text ("#" ++ String.fromInt (index + 1)))
        , Ui.el [ Ui.width Ui.shrink ]
            (Ui.text (MyUi.datestamp timezone time ++ " " ++ MyUi.timestamp time timezone))
        , Ui.el [ Ui.width Ui.shrink, Ui.Font.bold ] (Ui.text label)
        , Ui.text details
        ]


eventsPerHourLineGraph : Time.Posix -> String -> List Time.Posix -> Element msg
eventsPerHourLineGraph now color eventTimes =
    let
        bucketCount : Int
        bucketCount =
            24

        bucketDurationMs : Int
        bucketDurationMs =
            60 * 60 * 1000

        windowMs : Int
        windowMs =
            bucketCount * bucketDurationMs

        nowMs : Int
        nowMs =
            Time.posixToMillis now

        windowStartMs : Int
        windowStartMs =
            nowMs - windowMs

        emptyBuckets : Array Int
        emptyBuckets =
            Array.repeat bucketCount 0

        buckets : Array Int
        buckets =
            List.foldl
                (\eventTime acc ->
                    let
                        ms : Int
                        ms =
                            Time.posixToMillis eventTime
                    in
                    if ms < windowStartMs || ms > nowMs then
                        acc

                    else
                        let
                            index : Int
                            index =
                                (ms - windowStartMs) // bucketDurationMs |> min (bucketCount - 1)
                        in
                        Array.set index ((Array.get index acc |> Maybe.withDefault 0) + 1) acc
                )
                emptyBuckets
                eventTimes

        maxCount : Int
        maxCount =
            Array.foldl max 0 buckets

        chartWidth : Int
        chartWidth =
            600

        chartHeight : Int
        chartHeight =
            100

        scaleDenominator : Int
        scaleDenominator =
            max 1 maxCount

        pointStepX : Float
        pointStepX =
            if bucketCount <= 1 then
                0

            else
                toFloat chartWidth / toFloat (bucketCount - 1)

        pointAt : Int -> Int -> ( Float, Float )
        pointAt i count =
            let
                x : Float
                x =
                    toFloat i * pointStepX

                y : Float
                y =
                    toFloat chartHeight - (toFloat count / toFloat scaleDenominator * toFloat chartHeight)
            in
            ( x, y )

        points : List ( Float, Float )
        points =
            Array.toList buckets |> List.indexedMap pointAt

        pointsAttr : String
        pointsAttr =
            points
                |> List.map (\( x, y ) -> String.fromFloat x ++ "," ++ String.fromFloat y)
                |> String.join " "

        polyline : Svg.Svg msg
        polyline =
            Svg.polyline
                [ Svg.Attributes.fill "none"
                , Svg.Attributes.stroke color
                , Svg.Attributes.strokeWidth "2"
                , Svg.Attributes.points pointsAttr
                ]
                []

        dots : List (Svg.Svg msg)
        dots =
            points
                |> List.indexedMap
                    (\i ( x, y ) ->
                        let
                            count : Int
                            count =
                                Array.get i buckets |> Maybe.withDefault 0
                        in
                        Svg.circle
                            [ Svg.Attributes.cx (String.fromFloat x)
                            , Svg.Attributes.cy (String.fromFloat y)
                            , Svg.Attributes.r "2.5"
                            , Svg.Attributes.fill color
                            ]
                            [ Svg.title []
                                [ Svg.text
                                    (String.fromInt count
                                        ++ " events, "
                                        ++ String.fromInt (bucketCount - 1 - i)
                                        ++ "h ago"
                                    )
                                ]
                            ]
                    )

        baseline : Svg.Svg msg
        baseline =
            Svg.line
                [ Svg.Attributes.x1 "0"
                , Svg.Attributes.y1 (String.fromInt chartHeight)
                , Svg.Attributes.x2 (String.fromInt chartWidth)
                , Svg.Attributes.y2 (String.fromInt chartHeight)
                , Svg.Attributes.stroke "#888"
                , Svg.Attributes.strokeWidth "1"
                ]
                []

        graphSvg : Element msg
        graphSvg =
            Svg.svg
                [ Svg.Attributes.viewBox ("0 0 " ++ String.fromInt chartWidth ++ " " ++ String.fromInt chartHeight)
                , Svg.Attributes.width (String.fromInt chartWidth)
                , Svg.Attributes.height (String.fromInt chartHeight)
                , Html.Attributes.style "max-width" "100%"
                , Html.Attributes.style "height" "auto"
                ]
                (baseline :: polyline :: dots)
                |> Ui.html
    in
    Ui.column
        [ Ui.spacing 4, Ui.width Ui.shrink ]
        [ Ui.el [ Ui.Font.size 12 ]
            (Ui.text
                ("Events per hour over the last 24 hours (peak: "
                    ++ String.fromInt maxCount
                    ++ ")"
                )
            )
        , graphSvg
        , Ui.row
            [ Ui.Font.size 11, Ui.spacing 8 ]
            [ Ui.text "24h ago"
            , Ui.el [ Ui.alignRight, Ui.width Ui.shrink ] (Ui.text "now")
            ]
        ]


filesSection : Bool -> SeqSet AdminUiSection -> AdminData -> Element Msg
filesSection isMobile expandedSections adminData =
    section
        isMobile
        expandedSections
        FilesSection
        [ Ui.text ("File count: " ++ String.fromInt adminData.filesCount)
        , case adminData.orphanedFiles of
            AdminDataNotLoaded ->
                Ui.text loadingText

            AdminDataLoading ->
                Ui.text loadingText

            AdminDataLoaded orphanedFiles ->
                if SeqDict.isEmpty orphanedFiles then
                    Ui.text "No orphaned files"

                else
                    let
                        largestFirst : List ( FileHash, BackendFileData )
                        largestFirst =
                            SeqDict.toList orphanedFiles |> List.sortBy (\( _, file ) -> -file.fileSize)
                    in
                    Ui.column
                        [ Ui.spacing 8 ]
                        [ Ui.row
                            [ Ui.spacing 8 ]
                            [ MyUi.simpleButton
                                deleteOrphanedFilesButtonId
                                PressedDeleteOrphanedFiles
                                (Ui.text "Delete orphaned files")
                            , case adminData.deleteOrphanedFiles of
                                NotDeletingOrphanedFiles ->
                                    Ui.none

                                DeletingOrphanedFiles ->
                                    Ui.text "Deleting..."

                                DeletingOrphanedFilesFailed error ->
                                    MyUi.errorBox (Dom.id "admin_deleteOrphanedFilesError") PressedCopyText (Log.httpErrorToString error)
                            ]
                        , Ui.text
                            ("Orphaned file count: "
                                ++ String.fromInt (SeqDict.size orphanedFiles)
                                ++ ", total size: "
                                ++ FileStatus.sizeToString (List.sum (List.map (\( _, file ) -> file.fileSize) largestFirst))
                            )
                        , Ui.column
                            [ Ui.spacing 2, Ui.Font.size 14 ]
                            (List.map
                                (\( fileHash, file ) ->
                                    Ui.row
                                        [ Ui.spacing 16 ]
                                        [ Ui.el [ Ui.width (Ui.px 80) ] (Ui.text (FileStatus.sizeToString file.fileSize))
                                        , Ui.el
                                            [ Ui.width (Ui.px 100) ]
                                            (case file.imageSize of
                                                Just imageSize ->
                                                    Ui.text (String.fromInt (Coord.xRaw imageSize) ++ "×" ++ String.fromInt (Coord.yRaw imageSize))

                                                Nothing ->
                                                    Ui.none
                                            )
                                        , Ui.el
                                            [ Ui.linkNewTab
                                                (case file.imageSize of
                                                    Just _ ->
                                                        -- Browsers show any image format sent as image/png
                                                        FileStatus.fileUrl FileStatus.pngContent fileHash

                                                    Nothing ->
                                                        FileStatus.fileUrl FileStatus.unknownContentType fileHash
                                                )
                                            , Ui.Font.color MyUi.textLinkColor
                                            , Ui.width Ui.shrink
                                            ]
                                            (Ui.text (FileStatus.fileHashToString fileHash))
                                        ]
                                )
                                largestFirst
                            )
                        ]
        ]


deleteOrphanedFilesButtonId : HtmlId
deleteOrphanedFilesButtonId =
    Dom.id "admin_deleteOrphanedFiles"


wordSpellingGameSwedishSection : Bool -> SeqSet AdminUiSection -> AdminData -> Element Msg
wordSpellingGameSwedishSection isMobile expandedSections adminData =
    section
        isMobile
        expandedSections
        WordSpellingGameSwedishSection
        [ Ui.text ("English: " ++ wordSpellingGameStatusText adminData.wordSpellingGameEnglish)
        , Ui.text ("Swedish: " ++ wordSpellingGameStatusText adminData.wordSpellingGameSwedish)
        ]


wordSpellingGameStatusText : WordSpellingGameStatus -> String
wordSpellingGameStatusText status =
    case status of
        WordSpellingGameStatus_NotLoaded ->
            "Not loaded"

        WordSpellingGameStatus_Loading ->
            "Loading..."

        WordSpellingGameStatus_Error error ->
            "Failed to load: " ++ Log.httpErrorToString error

        WordSpellingGameStatus_Loaded ->
            "Loaded"


stickersAndEmojisSection : Bool -> LocalState -> SeqSet AdminUiSection -> Element Msg
stickersAndEmojisSection isMobile local expandedSections =
    let
        stickers =
            local.localUser.stickers

        stickerCount =
            SeqDict.size stickers

        formatCounts =
            SeqDict.foldl
                (\_ stickerData acc ->
                    let
                        formatStr =
                            stickerFormatToString stickerData.format
                    in
                    SeqDict.update formatStr
                        (\maybe ->
                            case maybe of
                                Just count ->
                                    Just (count + 1)

                                Nothing ->
                                    Just 1
                        )
                        acc
                )
                SeqDict.empty
                stickers

        urlTypeCounts =
            SeqDict.foldl
                (\_ stickerData acc ->
                    let
                        urlTypeStr =
                            stickerUrlToString stickerData.url
                    in
                    SeqDict.update urlTypeStr
                        (\maybe ->
                            case maybe of
                                Just count ->
                                    Just (count + 1)

                                Nothing ->
                                    Just 1
                        )
                        acc
                )
                SeqDict.empty
                stickers

        customEmojis =
            local.localUser.customEmojis

        customEmojiCount =
            SeqDict.size customEmojis
    in
    section
        isMobile
        expandedSections
        StickersAndEmojisSection
        [ Ui.text ("Sticker count: " ++ String.fromInt stickerCount)
        , Ui.column
            [ Ui.spacing 2 ]
            (Ui.el [ Ui.Font.bold ] (Ui.text "By format:")
                :: List.map
                    (\( format, count ) ->
                        Ui.text ("  " ++ format ++ ": " ++ String.fromInt count)
                    )
                    (SeqDict.toList formatCounts)
            )
        , Ui.column
            [ Ui.spacing 2 ]
            (Ui.el [ Ui.Font.bold ] (Ui.text "By URL type:")
                :: List.map
                    (\( urlType, count ) ->
                        Ui.text ("  " ++ urlType ++ ": " ++ String.fromInt count)
                    )
                    (SeqDict.toList urlTypeCounts)
            )
        , Ui.text ("Custom emoji count: " ++ String.fromInt customEmojiCount)
        , SeqDict.toList customEmojis
            |> List.map
                (\( _, customEmoji ) ->
                    Ui.row
                        [ Ui.spacing 6, Ui.width (Ui.px 300), Ui.contentCenterY ]
                        [ CustomEmoji.viewHelper "32px" "0" customEmoji Sticker.LoopForever
                            |> Ui.html
                            |> Ui.el [ Ui.width Ui.shrink ]
                        , Ui.text (CustomEmoji.emojiNameToString customEmoji.name)
                        ]
                )
            |> Ui.row [ Ui.spacing 4, Ui.wrap ]
        ]


stickerFormatToString : Discord.StickerFormatType -> String
stickerFormatToString format =
    case format of
        Discord.PngFormat ->
            "PNG"

        Discord.ApngFormat ->
            "APNG"

        Discord.LottieFormat ->
            "Lottie"

        Discord.GifFormat ->
            "GIF"


stickerUrlToString : Sticker.StickerUrl -> String
stickerUrlToString url =
    case url of
        Sticker.StickerInternal _ _ ->
            "Internal"

        Sticker.DiscordStandardSticker _ ->
            "Discord Standard"

        Sticker.StickerLoading ->
            "Loading"


updateLogsSection : Bool -> Time.Posix -> SeqSet AdminUiSection -> AdminData -> Element Msg
updateLogsSection isMobile currentTime expandedSections adminData =
    section
        isMobile
        expandedSections
        UpdateLogsSection
        [ case ( adminData.toBackendLogs, adminData.backendMsgLogs ) of
            ( AdminDataLoaded toBackendLogs, AdminDataLoaded backendMsgLogs ) ->
                if Array.isEmpty toBackendLogs && Array.isEmpty backendMsgLogs then
                    Ui.text noUpdateLogsText

                else
                    Ui.column
                        [ Ui.spacing 12 ]
                        [ updateTimePerMinuteGraph
                            currentTime
                            (Array.toList toBackendLogs
                                |> List.map (\log -> { startTime = log.startTime, endTime = log.endTime })
                            )
                            (Array.toList backendMsgLogs
                                |> List.map (\log -> { startTime = log.startTime, endTime = log.endTime })
                            )
                        , Ui.el [ Ui.Font.bold, Ui.Font.size 14 ] (Ui.text "ToBackend")
                        , toBackendLogsTable toBackendLogs
                        , Ui.el [ Ui.Font.bold, Ui.Font.size 14 ] (Ui.text "BackendMsg")
                        , backendMsgLogsTable backendMsgLogs
                        ]

            _ ->
                Ui.text loadingText
        ]


toBackendColor : String
toBackendColor =
    "#4a90d9"


backendMsgColor : String
backendMsgColor =
    "#e8913a"


{-| Starts where both logs have entries, since the backend only keeps the newest ones, and
goes back at most a day.
-}
updateTimePerMinuteGraph :
    Time.Posix
    -> List { startTime : Time.Posix, endTime : Time.Posix }
    -> List { startTime : Time.Posix, endTime : Time.Posix }
    -> Element msg
updateTimePerMinuteGraph now toBackendLogs backendMsgLogs =
    let
        minuteMs : Int
        minuteMs =
            60 * 1000

        nowMinute : Int
        nowMinute =
            Time.posixToMillis now // minuteMs

        oldestMinute : List { startTime : Time.Posix, endTime : Time.Posix } -> Maybe Int
        oldestMinute logs =
            List.map (\log -> Time.posixToMillis log.startTime // minuteMs) logs |> List.minimum

        firstMinute : Int
        firstMinute =
            List.filterMap oldestMinute [ toBackendLogs, backendMsgLogs ]
                |> List.maximum
                |> Maybe.withDefault nowMinute
                |> max (nowMinute - 24 * 60 + 1)
                |> min nowMinute

        bucketCount : Int
        bucketCount =
            nowMinute - firstMinute + 1

        msPerMinute : List { startTime : Time.Posix, endTime : Time.Posix } -> Array Float
        msPerMinute logs =
            List.foldl
                (\log acc ->
                    let
                        index : Int
                        index =
                            Time.posixToMillis log.startTime // minuteMs - firstMinute |> min (bucketCount - 1)
                    in
                    case Array.get index acc of
                        Just ms ->
                            Array.set
                                index
                                (ms + Duration.inMilliseconds (Duration.from log.startTime log.endTime))
                                acc

                        Nothing ->
                            acc
                )
                (Array.repeat bucketCount 0)
                logs

        toBackendBuckets : Array Float
        toBackendBuckets =
            msPerMinute toBackendLogs

        backendMsgBuckets : Array Float
        backendMsgBuckets =
            msPerMinute backendMsgLogs

        peakMs : Float
        peakMs =
            max (Array.foldl max 0 toBackendBuckets) (Array.foldl max 0 backendMsgBuckets)

        chartWidth : Int
        chartWidth =
            600

        chartHeight : Int
        chartHeight =
            100

        stepX : Float
        stepX =
            if bucketCount <= 1 then
                0

            else
                toFloat chartWidth / toFloat (bucketCount - 1)

        polyline : String -> Array Float -> Svg.Svg msg
        polyline color buckets =
            Svg.polyline
                [ Svg.Attributes.fill "none"
                , Svg.Attributes.stroke color
                , Svg.Attributes.strokeWidth "2"
                , Svg.Attributes.points
                    (Array.toList buckets
                        |> List.indexedMap
                            (\i ms ->
                                String.fromFloat (toFloat i * stepX)
                                    ++ ","
                                    ++ String.fromFloat (toFloat chartHeight - ms / max 1 peakMs * toFloat chartHeight)
                            )
                        |> String.join " "
                    )
                ]
                []

        hoverAreas : List (Svg.Svg msg)
        hoverAreas =
            List.range 0 (bucketCount - 1)
                |> List.map
                    (\i ->
                        let
                            msAt : Array Float -> Float
                            msAt buckets =
                                Array.get i buckets |> Maybe.withDefault 0
                        in
                        Svg.rect
                            [ Svg.Attributes.x (String.fromFloat (toFloat i * stepX - stepX / 2))
                            , Svg.Attributes.y "0"
                            , Svg.Attributes.width (String.fromFloat (max 1 stepX))
                            , Svg.Attributes.height (String.fromInt chartHeight)
                            , Svg.Attributes.fill "transparent"
                            ]
                            [ Svg.title []
                                [ Svg.text
                                    (String.fromInt (bucketCount - 1 - i)
                                        ++ " min ago\nToBackend: "
                                        ++ millisecondsText (msAt toBackendBuckets)
                                        ++ "\nBackendMsg: "
                                        ++ millisecondsText (msAt backendMsgBuckets)
                                    )
                                ]
                            ]
                    )

        baseline : Svg.Svg msg
        baseline =
            Svg.line
                [ Svg.Attributes.x1 "0"
                , Svg.Attributes.y1 (String.fromInt chartHeight)
                , Svg.Attributes.x2 (String.fromInt chartWidth)
                , Svg.Attributes.y2 (String.fromInt chartHeight)
                , Svg.Attributes.stroke "#888"
                , Svg.Attributes.strokeWidth "1"
                ]
                []

        legend : String -> String -> Element msg
        legend color label =
            Ui.row
                [ Ui.spacing 4, Ui.width Ui.shrink ]
                [ Ui.el
                    [ Ui.width (Ui.px 12)
                    , Ui.height (Ui.px 3)
                    , Ui.htmlAttribute (Html.Attributes.style "background" color)
                    ]
                    Ui.none
                , Ui.text label
                ]
    in
    Ui.column
        [ Ui.spacing 4, Ui.width Ui.shrink ]
        [ Ui.el [ Ui.Font.bold, Ui.Font.size 14 ] (Ui.text "Time spent on updates per minute")
        , Ui.row
            [ Ui.Font.size 12, Ui.spacing 12 ]
            [ legend toBackendColor "ToBackend"
            , legend backendMsgColor "BackendMsg"
            , Ui.text ("peak: " ++ millisecondsText peakMs)
            ]
        , Svg.svg
            [ Svg.Attributes.viewBox ("0 0 " ++ String.fromInt chartWidth ++ " " ++ String.fromInt chartHeight)
            , Svg.Attributes.width (String.fromInt chartWidth)
            , Svg.Attributes.height (String.fromInt chartHeight)
            , Html.Attributes.style "max-width" "100%"
            , Html.Attributes.style "height" "auto"
            , Html.Attributes.style "overflow" "visible"
            ]
            (baseline
                :: polyline toBackendColor toBackendBuckets
                :: polyline backendMsgColor backendMsgBuckets
                :: hoverAreas
            )
            |> Ui.html
        , Ui.row
            [ Ui.Font.size 11, Ui.spacing 8 ]
            [ Ui.text (String.fromInt (bucketCount - 1) ++ " min ago")
            , Ui.el [ Ui.alignRight, Ui.width Ui.shrink ] (Ui.text "now")
            ]
        ]


millisecondsText : Float -> String
millisecondsText ms =
    String.fromInt (round ms) ++ "ms"


toBackendLogsTable : Array ToBackendLogData -> Element Msg
toBackendLogsTable logs =
    Array.toList logs
        |> List.map
            (\log ->
                { name = toBackendLogToString log.toBackendLog
                , duration = Duration.from log.startTime log.endTime
                }
            )
        |> logDurationsTable


backendMsgLogsTable : Array BackendMsgLogData -> Element Msg
backendMsgLogsTable logs =
    Array.toList logs
        |> List.map
            (\log ->
                { name = backendMsgLogToString log.backendMsgLog
                , duration = Duration.from log.startTime log.endTime
                }
            )
        |> logDurationsTable


{-| Groups the durations by log type and shows how often each one ran along with how long
the fastest, median and slowest of them took.
-}
logDurationsTable : List { name : String, duration : Duration } -> Element Msg
logDurationsTable logs =
    let
        grouped : SeqDict String (List Duration)
        grouped =
            List.foldl
                (\log acc ->
                    let
                        durations =
                            SeqDict.get log.name acc |> Maybe.withDefault []
                    in
                    SeqDict.insert log.name (log.duration :: durations) acc
                )
                SeqDict.empty
                logs

        sorted : List { name : String, count : Int, fastest : Duration, median : Duration, slowest : Duration }
        sorted =
            SeqDict.toList grouped
                |> List.map
                    (\( name, durations ) ->
                        let
                            sortedDurations : List Duration
                            sortedDurations =
                                Quantity.sort durations

                            count : Int
                            count =
                                List.length sortedDurations

                            fastest : Duration
                            fastest =
                                Quantity.minimum sortedDurations |> Maybe.withDefault Quantity.zero

                            slowest : Duration
                            slowest =
                                Quantity.maximum sortedDurations |> Maybe.withDefault Quantity.zero

                            median : Duration
                            median =
                                if count == 0 then
                                    Quantity.zero

                                else
                                    let
                                        mid =
                                            count // 2
                                    in
                                    sortedDurations
                                        |> List.drop mid
                                        |> List.head
                                        |> Maybe.withDefault Quantity.zero
                        in
                        { name = name, count = count, fastest = fastest, median = median, slowest = slowest }
                    )
                |> List.sortBy (\row -> negate row.count)

        header alignRight width content =
            Ui.el
                [ Ui.Font.bold
                , Ui.Font.size 13
                , Ui.paddingXY 8 4
                , Ui.width (Ui.px width)
                , Ui.attrIf alignRight Ui.Font.alignRight
                ]
                content

        cell alignRight width content =
            Ui.el
                [ Ui.Font.size 13
                , Ui.paddingXY 8 4
                , Ui.width (Ui.px width)
                , Ui.attrIf alignRight Ui.Font.alignRight
                ]
                content

        msText ms =
            String.fromInt (round (Duration.inMilliseconds ms)) ++ "ms"
    in
    (Ui.row
        []
        [ header False 200 (Ui.text "Log type")
        , header True 100 (Ui.text ("Count\u{00A0}(" ++ String.fromInt (List.length logs) ++ ")"))
        , header True 80 (Ui.text "Fastest")
        , header True 80 (Ui.text "Median")
        , header True 80 (Ui.text "Slowest")
        ]
        :: List.map
            (\row ->
                Ui.row
                    []
                    [ cell False 200 (Ui.text row.name)
                    , cell True 100 (Ui.text (String.fromInt row.count))
                    , cell True 80 (Ui.text (msText row.fastest))
                    , cell True 80 (Ui.text (msText row.median))
                    , cell True 80 (Ui.text (msText row.slowest))
                    ]
            )
            sorted
    )
        |> Ui.column []


downloadingBackupText : DownloadingBackup -> String
downloadingBackupText downloading =
    "Downloading "
        ++ String.fromInt (downloading.receivedBytes // (1024 * 1024))
        ++ "MB of "
        ++ String.fromInt (downloading.totalBytes // (1024 * 1024))
        ++ "MB..."


exportProgressText : ExportProgress -> String
exportProgressText progress =
    case progress of
        ExportStarting ->
            "Starting export..."

        ExportingGuilds { channelsRemaining, encoded, total } ->
            "Encoding guilds "
                ++ String.fromInt encoded
                ++ "/"
                ++ String.fromInt total
                ++ (case channelsRemaining of
                        0 ->
                            ""

                        1 ->
                            " (1 channel remaining)"

                        _ ->
                            " (" ++ String.fromInt channelsRemaining ++ " channels remaining)"
                   )

        ExportingDmChannels { encoded, total } ->
            "Encoding DM channels " ++ String.fromInt encoded ++ "/" ++ String.fromInt total

        ExportingDiscordGuilds { channelsRemaining, encoded, total } ->
            "Encoding Discord guilds "
                ++ String.fromInt encoded
                ++ "/"
                ++ String.fromInt total
                ++ (case channelsRemaining of
                        0 ->
                            ""

                        1 ->
                            " (1 channel remaining)"

                        _ ->
                            " (" ++ String.fromInt channelsRemaining ++ " channels remaining)"
                   )

        ExportingDiscordDmChannels { encoded, total } ->
            "Encoding Discord DM channels " ++ String.fromInt encoded ++ "/" ++ String.fromInt total


exportSection : Bool -> Time.Zone -> SeqSet AdminUiSection -> AdminData -> Model -> Element Msg
exportSection isMobile timezone expandedSections adminData model =
    section
        isMobile
        expandedSections
        ExportSection
        [ Ui.row
            [ Ui.spacing 8 ]
            [ MyUi.simpleButton
                (Dom.id "admin_exportBackendButton")
                PressedExportBackend
                (Ui.text "Export backend")
            , MyUi.simpleButton
                (Dom.id "admin_exportSubsetBackendButton")
                PressedExportSubsetBackend
                (Ui.text "Export subset")
            , case model.exportProgress of
                Nothing ->
                    Ui.none

                Just progress ->
                    exportProgressText progress |> Ui.text
            ]
        , case model.exportSubsetSelection of
            Just selected ->
                exportSubsetSelector adminData selected

            Nothing ->
                Ui.none
        , case adminData.lastBackup of
            Just lastBackup ->
                Ui.row
                    [ Ui.spacing 8 ]
                    [ MyUi.simpleButton
                        (Dom.id "admin_downloadLastBackupButton")
                        PressedDownloadLastBackup
                        (Ui.text
                            (case lastBackup.contents of
                                FullBackup ->
                                    "Download backup"

                                SubsetBackup ->
                                    "Download subset backup"
                            )
                        )
                    , case model.downloadingBackup of
                        Just downloading ->
                            downloadingBackupText downloading |> Ui.text

                        Nothing ->
                            "Generated at "
                                ++ MyUi.datestamp timezone lastBackup.createdAt
                                ++ " "
                                ++ MyUi.timestamp lastBackup.createdAt timezone
                                |> Ui.text
                    ]

            Nothing ->
                Ui.text "No backup has been generated yet"
        , Ui.row
            [ Ui.spacing 8 ]
            [ MyUi.simpleButton
                (Dom.id "admin_importBackendButton")
                PressedImportBackend
                (Ui.text "Import backend")
            , case model.importBackendStatus of
                NotImportingBackend ->
                    Ui.none

                ImportBackendFailed ->
                    Ui.text "Failed to import backend"

                ImportingBackend importing ->
                    "Importing... "
                        ++ String.fromInt (100 * importing.sentBytes // max 1 importing.totalBytes)
                        ++ "%"
                        |> Ui.text

                ImportedBackendSuccessfully ->
                    Ui.text importedText
            ]
        , Ui.row
            [ Ui.spacing 8 ]
            [ MyUi.simpleButton
                (Dom.id "admin_typeThatIsAlwaysInvalidButton")
                PressedSendTypeThatIsAlwaysInvalid
                (Ui.text "Send invalid type")
            , Ui.text "The backend should never receive this. If it does, an error gets logged."
            ]
        , List.map
            (\( key, value ) -> "(" ++ key ++ "," ++ String.fromInt value ++ ")")
            adminData.seqDictWorks
            |> String.join ", "
            |> Ui.text
        ]


setMember : Bool -> a -> SeqSet a -> SeqSet a
setMember isChecked item set =
    if isChecked then
        SeqSet.insert item set

    else
        SeqSet.remove item set


exportSubsetSelector : AdminData -> ExportSubsetSelection -> Element Msg
exportSubsetSelector adminData selection =
    case ( ( adminData.guilds, adminData.dmChannels ), ( adminData.discordGuilds, adminData.discordDmChannels ), adminData.discordUsers ) of
        ( ( AdminDataLoaded guilds, AdminDataLoaded dmChannels ), ( AdminDataLoaded discordGuilds, AdminDataLoaded discordDmChannels ), AdminDataLoaded discordUsers ) ->
            let
                selectedCount : Int
                selectedCount =
                    SeqSet.size selection.guilds
                        + SeqSet.size selection.dmChannels
                        + SeqSet.size selection.discordGuilds
                        + SeqSet.size selection.discordDmChannels
            in
            Ui.column
                [ Ui.spacing 8
                , Ui.padding 8
                , Ui.border 1
                , Ui.borderColor (Ui.rgb 100 100 100)
                , Ui.rounded 4
                ]
                [ Ui.el [ Ui.Font.weight 600 ] (Ui.text "Select what to export")
                , MyUi.details
                    (selectionSummary "Guilds" (SeqSet.size selection.guilds) (SeqDict.size guilds))
                    (if SeqDict.isEmpty guilds then
                        Ui.text "No guilds"

                     else
                        Ui.column
                            [ Ui.spacing 4 ]
                            (List.map
                                (\( guildId, guild ) ->
                                    let
                                        label : { element : Element msg, id : Ui.Input.Label }
                                        label =
                                            Ui.Input.label
                                                ("admin_exportSubsetGuildToggle_" ++ Id.toString guildId)
                                                [ Ui.pointer, Ui.width Ui.shrink, Ui.paddingXY 8 0 ]
                                                (Ui.text (GuildName.toString guild.name))
                                    in
                                    Ui.row
                                        [ Ui.Font.size 14 ]
                                        [ Ui.Input.checkbox
                                            [ Ui.Font.size 14 ]
                                            { onChange = ToggledExportSubsetGuild guildId
                                            , icon = Nothing
                                            , checked = SeqSet.member guildId selection.guilds
                                            , label = label.id
                                            }
                                        , label.element
                                        , Ui.row
                                            [ Ui.spacing 8 ]
                                            [ Ui.text ("Channels: " ++ String.fromInt (SeqDict.size guild.channels))
                                            , Ui.text
                                                ("Messages: "
                                                    ++ String.fromInt
                                                        (SeqDict.foldl
                                                            (\_ channel total -> total + channel.messageCount)
                                                            0
                                                            guild.channels
                                                        )
                                                )
                                            ]
                                        ]
                                )
                                (SeqDict.toList guilds)
                            )
                    )
                , MyUi.details
                    (selectionSummary "DM channels" (SeqSet.size selection.dmChannels) (SeqDict.size dmChannels))
                    (if SeqDict.isEmpty dmChannels then
                        Ui.text "No DM channels"

                     else
                        Ui.column
                            [ Ui.spacing 4 ]
                            (List.map
                                (\( channelId, channel ) ->
                                    let
                                        label : { element : Element msg, id : Ui.Input.Label }
                                        label =
                                            Ui.Input.label
                                                ("admin_exportSubsetDmToggle_" ++ DmChannelId.toString channelId)
                                                [ Ui.pointer, Ui.width Ui.shrink, Ui.paddingXY 8 0 ]
                                                (dmChannelParticipants adminData channelId)
                                    in
                                    Ui.row
                                        [ Ui.Font.size 14 ]
                                        [ Ui.Input.checkbox
                                            [ Ui.Font.size 14 ]
                                            { onChange = ToggledExportSubsetDmChannel channelId
                                            , icon = Nothing
                                            , checked = SeqSet.member channelId selection.dmChannels
                                            , label = label.id
                                            }
                                        , label.element
                                        , Ui.row
                                            [ Ui.spacing 8 ]
                                            [ Ui.text ("Messages: " ++ String.fromInt channel.messageCount)
                                            , Ui.text ("Threads: " ++ String.fromInt channel.threadCount)
                                            ]
                                        ]
                                )
                                (SeqDict.toList dmChannels)
                            )
                    )
                , MyUi.details
                    (selectionSummary "Discord guilds" (SeqSet.size selection.discordGuilds) (SeqDict.size discordGuilds))
                    (if SeqDict.isEmpty discordGuilds then
                        Ui.text "No Discord guilds"

                     else
                        Ui.column
                            [ Ui.spacing 4 ]
                            (List.map
                                (\( guildId, guild ) ->
                                    let
                                        label : { element : Element msg, id : Ui.Input.Label }
                                        label =
                                            Ui.Input.label
                                                ("admin_exportSubsetDiscordGuildToggle_" ++ Discord.idToString guildId)
                                                [ Ui.pointer, Ui.width Ui.shrink, Ui.paddingXY 8 0 ]
                                                (Ui.text (GuildName.toString guild.name))
                                    in
                                    Ui.row
                                        [ Ui.Font.size 14 ]
                                        [ Ui.Input.checkbox
                                            [ Ui.Font.size 14 ]
                                            { onChange = ToggledExportSubsetDiscordGuild guildId
                                            , icon = Nothing
                                            , checked = SeqSet.member guildId selection.discordGuilds
                                            , label = label.id
                                            }
                                        , label.element
                                        , Ui.row
                                            [ Ui.spacing 8 ]
                                            [ Ui.text ("Channels: " ++ String.fromInt (SeqDict.size guild.channels))
                                            , Ui.text
                                                ("Messages: "
                                                    ++ String.fromInt
                                                        (SeqDict.foldl
                                                            (\_ channel total -> total + channel.messageCount)
                                                            0
                                                            guild.channels
                                                        )
                                                )
                                            ]
                                        ]
                                )
                                (SeqDict.toList discordGuilds)
                            )
                    )
                , MyUi.details
                    (selectionSummary
                        "Discord DM channels"
                        (SeqSet.size selection.discordDmChannels)
                        (SeqDict.size discordDmChannels)
                    )
                    (if SeqDict.isEmpty discordDmChannels then
                        Ui.text "No Discord DM channels"

                     else
                        Ui.column
                            [ Ui.spacing 4 ]
                            (List.map
                                (\( channelId, channel ) ->
                                    let
                                        label : { element : Element msg, id : Ui.Input.Label }
                                        label =
                                            Ui.Input.label
                                                ("admin_exportSubsetToggle_" ++ Discord.idToString channelId)
                                                [ Ui.pointer, Ui.width Ui.shrink, Ui.paddingXY 8 0 ]
                                                (Ui.text (Discord.idToString channelId))
                                    in
                                    Ui.row
                                        [ Ui.Font.size 14 ]
                                        [ Ui.Input.checkbox
                                            [ Ui.Font.size 14 ]
                                            { onChange = ToggledExportSubsetDiscordDmChannel channelId
                                            , icon = Nothing
                                            , checked = SeqSet.member channelId selection.discordDmChannels
                                            , label = label.id
                                            }
                                        , label.element
                                        , Ui.row
                                            [ Ui.spacing 8 ]
                                            [ NonemptyDict.toList channel.members
                                                |> List.map
                                                    (\( discordUserId, _ ) ->
                                                        case SeqDict.get discordUserId discordUsers of
                                                            Just discordUser ->
                                                                discordUserLabel discordUserId discordUser

                                                            Nothing ->
                                                                Ui.text (Discord.idToString discordUserId)
                                                    )
                                                |> Ui.row [ Ui.spacing 8, Ui.width Ui.shrink ]
                                            , Ui.text ("Messages: " ++ String.fromInt channel.messageCount)
                                            ]
                                        ]
                                )
                                (SeqDict.toList discordDmChannels)
                            )
                    )
                , Ui.row
                    [ Ui.spacing 8 ]
                    [ MyUi.simpleButton
                        (Dom.id "admin_confirmExportSubsetButton")
                        PressedConfirmExportSubset
                        (Ui.text ("Confirm Export (" ++ String.fromInt selectedCount ++ ")"))
                    , MyUi.secondaryButton
                        (Dom.id "admin_cancelExportSubsetButton")
                        PressedCancelExportSubset
                        "Cancel"
                    ]
                ]

        _ ->
            Ui.text loadingText


selectionSummary : String -> Int -> Int -> String
selectionSummary name selected total =
    name ++ " (" ++ String.fromInt selected ++ "/" ++ String.fromInt total ++ " selected)"


apiKeysSection : Bool -> LocalState -> SeqSet AdminUiSection -> AdminData -> Model -> Element Msg
apiKeysSection isMobile local expandedSections adminData2 model =
    section
        isMobile
        expandedSections
        ApiKeysSection
        [ Editable.view
            (Dom.id "userOptions_publicVapidKey")
            True
            "Public VAPID key"
            (\text -> String.trim text |> Ok)
            PublicVapidKeyEditableMsg
            local.publicVapidKey
            model.publicVapidKey
        , Editable.view
            (Dom.id "userOptions_privateVapidKey")
            True
            "Private VAPID key"
            (\text -> String.trim text |> PrivateVapidKey |> Ok)
            PrivateVapidKeyEditableMsg
            (adminData2.privateVapidKey |> (\(PrivateVapidKey a) -> a))
            model.privateVapidKey
        , Editable.view
            (Dom.id "userOptions_openRouterKey")
            True
            "OpenRouter API key"
            (\text ->
                let
                    text2 =
                        String.trim text
                in
                if text2 == "" then
                    Ok Nothing

                else
                    Just text2 |> Ok
            )
            OpenRouterKeyEditableMsg
            (case adminData2.openRouterKey of
                Just key ->
                    key

                Nothing ->
                    ""
            )
            model.openRouterKey
        , Editable.view
            (Dom.id "admin_notifyAdminsToken")
            True
            "Notify admins token"
            (\text ->
                let
                    text2 =
                        String.trim text
                in
                if text2 == "" then
                    Ok Nothing

                else
                    Just text2 |> Ok
            )
            NotifyAdminsTokenEditableMsg
            (case adminData2.notifyAdminsToken of
                Just token ->
                    token

                Nothing ->
                    ""
            )
            model.notifyAdminsToken
        , Editable.view
            (Dom.id "admin_notifyAdminsBotUserId")
            False
            "Notify admins bot user id"
            (\text ->
                let
                    text2 =
                        String.trim text
                in
                if text2 == "" then
                    Ok Nothing

                else
                    case String.toInt text2 of
                        Just userId ->
                            Id.fromInt userId |> Just |> Ok

                        Nothing ->
                            Err "Invalid user id"
            )
            NotifyAdminsBotUserIdEditableMsg
            (case adminData2.notifyAdminsBotUserId of
                Just userId ->
                    Id.toString userId

                Nothing ->
                    ""
            )
            model.notifyAdminsBotUserId
        , Editable.view
            (Dom.id "userOptions_postmarkKey")
            True
            "Postmark API key"
            (\text ->
                case String.Nonempty.fromString text of
                    Just _ ->
                        Postmark.apiKey text |> Ok

                    Nothing ->
                        Err "String can't be empty"
            )
            PostmarkKeyEditableMsg
            (Postmark.apiKeyToString adminData2.postmarkKey)
            model.postmarkKey
        , Ui.row
            [ Ui.spacing 8 ]
            [ MyUi.simpleButton
                (Dom.id "admin_regenerateServerSecret")
                PressedRegenerateServerSecret
                (Ui.text "Regenerate server secret")
            , case adminData2.serverSecretRefreshedAt of
                NotBeingRegenerated time ->
                    case time of
                        Just time2 ->
                            lastRegeneratedAtText
                                ++ MyUi.datestamp local.localUser.timezone time2
                                ++ " "
                                ++ MyUi.timestamp time2 local.localUser.timezone
                                |> Ui.text

                        Nothing ->
                            Ui.text notRegeneratedText

                BeingRegenerated ->
                    Ui.text regeneratingText

                RegenerationFailed error ->
                    MyUi.errorBox (Dom.id "Admin_serverSecretError") PressedCopyText (Log.httpErrorToString error)
            ]
        ]


userSection : Bool -> Time.Zone -> SeqSet AdminUiSection -> AdminData -> Model -> Element Msg
userSection isMobile timezone expandedSections adminData model =
    let
        emailNotificationsLabel : { element : Element msg, id : Ui.Input.Label }
        emailNotificationsLabel =
            MyUi.label
                (Dom.id "emailNotificationsId")
                []
                (Ui.text "Email notifications enabled (does not affect login emails)")

        signupsEnabledLabel : { element : Element msg, id : Ui.Input.Label }
        signupsEnabledLabel =
            MyUi.label
                (Dom.id "signupsEnabledId")
                []
                (Ui.text "New sign ups enabled")

        discordLinkingEnabledLabel : { element : Element msg, id : Ui.Input.Label }
        discordLinkingEnabledLabel =
            MyUi.label
                (Dom.id "discordLinkingEnabledId")
                []
                (Ui.text discordLinkingEnabledText)

        slackLinkingEnabledLabel : { element : Element msg, id : Ui.Input.Label }
        slackLinkingEnabledLabel =
            MyUi.label
                (Dom.id "slackLinkingEnabledId")
                []
                (Ui.text slackLinkingEnabledText)
    in
    section
        isMobile
        expandedSections
        UsersSection
        [ Ui.row
            [ Ui.spacing 4 ]
            [ Ui.Input.checkbox
                []
                { onChange = ToggledEmailNotifications
                , checked = adminData.emailNotificationsEnabled
                , icon = Nothing
                , label = emailNotificationsLabel.id
                }
            , emailNotificationsLabel.element
            ]
        , Ui.row
            [ Ui.spacing 4 ]
            [ Ui.Input.checkbox
                []
                { onChange = ToggledSignupsEnabled
                , checked = adminData.signupsEnabled
                , icon = Nothing
                , label = signupsEnabledLabel.id
                }
            , signupsEnabledLabel.element
            ]
        , Ui.row
            [ Ui.spacing 4 ]
            [ Ui.Input.checkbox
                []
                { onChange = ToggledDiscordLinkingEnabled
                , checked = adminData.discordLinkingEnabled
                , icon = Nothing
                , label = discordLinkingEnabledLabel.id
                }
            , discordLinkingEnabledLabel.element
            ]
        , Editable.view
            discordLinkLimitId
            False
            "Maximum linked Discord users (leave empty for no limit)"
            parseLinkLimit
            DiscordLinkLimitEditableMsg
            (case adminData.discordLinkLimit of
                Just limit ->
                    String.fromInt limit

                Nothing ->
                    ""
            )
            model.discordLinkLimit
        , Ui.row
            [ Ui.spacing 4 ]
            [ Ui.Input.checkbox
                []
                { onChange = ToggledSlackLinkingEnabled
                , checked = adminData.slackLinkingEnabled
                , icon = Nothing
                , label = slackLinkingEnabledLabel.id
                }
            , slackLinkingEnabledLabel.element
            ]
        , Editable.view
            slackLinkLimitId
            False
            "Maximum linked Slack users (leave empty for no limit)"
            parseLinkLimit
            SlackLinkLimitEditableMsg
            (case adminData.slackLinkLimit of
                Just limit ->
                    String.fromInt limit

                Nothing ->
                    ""
            )
            model.slackLinkLimit
        , case adminData.users of
            AdminDataNotLoaded ->
                Ui.text loadingText

            AdminDataLoading ->
                Ui.text loadingText

            AdminDataLoaded users ->
                Ui.Lazy.lazy5 userTableView timezone model.userTable users adminData.twoFactorAuthentication adminData.discordUsers
        , Ui.row
            [ Ui.spacing 16 ]
            (MyUi.simpleButton
                addUserRowButtonId
                PressedAddUserRow
                (Ui.text "Add new user")
                :: (if
                        SeqDict.isEmpty model.userTable.changedUsers
                            && Array.isEmpty model.userTable.newUsers
                            && SeqSet.isEmpty model.userTable.deletedUsers
                    then
                        []

                    else
                        [ MyUi.simpleButton
                            (Dom.id "Admin_resetUserChanges")
                            PressedResetUserChanges
                            (Ui.text "Reset")
                        , MyUi.simpleButton saveUserChangesButtonId PressedSaveUserChanges (Ui.text "Save changes")
                        , case model.submitError of
                            Just error ->
                                (case error of
                                    EmailAddressesAreNotUnique ->
                                        "Email addresses are not unique"

                                    InvalidChangesToUser ->
                                        "One or more user rows have invalid fields"

                                    ChangesAppliedToNonExistentUser id ->
                                        "User ID " ++ Id.toString id ++ " not found. Try reloading the page."

                                    CantRemoveAdminRoleFromYourself ->
                                        "You can't remove your own admin role"

                                    CantDeleteYourself ->
                                        "You can't delete your own account"

                                    InvalidNewUser ->
                                        "One or more new user rows have invalid fields"
                                )
                                    |> Ui.text
                                    |> Ui.el [ Ui.Font.color MyUi.errorColor ]

                            Nothing ->
                                Ui.none
                        ]
                   )
            )
        ]


guildsSection : Bool -> SeqSet AdminUiSection -> SeqSet (Id GuildId) -> AdminData -> Element Msg
guildsSection isMobile expandedSections expandedGuilds adminData =
    section
        isMobile
        expandedSections
        GuildsSection
        [ case adminData.guilds of
            AdminDataNotLoaded ->
                Ui.text loadingText

            AdminDataLoading ->
                Ui.text loadingText

            AdminDataLoaded guilds ->
                if SeqDict.isEmpty guilds then
                    Ui.text "No guilds"

                else
                    Ui.column
                        [ Ui.spacing 4 ]
                        (List.map
                            (\( guildId, guild ) ->
                                let
                                    isExpanded : Bool
                                    isExpanded =
                                        SeqSet.member guildId expandedGuilds

                                    channelCount : Int
                                    channelCount =
                                        SeqDict.size guild.channels
                                in
                                Ui.column
                                    [ Ui.spacing 4 ]
                                    [ Ui.row
                                        [ Ui.spacing 8, Ui.Font.size 14 ]
                                        [ Ui.el
                                            [ Ui.width Ui.shrink
                                            , Ui.Input.button (PressedExpandGuild guildId)
                                            , MyUi.hoverText
                                                (if isExpanded then
                                                    "Collapse"

                                                 else
                                                    "Expand"
                                                )
                                            ]
                                            (if isExpanded then
                                                Icons.collapseContainer

                                             else
                                                Icons.expandContainer
                                            )
                                        , Ui.text (Id.toString guildId)
                                        , Ui.text (GuildName.toString guild.name)
                                        , Ui.row
                                            [ Ui.spacing 8 ]
                                            [ Ui.text "Owner:"
                                            , case adminUser guild.owner adminData of
                                                Just user2 ->
                                                    userLabel user2

                                                Nothing ->
                                                    Ui.text (Id.toString guild.owner)
                                            ]
                                        , Ui.text ("Channels: " ++ String.fromInt channelCount)
                                        , Ui.text ("Members: " ++ String.fromInt guild.memberCount)
                                        , MyUi.deleteButton (deleteGuildButtonId guildId) (PressedDeleteGuild guildId)
                                        ]
                                    , if isExpanded then
                                        Ui.column
                                            [ Ui.spacing 2, Ui.paddingWith { left = 32, right = 0, top = 0, bottom = 0 } ]
                                            (List.map
                                                (\( _, channel ) ->
                                                    Ui.row
                                                        [ Ui.spacing 8, Ui.Font.size 13 ]
                                                        [ Ui.text ("#" ++ ChannelName.toString channel.name)
                                                        , Ui.text ("Messages: " ++ String.fromInt channel.messageCount)
                                                        ]
                                                )
                                                (SeqDict.toList guild.channels)
                                            )

                                      else
                                        Ui.none
                                    ]
                            )
                            (SeqDict.toList guilds)
                        )
        ]


deletedGuildsSection : Bool -> SeqSet AdminUiSection -> AdminData -> Element Msg
deletedGuildsSection isMobile expandedSections adminData =
    section
        isMobile
        expandedSections
        DeletedGuildsSection
        [ case adminData.deletedGuilds of
            AdminDataNotLoaded ->
                Ui.text loadingText

            AdminDataLoading ->
                Ui.text loadingText

            AdminDataLoaded deletedGuilds ->
                if SeqDict.isEmpty deletedGuilds then
                    Ui.text "No deleted guilds"

                else
                    Ui.column
                        [ Ui.spacing 4 ]
                        (List.map
                            (\( guildId, deletedGuild ) ->
                                Ui.row
                                    [ Ui.spacing 8, Ui.Font.size 14 ]
                                    [ Ui.text (Id.toString guildId)
                                    , Ui.text (GuildName.toString deletedGuild.name)
                                    , Ui.row
                                        [ Ui.spacing 8 ]
                                        [ Ui.text "Owner:"
                                        , case adminUser deletedGuild.owner adminData of
                                            Just user2 ->
                                                userLabel user2

                                            Nothing ->
                                                Ui.text (Id.toString deletedGuild.owner)
                                        ]
                                    , Ui.text ("Members: " ++ String.fromInt deletedGuild.memberCount)
                                    , MyUi.simpleButton
                                        (restoreGuildButtonId guildId)
                                        (PressedRestoreGuild guildId)
                                        (Ui.text "Restore")
                                    ]
                            )
                            (SeqDict.toList deletedGuilds)
                        )
        ]


discordGuildsSection :
    Bool
    -> SeqSet AdminUiSection
    -> SeqSet (Discord.Id Discord.GuildId)
    -> AdminData
    -> Element Msg
discordGuildsSection isMobile expandedSections expandedDiscordGuilds adminData =
    section
        isMobile
        expandedSections
        DiscordGuildsSection
        [ case ( adminData.discordGuilds, adminData.discordUsers ) of
            ( AdminDataLoaded discordGuilds, AdminDataLoaded discordUsers ) ->
                if SeqDict.isEmpty discordGuilds then
                    Ui.text "No Discord guilds"

                else
                    let
                        linkedDiscordUsers : SeqDict (Discord.Id Discord.UserId) DiscordUserData_ForAdmin
                        linkedDiscordUsers =
                            SeqDict.filter
                                (\_ discordUser ->
                                    case discordUser of
                                        FullData_ForAdmin _ ->
                                            True

                                        NeedsAuthAgain_ForAdmin _ ->
                                            True

                                        BasicData_ForAdmin _ ->
                                            False
                                )
                                discordUsers
                    in
                    Ui.column
                        [ Ui.spacing 4 ]
                        (List.map
                            (\( guildId, guild ) ->
                                let
                                    isExpanded : Bool
                                    isExpanded =
                                        SeqSet.member guildId expandedDiscordGuilds

                                    channelCount : Int
                                    channelCount =
                                        SeqDict.size guild.channels

                                    messageCount : Int
                                    messageCount =
                                        SeqDict.foldl
                                            (\_ channel total -> total + channel.messageCount + channel.threadMessageCount)
                                            0
                                            guild.channels

                                    owner : Discord.Id Discord.UserId
                                    owner =
                                        MembersAndOwner.owner guild.membersAndOwner

                                    members : SeqDict (Discord.Id Discord.UserId) { joinedAt : Maybe Time.Posix, roles : SeqSet (Discord.Id Discord.RoleId) }
                                    members =
                                        MembersAndOwner.members guild.membersAndOwner
                                in
                                Ui.column
                                    [ Ui.spacing 4 ]
                                    [ Ui.row
                                        [ Ui.spacing 8, Ui.Font.size 14 ]
                                        [ Ui.el
                                            [ Ui.width Ui.shrink
                                            , Ui.Input.button (PressedExpandDiscordGuild guildId)
                                            , MyUi.hoverText
                                                (if isExpanded then
                                                    "Collapse"

                                                 else
                                                    "Expand"
                                                )
                                            ]
                                            (if isExpanded then
                                                Icons.collapseContainer

                                             else
                                                Icons.expandContainer
                                            )
                                        , Ui.text (Discord.idToString guildId)
                                        , Ui.text (GuildName.toString guild.name)
                                        , Ui.row
                                            [ Ui.spacing 8 ]
                                            [ Ui.text "Owner:"
                                            , case SeqDict.get owner discordUsers of
                                                Just discordUser ->
                                                    discordUserLabel owner discordUser

                                                Nothing ->
                                                    Ui.text (Discord.idToString owner)
                                            ]
                                        , Ui.text ("Channels: " ++ String.fromInt channelCount)
                                        , Ui.el
                                            [ Ui.width Ui.shrink
                                            , MyUi.hoverText "Every message in the guild's channels and threads, deleted ones included"
                                            ]
                                            (Ui.text ("Messages: " ++ String.fromInt messageCount))
                                        , Ui.text ("Members: " ++ String.fromInt (SeqDict.size members))
                                        , if LocalState.canViewDiscordGuild linkedDiscordUsers guild.membersAndOwner then
                                            Ui.none

                                          else
                                            Ui.el
                                                [ Ui.width Ui.shrink
                                                , Ui.Font.color MyUi.errorColor
                                                , MyUi.hoverText "No linked Discord user is in this guild. It gets deleted once an hourly update has found it orphaned twice in a row."
                                                ]
                                                (Ui.text "Orphaned")
                                        , MyUi.deleteButton (deleteDiscordGuildButtonId guildId) (PressedDeleteDiscordGuild guildId)
                                        ]
                                    , if isExpanded then
                                        let
                                            linkedGuildMembers : List (Discord.Id Discord.UserId)
                                            linkedGuildMembers =
                                                SeqDict.intersect
                                                    (SeqDict.filter
                                                        (\_ discordUser ->
                                                            case discordUser of
                                                                FullData_ForAdmin _ ->
                                                                    True

                                                                _ ->
                                                                    False
                                                        )
                                                        discordUsers
                                                    )
                                                    (SeqDict.insert owner { joinedAt = Nothing, roles = SeqSet.empty } members)
                                                    |> SeqDict.keys
                                        in
                                        Ui.column
                                            [ Ui.spacing 2, Ui.paddingWith { left = 32, right = 0, top = 0, bottom = 0 } ]
                                            (discordGuildRoles (List.head linkedGuildMembers) guildId guild.roles
                                                :: discordGuildRoleMembers guildId guild.roles members discordUsers
                                                :: List.map
                                                    (discordGuildChannel linkedGuildMembers guild guildId adminData)
                                                    (SeqDict.toList guild.channels)
                                            )

                                      else
                                        Ui.none
                                    ]
                            )
                            (SeqDict.toList discordGuilds)
                        )

            _ ->
                Ui.text loadingText
        ]


slackWorkspacesSection :
    Bool
    -> SeqSet AdminUiSection
    -> SeqSet (Slack.Id Slack.TeamId)
    -> AdminData
    -> Element Msg
slackWorkspacesSection isMobile expandedSections expandedSlackWorkspaces adminData =
    section
        isMobile
        expandedSections
        SlackWorkspacesSection
        [ case adminData.slackWorkspaces of
            AdminDataLoaded slackWorkspaces ->
                if SeqDict.isEmpty slackWorkspaces then
                    Ui.text "No Slack workspaces"

                else
                    Ui.column
                        [ Ui.spacing 4 ]
                        (List.map
                            (\( teamId, workspace ) ->
                                let
                                    isExpanded : Bool
                                    isExpanded =
                                        SeqSet.member teamId expandedSlackWorkspaces
                                in
                                Ui.column
                                    [ Ui.spacing 4 ]
                                    [ Ui.row
                                        [ Ui.spacing 8, Ui.Font.size 14 ]
                                        [ Ui.el
                                            [ Ui.width Ui.shrink
                                            , Ui.Input.button (PressedExpandSlackWorkspace teamId)
                                            , Ui.id (Dom.idToString (expandSlackWorkspaceButtonId teamId))
                                            , MyUi.hoverText
                                                (if isExpanded then
                                                    "Collapse"

                                                 else
                                                    "Expand"
                                                )
                                            ]
                                            (if isExpanded then
                                                Icons.collapseContainer

                                             else
                                                Icons.expandContainer
                                            )
                                        , Ui.text (Slack.idToString teamId)
                                        , Ui.text workspace.name
                                        , Ui.text workspace.domain
                                        , Ui.text ("Channels: " ++ String.fromInt (SeqDict.size workspace.channels))
                                        , Ui.text ("Users: " ++ String.fromInt workspace.userCount)
                                        , Ui.row
                                            [ Ui.spacing 8 ]
                                            (Ui.text "Linked:"
                                                :: List.map
                                                    (\( slackUserId, slackUser ) ->
                                                        Ui.row
                                                            [ Ui.spacing 4, Ui.width Ui.shrink ]
                                                            [ Ui.text slackUser.name
                                                            , Ui.text "→"
                                                            , case adminUser slackUser.linkedTo adminData of
                                                                Just user ->
                                                                    userLabel user

                                                                Nothing ->
                                                                    Ui.text (Id.toString slackUser.linkedTo)
                                                            ]
                                                            |> Ui.el [ MyUi.hoverText (Slack.idToString slackUserId) ]
                                                    )
                                                    (SeqDict.toList workspace.linkedUsers)
                                            )
                                        , if SeqDict.isEmpty workspace.linkedUsers then
                                            Ui.el
                                                [ Ui.width Ui.shrink
                                                , Ui.Font.color MyUi.errorColor
                                                , MyUi.hoverText "No linked Slack user is in this workspace. It gets deleted once an hourly update has found it orphaned twice in a row."
                                                ]
                                                (Ui.text "Orphaned")

                                          else
                                            Ui.none
                                        , MyUi.deleteButton (deleteSlackWorkspaceButtonId teamId) (PressedDeleteSlackWorkspace teamId)
                                        ]
                                    , if isExpanded then
                                        Ui.column
                                            [ Ui.spacing 2, Ui.paddingWith { left = 32, right = 0, top = 0, bottom = 0 } ]
                                            (List.map
                                                (\( channelId, channel ) ->
                                                    Ui.row
                                                        [ Ui.spacing 8, Ui.Font.size 13 ]
                                                        [ Ui.text (Slack.idToString channelId)
                                                        , Ui.text ("#" ++ ChannelName.toString channel.name)
                                                        , if channel.isPrivate then
                                                            Ui.text "Private"

                                                          else
                                                            Ui.none
                                                        , Ui.text ("Messages: " ++ String.fromInt channel.messageCount)
                                                        , firstMessageView channel
                                                        , Ui.row
                                                            [ Ui.spacing 8 ]
                                                            (Ui.text "Visible to:"
                                                                :: List.map
                                                                    (\slackUserId ->
                                                                        case SeqDict.get slackUserId workspace.linkedUsers of
                                                                            Just slackUser ->
                                                                                Ui.text slackUser.name

                                                                            Nothing ->
                                                                                Ui.text (Slack.idToString slackUserId)
                                                                    )
                                                                    (SeqSet.toList channel.linkedMembers)
                                                            )
                                                        ]
                                                )
                                                (SeqDict.toList workspace.channels)
                                            )

                                      else
                                        Ui.none
                                    ]
                            )
                            (SeqDict.toList slackWorkspaces)
                        )

            AdminDataLoading ->
                Ui.text loadingText

            AdminDataNotLoaded ->
                Ui.text loadingText
        ]


slackDmChannelsSection : Bool -> SeqSet AdminUiSection -> AdminData -> Element Msg
slackDmChannelsSection isMobile expandedSections adminData =
    section
        isMobile
        expandedSections
        SlackDmChannelsSection
        [ case ( adminData.slackDmChannels, adminData.slackWorkspaces ) of
            ( AdminDataLoaded slackDmChannels, AdminDataLoaded slackWorkspaces ) ->
                if SeqDict.isEmpty slackDmChannels then
                    Ui.text "No Slack DM channels"

                else
                    Ui.column
                        [ Ui.spacing 4 ]
                        (List.map
                            (\( channelId, channel ) ->
                                Ui.row
                                    [ Ui.spacing 8, Ui.Font.size 14 ]
                                    [ Ui.text (Slack.idToString channelId)
                                    , case SeqDict.get channel.teamId slackWorkspaces of
                                        Just workspace ->
                                            Ui.text workspace.name

                                        Nothing ->
                                            Ui.text (Slack.idToString channel.teamId)
                                    , Ui.row
                                        [ Ui.spacing 8 ]
                                        (Ui.text "Members:"
                                            :: List.map
                                                (\member -> Ui.el [ MyUi.hoverText (Slack.idToString member.id) ] (Ui.text member.name))
                                                channel.members
                                        )
                                    , Ui.text ("Messages: " ++ String.fromInt channel.messageCount)
                                    , firstMessageView channel
                                    , if
                                        List.any
                                            (\member ->
                                                case SeqDict.get channel.teamId slackWorkspaces of
                                                    Just workspace ->
                                                        SeqDict.member member.id workspace.linkedUsers

                                                    Nothing ->
                                                        False
                                            )
                                            channel.members
                                      then
                                        Ui.none

                                      else
                                        Ui.el
                                            [ Ui.width Ui.shrink
                                            , Ui.Font.color MyUi.errorColor
                                            , MyUi.hoverText "No linked Slack user is in this DM. It gets deleted once an hourly update has found it orphaned twice in a row."
                                            ]
                                            (Ui.text "Orphaned")
                                    , MyUi.deleteButton (deleteSlackDmChannelButtonId channelId) (PressedDeleteSlackDmChannel channelId)
                                    ]
                            )
                            (SeqDict.toList slackDmChannels)
                        )

            _ ->
                Ui.text loadingText
        ]


spinner : Element msg
spinner =
    Ui.el
        [ Ui.width (Ui.px channelRowHeight)
        , Ui.height (Ui.px channelRowHeight)
        , Ui.contentCenterX
        , Ui.contentCenterY
        ]
        Icons.spinner


loadingChannelView : Maybe (LoadingDiscordChannelStep Int) -> Element msg -> Element msg
loadingChannelView isReloading resetButton2 =
    case isReloading of
        Just LoadingDiscordChannelMessages ->
            Ui.row
                [ Ui.contentCenterY, Ui.spacing 8 ]
                [ spinner, Ui.text "Loading messages" ]

        Just (LoadingDiscordChannelAttachments _ attachmentCount) ->
            Ui.row
                [ Ui.contentCenterY, Ui.spacing 8 ]
                [ spinner, Ui.text ("Loading " ++ String.fromInt attachmentCount ++ " attachments") ]

        _ ->
            resetButton2


loadingChannelErrorView : String -> Maybe (LoadingDiscordChannelStep Int) -> Element Msg
loadingChannelErrorView channelId isReloading =
    case isReloading of
        Just (LoadingDiscordChannelMessagesFailed error) ->
            MyUi.errorBox
                (Dom.id ("Admin_errorBox_" ++ channelId))
                PressedCopyText
                ("Loading messages failed: " ++ Discord.httpErrorToString error)

        _ ->
            Ui.none


discordGuildRoles :
    Maybe (Discord.Id Discord.UserId)
    -> Discord.Id Discord.GuildId
    -> SeqDict (Discord.Id Discord.RoleId) DiscordRole
    -> Element Msg
discordGuildRoles maybeUserId guildId roles =
    Ui.row
        [ Ui.spacing 8, Ui.Font.size 13 ]
        [ case maybeUserId of
            Just userId ->
                reloadButton
                    "Reload roles and channel permissions"
                    (reloadDiscordGuildButtonId guildId)
                    (PressedReloadDiscordGuild userId guildId)

            Nothing ->
                Ui.none
        , if SeqDict.isEmpty roles then
            Ui.text "No roles loaded. Press reload to fetch roles and channel permissions."

          else
            List.sortBy .name (SeqDict.values roles)
                |> List.map .name
                |> String.join ", "
                |> (\text -> Ui.text ("Roles (" ++ String.fromInt (SeqDict.size roles) ++ "): " ++ text))
        ]


reloadDiscordGuildButtonId : Discord.Id Discord.GuildId -> HtmlId
reloadDiscordGuildButtonId guildId =
    Dom.id ("admin_reloadDiscordGuild_" ++ Discord.idToString guildId)


{-| Lists every member that has at least one role besides the @everyone role (whose id equals the
guild id). The guild owner's roles aren't tracked, so only regular members appear here.
-}
discordGuildRoleMembers :
    Discord.Id Discord.GuildId
    -> SeqDict (Discord.Id Discord.RoleId) DiscordRole
    -> SeqDict (Discord.Id Discord.UserId) { joinedAt : Maybe Time.Posix, roles : SeqSet (Discord.Id Discord.RoleId) }
    -> SeqDict (Discord.Id Discord.UserId) DiscordUserData_ForAdmin
    -> Element Msg
discordGuildRoleMembers guildId roles members discordUsers =
    let
        everyoneRoleId : String
        everyoneRoleId =
            Discord.idToString guildId

        roleName : Discord.Id Discord.RoleId -> String
        roleName roleId =
            case SeqDict.get roleId roles of
                Just role ->
                    role.name

                Nothing ->
                    Discord.idToString roleId

        userName : Discord.Id Discord.UserId -> String
        userName userId =
            case SeqDict.get userId discordUsers of
                Just (FullData_ForAdmin data) ->
                    data.user.username

                Just (BasicData_ForAdmin data) ->
                    data.user.username

                Just (NeedsAuthAgain_ForAdmin data) ->
                    data.user.username

                Nothing ->
                    Discord.idToString userId

        membersWithRoles : List ( Discord.Id Discord.UserId, List String )
        membersWithRoles =
            SeqDict.toList members
                |> List.filterMap
                    (\( userId, member ) ->
                        case
                            SeqSet.toList member.roles
                                |> List.filter (\roleId -> Discord.idToString roleId /= everyoneRoleId)
                                |> List.map roleName
                                |> List.sort
                        of
                            [] ->
                                Nothing

                            roleNames ->
                                Just ( userId, roleNames )
                    )
                |> List.sortBy (\( userId, _ ) -> String.toLower (userName userId))
    in
    Ui.column
        [ Ui.spacing 2, Ui.Font.size 13 ]
        (case membersWithRoles of
            [] ->
                [ Ui.text "No users with roles (besides @everyone)" ]

            _ ->
                Ui.text ("Users with roles (" ++ String.fromInt (List.length membersWithRoles) ++ "):")
                    :: List.map
                        (\( userId, roleNames ) ->
                            Ui.row
                                [ Ui.spacing 8
                                , Ui.paddingWith { left = 16, right = 0, top = 0, bottom = 0 }
                                ]
                                [ case SeqDict.get userId discordUsers of
                                    Just discordUser ->
                                        discordUserLabel userId discordUser

                                    Nothing ->
                                        Ui.text (Discord.idToString userId)
                                , Ui.text (String.join ", " roleNames)
                                ]
                        )
                        membersWithRoles
        )


{-| A linked user can only load a channel's messages if they are allowed to view that channel.
Picking any linked guild member means private channels get loaded with a user Discord answers 403
for, so the channel's permission overwrites decide who to load it with.
-}
discordChannelReloadUser :
    List (Discord.Id Discord.UserId)
    -> Discord.Id Discord.GuildId
    -> AdminData_DiscordGuild
    -> AdminData_DiscordChannel
    -> Maybe (Discord.Id Discord.UserId)
discordChannelReloadUser linkedGuildMembers guildId guild channel =
    List.filter (LocalState.canViewDiscordChannel guildId channel guild) linkedGuildMembers
        |> List.head


discordGuildChannel :
    List (Discord.Id Discord.UserId)
    -> AdminData_DiscordGuild
    -> Discord.Id Discord.GuildId
    -> AdminData
    -> ( Discord.Id Discord.ChannelId, AdminData_DiscordChannel )
    -> Element Msg
discordGuildChannel linkedGuildMembers guild guildId adminData ( channelId, channel ) =
    let
        isReloading : Maybe (LoadingDiscordChannelStep Int)
        isReloading =
            LocalState.isDiscordGuildChannelReloading channelId adminData.loadingDiscordChannels

        maybeUserId : Maybe (Discord.Id Discord.UserId)
        maybeUserId =
            discordChannelReloadUser linkedGuildMembers guildId guild channel
    in
    Ui.row
        [ Ui.spacing 8, Ui.Font.size 13 ]
        [ loadingChannelView
            isReloading
            (case maybeUserId of
                Just userId ->
                    resetButton
                        (Dom.id ("admin_reloadDiscordChannel_" ++ Discord.idToString channelId))
                        (PressedReloadDiscordChannel userId guildId channelId)

                Nothing ->
                    Ui.none
            )
        , Ui.text ("#" ++ ChannelName.toString channel.name)
        , Ui.text ("Messages: " ++ String.fromInt channel.messageCount)
        , firstMessageView channel
        , Ui.text ("Threads: " ++ String.fromInt channel.threadCount)
        , Ui.text ("Thread messages: " ++ String.fromInt channel.threadMessageCount)
        , loadingChannelErrorView (Discord.idToString channelId) isReloading
        ]


firstMessageView : { a | firstMessage : Maybe (Message messageId userId channelId) } -> Element Msg
firstMessageView channel =
    case channel.firstMessage of
        Just firstMessage ->
            let
                firstMessageLabel : { element : Element msg, id : Ui.Input.Label }
                firstMessageLabel =
                    Ui.Input.label "admin_discordGuildChannelFirstMessage" [ Ui.width Ui.shrink ] (Ui.text "First message:")
            in
            Ui.row
                [ Ui.spacing 8 ]
                [ firstMessageLabel.element
                , Ui.Input.text
                    [ Html.Attributes.readonly True |> Ui.htmlAttribute
                    , Ui.paddingXY 4 0
                    , Ui.background MyUi.background2
                    , Ui.height (Ui.px channelRowHeight)
                    ]
                    { text = LocalState.messageToString Time.utc SeqDict.empty SeqDict.empty SeqDict.empty firstMessage
                    , onChange = \_ -> TypedInReadOnlyTextInput
                    , label = firstMessageLabel.id
                    , placeholder = Nothing
                    }
                ]

        Nothing ->
            Ui.none


channelRowHeight : number
channelRowHeight =
    30


dmChannelParticipants : AdminData -> DmChannelId -> Element msg
dmChannelParticipants adminData channelId =
    let
        ( userIdA, userIdB ) =
            DmChannelId.toUserIds channelId
    in
    [ userIdA, userIdB ]
        |> List.map
            (\userId ->
                case adminUser userId adminData of
                    Just user ->
                        userLabel user

                    Nothing ->
                        Ui.text (Id.toString userId)
            )
        |> Ui.row [ Ui.spacing 8, Ui.width Ui.shrink ]


dmChannelsSection : Bool -> SeqSet AdminUiSection -> AdminData -> Element Msg
dmChannelsSection isMobile expandedSections adminData =
    section
        isMobile
        expandedSections
        DmChannelsSection
        [ case adminData.dmChannels of
            AdminDataNotLoaded ->
                Ui.text loadingText

            AdminDataLoading ->
                Ui.text loadingText

            AdminDataLoaded dmChannels ->
                if SeqDict.isEmpty dmChannels then
                    Ui.text "No DM channels"

                else
                    Ui.column
                        [ Ui.spacing 4 ]
                        (List.map
                            (\( channelId, channel ) ->
                                Ui.row
                                    [ Ui.spacing 8, Ui.Font.size 14 ]
                                    [ dmChannelParticipants adminData channelId
                                    , Ui.text ("Messages: " ++ String.fromInt channel.messageCount)
                                    , Ui.text ("Threads: " ++ String.fromInt channel.threadCount)
                                    ]
                            )
                            (SeqDict.toList dmChannels)
                        )
        ]


discordDmChannelsSection : Bool -> SeqSet AdminUiSection -> AdminData -> Element Msg
discordDmChannelsSection isMobile expandedSections adminData =
    section
        isMobile
        expandedSections
        DiscordDmChannelsSection
        [ case ( adminData.discordDmChannels, adminData.discordUsers ) of
            ( AdminDataLoaded discordDmChannels, AdminDataLoaded discordUsers ) ->
                if SeqDict.isEmpty discordDmChannels then
                    Ui.text "No Discord DM channels"

                else
                    Ui.column
                        [ Ui.spacing 4 ]
                        (List.map
                            (\( channelId, channel ) ->
                                let
                                    isReloading : Maybe (LoadingDiscordChannelStep Int)
                                    isReloading =
                                        LocalState.isDiscordDmChannelReloading channelId adminData.loadingDiscordChannels

                                    userThatCanReload : Maybe (Discord.Id Discord.UserId)
                                    userThatCanReload =
                                        NonemptyDict.keys channel.members
                                            |> List.Nonempty.toList
                                            |> SeqSet.fromList
                                            |> SeqSet.intersect
                                                (SeqDict.filter
                                                    (\_ discordUser ->
                                                        case discordUser of
                                                            FullData_ForAdmin _ ->
                                                                True

                                                            _ ->
                                                                False
                                                    )
                                                    discordUsers
                                                    |> SeqDict.keys
                                                    |> SeqSet.fromList
                                                )
                                            |> SeqSet.toList
                                            |> List.head
                                in
                                Ui.row
                                    [ Ui.spacing 8, Ui.Font.size 14 ]
                                    [ loadingChannelView
                                        isReloading
                                        (case userThatCanReload of
                                            Just userId ->
                                                resetButton
                                                    (Dom.id ("admin_reloadDiscordDmChannel_" ++ Discord.idToString channelId))
                                                    (PressedReloadDiscordDmChannel userId channelId)

                                            Nothing ->
                                                Ui.none
                                        )
                                    , Ui.text (Discord.idToString channelId)
                                    , Ui.row
                                        [ Ui.spacing 8 ]
                                        [ Ui.text "Members:"
                                        , NonemptyDict.toList channel.members
                                            |> List.map
                                                (\( discordUserId, _ ) ->
                                                    case SeqDict.get discordUserId discordUsers of
                                                        Just discordUser ->
                                                            discordUserLabel discordUserId discordUser

                                                        Nothing ->
                                                            Ui.text (Discord.idToString discordUserId)
                                                )
                                            |> Ui.row [ Ui.spacing 8, Ui.width Ui.shrink ]
                                        ]
                                    , Ui.text ("Messages: " ++ String.fromInt channel.messageCount)
                                    , firstMessageView channel
                                    , loadingChannelErrorView (Discord.idToString channelId) isReloading
                                    , MyUi.deleteButton (deleteDiscordDmChannelButtonId channelId) (PressedDeleteDiscordDmChannel channelId)
                                    ]
                            )
                            (SeqDict.toList discordDmChannels)
                        )

            _ ->
                Ui.text loadingText
        ]


discordUsersSection : Bool -> SeqSet AdminUiSection -> AdminData -> Element Msg
discordUsersSection isMobile expandedSections adminData =
    section
        isMobile
        expandedSections
        DiscordUsersSection
        [ case adminData.discordUsers of
            AdminDataNotLoaded ->
                Ui.text loadingText

            AdminDataLoading ->
                Ui.text loadingText

            AdminDataLoaded discordUsers ->
                if SeqDict.isEmpty discordUsers then
                    Ui.text "No Discord user"

                else
                    Ui.column
                        [ Ui.spacing 4 ]
                        (List.map
                            (\( discordUserId, discordUser ) ->
                                Ui.row
                                    [ Ui.spacing 8, Ui.Font.size 14 ]
                                    [ Ui.el [ Ui.width (Ui.px 150) ] (Ui.text (Discord.idToString discordUserId))
                                    , discordUserLabel discordUserId discordUser
                                    , Ui.el
                                        [ Ui.widthMin 200, Ui.width Ui.shrink ]
                                        (case discordUser of
                                            FullData_ForAdmin data ->
                                                linkedToView adminData data.linkedTo

                                            BasicData_ForAdmin _ ->
                                                Ui.none

                                            NeedsAuthAgain_ForAdmin data ->
                                                linkedToView adminData data.linkedTo
                                        )
                                    , Ui.el
                                        [ Ui.width (Ui.px 260) ]
                                        (case discordUser of
                                            FullData_ForAdmin data ->
                                                gatewayStatusView data.gateway

                                            BasicData_ForAdmin _ ->
                                                Ui.none

                                            NeedsAuthAgain_ForAdmin _ ->
                                                Ui.el
                                                    [ Ui.Font.color MyUi.errorColor ]
                                                    (Ui.text "No websocket, needs auth again")
                                        )
                                    ]
                            )
                            (SeqDict.toList discordUsers)
                        )
        ]


{-| Whether the backend is holding an open gateway websocket for a Discord user, and how many
reconnects in a row have been started without one getting as far as ready or resumed. That count is
what the reconnect backoff in Discord.elm uses to decide how long to wait, so a number that keeps
climbing means we're failing to get back onto the gateway.
-}
gatewayStatusView : DiscordGatewayStatus -> Element msg
gatewayStatusView gateway =
    Ui.row
        [ Ui.spacing 8, Ui.width Ui.shrink ]
        [ if gateway.websocketIsOpen then
            Ui.el [ Ui.width Ui.shrink ] (Ui.text "Websocket open")

          else
            Ui.el [ Ui.width Ui.shrink, Ui.Font.color MyUi.errorColor ] (Ui.text "Websocket closed")
        , if gateway.failedReconnectAttempts == 0 then
            Ui.none

          else
            Ui.el
                [ Ui.width Ui.shrink, Ui.Font.color MyUi.errorColor ]
                (Ui.text
                    (String.fromInt gateway.failedReconnectAttempts
                        ++ (if gateway.failedReconnectAttempts == 1 then
                                " failed reconnect"

                            else
                                " failed reconnects"
                           )
                    )
                )
        ]


userLabel : BackendUser -> Element msg
userLabel user =
    Ui.row
        [ Ui.spacing 8, Ui.width Ui.shrink ]
        [ User.profileImage (Just user)
        , Ui.el
            [ Ui.width Ui.shrink ]
            (Ui.text (PersonName.toString user.name))
        ]


discordUserLabel : Discord.Id Discord.UserId -> DiscordUserData_ForAdmin -> Element msg
discordUserLabel userId discordUser =
    Ui.row
        [ Ui.spacing 8, Ui.width Ui.shrink ]
        [ User.discordProfileImage
            RichText.defaultColor
            userId
            (case discordUser of
                FullData_ForAdmin data ->
                    data.icon

                BasicData_ForAdmin data ->
                    data.icon

                NeedsAuthAgain_ForAdmin data ->
                    data.icon
            )
        , Ui.el
            [ Ui.width Ui.shrink ]
            (case discordUser of
                FullData_ForAdmin data ->
                    Ui.text data.user.username

                BasicData_ForAdmin data ->
                    Ui.text data.user.username

                NeedsAuthAgain_ForAdmin data ->
                    Ui.text data.user.username
            )
        ]


linkedToView : AdminData -> Id UserId -> Element msg
linkedToView adminData userId =
    case adminUser userId adminData of
        Just user ->
            Ui.row
                [ Ui.spacing 8, Ui.width Ui.shrink ]
                [ User.profileImage (Just user), Ui.text (PersonName.toString user.name) ]

        Nothing ->
            Ui.none


addUserRowButtonId : HtmlId
addUserRowButtonId =
    Dom.id "admin_adduserRowButton"


userTableCellButtonId : UserTableId -> UserColumn -> HtmlId
userTableCellButtonId userTableId userColumn =
    "admin_userTableCellButton_"
        ++ userTableIdToDomId userTableId
        ++ userColumnToTitle userColumn
        |> Dom.id


userTableIdToDomId : UserTableId -> String
userTableIdToDomId userTableId =
    case userTableId of
        ExistingUserId userId ->
            "a_" ++ Id.toString userId ++ "_"

        NewUserId index ->
            "b_" ++ String.fromInt index ++ "_"


saveUserChangesButtonId : HtmlId
saveUserChangesButtonId =
    Dom.id "admin_saveUserChangesButton"


userTableView :
    Time.Zone
    -> UserTable
    -> NonemptyDict (Id UserId) BackendUser
    -> SeqDict (Id UserId) Time.Posix
    -> AdminDataStatus (SeqDict (Discord.Id Discord.UserId) DiscordUserData_ForAdmin)
    -> Element Msg
userTableView timezone tableState users twoFactorAuthentication discordUsers =
    Ui.Table.viewWithState
        tableAttributes
        (userTableColumns timezone tableState users twoFactorAuthentication (linkedDiscordAccounts discordUsers))
        tableState.table
        (List.map
            (\( userId, user ) ->
                ( ExistingUserId userId
                , case SeqDict.get userId tableState.changedUsers of
                    Just change ->
                        change

                    Nothing ->
                        userToEditUser user
                )
            )
            (NonemptyDict.toList users)
            ++ List.indexedMap (\index user -> ( NewUserId index, user )) (Array.toList tableState.newUsers)
        )


linkedDiscordAccounts :
    AdminDataStatus (SeqDict (Discord.Id Discord.UserId) DiscordUserData_ForAdmin)
    -> Maybe (SeqDict (Id UserId) (List String))
linkedDiscordAccounts discordUsers =
    case discordUsers of
        AdminDataLoaded discordUsers2 ->
            SeqDict.foldl
                (\_ discordUser dict ->
                    case discordUser of
                        FullData_ForAdmin data ->
                            SeqDict.update data.linkedTo (\list -> Just (data.user.username :: Maybe.withDefault [] list)) dict

                        NeedsAuthAgain_ForAdmin data ->
                            SeqDict.update data.linkedTo (\list -> Just (data.user.username :: Maybe.withDefault [] list)) dict

                        BasicData_ForAdmin _ ->
                            dict
                )
                SeqDict.empty
                discordUsers2
                |> Just

        AdminDataLoading ->
            Nothing

        AdminDataNotLoaded ->
            Nothing


tableAttributes : List (Ui.Attribute msg)
tableAttributes =
    [ Ui.width Ui.fill
    , Ui.borderWith { top = 1, bottom = 1, left = 0, right = 0 }
    , cellBorderColor
    ]


cellBorderColor : Ui.Attribute msg
cellBorderColor =
    Ui.borderColor MyUi.buttonBorder


type UserColumn
    = NameColumn
    | EmailAddressColumn


validateColumn : UserColumn -> String -> Result String ()
validateColumn column text =
    case column of
        NameColumn ->
            case PersonName.fromString text of
                Ok _ ->
                    Ok ()

                Err error ->
                    Err error

        EmailAddressColumn ->
            case EmailAddress.fromString text of
                Just _ ->
                    Ok ()

                Nothing ->
                    Err "Invalid email"


editCellTextInputId : HtmlId
editCellTextInputId =
    Dom.id "admin_editCellTextInput"


tableCell :
    Bool
    -> UserTable
    -> UserColumn
    -> ( UserTableId, EditedBackendUser )
    -> Element Msg
tableCell isEmail state column ( userTableId, user ) =
    let
        isEditing : Maybe String
        isEditing =
            case state.editingCell of
                Just editingCell ->
                    if editingCell.column == column && editingCell.userId == userTableId then
                        Just editingCell.text

                    else
                        Nothing

                Nothing ->
                    Nothing
    in
    case isEditing of
        Just text ->
            Ui.el
                [ Ui.Font.size 14 ]
                ((if isEmail then
                    Ui.Input.email

                  else
                    Ui.Input.text
                 )
                    [ Ui.width Ui.fill
                    , Ui.height Ui.fill
                    , Ui.paddingXY 8 4
                    , Ui.Events.onLoseFocus (EditCellLostFocus userTableId column)
                    , Dom.idToString editCellTextInputId |> Ui.id
                    , Ui.rounded 0
                    , Html.Events.on "keydown"
                        (Json.Decode.map2 Tuple.pair
                            (Json.Decode.field "shiftKey" Json.Decode.bool)
                            (Json.Decode.field "key" Json.Decode.string)
                            |> Json.Decode.andThen
                                (\( shift, key ) ->
                                    if key == "Enter" then
                                        Json.Decode.succeed (EnterKeyInEditCell userTableId column)

                                    else if key == "Tab" then
                                        Json.Decode.succeed (TabKeyInEditCell shift)

                                    else if key == "Escape" then
                                        Json.Decode.succeed EscapeKeyInEditCell

                                    else
                                        Json.Decode.fail ""
                                )
                        )
                        |> Ui.htmlAttribute
                    ]
                    { onChange = TypedEditCell
                    , text = text
                    , placeholder = Nothing
                    , label = Ui.Input.labelHidden "Edit cell"
                    }
                )

        Nothing ->
            let
                text : String
                text =
                    localChangeToText column user
            in
            case validateColumn column text of
                Ok _ ->
                    Ui.el
                        [ Ui.Events.onMouseDown (PressedEditCell userTableId column)
                        , Ui.Font.size 14
                        , Ui.paddingXY 8 4
                        , cellBackgroundColor userTableId state
                        , Ui.height Ui.fill
                        , Ui.contentCenterY
                        , userTableCellButtonId userTableId column |> Dom.idToString |> Ui.id
                        ]
                        (Ui.text text)

                Err error ->
                    Ui.el
                        [ Ui.Events.onMouseDown (PressedEditCell userTableId column)
                        , Ui.height Ui.fill
                        , Ui.contentCenterY
                        , Ui.Font.size 14
                        , Ui.paddingWith { left = 8, right = 8, top = 4, bottom = 16 }
                        , cellBackgroundColor userTableId state
                        , Ui.borderColor MyUi.errorColor
                        , Ui.border 1
                        , userTableCellButtonId userTableId column |> Dom.idToString |> Ui.id
                        , Ui.inFront
                            (Ui.el
                                [ Ui.alignBottom
                                , Ui.Font.size 12
                                , Ui.Font.color MyUi.white
                                , Ui.background MyUi.errorColor
                                , Ui.move (Ui.down 1)
                                , Ui.width Ui.shrink
                                , Ui.paddingXY 4 0
                                ]
                                (Ui.text error)
                            )
                        ]
                        (Ui.text text)


cellBackgroundColor : UserTableId -> UserTable -> Ui.Attribute msg
cellBackgroundColor userTableId state =
    case userTableId of
        ExistingUserId userId ->
            if SeqSet.member userId state.deletedUsers then
                Ui.background deleteColor

            else if SeqDict.member userId state.changedUsers then
                Ui.background editColor

            else
                Ui.noAttr

        NewUserId _ ->
            Ui.background newRowColor


newRowColor : Ui.Color
newRowColor =
    Ui.rgb 45 69 41


localChangeToText : UserColumn -> EditedBackendUser -> String
localChangeToText column localChange =
    case column of
        NameColumn ->
            localChange.name

        EmailAddressColumn ->
            localChange.email


editColor : Ui.Color
editColor =
    Ui.rgb 104 95 65


deleteColor : Ui.Color
deleteColor =
    Ui.rgb 108 70 68


type RowButtonType
    = DeleteButton
    | ResetButton (Id UserId)


userColumnToTitle : UserColumn -> String
userColumnToTitle userColumn =
    case userColumn of
        NameColumn ->
            "Name"

        EmailAddressColumn ->
            "Email"


userTableColumns :
    Time.Zone
    -> UserTable
    -> NonemptyDict (Id UserId) BackendUser
    -> SeqDict (Id UserId) Time.Posix
    -> Maybe (SeqDict (Id UserId) (List String))
    -> Ui.Table.Config Table.Model rowState ( UserTableId, EditedBackendUser ) Msg
userTableColumns timezone tableState users twoFactorAuthentication discordAccounts =
    Table.tableConfig
        (Dom.id "Admin_userTable")
        True
        UserTableMsg
        identity
        [ { title = ""
          , view =
                \( userTableId, _ ) ->
                    let
                        showButton : RowButtonType
                        showButton =
                            case userTableId of
                                ExistingUserId userId ->
                                    if SeqDict.member userId tableState.changedUsers then
                                        ResetButton userId

                                    else if SeqSet.member userId tableState.deletedUsers then
                                        ResetButton userId

                                    else
                                        DeleteButton

                                NewUserId _ ->
                                    DeleteButton
                    in
                    Ui.el
                        [ cellBackgroundColor userTableId tableState
                        , Ui.paddingWith { left = 8, right = 4, top = 0, bottom = 0 }
                        , Ui.height Ui.fill
                        , Ui.contentCenterY
                        ]
                        (case showButton of
                            DeleteButton ->
                                MyUi.deleteButton (deleteUserButtonId userTableId) (PressedDeleteUser userTableId)

                            ResetButton userId ->
                                resetButton (Dom.id "Admin_resetUser") (PressedResetUser userId)
                        )
          , sortBy = Nothing
          }
        , { title = "Id"
          , view =
                \( userTableId, _ ) ->
                    Ui.el
                        [ Ui.paddingXY 8 4
                        , Ui.Font.size 14
                        , Ui.contentCenterY
                        , cellBackgroundColor userTableId tableState
                        , Ui.height Ui.fill
                        ]
                        (case userTableId of
                            ExistingUserId userId ->
                                Ui.text (Id.toString userId)

                            NewUserId _ ->
                                Ui.none
                        )
          , sortBy =
                List.sortBy
                    (\( userTableId, _ ) ->
                        case userTableId of
                            ExistingUserId userId ->
                                ( 0, Id.toInt userId )

                            NewUserId index ->
                                ( 1, index )
                    )
                    |> Just
          }
        , { title = userColumnToTitle NameColumn
          , view = tableCell False tableState NameColumn
          , sortBy = Just (List.sortBy (\( _, user ) -> user.name))
          }
        , { title = userColumnToTitle EmailAddressColumn
          , view = tableCell True tableState EmailAddressColumn
          , sortBy = Just (List.sortBy (\( _, user ) -> user.email))
          }
        , { title = "Created at"
          , view =
                \( userTableId, user ) ->
                    Ui.el
                        [ Ui.paddingXY 8 4
                        , Ui.Font.size 14
                        , Ui.contentCenterY
                        , cellBackgroundColor userTableId tableState
                        , Ui.height Ui.fill
                        ]
                        (Ui.text (MyUi.datestamp timezone user.createdAt))
          , sortBy = Just (List.sortBy (\( _, user ) -> Time.posixToMillis user.createdAt))
          }
        , { title = "Admin"
          , view =
                \( userTableId, user ) ->
                    Ui.el
                        [ cellBackgroundColor userTableId tableState, Ui.height Ui.fill ]
                        (Ui.el
                            [ Ui.width Ui.shrink, Ui.centerX, Ui.centerY ]
                            (Ui.Input.checkbox
                                [ Ui.id ("admin_isAdmin_" ++ userTableIdToDomId userTableId) ]
                                { onChange = ToggleIsAdmin userTableId
                                , icon = Nothing
                                , checked = user.isAdmin
                                , label = Ui.Input.labelHidden "Is admin"
                                }
                            )
                        )
          , sortBy = Nothing
          }
        , { title = "Has 2FA"
          , view =
                \( userTableId, _ ) ->
                    Ui.el
                        [ cellBackgroundColor userTableId tableState
                        , Ui.Font.size 14
                        , Ui.paddingXY 8 4
                        , Ui.height Ui.fill
                        ]
                        (case userTableId of
                            ExistingUserId userId ->
                                case SeqDict.get userId twoFactorAuthentication of
                                    Just enabledAt ->
                                        Ui.text (MyUi.datestamp timezone enabledAt)

                                    Nothing ->
                                        Ui.none

                            NewUserId _ ->
                                Ui.none
                        )
          , sortBy = Nothing
          }
        , { title = "Discord accounts"
          , view =
                \( userTableId, _ ) ->
                    Ui.el
                        [ cellBackgroundColor userTableId tableState
                        , Ui.Font.size 14
                        , Ui.paddingXY 8 4
                        , Ui.height Ui.fill
                        , Ui.id ("admin_discordAccounts_" ++ userTableIdToDomId userTableId)
                        ]
                        (case ( userTableId, discordAccounts ) of
                            ( ExistingUserId userId, Just discordAccounts2 ) ->
                                case SeqDict.get userId discordAccounts2 of
                                    Just usernames ->
                                        Ui.text (String.join ", " (List.sort usernames))

                                    Nothing ->
                                        Ui.none

                            ( ExistingUserId _, Nothing ) ->
                                Ui.text loadingText

                            ( NewUserId _, _ ) ->
                                Ui.none
                        )
          , sortBy = Nothing
          }
        , { title = "Email notifications"
          , view =
                \( userTableId, _ ) ->
                    Ui.el
                        [ cellBackgroundColor userTableId tableState
                        , Ui.Font.size 14
                        , Ui.paddingXY 8 4
                        , Ui.height Ui.fill
                        , Ui.contentCenterY
                        ]
                        (case userTableId of
                            ExistingUserId userId ->
                                case NonemptyDict.get userId users of
                                    Just user ->
                                        case user.emailNotifications of
                                            NeverNotifyMe ->
                                                Ui.none

                                            NotifyMeWhenMentioned ->
                                                Ui.text "Enabled"

                                    Nothing ->
                                        Ui.none

                            NewUserId _ ->
                                Ui.none
                        )
          , sortBy = Nothing
          }
        , { title = "Marked for deletion"
          , view =
                \( userTableId, user ) ->
                    Ui.el
                        [ cellBackgroundColor userTableId tableState
                        , Ui.Font.size 14
                        , Ui.paddingXY 8 4
                        , Ui.height Ui.fill
                        , Ui.contentCenterY
                        , Ui.contentCenterX
                        ]
                        (case user.deleteAccountAt of
                            Just deleteAt ->
                                MyUi.datestamp timezone deleteAt |> Ui.text

                            Nothing ->
                                Ui.text ""
                        )
          , sortBy =
                Just
                    (List.sortBy
                        (\( _, user ) ->
                            case user.deleteAccountAt of
                                Just deleteAt ->
                                    Time.posixToMillis deleteAt

                                Nothing ->
                                    -9999
                        )
                    )
          }
        ]


resetButton : HtmlId -> msg -> Element msg
resetButton htmlId onPress =
    reloadButton "Reset" htmlId onPress


reloadButton : String -> HtmlId -> msg -> Element msg
reloadButton hoverText htmlId onPress =
    Ui.el
        [ Ui.Input.button onPress
        , Ui.id (Dom.idToString htmlId)
        , MyUi.hoverText hoverText
        , Ui.padding 3
        , Ui.background (Ui.rgb 50 100 255)
        , Ui.Font.color MyUi.white
        , Ui.rounded 4
        , Ui.width Ui.shrink
        , Ui.Shadow.shadows
            [ { x = 0, y = 1, size = 0, blur = 2, color = Ui.rgba 0 0 0 0.1 } ]
        ]
        Icons.reset


logSection : Bool -> LocalUser -> SeqSet AdminUiSection -> AdminData -> Model -> Element Msg
logSection isMobile2 localUser expandedSections adminData model =
    let
        pageIndex : Int
        pageIndex =
            Id.toInt adminData.logs.currentPage

        pageCount : Int
        pageCount =
            Pagination.pageCount adminData.logs
    in
    section
        isMobile2
        expandedSections
        LogSection
        [ Pagination.viewPage
            logSectionId
            (\logId log ->
                Log.view
                    isMobile2
                    localUser.timezone
                    localUser.emojiData
                    localUser.customEmojis
                    { onPressCopyLink = PressedCopyLogLink logId
                    , onPressCopy = PressedCopyText
                    }
                    (Just logId == model.copiedLogLink)
                    (Just logId == model.highlightLog)
                    log
            )
            adminData.logs
        , (if pageCount <= 1 then
            []

           else if pageCount <= maxVisiblePages then
            [ List.range 0 (pageCount - 1) ]

           else if pageIndex - logPageRange <= 2 then
            [ List.range 0 (2 + logPageRange * 2)
            , List.range (pageCount - 3) (pageCount - 1)
            ]

           else if pageIndex + logPageRange >= pageCount - 2 then
            [ List.range 0 2
            , List.range (pageCount - 3 - logPageRange * 2) (pageCount - 1)
            ]

           else
            [ List.range 0 2
            , List.range (pageIndex - logPageRange) (pageIndex + logPageRange)
            , List.range (pageCount - 3) (pageCount - 1)
            ]
          )
            |> List.map (List.map (\index -> ( index, String.fromInt (index + 1) )))
            |> MyUi.radioRowWithSeparators
                [ Ui.width Ui.shrink, Ui.centerX ]
                pageIndex
                (\index -> Id.fromInt index |> PressedLogPage)
                (Ui.el [ Ui.paddingXY 2 0 ] (Ui.text "..."))
        ]


logPageRange : number
logPageRange =
    4


maxVisiblePages : number
maxVisiblePages =
    20


{-| What a section needs from the backend before it can show anything. Expanding a section
asks for whatever hasn't arrived yet, so that opening the admin page doesn't wait on data
that nothing on screen is using.
-}
sectionDataToLoad : AdminUiSection -> AdminData -> List AdminChange
sectionDataToLoad section2 adminData =
    case section2 of
        UsersSection ->
            -- Each user is shown with the Discord accounts they've linked.
            loadIfNeeded adminData.users (LoadUsers EmptyPlaceholder)
                ++ loadIfNeeded adminData.discordUsers (LoadDiscordUsers EmptyPlaceholder)

        LogSection ->
            []

        DmChannelsSection ->
            -- DM channels are named after who is in them.
            loadIfNeeded adminData.dmChannels (LoadDmChannels EmptyPlaceholder)
                ++ loadIfNeeded adminData.users (LoadUsers EmptyPlaceholder)

        DiscordDmChannelsSection ->
            loadIfNeeded adminData.discordDmChannels (LoadDiscordDmChannels EmptyPlaceholder)
                ++ loadIfNeeded adminData.discordUsers (LoadDiscordUsers EmptyPlaceholder)

        DiscordUsersSection ->
            -- Discord users are shown next to the account they're linked to.
            loadIfNeeded adminData.discordUsers (LoadDiscordUsers EmptyPlaceholder)
                ++ loadIfNeeded adminData.users (LoadUsers EmptyPlaceholder)

        DiscordGuildsSection ->
            loadIfNeeded adminData.discordGuilds (LoadDiscordGuilds EmptyPlaceholder)
                ++ loadIfNeeded adminData.discordUsers (LoadDiscordUsers EmptyPlaceholder)

        SlackDmChannelsSection ->
            -- Members are named after the linked Slack users listed with each workspace.
            loadIfNeeded adminData.slackDmChannels (LoadSlackDmChannels EmptyPlaceholder)
                ++ loadIfNeeded adminData.slackWorkspaces (LoadSlackWorkspaces EmptyPlaceholder)

        SlackWorkspacesSection ->
            -- Linked Slack users are shown next to the account they're linked to.
            loadIfNeeded adminData.slackWorkspaces (LoadSlackWorkspaces EmptyPlaceholder)
                ++ loadIfNeeded adminData.users (LoadUsers EmptyPlaceholder)

        GuildsSection ->
            -- Each guild is shown with its owner.
            loadIfNeeded adminData.guilds (LoadGuilds EmptyPlaceholder)
                ++ loadIfNeeded adminData.users (LoadUsers EmptyPlaceholder)

        DeletedGuildsSection ->
            loadIfNeeded adminData.deletedGuilds (LoadDeletedGuilds EmptyPlaceholder)
                ++ loadIfNeeded adminData.users (LoadUsers EmptyPlaceholder)

        ApiKeysSection ->
            []

        ExportSection ->
            []

        ConnectionsSection ->
            -- What each connection is looking at is shown by name, so the guilds, channels
            -- and users those names come from have to be here too.
            loadIfNeeded adminData.users (LoadUsers EmptyPlaceholder)
                ++ loadIfNeeded adminData.guilds (LoadGuilds EmptyPlaceholder)
                ++ loadIfNeeded adminData.discordGuilds (LoadDiscordGuilds EmptyPlaceholder)
                ++ loadIfNeeded adminData.discordDmChannels (LoadDiscordDmChannels EmptyPlaceholder)
                ++ loadIfNeeded adminData.discordUsers (LoadDiscordUsers EmptyPlaceholder)

        FilesSection ->
            loadIfNeeded adminData.orphanedFiles (LoadOrphanedFiles EmptyPlaceholder)

        UpdateLogsSection ->
            loadIfNeeded adminData.toBackendLogs (LoadToBackendLogs EmptyPlaceholder)
                ++ loadIfNeeded adminData.backendMsgLogs (LoadBackendMsgLogs EmptyPlaceholder)

        StickersAndEmojisSection ->
            []

        WebsocketCloseEventsSection ->
            loadIfNeeded adminData.websocketCloseEvents (LoadWebsocketCloseEvents EmptyPlaceholder)

        SessionsSection ->
            loadIfNeeded adminData.sessions (LoadSessions EmptyPlaceholder)

        WordSpellingGameSwedishSection ->
            []


loadIfNeeded : AdminDataStatus a -> AdminChange -> List AdminChange
loadIfNeeded adminDataStatus change =
    case adminDataStatus of
        AdminDataNotLoaded ->
            [ change ]

        AdminDataLoading ->
            []

        AdminDataLoaded _ ->
            []


loadingText : String
loadingText =
    "Loading..."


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


sectionToString : AdminUiSection -> String
sectionToString section2 =
    case section2 of
        UsersSection ->
            "Users"

        LogSection ->
            "Logs"

        DmChannelsSection ->
            "DM channels"

        DiscordDmChannelsSection ->
            "Discord DM channels"

        DiscordUsersSection ->
            "Discord users"

        DiscordGuildsSection ->
            "Discord guilds"

        SlackWorkspacesSection ->
            "Slack workspaces"

        SlackDmChannelsSection ->
            "Slack DM channels"

        GuildsSection ->
            "Guilds"

        DeletedGuildsSection ->
            "Deleted guilds"

        ApiKeysSection ->
            "API keys"

        ExportSection ->
            "Export/Import"

        ConnectionsSection ->
            "Connections"

        FilesSection ->
            "Files"

        UpdateLogsSection ->
            "ToBackend and BackendMsg logs"

        StickersAndEmojisSection ->
            "Stickers and emojis"

        WebsocketCloseEventsSection ->
            "Websocket close events"

        SessionsSection ->
            "Sessions"

        WordSpellingGameSwedishSection ->
            "Word spelling game word lists"


section : Bool -> SeqSet AdminUiSection -> AdminUiSection -> List (Element Msg) -> Element Msg
section isMobile expandedSections section2 content =
    MyUi.container
        16
        16
        (SeqSet.member section2 expandedSections)
        (expandSectionButtonId section2)
        (PressedExpandSection section2)
        (if Env.isProduction then
            MyUi.errorColor

         else
            MyUi.background3
        )
        isMobile
        (sectionToString section2)
        [ Ui.column [ Ui.paddingXY 16 0, Ui.spacing 16 ] content ]


expandSectionButtonId : AdminUiSection -> HtmlId
expandSectionButtonId section2 =
    Dom.id ("admin_expandSectionButton_" ++ sectionToString section2)


applyChangesToBackendUsers :
    Id UserId
    ->
        { b
            | time : Time.Posix
            , changedUsers : SeqDict (Id UserId) EditedBackendUser
            , newUsers : Array EditedBackendUser
            , deletedUsers : SeqSet (Id UserId)
        }
    -> NonemptyDict (Id UserId) BackendUser
    -> Result UsersChangeError (NonemptyDict (Id UserId) BackendUser)
applyChangesToBackendUsers changedBy { time, changedUsers, newUsers, deletedUsers } users =
    let
        resultA : Result UsersChangeError (NonemptyDict (Id UserId) BackendUser)
        resultA =
            SeqDict.foldl
                (\userId change state ->
                    case state of
                        Ok users2 ->
                            case NonemptyDict.get userId users2 of
                                Just user ->
                                    case applyChangeToBackendUser change user of
                                        Ok newUser ->
                                            Ok (NonemptyDict.insert userId newUser users2)

                                        Err () ->
                                            Err InvalidChangesToUser

                                Nothing ->
                                    Err (ChangesAppliedToNonExistentUser userId)

                        Err _ ->
                            state
                )
                (Ok users)
                changedUsers

        resultB : Result UsersChangeError (SeqDict (Id UserId) BackendUser)
        resultB =
            Array.foldl
                (\a state ->
                    case
                        T3
                            state
                            (PersonName.fromString a.name)
                            (EmailAddress.fromString a.email)
                    of
                        T3 (Ok dict) (Ok name) (Just email) ->
                            let
                                getId : Int -> Id UserId
                                getId id =
                                    if
                                        NonemptyDict.member (Id.fromInt id) users
                                            || SeqDict.member (Id.fromInt id) dict
                                    then
                                        getId (id + 1)

                                    else
                                        Id.fromInt id
                            in
                            SeqDict.insert
                                (getId (SeqDict.size dict + NonemptyDict.size users))
                                (User.init time name (UserHasEmail email) a.isAdmin)
                                dict
                                |> Ok

                        _ ->
                            Err InvalidNewUser
                )
                (Ok SeqDict.empty)
                newUsers
    in
    case ( resultB, resultA ) of
        ( Ok newUsersOk, Ok ok ) ->
            let
                deletedUsers2 : SeqDict (Id UserId) ()
                deletedUsers2 =
                    SeqSet.toList deletedUsers
                        |> List.map (\id -> ( id, () ))
                        |> SeqDict.fromList

                allUsers : SeqDict (Id UserId) BackendUser
                allUsers =
                    SeqDict.union (SeqDict.diff (NonemptyDict.toSeqDict ok) deletedUsers2) newUsersOk
            in
            case SeqDict.get changedBy allUsers of
                Just currentUser ->
                    if currentUser.isAdmin then
                        let
                            emailAddresses : Set String
                            emailAddresses =
                                SeqDict.toList allUsers
                                    |> List.map
                                        (\( userId, user ) ->
                                            case user.email of
                                                UserHasEmail email ->
                                                    EmailAddress.toString email

                                                DeletedUser ->
                                                    -- Just need a unique value here
                                                    Id.toString userId
                                        )
                                    |> Set.fromList
                        in
                        case ( NonemptyDict.fromSeqDict allUsers, Set.size emailAddresses == SeqDict.size allUsers ) of
                            ( Just nonempty, True ) ->
                                Ok nonempty

                            ( _, False ) ->
                                Err EmailAddressesAreNotUnique

                            ( Nothing, _ ) ->
                                Err CantDeleteYourself

                    else
                        Err CantRemoveAdminRoleFromYourself

                Nothing ->
                    Err CantDeleteYourself

        ( _, Err error ) ->
            Err error

        ( Err error, _ ) ->
            Err error


applyChangeToBackendUser :
    EditedBackendUser
    -> BackendUser
    -> Result () BackendUser
applyChangeToBackendUser change user =
    case T2 (PersonName.fromString change.name) (EmailAddress.fromString change.email) of
        T2 (Ok name) (Just email) ->
            case user.email of
                UserHasEmail _ ->
                    { user
                        | name = name
                        , isAdmin = change.isAdmin
                        , email = UserHasEmail email
                    }
                        |> Ok

                DeletedUser ->
                    Err ()

        _ ->
            Err ()


parseLinkLimit : String -> Result String (Maybe Int)
parseLinkLimit text =
    let
        text2 =
            String.trim text
    in
    if text2 == "" then
        Ok Nothing

    else
        case String.toInt text2 of
            Just limit ->
                if limit < 0 then
                    Err "Can't be negative"

                else
                    Ok (Just limit)

            Nothing ->
                Err "Not a whole number"
