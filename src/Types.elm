module Types exposing
    ( AdminStatusLoginData(..)
    , BackendModel
    , BackendMsg(..)
    , BackupTransfer(..)
    , ChannelDataToDecrypt
    , ChannelDataToEncrypt
    , DiscordAttachmentData
    , DownloadBackupState
    , E2eeKeysValid(..)
    , EditChannelForm
    , EditGuildForm
    , EditMessage
    , EmojiSelector(..)
    , EncryptionRequests
    , ExportState
    , ExportStateProgress
    , ExportStep(..)
    , FileDrag(..)
    , FrontendModel
    , FrontendModel_(..)
    , FrontendMsg
    , FrontendMsg_(..)
    , ImportChannelError(..)
    , ImportChannelStatus(..)
    , InitialLoadRequest(..)
    , LastBackupData
    , LinkDiscordFailure(..)
    , LinkSlackResult(..)
    , LinkSlackWorkspaceError(..)
    , LoadStatus(..)
    , LoadedFrontend
    , LoadedSlackWorkspace
    , LoadingFrontend
    , LocalChange(..)
    , LocalMsg(..)
    , LoggedIn2
    , LoginData
    , LoginResult(..)
    , LoginStatus(..)
    , LoginTokenData(..)
    , LoginType(..)
    , MessageFromGuildOrDm(..)
    , MessageHover(..)
    , MessageHoverMobileMode(..)
    , MessageMenuExtraOptions
    , NewChannelForm
    , NewGuildForm
    , PendingDecryptedManyMessages
    , PendingDecryptedMessage
    , PendingDecryptedOldMessages
    , PendingEncryptedEdit
    , PendingEncryptedFile
    , PendingEncryptedManyMessages
    , PendingEncryptedMessage
    , PendingGatewayReconnect
    , PendingHybridSecret
    , PendingUpgrade
    , PublicGoMatch(..)
    , RepliedToData(..)
    , RevealedSpoilers
    , ServerChange(..)
    , SlackBackendChannel
    , SlackBackendWorkspace
    , SlackBasicUserData
    , SlackDmChannel
    , SlackFileData
    , SlackLinkedUser
    , SlackUserData(..)
    , ToBackend(..)
    , ToFrontend(..)
    , UploadBackupState
    , UserOptionsModel
    , WaitingForLoginTokenData
    , messageMenuMobileOffset
    )

import AiChat
import Array exposing (Array)
import Audio
import BackendMsgLog exposing (BackendMsgLog, BackendMsgLogData)
import Browser exposing (UrlRequest)
import Bytes exposing (Bytes)
import Call exposing (CallId, FromJs)
import ChannelDescription exposing (ChannelDescription)
import ChannelName exposing (ChannelName)
import Coord exposing (Coord)
import CssPixels exposing (CssPixels)
import CustomEmoji exposing (CustomEmojiData)
import Discord exposing (OptionalData)
import DiscordAttachmentId exposing (DiscordAttachmentId)
import DiscordUserData exposing (DiscordUserData)
import DmChannel exposing (BackendDmChannel, DiscordDmChannel, DiscordFrontendDmChannel, FrontendDmChannel)
import DmChannelId exposing (DmChannelId, GuildOrFullDmId)
import Drawing
import Duration exposing (Duration)
import E2eeKey
import Editable
import Effect.Browser.Dom as Dom exposing (HtmlId)
import Effect.Browser.Navigation exposing (Key)
import Effect.File exposing (File)
import Effect.Http as Http
import Effect.Lamdera exposing (ClientId, SessionId)
import Effect.Time as Time
import Effect.Websocket as Websocket
import EmailAddress exposing (EmailAddress)
import Embed exposing (EmbedData)
import Emoji exposing (CachedEmojiData, EmojiOrCustomEmoji, SkinTone)
import Encryption exposing (BytesHash, DecryptManyRequestId, DecryptRequestId, EncryptFileRequestId, EncryptManyRequestId, EncryptRequestId, EncryptedData, UpgradeRequestId)
import FileStatus exposing (Attachment, BackendFileData, FileData, FileDataWithImage, FileHash, FileId, FileStatus, PeerToPeerFile, PeerToPeerId)
import Game
import Go
import GuildName exposing (GuildName)
import Id exposing (AnyGuildOrDmId, ChannelId, ChannelMessageId, CustomEmojiId, DiscordGuildOrDmId, ExportChannelId, GamePublicId, GuildId, GuildOrDmId, Id, InviteLinkId, QuestionId, SlackGuildOrDmId, StickerId, ThreadMessageId, ThreadRoute, ThreadRouteWithMaybeMessage, ThreadRouteWithMessage, UserId, Viewing_DiscordDmId, Viewing_DmId)
import IdArray exposing (IdArray)
import ImageEditor
import ImageViewer
import LinkedAndOtherDiscordUsers exposing (DiscordFrontendCurrentUser, LinkedAndOtherDiscordUsers)
import List.Nonempty exposing (Nonempty)
import Local exposing (ChangeId, Local)
import LocalState exposing (BackendChannel, BackendGuild, BackupContents, ConnectionData, DeletedBackendGuild, DiscordBackendChannel, DiscordBackendGuild, DiscordChannelReload, DiscordFrontendGuild, DiscordRole, FrontendChannel, FrontendGuild, JoinGuildError, LastBackup, LoadingDiscordChannel, LocalState, PrivateVapidKey, SlackFrontendDmChannel, SlackFrontendWorkspace, WebsocketClosedEvent)
import Log exposing (Log)
import LoginForm exposing (LoginForm)
import Maybe exposing (Maybe)
import MembersAndOwner exposing (MembersAndOwner)
import Message exposing (CallRecordingFile, CallRecordingZip, ChangeAttachments, Message, MessageContent)
import MessageInput exposing (MentionUserDropdown, TextInputFocus)
import MessageView exposing (MessageViewMsg)
import MuteSettings exposing (IsMuted)
import MyUi
import NonemptyDict exposing (NonemptyDict)
import NonemptySet exposing (NonemptySet)
import OneOrGreater exposing (OneOrGreater)
import OneToOne exposing (OneToOne)
import Pages.Admin exposing (AdminChange, ExportSubset, InitAdminData)
import Pagination exposing (PageId)
import PeerToPeer
import PersonName exposing (PersonName)
import Ports exposing (NotificationPermission, RegisterPushSubscription, SubscribeData)
import Postmark
import Quantity exposing (Quantity)
import Range exposing (Range, SelectionDirection)
import RateLimit
import RecoveryLogin
import RichText exposing (DiscordCustomEmojiIdAndName, Domain, RichText)
import Route exposing (ChannelSidebarMode, Route)
import Scroll exposing (ScrollPosition)
import SecretId exposing (SecretId, ServerSecret)
import SeqDict exposing (SeqDict)
import SeqSet exposing (SeqSet)
import SessionIdHash exposing (SessionIdHash)
import SetViewing exposing (SetViewing)
import SheepGame
import Slack exposing (SlackCookie, SlackData, SlackToken)
import Sticker exposing (StickerData)
import String.Nonempty exposing (NonemptyString)
import TextEditor
import Thread
import ToBackendLog exposing (ToBackendLog, ToBackendLogData)
import Touch exposing (Drag, Touch)
import TwoFactorAuthentication exposing (TwoFactorAuthentication, TwoFactorAuthenticationSetup, TwoFactorState)
import Ui.Anim
import Url exposing (Url)
import User exposing (BackendUser, EmailNotifications, EmbedVisibility, FrontendCurrentUser, FrontendUser, NotificationLevel)
import UserAgent exposing (UserAgent)
import UserColor exposing (UserColor)
import UserSession exposing (ChannelHeaderTab, DiscordFrontendUser, FrontendUserSession, NotificationMode, SlackFrontendUser, ToBeFilledInByBackend, UserOptionSection, UserSession)
import VisibleMessages exposing (PageRequest)
import WordSpellingGame exposing (WordList)


type alias FrontendModel =
    Audio.Model FrontendMsg_ FrontendModel_


type FrontendModel_
    = Loading LoadingFrontend
    | Loaded LoadedFrontend


type alias LoadingFrontend =
    { navigationKey : Key
    , clientId : Maybe ClientId
    , route : Route
    , windowSize : Coord CssPixels
    , time : Maybe Time.Posix
    , loginStatus : LoadStatus
    , loginType : LoginType
    , startupData : Maybe Ports.StartupData
    , publicGoMatch : PublicGoMatch
    , popSound : Result Audio.LoadError Audio.Source
    }


type LoadStatus
    = LoadingData
    | LoadSuccess LoginData
    | LoadError


{-| The backend can't email login codes to anyone if it doesn't have a Postmark API key. That
happens when the BackendModel has been reset, which is also when we most need to log in (in order
to upload a backup). In that situation the admin page asks for the recovery password instead.
-}
type LoginType
    = LoginWithEmail
    | LoginWithRecoveryPassword


type alias LoadedFrontend =
    { navigationKey : Key
    , clientId : ClientId
    , route : Route
    , time : Time.Posix
    , timezone : Time.Zone
    , windowSize : Coord CssPixels
    , visualViewportHeight : Int
    , visualViewportTop : Int
    , loginStatus : LoginStatus
    , loginType : LoginType
    , elmUiState : Ui.Anim.State
    , lastCopied : Maybe MyUi.LastCopy
    , drag : Drag
    , dragPrevious : Drag
    , aiChatModel : AiChat.FrontendModel
    , pageHasFocus : Bool
    , versionNumber : Maybe Int
    , emojiData : Maybe CachedEmojiData
    , publicGoMatch : PublicGoMatch
    , imageViewer : Maybe ImageViewer.Model
    , -- This is here for end-to-end test purposes
      toFrontendLogs : Maybe (Array ToFrontend)
    , popSound : Result Audio.LoadError Audio.Source
    , startupData : Ports.StartupData
    , homePagePreview : { index : Int, changedAt : Time.Posix, rotate : Bool }
    }


type PublicGoMatch
    = PublicGoMatch_NotLoaded
    | PublicGoMatch_Loading
    | PublicGoMatch_Loaded Go.PublicGoMatchData Go.GameModel
    | PublicGoMatch_Missing


type LoginStatus
    = LoggedIn LoggedIn2
    | NotLoggedIn
        { loginForm : Maybe LoginForm
        , recoveryLogin : RecoveryLogin.Model
        , useInviteAfterLoggedIn : Maybe (SecretId InviteLinkId)
        , textInputFocus : Maybe { htmlId : HtmlId, selection : Range, direction : SelectionDirection }
        }


type alias LoggedIn2 =
    { localState : Local LocalMsg LocalState
    , admin : Pages.Admin.Model
    , drafts : SeqDict ( AnyGuildOrDmId, ThreadRoute ) NonemptyString
    , newChannelForm : SeqDict (Id GuildId) NewChannelForm
    , editChannelForm : SeqDict ( Id GuildId, Id ChannelId ) EditChannelForm
    , editGuildForm : SeqDict (Id GuildId) EditGuildForm
    , newGuildForm : Maybe NewGuildForm
    , typingDebouncer : Bool
    , textInputFocus : Maybe TextInputFocus
    , -- Lasts until mouseUp
      previousTextInputFocus : Maybe TextInputFocus
    , messageHover : MessageHover
    , showEmojiSelector : EmojiSelector
    , editMessage : SeqDict ( AnyGuildOrDmId, ThreadRoute ) EditMessage
    , replyTo : SeqDict ( AnyGuildOrDmId, ThreadRoute ) (Message.RepliedTo ChannelMessageId)
    , revealedSpoilers : SeqDict AnyGuildOrDmId RevealedSpoilers
    , sidebarMode : ChannelSidebarMode
    , userOptions : Maybe UserOptionsModel
    , twoFactor : TwoFactorState
    , filesToUpload : SeqDict ( AnyGuildOrDmId, ThreadRoute ) (NonemptyDict (Id FileId) FileStatus)
    , showFileToUploadInfo : Maybe FileDataWithImage
    , isReloading : Bool
    , channelScrollPosition : ScrollPosition
    , textEditor : TextEditor.Model
    , profilePictureEditor : ImageEditor.Model
    , guildIconEditor : Maybe ( Id GuildId, ImageEditor.Model )
    , externalLinkWarning : Maybe Url
    , emojiSelector : Emoji.Model
    , voiceChat : Call.Model
    , games : SeqDict GuildOrDmId Game.Model
    , fileDragOverCount : FileDrag
    , drawingMode : Drawing.Model
    , -- Messages that arrived in the conversation the user is looking at without it
      -- scrolling to the bottom, either because the user had scrolled up or because
      -- the drawing tab held the scroll position
      newMessagesWhileNotScrolledToBottom : Int
    , showInviteLinkQrCode : Maybe (SecretId InviteLinkId)
    , searchOverlayQuery : String
    , searchOverlaySelection : Int
    , showNewPrivateKey : Maybe E2eeKey.PrivateKey
    , e2eeError : Maybe String
    , e2eePrivateKeyText : String
    , e2eeKeysOnThisDevice : Encryption.KeysOnDevice
    , -- A conversation's hybrid secret, from when this client encapsulated to the other
      -- person until the server accepts the ciphertext. Someone else's could get there
      -- first, and then this one is no use.
      pendingHybridSecrets : SeqDict (Id UserId) PendingHybridSecret
    , encryptionRequests : EncryptionRequests
    , e2eeSectionsExpanded : SeqDict (Id UserId) Bool
    , {- We want to slightly change the letter spacing for textarea's on Safari in order to force it to recalculate word wrap.
         This is to work around this bug https://github.com/panphora/overtype/issues/116
      -}
      typedTextCounter : Int
    , accountDeletionBannerClosed : Bool
    }


type alias EncryptionRequests =
    { -- Shares nextEncryptManyRequestId with pendingEncryptedManyMessages, since a message
      -- is encrypted along with the line its push notification shows and so goes over as two
      -- at once (see Encryption.encryptMessageAndNotification).
      pendingEncryptedMessages : SeqDict (Id EncryptManyRequestId) PendingEncryptedMessage
    , nextEncryptionRequestId : Id EncryptRequestId
    , pendingDecryptedMessages : SeqDict (Id DecryptRequestId) PendingDecryptedMessage
    , nextDecryptionRequestId : Id DecryptRequestId
    , pendingDecryptedManyMessages : SeqDict (Id DecryptManyRequestId) PendingDecryptedManyMessages
    , -- Shares nextDecryptManyRequestId with pendingDecryptedManyMessages, so a request id
      -- only ever appears in one of the two.
      pendingDecryptedOldMessages : SeqDict (Id DecryptManyRequestId) PendingDecryptedOldMessages
    , nextDecryptManyRequestId : Id DecryptManyRequestId
    , pendingEncryptedManyMessages : SeqDict (Id EncryptManyRequestId) PendingEncryptedManyMessages
    , nextEncryptManyRequestId : Id EncryptManyRequestId
    , pendingEncryptedEdits : SeqDict (Id EncryptRequestId) PendingEncryptedEdit
    , pendingEncryptedFiles : SeqDict (Id EncryptFileRequestId) PendingEncryptedFile
    , nextEncryptFileRequestId : Id EncryptFileRequestId
    , pendingUpgrades : SeqDict (Id UpgradeRequestId) PendingUpgrade
    , nextUpgradeRequestId : Id UpgradeRequestId
    }


type alias PendingHybridSecret =
    { exchange : DmChannel.MlKemExchange
    , secret : Bytes
    }


{-| Messages handed to the browser to be moved onto a conversation's hybrid key. The hashes
are of the ciphertext they had, so the server only replaces ones nobody has changed since.
-}
type alias PendingUpgrade =
    { id : Viewing_DmId
    , messages : List ( ThreadRouteWithMessage, BytesHash )
    }


{-| The message input is cleared as soon as send is pressed, before the browser has
encrypted anything, so that pressing it again can't send the message a second time. What
was in the input is kept here so it can be put back if encrypting fails.
-}
type alias PendingEncryptedMessage =
    { otherUserId : Id UserId
    , threadRoute : Message.ThreadRouteWithRepliedTo
    , contentAndEmbeds : MessageContent (Id UserId) (Id ChannelId)
    , draft : NonemptyString
    , replyTo : Maybe (Message.RepliedTo ChannelMessageId)
    , filesToUpload : Maybe (NonemptyDict (Id FileId) FileStatus)
    }


type alias PendingDecryptedMessage =
    { hash : BytesHash
    , id : Viewing_DmId
    , senderId : Id UserId
    , threadRoute : Message.ThreadRouteWithRepliedTo
    }


type alias PendingEncryptedManyMessages =
    { id : Viewing_DmId
    , messages : List ( ThreadRouteWithMessage, MessageContent (Id UserId) (Id ChannelId) )
    }


type alias PendingDecryptedManyMessages =
    { messageHashes : List BytesHash
    , shiftScrollFrom : Maybe HtmlId
    }


{-| The messages of a conversation that has just had encryption turned off. Once they come
back as plain text they are handed to the backend, which stores them in place of the
ciphertext.
-}
type alias PendingDecryptedOldMessages =
    { id : Viewing_DmId
    , messages : List ThreadRouteWithMessage
    }


type alias PendingEncryptedEdit =
    { id : Viewing_DmId
    , threadRoute : ThreadRouteWithMessage
    , contentAndEmbeds : MessageContent (Id UserId) (Id ChannelId)
    }


type alias PendingEncryptedFile =
    { guildOrDmId : ( AnyGuildOrDmId, ThreadRoute )
    , fileId : Id FileId
    }


type FileDrag
    = NoFileDrag (Maybe Time.Posix)
    | FileDragging Time.Posix OneOrGreater


type alias UserOptionsModel =
    { name : Editable.Model
    , domainWhitelistInput : String
    , debugData : Maybe { data : String, loadedAt : Time.Posix }
    , -- What the colour picker is pointing at, or Nothing while it's put away. The grid
      -- takes up a lot of room, so it stays hidden until asked for.
      color : Maybe UserColor.Selection
    , e2eeKeysValid : E2eeKeysValid
    , -- What has been typed into the box that checks a private key. Cleared as soon as a
      -- whole key has been checked, so the key isn't left sitting in the model.
      privateKeyText : String
    , slackCookie : String
    , slackTeamsJson : String
    , removedSlackTeams : SeqSet (Slack.Id Slack.TeamId)
    , pressedSubmitSlackData : Bool
    , linkSlackResult : Maybe LinkSlackResult
    }


type E2eeKeysValid
    = E2eeKeys_NotChecked
    | E2eeKeys_Error String
    | E2eeKeys_Valid


type MessageHover
    = NoMessageHover
    | MessageHover AnyGuildOrDmId ThreadRouteWithMessage
    | MessageMenu MessageMenuExtraOptions
    | ReactionPopup AnyGuildOrDmId ThreadRouteWithMessage Int


type alias MessageMenuExtraOptions =
    { position : Coord CssPixels
    , guildOrDmId : AnyGuildOrDmId
    , isThreadStarter : Bool
    , threadRoute : ThreadRouteWithMessage
    , mobileMode : MessageHoverMobileMode
    , imageUrl : Maybe String
    , linkUrl : Maybe String
    }


type MessageHoverMobileMode
    = MessageMenuClosing (Quantity Float CssPixels) (Maybe EditMessage)
    | MessageMenuOpening { offset : Quantity Float CssPixels, targetOffset : Quantity Float CssPixels }
    | MessageMenuDragging
        { offset : Quantity Float CssPixels
        , previousOffset : Quantity Float CssPixels
        , time : Time.Posix
        }
    | MessageMenuFixed (Quantity Float CssPixels)


messageMenuMobileOffset : MessageHoverMobileMode -> Quantity Float CssPixels
messageMenuMobileOffset mobileMode =
    case mobileMode of
        MessageMenuClosing offset _ ->
            offset

        MessageMenuOpening { offset } ->
            offset

        MessageMenuDragging { offset } ->
            offset

        MessageMenuFixed offset ->
            offset


type alias RevealedSpoilers =
    { messages : SeqDict (Id ChannelMessageId) (NonemptySet Int)
    , threadMessages : SeqDict (Id ChannelMessageId) (SeqDict (Id ThreadMessageId) (NonemptySet Int))
    }


type alias EditMessage =
    { messageIndex : Id ChannelMessageId, text : String, attachedFiles : SeqDict (Id FileId) FileStatus }


type EmojiSelector
    = EmojiSelectorHidden
    | EmojiSelectorForReaction AnyGuildOrDmId ThreadRouteWithMessage
    | EmojiSelectorForMessage (Maybe Range)
    | EmojiSelectorForEditMessage (Coord CssPixels) (Maybe Range)
    | EmojiSelectorForSheepGameInput SheepGame.Input (Coord CssPixels) (Maybe Range)
    | EmojiSelectorForSheepGameReaction GuildOrDmId (Id ChannelMessageId) SheepGame.ReactionTarget
    | EmojiSelectorForWordSpellingGameReaction GuildOrDmId (Id ChannelMessageId) WordSpellingGame.ReactionTarget


type alias BackendModel =
    { users : NonemptyDict (Id UserId) BackendUser
    , sessions : SeqDict SessionId UserSession
    , connections : SeqDict SessionId (NonemptyDict ClientId ConnectionData)
    , secretCounter : Int
    , pendingLogins : SeqDict SessionId LoginTokenData
    , logs : Array { time : Time.Posix, log : Log }
    , emailNotificationsEnabled : Bool
    , lastErrorLogEmail : Time.Posix
    , -- This could be part of BackendUser but having it separate reduces the chances of leaking 2FA secrets to other users. We could also just derive a secret key from `Env.secretKey ++ Id.toString userId` but this would cause problems if we ever changed Env.secretKey for some reason.
      twoFactorAuthentication : SeqDict (Id UserId) TwoFactorAuthentication
    , twoFactorAuthenticationSetup : SeqDict (Id UserId) TwoFactorAuthenticationSetup
    , nextGuildId : Id GuildId
    , guilds : SeqDict (Id GuildId) BackendGuild
    , deletedGuilds : SeqDict (Id GuildId) DeletedBackendGuild
    , isInitialized : Bool
    , discordGuilds : SeqDict (Discord.Id Discord.GuildId) DiscordBackendGuild
    , orphanedDiscordGuildsLastHour : SeqSet (Discord.Id Discord.GuildId)
    , dmChannels : SeqDict DmChannelId BackendDmChannel
    , discordDmChannels : SeqDict (Discord.Id Discord.PrivateChannelId) DiscordDmChannel
    , slackWorkspaces : SeqDict (Slack.Id Slack.TeamId) SlackBackendWorkspace
    , slackUsers : SeqDict (Slack.Id Slack.UserId) SlackUserData
    , slackFiles : SeqDict (Slack.Id Slack.FileId) SlackFileData
    , slackDmChannels : SeqDict (Slack.Id Slack.DmChannelId) SlackDmChannel
    , orphanedSlackWorkspacesLastHour : SeqSet (Slack.Id Slack.TeamId)
    , orphanedSlackDmChannelsLastHour : SeqSet (Slack.Id Slack.DmChannelId)
    , files : SeqDict FileHash BackendFileData
    , orphanedFilesLastHour : SeqSet FileHash
    , privateVapidKey : PrivateVapidKey
    , publicVapidKey : String
    , openRouterKey : Maybe String
    , notifyAdminsToken : Maybe String
    , notifyAdminsBotUserId : Maybe (Id UserId)
    , textEditor : TextEditor.LocalState
    , discordUsers : SeqDict (Discord.Id Discord.UserId) DiscordUserData
    , pendingDiscordCreateMessages : SeqDict ( Discord.Id Discord.UserId, Discord.Id Discord.ChannelId ) ( ClientId, ChangeId, Time.Zone )
    , pendingDiscordCreateDmMessages : SeqDict Viewing_DiscordDmId ( ClientId, ChangeId, Time.Zone )
    , discordAttachments : SeqDict DiscordAttachmentId DiscordAttachmentData
    , loadingDiscordChannels : SeqDict (Discord.Id Discord.UserId) (LoadingDiscordChannel DiscordChannelReload)
    , signupsEnabled : Bool
    , discordLinkingEnabled : Bool
    , slackLinkingEnabled : Bool
    , exportState : Maybe ExportState
    , lastBackup : Maybe LastBackupData
    , discordLinkLimit : Maybe Int
    , slackLinkLimit : Maybe Int
    , downloadBackupState : Maybe BackupTransfer
    , scheduledExportState : Maybe ExportStateProgress
    , lastScheduledExportTime : Maybe Time.Posix
    , sendMessageRateLimits : SeqDict (Id UserId) (Array Time.Posix)
    , peerToPeerRateLimits : SeqDict (Id UserId) (Array Time.Posix)
    , sessionRateLimits : RateLimit.SessionRateLimits
    , toBackendLogs : Array ToBackendLogData
    , backendMsgLogs : Array BackendMsgLogData
    , stickers : SeqDict (Id StickerId) StickerData
    , discordStickers : OneToOne (Discord.Id Discord.StickerId) (Id StickerId)
    , customEmojis : SeqDict (Id CustomEmojiId) CustomEmojiData
    , discordCustomEmojis : OneToOne DiscordCustomEmojiIdAndName (Id CustomEmojiId)
    , postmarkApiKey : Postmark.ApiKey
    , serverSecret : SecretId ServerSecret
    , serverSecretRegeneratedAt : Maybe Time.Posix
    , websocketCloseEvents : Array WebsocketClosedEvent
    , goMatchPublicIds : OneToOne (SecretId GamePublicId) ( GuildOrFullDmId, Id ChannelMessageId )
    , wordSpellingGameEnglish : WordList
    , wordSpellingGameSwedish : WordList
    , pendingGatewayReconnects : SeqDict (Discord.Id Discord.UserId) PendingGatewayReconnect
    , pendingSlackSends : SeqDict ( Slack.Id Slack.UserId, String ) Int
    , pendingSlackUserLookups : SeqSet (Slack.Id Slack.UserId)
    , refreshingSlackConversations : SeqSet (Slack.Id Slack.UserId)
    , pendingSlackReconnects : SeqDict (Slack.Id Slack.UserId) Duration
    , callRecordings : SeqDict Call.SharedCallId Call.RecordingStatus
    }


{-| A gateway websocket the backend is waiting to reopen. `delay` is how much of the wait is left,
counted down by `GatewayReconnectTick` rather than by a `Process.sleep` task, so that a reconnect
survives the backend restarting.
-}
type alias PendingGatewayReconnect =
    { delay : Duration
    , gatewayUrl : String
    }


type alias DiscordAttachmentData =
    { fileHash : FileHash, metadata : Maybe FileStatus.FileMetadata }


type LoginTokenData
    = WaitingForLoginToken WaitingForLoginTokenData
    | WaitingForTwoFactorToken
        { creationTime : Time.Posix
        , userId : Id UserId
        , loginAttempts : Int
        }
    | WaitingForLoginTokenForSignup
        { creationTime : Time.Posix
        , emailAddress : EmailAddress
        , loginAttempts : Int
        , loginCode : Int
        }
    | WaitingForUserDataForSignup
        { creationTime : Time.Posix
        , emailAddress : EmailAddress
        }


type alias WaitingForLoginTokenData =
    { creationTime : Time.Posix
    , userId : Id UserId
    , loginAttempts : Int
    , loginCode : Int
    }


type alias FrontendMsg =
    Audio.Msg FrontendMsg_


type FrontendMsg_
    = UrlClicked UrlRequest
    | UrlChanged Url
    | GotTime Time.Posix
    | GotWindowSize Int Int
    | LoginFormMsg LoginForm.Msg
    | RecoveryLoginMsg RecoveryLogin.Msg
    | PressedShowLogin
    | PressedHomePagePreview Int
    | AdminPageMsg Pages.Admin.Msg
    | PressedLogOut SessionIdHash
    | ElmUiMsg Ui.Anim.Msg
    | ScrolledToLogSection
    | PressedLink Route
    | SelectedFilesToAttach ( AnyGuildOrDmId, ThreadRoute ) File (List File)
    | SelectedPeerToPeerFileToShareAgain GuildOrDmId PeerToPeerFile File
    | SentPeerToPeerFile PeerToPeerId (Result Http.Error ())
    | NewChannelFormChanged (Id GuildId) NewChannelForm
    | PressedSubmitNewChannel (Id GuildId) NewChannelForm
    | EditChannelFormChanged (Id GuildId) (Id ChannelId) EditChannelForm
    | PressedResetEditChannelChanges (Id GuildId) (Id ChannelId)
    | PressedSubmitEditChannelChanges (Id GuildId) (Id ChannelId) EditChannelForm
    | PressedDeleteChannel (Id GuildId) (Id ChannelId)
    | EditGuildFormChanged (Id GuildId) EditGuildForm
    | PressedResetEditGuildChanges (Id GuildId)
    | PressedSubmitEditGuildChanges (Id GuildId) EditGuildForm
    | PressedDeleteGuild (Id GuildId)
    | PressedImportChannel (Id GuildId)
    | SelectedImportChannelFile (Id GuildId) File
    | GotImportChannelFile (Id GuildId) { fileName : String, json : String }
    | PressedLeaveGuild (Id GuildId)
    | PressedCreateInviteLink (Id GuildId)
    | PressedDeleteInviteLink (Id GuildId) (SecretId InviteLinkId)
    | PressedBanMember (Id GuildId) (Id UserId)
    | PressedToggleInviteLinkQrCode (SecretId InviteLinkId)
    | FrontendNoOp
    | PressedCopyText String
    | PressedCopyImage String
    | NewGuildFormChanged NewGuildForm
    | PressedSubmitNewGuild NewGuildForm
    | DebouncedTyping
    | GotPingUserPosition HtmlId (Result Dom.Error MentionUserDropdown)
    | SetFocus
    | RemoveFocus
    | KeyDown { ctrlKey : Bool, metaKey : Bool, shiftKey : Bool, key : String }
    | MessageMenu_PressedShowReactionEmojiSelector AnyGuildOrDmId ThreadRouteWithMessage (Coord CssPixels)
    | MessageMenu_PressedReactionEmoji EmojiOrCustomEmoji
    | MessageMenu_PressedEditMessage AnyGuildOrDmId ThreadRouteWithMessage
    | EmojiSelectorMsg Emoji.Msg
    | MessageMenu_PressedReply ThreadRouteWithMessage
    | MessageMenu_PressedOpenThread (Id ChannelMessageId)
    | PressedCloseReplyTo ( AnyGuildOrDmId, ThreadRoute )
    | CheckedNotificationPermission NotificationPermission
    | TouchStart Duration (NonemptyDict Int Touch)
    | TouchMoved Duration (NonemptyDict Int Touch)
    | TouchEnd Duration
    | TouchCancel Duration
    | ChannelSidebarAnimated Duration
    | MessageMenuAnimated Duration
    | SetScrollToBottom
    | PressedChannelHeaderBackButton
    | PressedShowMembers
    | PressedHideMembers
    | UserScrolled AnyGuildOrDmId ThreadRoute ScrollPosition
    | PressedBody
    | MessageMenu_PressedDeleteMessage AnyGuildOrDmId ThreadRouteWithMessage
    | MessageMenu_PressedMarkAsUnread AnyGuildOrDmId ThreadRouteWithMessage
    | MessageMenu_PressedAddCustomEmojisAndStickersToUser (SeqSet (Id CustomEmojiId)) (SeqSet (Id StickerId))
    | MessageMenu_PressedOpenDm (Id UserId)
    | MessageMenu_PressedOpenDiscordDm (Discord.Id Discord.UserId) (Discord.Id Discord.PrivateChannelId)
    | ScrolledToMessage
    | MessageMenu_PressedClose
    | MessageMenu_PressedContainer
    | PressedCancelMessageEdit ( AnyGuildOrDmId, ThreadRoute )
    | CheckMessageAltPress Time.Posix AnyGuildOrDmId ThreadRouteWithMessage Bool (Maybe String) (Maybe String) (Maybe Int)
    | PressedShowUserOption
    | PressedCloseOverlay
    | PressedExpandContainer UserOptionSection
    | TwoFactorMsg TwoFactorAuthentication.Msg
    | AiChatMsg AiChat.Msg
    | GameMsg Game.Msg
    | CheckedSheepGameSaveDebounce GuildOrDmId (Id ChannelMessageId) SheepGame.Input Int
    | CheckedSheepGameQuestionsDebounce GuildOrDmId Int
    | GoSpectatorMsg Go.SpectatorMsg
    | UserNameEditableMsg (Editable.Msg PersonName)
    | ProfilePictureEditorMsg ImageEditor.Msg
    | GuildIconEditorMsg (Id GuildId) ImageEditor.Msg
    | OneFrameAfterDragEnd
    | GotFileToEncrypt ( AnyGuildOrDmId, ThreadRoute ) (Id FileId) String Bytes
    | GotFileHashName ( AnyGuildOrDmId, ThreadRoute ) (Id FileId) (Maybe FileStatus.FileMetadata) (Result Http.Error FileStatus.UploadResponse)
    | PressedDeleteAttachedFile ( AnyGuildOrDmId, ThreadRoute ) (Id FileId)
    | PressedViewAttachedFileInfo ( AnyGuildOrDmId, ThreadRoute ) (Id FileId)
    | PressedToggleAttachedFileSpoiler ( AnyGuildOrDmId, ThreadRoute ) { fileId : Id FileId, removeSpoiler : Bool }
    | EditMessage_PressedDeleteAttachedFile ( AnyGuildOrDmId, ThreadRoute ) (Id FileId)
    | EditMessage_PressedViewAttachedFileInfo ( AnyGuildOrDmId, ThreadRoute ) (Id FileId)
    | EditMessage_PressedToggleAttachedFileSpoiler ( AnyGuildOrDmId, ThreadRoute ) { fileId : Id FileId, removeSpoiler : Bool }
    | EditMessage_SelectedFilesToAttach ( AnyGuildOrDmId, ThreadRoute ) File (List File)
    | EditMessage_GotFileHashName ( AnyGuildOrDmId, ThreadRoute ) (Id ChannelMessageId) (Id FileId) (Result Http.Error FileStatus.UploadResponse)
    | FileUploadProgress ( AnyGuildOrDmId, ThreadRoute ) (Id FileId) Http.Progress
    | MessageViewMsg AnyGuildOrDmId ThreadRouteWithMessage MessageViewMsg
    | ImageViewerMsg ImageViewer.Msg
    | GotRegisterPushSubscription RegisterPushSubscription
    | SelectedNotificationMode NotificationMode
    | SelectedEmailNotifications EmailNotifications
    | SelectedEmbedVisibility EmbedVisibility
    | PressedDeleteAccount
    | PressedAccountDeletionBanner
    | PressedCloseAccountDeletionBanner
    | PressedGuildNotificationLevel (Id GuildId) NotificationLevel
    | PressedDiscordGuildNotificationLevel (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId) NotificationLevel
    | PressedSlackWorkspaceNotificationLevel (Slack.Id Slack.UserId) (Slack.Id Slack.TeamId) NotificationLevel
    | GotStartupData (Result String Ports.StartupData)
    | GotDevicePixelRatio Float
    | PressedCloseImageInfo
    | PressedMemberListBack
    | PressedExportChannel ExportChannelId
    | PressedAddPrivateKeyToAccount
    | PressedCloseNewPrivateKey
    | PressedExpandE2eeSection (Id UserId)
    | PressedE2eeRisksAccepted Bool
    | PressedEnableE2ee (Id UserId)
    | PressedCancelE2eeRequest (Id UserId)
    | PressedDisableE2ee (Id UserId)
    | PressedDeclineE2eeRequest (Id UserId)
    | TypedPrivateKey (Id UserId) String
    | PageHasFocusChanged Bool
    | PageFocusSettled
    | GotServiceWorkerMessage String
    | PressedNotification String
    | VisualViewportChanged { height : Float, top : Float }
    | SafeAreaInsetsChanged { top : Int, bottom : Int }
    | TextEditorMsg TextEditor.Msg
    | PressedDiscordAcknowledgment Bool
    | PressedSlackAcknowledgment Bool
    | PressedReloadDiscordUser (Discord.Id Discord.UserId)
    | PressedUnlinkDiscordUser (Discord.Id Discord.UserId)
    | PressedDiscordGuildMemberLabel
        { currentUserId : Discord.Id Discord.UserId
        , otherUserId : Discord.Id Discord.UserId
        }
    | TypedDiscordLinkBookmarklet
    | GotVersionNumber (Result () Int)
    | PressedCloseExternalLinkWarning
    | PressedAddDomainToWhitelist Bool
    | TypedDomainWhitelist String
    | PressedSelectNewColor
    | SelectedUserColor UserColor.Selection
    | PressedSubmitUserColor
    | PressedResetUserColor
    | PressedSaveDomainWhitelist
    | PressedResetDomainWhitelist
    | PressedContinueToSite
    | EditMessage_MessageInputMsg AnyGuildOrDmId ThreadRoute MessageInput.Msg
    | MessageInputMsg AnyGuildOrDmId ThreadRoute MessageInput.Msg
    | GotEmojiData (Result Http.Error CachedEmojiData)
    | GotPositionForEmojiSelector_EditMessage (Result Dom.Error Dom.Element)
    | GotPositionForEmojiSelector_SheepGameInput SheepGame.Input (Result Dom.Error Dom.Element)
    | EnableToFrontendLogging
    | TextSelectionChanged ( Maybe HtmlId, Maybe ( Range, SelectionDirection ) )
    | DomFocusChanged ( Maybe HtmlId, Maybe ( Range, SelectionDirection ) )
    | PageUpGotViewport (Result Dom.Error Dom.Viewport)
    | GotVoiceChatSignalFromJs (Result String FromJs)
    | VoiceChatMsg Call.Msg
    | PressedChannelHeaderTab ChannelHeaderTab
    | FileDragEnter Duration
    | FileDragLeave
    | FileDropped (List File)
    | PressedUnregisterServiceWorkers
    | PressedLoadDebugData
    | GotServiceWorkerData String
    | DrawingMsg Drawing.Msg
    | PressedNewMessagesWarning
    | LoadedPopSound (Result Audio.LoadError Audio.Source)
    | PressedShowSearchOverlay
    | TypedSearchOverlay String
    | PressedSearchOverlayArrowKey Int
    | PressedSearchOverlayEnter
    | PressedSearchOverlayResult Route
    | PressedMuteChannel (Id GuildId) (Id ChannelId) IsMuted
    | PressedMuteThread (Id GuildId) (Id ChannelId) (Id ChannelMessageId) IsMuted
    | PressedMuteDiscordChannel (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) IsMuted
    | PressedMuteDiscordThread (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) (Id ChannelMessageId) IsMuted
    | PressedMarkChannelAsRead AnyGuildOrDmId ThreadRouteWithMessage
    | PressedMarkAllChannelsAsRead (List ( AnyGuildOrDmId, ThreadRouteWithMessage ))
    | PressedMuteGuild (Id GuildId) IsMuted
    | PressedMuteDiscordGuild (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId) IsMuted
    | PressedMuteSlackWorkspace (Slack.Id Slack.UserId) (Slack.Id Slack.TeamId) IsMuted
    | PressedMuteSlackChannel (Slack.Id Slack.UserId) (Slack.Id Slack.TeamId) (Slack.Id Slack.ChannelId) IsMuted
    | PressedMuteSlackThread (Slack.Id Slack.UserId) (Slack.Id Slack.TeamId) (Slack.Id Slack.ChannelId) (Id ChannelMessageId) IsMuted
    | PressedMuteDiscordDm (Discord.Id Discord.UserId) (Discord.Id Discord.PrivateChannelId) IsMuted
    | PressedMuteSlackDm (Slack.Id Slack.UserId) (Slack.Id Slack.DmChannelId) IsMuted
    | PressedMuteSlackDmThread (Slack.Id Slack.UserId) (Slack.Id Slack.DmChannelId) (Id ChannelMessageId) IsMuted
    | UnreadOverviewChannelMsg AnyGuildOrDmId (Id ChannelMessageId) MessageViewMsg
    | UnreadOverviewThreadMsg AnyGuildOrDmId (Id ChannelMessageId) (Id ThreadMessageId) MessageViewMsg
    | ValidatedE2eePrivateKey String E2eeKeysValid
    | EncryptionFromJs (Result String (Encryption.FromJs (MessageContent (Id UserId) (Id ChannelId))))
    | TypedSlackCookie String
    | TypedSlackTeamsJson String
    | PressedRemoveSlackTeam (Slack.Id Slack.TeamId)
    | PressedSubmitSlackData
    | PressedUnlinkSlackUser (Slack.Id Slack.UserId)
    | PressedReloadSlackUser (Slack.Id Slack.UserId)


type alias NewChannelForm =
    { name : String
    , description : String
    , pressedSubmit : Bool
    }


type alias EditChannelForm =
    { name : String
    , description : String
    , deleteConfirmation : String
    , showDeleteConfirmation : Bool
    , pressedSubmit : Bool
    }


type alias EditGuildForm =
    { name : String
    , deleteConfirmation : String
    , showDeleteConfirmation : Bool
    , showLeaveConfirmation : Bool
    , pressedSubmit : Bool
    , importChannel : ImportChannelStatus
    }


{-| Where the guild owner has got to with importing a channel they exported earlier.
-}
type ImportChannelStatus
    = NotImportingChannel
    | ImportingChannel
    | ImportChannelFailed ImportChannelError
    | ImportedChannel { encryptedMessages : Int }


{-| Why a file the guild owner picked didn't turn into a channel.
-}
type ImportChannelError
    = NotAChannelExport


type alias NewGuildForm =
    { name : String
    , pressedSubmit : Bool
    }


type InitialLoadRequest
    = InitialLoadRequested_Guild (Id GuildId) (Id ChannelId) ThreadRoute (Maybe ChannelHeaderTab)
    | InitialLoadRequested_Dm DmChannelId ThreadRoute (Maybe ChannelHeaderTab)
    | InitialLoadRequested_DiscordGuild (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) ThreadRoute
    | InitialLoadRequested_DiscordDm (Discord.Id Discord.UserId) (Discord.Id Discord.PrivateChannelId)
    | InitialLoadRequested_Admin (Maybe (Id PageId))
    | InitialLoadRequested_None


type ToBackend
    = CheckLoginRequest InitialLoadRequest
    | LoginWithTokenRequest InitialLoadRequest Int UserAgent
    | LoginWithTwoFactorRequest InitialLoadRequest Int UserAgent
    | GetLoginTokenRequest EmailAddress
    | LoginWithRecoveryPasswordRequest InitialLoadRequest String UserAgent
    | AdminToBackend Pages.Admin.ToBackend
    | LogOutRequest SessionIdHash
    | LocalModelChangeRequest ChangeId LocalChange
    | MessagesToUpgradeRequest Viewing_DmId
    | UpgradedEncryptedMessagesRequest Viewing_DmId (List ( ThreadRouteWithMessage, BytesHash, EncryptedData (MessageContent (Id UserId) (Id ChannelId)) ))
    | TwoFactorToBackend TwoFactorAuthentication.ToBackend
    | JoinGuildByInviteRequest (Id GuildId) (SecretId InviteLinkId)
    | FinishUserCreationRequest InitialLoadRequest PersonName UserAgent
    | AiChatToBackend AiChat.ToBackend
    | ReloadDataRequest InitialLoadRequest
    | LinkDiscordRequest Discord.UserAuth
    | LinkSlackRequest SlackData
    | ProfilePictureEditorToBackend ImageEditor.ToBackend
    | AdminDataRequest (Maybe (Id PageId))
    | GetPublicGoMatchRequest (SecretId GamePublicId)
    | ExportChannelRequest ExportChannelId
    | ImportChannelRequest (Id GuildId) { fileName : String, json : String }
    | SharePeerToPeerFileRequest PeerToPeerId PeerToPeer.SharedFile
    | PeerToPeerDownloadRequest GuildOrDmId ThreadRouteWithMessage (Id UserId) PeerToPeerId


type BackendMsg
    = SentLoginEmail Time.Posix EmailAddress (Result Postmark.SendEmailError ())
    | UserConnected SessionId ClientId
    | UserDisconnected SessionId ClientId
    | UserDisconnectedWithTime SessionId ClientId Time.Posix
    | RecordingRequestTick Time.Posix
    | BackendGotTime SessionId ClientId ToBackend Time.Posix
    | SentLogErrorEmail Time.Posix EmailAddress (Result Postmark.SendEmailError ())
    | SentNotificationEmail Time.Posix EmailAddress (Result Postmark.SendEmailError ())
    | DiscordUserWebsocketMsg (Discord.Id Discord.UserId) (Result ( Websocket.CloseEventCode, String ) String)
    | SentDiscordGuildMessage Time.Posix ChangeId SessionId ClientId (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) ThreadRouteWithMaybeMessage (Discord.Id Discord.UserId) (Result Discord.HttpError Discord.Message)
    | SentDiscordDmMessage Time.Posix ChangeId SessionId ClientId (Discord.Id Discord.PrivateChannelId) (Discord.Id Discord.UserId) (Result Discord.HttpError Discord.Message)
    | SentSlackMessage Time.Posix ChangeId ClientId Time.Zone SlackGuildOrDmId ThreadRoute NonemptyString (Nonempty (RichText (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId))) (SeqDict (Id FileId) Attachment) (Result Slack.HttpError ( Slack.Id Slack.MessageId, List ( Slack.Id Slack.FileId, FileData ) ))
    | SlackWebsocketCreatedHandle (Slack.Id Slack.UserId) Websocket.Connection
    | SlackWebsocketClosedByBackend
    | SlackWebsocketMsg (Slack.Id Slack.UserId) (Result ( Websocket.CloseEventCode, String ) String)
    | SlackWebsocketSentData (Slack.Id Slack.UserId) (Result Websocket.SendError ())
    | SlackWebsocketReconnectTick
    | DeletedDiscordGuildMessage Time.Posix (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) ThreadRouteWithMessage (Discord.Id Discord.MessageId) (Result Discord.HttpError ())
    | DeletedDiscordDmMessage Time.Posix (Discord.Id Discord.PrivateChannelId) (Id ChannelMessageId) (Discord.Id Discord.MessageId) (Result Discord.HttpError ())
    | EditedDiscordGuildMessage Time.Posix (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) ThreadRouteWithMessage (Discord.Id Discord.MessageId) (Result Discord.HttpError ())
    | EditedDiscordDmMessage Time.Posix (Discord.Id Discord.PrivateChannelId) (Id ChannelMessageId) (Discord.Id Discord.MessageId) (Result Discord.HttpError ())
    | DiscordAddedReactionToGuildMessage Time.Posix (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) ThreadRouteWithMessage (Discord.Id Discord.MessageId) EmojiOrCustomEmoji (Result Discord.HttpError ())
    | DiscordAddedReactionToDmMessage Time.Posix (Discord.Id Discord.PrivateChannelId) (Id ChannelMessageId) (Discord.Id Discord.MessageId) EmojiOrCustomEmoji (Result Discord.HttpError ())
    | DiscordRemovedReactionToGuildMessage Time.Posix (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) ThreadRouteWithMessage (Discord.Id Discord.MessageId) EmojiOrCustomEmoji (Result Discord.HttpError ())
    | DiscordRemovedReactionToDmMessage Time.Posix (Discord.Id Discord.PrivateChannelId) (Id ChannelMessageId) (Discord.Id Discord.MessageId) EmojiOrCustomEmoji (Result Discord.HttpError ())
    | DiscordTypingIndicatorSent
    | AiChatBackendMsg AiChat.BackendMsg
    | GotDiscordUserAvatars (Result Discord.HttpError (List ( Discord.Id Discord.UserId, Maybe FileStatus.UploadResponse ))) Time.Posix
    | SentNotification SessionId (Id UserId) Time.Posix SubscribeData (Result Http.Error ())
    | GotVapidKeys (Result Http.Error String)
    | GotSlackUser (Slack.Id Slack.UserId) (Result Slack.HttpError ( Slack.User, Maybe FileHash ))
    | GotChangedSlackUser Slack.User (Maybe FileHash)
    | SlackMessageFilesUploaded (Slack.Id Slack.UserId) Slack.WebsocketEvent (SeqDict (Slack.Id Slack.FileId) SlackFileData)
    | SlackChangedReaction Time.Posix SlackGuildOrDmId (Result Slack.HttpError ())
    | SlackDeletedMessage Time.Posix SlackGuildOrDmId (Result Slack.HttpError ())
    | SlackEditedMessage Time.Posix SlackGuildOrDmId (Result Slack.HttpError ())
    | LinkSlackUserStep1 Time.Posix ClientId (Id UserId) SlackCookie (Nonempty ( SlackToken, Result Slack.HttpError Slack.UserBoot ))
    | LinkSlackUserStep2 Time.Posix (Slack.Id Slack.TeamId) (Slack.Id Slack.UserId) (Result Slack.HttpError LoadedSlackWorkspace)
    | CaughtUpSlackMessages (Slack.Id Slack.UserId) (List Slack.WebsocketEvent)
    | CheckedSlackAuth (Slack.Id Slack.UserId) (Result Slack.HttpError Slack.UserBoot)
    | RefreshedSlackConversations (Slack.Id Slack.UserId) (Result ( Time.Posix, Slack.HttpError ) ( Slack.Id Slack.TeamId, LoadedSlackWorkspace ))
    | LinkDiscordUserStep1 Time.Posix ClientId (Id UserId) Discord.UserAuth (Result Discord.HttpError Discord.User)
    | ReloadDiscordUserStep1 Time.Posix ClientId (Id UserId) (Discord.Id Discord.UserId) (Result Discord.HttpError Discord.User)
    | HandleReadyDataStep2
        Time.Posix
        (Discord.Id Discord.UserId)
        (Result
            Discord.HttpError
            { dmChannels :
                List
                    { dmChannelId : Discord.Id Discord.PrivateChannelId
                    , members : List (Discord.Id Discord.UserId)
                    , messages : List Discord.Message
                    }
            , guilds :
                List
                    ( Discord.Id Discord.GuildId
                    , { guild : Discord.GatewayGuild
                      , channels : List Discord.Channel
                      , icon : Maybe FileStatus.UploadResponse
                      }
                    )
            , channelMessages : SeqDict (Discord.Id Discord.ChannelId) DiscordChannelReload
            , attachments : List (Result Http.Error ( DiscordAttachmentId, FileStatus.UploadResponse ))
            }
        )
    | WebsocketCreatedHandleForUser (Discord.Id Discord.UserId) Websocket.Connection
    | WebsocketClosedByBackendForUser (Discord.Id Discord.UserId) (Maybe PendingGatewayReconnect) WebsocketClosedEvent
    | GatewayReconnectTick
    | WebsocketSentDataForUser (Discord.Id Discord.UserId) (Result Websocket.SendError ())
    | DiscordMessageCreate_AttachmentsUploaded Discord.Message (Nonempty (Result Http.Error ( Discord.Id Discord.AttachmentId, FileStatus.UploadResponse )))
    | DiscordMessageUpdate_AttachmentsUploaded Discord.UserMessageUpdate (Nonempty (Result Http.Error ( Discord.Id Discord.AttachmentId, FileStatus.UploadResponse )))
    | ReloadedDiscordGuildChannel (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) (List (Result Http.Error ( DiscordAttachmentId, FileStatus.UploadResponse )))
    | ReloadedDiscordDmChannel (Discord.Id Discord.UserId) (Discord.Id Discord.PrivateChannelId) (List (Result Http.Error ( DiscordAttachmentId, FileStatus.UploadResponse )))
    | ExportBackendStep Time.Posix
    | DownloadBackupChunkStep
    | ScheduledExportBackendStep Time.Posix
    | GotDiscordGuildChannelMessages Time.Posix (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) (Result Discord.HttpError DiscordChannelReload)
    | GotDiscordDmChannelMessages Time.Posix (Discord.Id Discord.UserId) (Discord.Id Discord.PrivateChannelId) (Result Discord.HttpError (List Discord.Message))
    | GotTimeForFailedToParseDiscordWebsocket (Maybe String) String Time.Posix
    | GotTimeForDiscordForumPostRenamed Discord.Channel Time.Posix
    | GotGuildMessageEmbed (Id GuildId) (Id ChannelId) ThreadRouteWithMessage ( Url, Result Http.Error EmbedData )
    | GotDmMessageEmbed DmChannelId ThreadRouteWithMessage ( Url, Result Http.Error EmbedData )
    | SlackGotMessageEmbed SlackGuildOrDmId ThreadRouteWithMessage ( Url, Result Http.Error EmbedData )
    | DiscordGotGuildMessageEmbed (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) ThreadRouteWithMessage ( Url, Result Http.Error EmbedData )
    | DiscordGotDmMessageEmbed (Discord.Id Discord.PrivateChannelId) (Id ChannelMessageId) ( Url, Result Http.Error EmbedData )
    | DiscordGotDataForJoinedOrCreatedGuild
        (Discord.Id Discord.UserId)
        (Discord.Id Discord.GuildId)
        Time.Posix
        (Result
            Discord.HttpError
            { guild : Discord.GatewayGuild
            , channels : List Discord.Channel
            , icon : Maybe FileStatus.UploadResponse
            }
        )
    | DiscordGotGuildIcon (Discord.Id Discord.GuildId) (Maybe FileStatus.UploadResponse)
    | ToBackendCompleted ToBackendLog (Maybe (Id UserId)) { startTime : Time.Posix, endTime : Time.Posix }
    | GotTimeForBackendMsg Time.Posix BackendMsg
    | BackendMsgCompleted BackendMsgLog { startTime : Time.Posix, endTime : Time.Posix }
    | GotDiscordReadyDataStickers (Id UserId) (List ( Id StickerId, Result Http.Error FileStatus.UploadResponse )) Time.Posix
    | GotDiscordCatchUpMessages (List Discord.Message) (List (Result Http.Error ( DiscordAttachmentId, FileStatus.UploadResponse )))
    | GotDiscordMessageStickers MessageFromGuildOrDm (List ( Id StickerId, Result Http.Error FileStatus.UploadResponse )) Time.Posix
    | GotDiscordReadyDataCustomEmojis (Id UserId) (List ( Id CustomEmojiId, Result Http.Error FileStatus.UploadResponse )) Time.Posix
    | GotSlackCustomEmojis (Slack.Id Slack.TeamId) (List ( Id CustomEmojiId, Result Http.Error FileStatus.UploadResponse )) Time.Posix
    | GotDiscordMessageCustomEmojis MessageFromGuildOrDm (List ( Id CustomEmojiId, Result Http.Error FileStatus.UploadResponse )) Time.Posix
    | HourlyUpdate Time.Posix
    | GotDiscordStandardStickerPacks Time.Posix (Result Discord.HttpError (List Discord.StickerPack))
    | ScheduledExportUploadResult Time.Posix Int (Result Http.Error ())
    | RegeneratedServerSecret Time.Posix ChangeId ClientId (Result Http.Error (SecretId ServerSecret))
    | DeletedOrphanedFiles Time.Posix ChangeId ClientId (List FileHash) (Result Http.Error ())
    | HourlyDeletedOrphanedFiles Time.Posix (List FileHash) (Result Http.Error ())
    | ReloadedDiscordGuildForAdmin Time.Posix ChangeId ClientId (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId) (Result Discord.HttpError ( Discord.Guild, List Discord.Channel2 ))
    | GotTimeForWebsocketListenClose (Discord.Id Discord.UserId) Websocket.CloseEventCode String Time.Posix
    | Rpc_GotFileUpload FileHash Int (Maybe (Coord CssPixels))
    | GotEnglishWordList (Result Http.Error String)
    | GotSwedishWordList (Result Http.Error String)
    | Rpc_UserJoinedCall Time.Posix SessionId ClientId (Id UserId) CallId
    | Rpc_NotifyAdmins Time.Posix (Id UserId) NonemptyString
    | Rpc_RecordingUploadProgress Call.SharedCallId Time.Posix (CallRecordingFile (Id UserId))
    | Rpc_RecordingUploadFinished Call.SharedCallId Time.Posix (Id UserId)
    | Rpc_RecordingZipBuilt Call.SharedCallId Time.Posix CallRecordingZip


type MessageFromGuildOrDm
    = MessageFromGuildOrDm_Guild (Discord.Id Discord.GuildId)
    | MessageFromGuildOrDm_Dm (Discord.Id Discord.PrivateChannelId)


{-| A guild is encoded one channel at a time so that no single step has to encode
a whole guild. `encodedGuilds` therefore holds a guild header followed by that
guild's channels rather than one entry per guild, and `encodedGuildCount` says how
many guilds those entries add up to. The Discord guilds work the same way.
-}
type alias ExportStateProgress =
    { baseModel : Bytes
    , remainingGuilds : List ( Id GuildId, BackendGuild )
    , remainingGuildChannels : List ( Id ChannelId, BackendChannel )
    , encodedGuildCount : Int
    , encodedGuilds : List Bytes
    , remainingDmChannels : List ( DmChannelId, BackendDmChannel )
    , encodedDmChannels : List Bytes
    , remainingDiscordGuilds : List ( Discord.Id Discord.GuildId, DiscordBackendGuild )
    , remainingDiscordGuildChannels : List ( Discord.Id Discord.ChannelId, DiscordBackendChannel )
    , encodedDiscordGuildCount : Int
    , encodedDiscordGuilds : List Bytes
    , remainingDiscordDmChannels : List ( Discord.Id Discord.PrivateChannelId, DiscordDmChannel )
    , encodedDiscordDmChannels : List Bytes
    }


type alias ExportState =
    { progress : ExportStateProgress
    , exportSubset : ExportSubset
    , clientId : ClientId
    }


{-| The most recently generated backup, held onto so that the admin can download it
whenever they want instead of having to stay on the admin page while it's generated.
-}
type alias LastBackupData =
    { backup : LastBackup
    , bytes : Bytes
    }


{-| One step of a backend export. Every step but the last one makes progress that can be
reported to the admin page, and the last one hands back the assembled export.
-}
type ExportStep
    = ExportInProgress Pages.Admin.ExportProgress ExportStateProgress
    | ExportFinished Bytes


type LinkDiscordFailure
    = LinkDiscordHttpError Discord.HttpError
    | LinkDiscordLimitReached


type LinkSlackResult
    = SlackLinkingDisabled
    | LoadedSlackWorkspaces (Nonempty (Result LinkSlackWorkspaceError String))


type alias LoadedSlackWorkspace =
    { channels : List ( Slack.Channel, Slack.History )
    , dmChannels : List ( Slack.DmChannel, Slack.History )
    , users : List ( Slack.User, Maybe FileHash )
    , selfIcon : Maybe FileHash
    , workspaceIcon : Maybe FileHash
    , files : SeqDict (Slack.Id Slack.FileId) SlackFileData
    , customEmojis : List ( String, Slack.CustomEmojiSource )
    }


type LinkSlackWorkspaceError
    = SlackWorkspaceHttpError Slack.HttpError
    | SlackLinkLimitReached


type alias SlackBackendWorkspace =
    { name : String
    , domain : String
    , icon : Maybe FileHash
    , channels : SeqDict (Slack.Id Slack.ChannelId) SlackBackendChannel
    , customEmojis : SeqDict String (Id CustomEmojiId)
    }


{-| Slack has no permission settings for reading a channel. A private channel can only be read
by its members, so a linked user is counted as able to see a channel once their own
users.conversations request has returned it.
-}
type alias SlackBackendChannel =
    { name : ChannelName
    , isPrivate : Bool
    , linkedMembers : SeqSet (Slack.Id Slack.UserId)
    , messages : IdArray ChannelMessageId (Message ChannelMessageId (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId))
    , linkedMessageIds : OneToOne (Slack.Id Slack.MessageId) (Id ChannelMessageId)
    , threads : SeqDict (Id ChannelMessageId) Thread.SlackBackendThread
    }


type alias SlackDmChannel =
    { teamId : Slack.Id Slack.TeamId
    , members : NonemptySet (Slack.Id Slack.UserId)
    , messages : IdArray ChannelMessageId (Message ChannelMessageId (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId))
    , linkedMessageIds : OneToOne (Slack.Id Slack.MessageId) (Id ChannelMessageId)
    , threads : SeqDict (Id ChannelMessageId) Thread.SlackBackendThread
    }


type SlackUserData
    = SlackBasicData SlackBasicUserData
    | SlackFullData SlackLinkedUser


type alias SlackBasicUserData =
    { user : Slack.User, icon : Maybe FileHash }


{-| A file attached to a Slack message, once it's been copied to at-chat. The rest of what's shown
about the file comes from the message itself.
-}
type alias SlackFileData =
    { fileHash : FileHash, metadata : Maybe FileStatus.FileMetadata }


type alias SlackLinkedUser =
    { user : Slack.User
    , icon : Maybe FileHash
    , linkedTo : Id UserId
    , linkedAt : Time.Posix
    , token : SlackToken
    , cookie : SlackCookie
    , websocket : Maybe Websocket.Connection
    , reconnect : { failedAttempts : Int, seed : Int }
    , needsAuthAgain : Bool
    }


{-| A backup moving between the backend and the admin page. Only one can be in flight at a
time.

Downloads and uploads share this field because a backup is the BackendModel encoded as it
is. A new field would change that encoding and stop earlier backups from decoding, whereas
this one is always Nothing in a backup, so what it holds can change without breaking them.

-}
type BackupTransfer
    = BackupDownload DownloadBackupState
    | BackupUpload UploadBackupState


{-| Sending an entire backup in a single ToFrontend message blocks the websocket long
enough for the connection to time out, so the backup gets sent to the admin one chunk at
a time instead. `totalBytes` is the size of the whole backup so that the admin page knows
when it has received all of it.
-}
type alias DownloadBackupState =
    { contents : BackupContents
    , remainingBytes : Bytes
    , totalBytes : Int
    , clientId : ClientId
    }


{-| The frontend runtime drops a ToBackend over 4 MB without sending it, so an imported
backup arrives in chunks. `chunks` holds what has arrived so far, most recent first.
-}
type alias UploadBackupState =
    { totalBytes : Int
    , receivedBytes : Int
    , chunks : List Bytes
    , clientId : ClientId
    }


type LoginResult
    = LoginSuccess LoginData
    | LoginTokenInvalid Int
    | NeedsTwoFactorToken
    | NeedsAccountSetup
    | RecoveryPasswordInvalid
    | UserIsDeleted


type ToFrontend
    = CheckLoginResponse LoginType (Result () LoginData)
    | LoginWithTokenResponse LoginResult
    | GetLoginTokenRateLimited
    | SignupsDisabledResponse
    | LoggedOutSession
    | AdminToFrontend Pages.Admin.ToFrontend
    | LocalChangeResponse ChangeId LocalChange
    | ChangeBroadcast LocalMsg
    | TwoFactorAuthenticationToFrontend TwoFactorAuthentication.ToFrontend
    | AiChatToFrontend AiChat.ToFrontend
    | YouConnected ClientId
    | ReloadDataResponse (Result () LoginData)
    | PeerToPeerDownloadResponse (Id UserId) PeerToPeerId (Maybe String)
    | PeerToPeerSendFileRequest PeerToPeerId String
    | LinkDiscordResponse (Result LinkDiscordFailure ())
    | LinkSlackResponse LinkSlackResult
    | ProfilePictureEditorToFrontend ImageEditor.ToFrontend
    | GetPublicGoMatchResponse (Result () Go.PublicGoMatchResponse)
    | ExportChannelResponse { fileName : String, json : String }
    | ImportChannelResponse (Id GuildId) (Result ImportChannelError { encryptedMessages : Int })
    | -- Up to a batch of a conversation's messages still encrypted with the X25519 only key.
      -- An empty list means there are none left.
      MessagesToUpgradeResponse Viewing_DmId (List ( ThreadRouteWithMessage, EncryptedData (MessageContent (Id UserId) (Id ChannelId)) ))


type alias LoginData =
    { session : UserSession
    , currentlyViewing : UserSession.Viewing
    , adminData : AdminStatusLoginData
    , twoFactorAuthenticationEnabled : Maybe Time.Posix
    , guilds : SeqDict (Id GuildId) FrontendGuild
    , dmChannels : SeqDict (Id UserId) FrontendDmChannel
    , discordDmChannels : SeqDict (Discord.Id Discord.PrivateChannelId) DiscordFrontendDmChannel
    , discordGuilds : SeqDict (Discord.Id Discord.GuildId) DiscordFrontendGuild
    , slackWorkspaces : SeqDict (Slack.Id Slack.TeamId) SlackFrontendWorkspace
    , slackDmChannels : SeqDict (Slack.Id Slack.DmChannelId) SlackFrontendDmChannel
    , slackUsers : SeqDict (Slack.Id Slack.UserId) SlackFrontendUser
    , linkedSlackUsers : SeqDict (Slack.Id Slack.UserId) (Slack.Id Slack.TeamId)
    , slackUsersNeedingAuth : SeqSet (Slack.Id Slack.UserId)
    , user : FrontendCurrentUser
    , otherUsers : SeqDict (Id UserId) FrontendUser
    , discordUsers : LinkedAndOtherDiscordUsers
    , otherSessions : SeqDict SessionIdHash FrontendUserSession
    , publicVapidKey : String
    , textEditor : TextEditor.LocalState
    , stickers : SeqDict (Id StickerId) StickerData
    , customEmojis : SeqDict (Id CustomEmojiId) CustomEmojiData
    , voiceChatPeers : SeqDict CallId (NonemptyDict ( Id UserId, ClientId ) Call.RemoteCallData)
    , callRecordings : SeqDict CallId Call.RecordingStatus
    }


type AdminStatusLoginData
    = IsAdminLoginData InitAdminData
    | IsAdminButNoData
    | IsNotAdminLoginData


type LocalMsg
    = LocalChange (Id UserId) LocalChange
    | ServerChange ServerChange


type RepliedToData
    = NoReplyData
    | RepliedToMessage (Message ChannelMessageId (Id UserId) (Id ChannelId))
    | RepliedToThreadMessage (Message ThreadMessageId (Id UserId) (Id ChannelId))
    | RepliedToGame Game.LoadedMatch


type ServerChange
    = Server_SendMessage
        { senderId : Id UserId
        , sender : FrontendUser
        , sentAt : Time.Posix
        , guildOrDmId : GuildOrDmId
        , content : Nonempty (RichText (Id UserId) (Id ChannelId))
        , threadRoute : Message.ThreadRouteWithRepliedTo
        , attachedFiles : SeqDict (Id FileId) Attachment
        , stickers : SeqDict (Id StickerId) StickerData
        , repliedToData : RepliedToData
        }
    | Server_Slack_SendMessage Time.Posix SlackGuildOrDmId ThreadRoute (Nonempty (RichText (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId))) (SeqDict (Id FileId) Attachment) (Maybe (Message ChannelMessageId (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId)))
    | Server_Slack_EditMessage Time.Posix (Slack.Id Slack.UserId) SlackGuildOrDmId ThreadRouteWithMessage (Nonempty (RichText (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId)))
    | Server_Slack_DeleteMessage SlackGuildOrDmId ThreadRouteWithMessage
    | Server_Slack_UnlinkUser (Slack.Id Slack.UserId)
    | Server_Slack_UserLoaded (Slack.Id Slack.UserId) SlackFrontendUser
    | Server_Slack_WorkspaceRenamed (Slack.Id Slack.TeamId) String
    | Server_Slack_ChannelRenamed (Slack.Id Slack.TeamId) (Slack.Id Slack.ChannelId) ChannelName
    | Server_Slack_NeedsAuthAgain (Slack.Id Slack.UserId)
    | Server_Slack_GotMessageEmbed SlackGuildOrDmId ThreadRouteWithMessage ( Url, Result () EmbedData )
    | Server_Slack_LinkedUserLoaded
        (Slack.Id Slack.UserId)
        (Slack.Id Slack.TeamId)
        { workspaces : SeqDict (Slack.Id Slack.TeamId) SlackFrontendWorkspace
        , dmChannels : SeqDict (Slack.Id Slack.DmChannelId) SlackFrontendDmChannel
        , users : SeqDict (Slack.Id Slack.UserId) SlackFrontendUser
        , customEmojis : SeqDict (Id CustomEmojiId) CustomEmojiData
        , markNewDmsAsViewed : Bool
        }
    | Server_Slack_CustomEmojisLoaded (SeqDict (Id CustomEmojiId) CustomEmojiData)
    | Server_Slack_CustomEmojiAdded (Slack.Id Slack.TeamId) (Id CustomEmojiId) CustomEmojiData
    | Server_Slack_AddReactionEmoji (Slack.Id Slack.UserId) SlackGuildOrDmId ThreadRouteWithMessage EmojiOrCustomEmoji
    | Server_Slack_RemoveReactionEmoji (Slack.Id Slack.UserId) SlackGuildOrDmId ThreadRouteWithMessage EmojiOrCustomEmoji
    | Server_Discord_SendMessage Time.Posix DiscordGuildOrDmId DiscordFrontendUser (Nonempty (RichText (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId))) ThreadRouteWithMaybeMessage (SeqDict (Id FileId) Attachment) (SeqDict (Id StickerId) StickerData)
    | Server_NewChannel Time.Posix (Id GuildId) ChannelName ChannelDescription
    | Server_ImportedChannel (Id GuildId) (Id ChannelId) FrontendChannel
    | Server_EditChannel (Id GuildId) (Id ChannelId) ChannelName ChannelDescription
    | Server_DeleteChannel (Id GuildId) (Id ChannelId)
    | Server_EditGuildName (Id GuildId) GuildName
    | Server_DeleteGuild (Id GuildId)
    | Server_NewInviteLink Time.Posix (Id UserId) (Id GuildId) (SecretId InviteLinkId)
    | Server_DeleteInviteLink (Id GuildId) (SecretId InviteLinkId)
    | Server_MemberJoined Time.Posix (Id UserId) (Id GuildId) FrontendUser
    | Server_MemberLeft (Id UserId) (Id GuildId)
    | Server_YouJoinedGuildByInvite
        (Result
            JoinGuildError
            { guildId : Id GuildId
            , guild : FrontendGuild
            , owner : FrontendUser
            , members : SeqDict (Id UserId) FrontendUser
            }
        )
    | Server_MemberTyping Time.Posix (Id UserId) GuildOrDmId ThreadRoute
    | Server_DiscordGuildMemberTyping Time.Posix (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) ThreadRoute
    | Server_DiscordDmMemberTyping Time.Posix (Discord.Id Discord.UserId) (Discord.Id Discord.PrivateChannelId)
    | Server_AddReactionEmoji (Id UserId) GuildOrDmId ThreadRouteWithMessage EmojiOrCustomEmoji
    | Server_CallRecordingStarted GuildOrDmId (Id ChannelMessageId) Time.Posix (NonemptySet (Id UserId))
    | Server_CallRecordingUploadProgress GuildOrDmId (Id ChannelMessageId) (CallRecordingFile (Id UserId))
    | Server_CallRecordingUploadFinished GuildOrDmId (Id ChannelMessageId) (Id UserId)
    | Server_CallRecordingZipBuilt GuildOrDmId (Id ChannelMessageId) CallRecordingZip
    | Server_RemoveReactionEmoji (Id UserId) GuildOrDmId ThreadRouteWithMessage EmojiOrCustomEmoji
    | Server_DiscordAddReactionGuildEmoji (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) ThreadRouteWithMessage EmojiOrCustomEmoji
    | Server_DiscordAddReactionDmEmoji (Discord.Id Discord.UserId) (Discord.Id Discord.PrivateChannelId) (Id ChannelMessageId) EmojiOrCustomEmoji
    | Server_DiscordRemoveReactionGuildEmoji (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) ThreadRouteWithMessage EmojiOrCustomEmoji
    | Server_DiscordRemoveReactionDmEmoji (Discord.Id Discord.UserId) (Discord.Id Discord.PrivateChannelId) (Id ChannelMessageId) EmojiOrCustomEmoji
    | Server_SendEditMessage Time.Posix (Id UserId) GuildOrDmId ThreadRouteWithMessage (Nonempty (RichText (Id UserId) (Id ChannelId))) (SeqDict (Id FileId) Attachment)
    | Server_DiscordSendEditGuildMessage Time.Posix (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) ThreadRouteWithMessage (Nonempty (RichText (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId))) ChangeAttachments
    | Server_DiscordSendEditDmMessage Time.Posix Viewing_DiscordDmId (Id ChannelMessageId) (Nonempty (RichText (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId))) ChangeAttachments
    | Server_MemberEditTyping Time.Posix (Id UserId) AnyGuildOrDmId ThreadRouteWithMessage
    | Server_DeleteMessage AnyGuildOrDmId ThreadRouteWithMessage
    | Server_DiscordDeleteGuildMessage (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) ThreadRouteWithMessage
    | Server_DiscordForumPostDeleted (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) (Id ChannelMessageId)
    | Server_DiscordDeleteDmMessage (Discord.Id Discord.PrivateChannelId) (Id ChannelMessageId)
    | Server_SetName (Id UserId) PersonName
    | Server_SetUserColor (Id UserId) UserColor
    | Server_SetUserIcon (Id UserId) (Maybe FileHash)
    | Server_SetGuildIcon (Id GuildId) (Maybe FileHash)
    | Server_PushNotificationsReset String
    | Server_SetGuildNotificationLevel (Id GuildId) NotificationLevel
    | Server_SetDiscordGuildNotificationLevel (Discord.Id Discord.GuildId) NotificationLevel
    | Server_SetSlackWorkspaceNotificationLevel (Slack.Id Slack.TeamId) NotificationLevel
    | Server_PushNotificationFailed SubscribeData Http.Error
    | Server_NewSession SessionIdHash FrontendUserSession
    | Server_LoggedOut SessionIdHash
    | Server_CurrentlyViewing SessionIdHash ClientId UserSession.Viewing
    | Server_ClientDisconnected SessionIdHash ClientId Time.Posix
    | Server_TextEditor TextEditor.ServerChange
    | Server_LinkDiscordUser (Discord.Id Discord.UserId) DiscordFrontendCurrentUser
    | Server_UnlinkDiscordUser (Discord.Id Discord.UserId)
    | Server_DiscordChannelCreated (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) Bool ChannelName (OptionalData (Maybe String)) (List Discord.Overwrite)
    | Server_DiscordDmChannelCreated (Discord.Id Discord.PrivateChannelId) (NonemptyDict (Discord.Id Discord.UserId) { messagesSent : Int })
    | Server_DiscordDmChannelRecipientRemoved (Discord.Id Discord.PrivateChannelId) (Discord.Id Discord.UserId)
    | Server_DiscordNeedsAuthAgain (Discord.Id Discord.UserId)
    | Server_DiscordUserLoadingDataIsDone
        (Discord.Id Discord.UserId)
        (Result
            Time.Posix
            { discordGuilds : SeqDict (Discord.Id Discord.GuildId) DiscordFrontendGuild
            , discordDms : SeqDict (Discord.Id Discord.PrivateChannelId) DiscordFrontendDmChannel
            , discordUsers : SeqDict (Discord.Id Discord.UserId) DiscordFrontendUser
            , markEverythingAsViewed : Bool
            }
        )
    | Server_StartReloadingDiscordUser Time.Posix (Discord.Id Discord.UserId)
    | Server_LoadingDiscordChannelChanged (Discord.Id Discord.UserId) (Maybe (LoadingDiscordChannel Int))
    | Server_LoadAdminData InitAdminData
    | Server_NewLog Time.Posix Log
    | Server_BackupGenerated LastBackup
    | Server_GotGuildMessageEmbed (Id GuildId) (Id ChannelId) ThreadRouteWithMessage ( Url, Result () EmbedData )
    | Server_GotDmMessageEmbed (Id UserId) ThreadRouteWithMessage ( Url, Result () EmbedData )
    | Server_GotDiscordGuildMessageEmbed (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) ThreadRouteWithMessage ( Url, Result () EmbedData )
    | Server_GotDiscordDmMessageEmbed (Discord.Id Discord.PrivateChannelId) (Id ChannelMessageId) ( Url, Result () EmbedData )
    | Server_DiscordGuildJoinedOrCreated (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId) DiscordFrontendGuild
    | Server_DiscordGuildLeftOrDeleted (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId)
    | Server_DiscordUpdateChannel (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) (OptionalData (Maybe String)) (OptionalData (Maybe String)) (List Discord.Overwrite)
    | Server_DiscordChannelDeleted (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId)
    | Server_DiscordUpdateGuild (Discord.Id Discord.GuildId) GuildName (Maybe FileHash) (SeqDict (Discord.Id Discord.RoleId) DiscordRole)
    | Server_DiscordUpdateRole (Discord.Id Discord.GuildId) (Discord.Id Discord.RoleId) DiscordRole
    | Server_DiscordUpdateGuildCustomEmojis (Discord.Id Discord.GuildId) (SeqSet (Id CustomEmojiId))
    | Server_UpdateDiscordMembers (Discord.Id Discord.GuildId) (MembersAndOwner (Discord.Id Discord.UserId) { joinedAt : Maybe Time.Posix, roles : SeqSet (Discord.Id Discord.RoleId) })
    | Server_DiscordGuildMemberJoined Time.Posix (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) (Discord.Id Discord.UserId) PersonName UserColor
    | Server_LinkedDiscordUserStickersLoaded (SeqDict (Id StickerId) StickerData)
    | Server_LinkedDiscordUserCustomEmojisLoaded (SeqDict (Id CustomEmojiId) CustomEmojiData)
    | Server_VoiceChatChange Call.ServerChange
    | Server_Game (Id UserId) GuildOrDmId Game.LocalChange
    | Server_Drawing (Id UserId) AnyGuildOrDmId Drawing.AnchorType Drawing.LocalChange
    | Server_SetMuteChannel (Id GuildId) (Id ChannelId) IsMuted
    | Server_SetMuteThread (Id GuildId) (Id ChannelId) (Id ChannelMessageId) IsMuted
    | Server_SetMuteDiscordChannel (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) IsMuted
    | Server_SetMuteDiscordThread (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) (Id ChannelMessageId) IsMuted
    | Server_SetMuteGuild (Id GuildId) IsMuted
    | Server_SetMuteDiscordGuild (Discord.Id Discord.GuildId) IsMuted
    | Server_SetMuteSlackWorkspace (Slack.Id Slack.TeamId) IsMuted
    | Server_SetMuteSlackChannel (Slack.Id Slack.TeamId) (Slack.Id Slack.ChannelId) IsMuted
    | Server_SetMuteSlackThread (Slack.Id Slack.TeamId) (Slack.Id Slack.ChannelId) (Id ChannelMessageId) IsMuted
    | Server_SetMuteDiscordDm (Discord.Id Discord.PrivateChannelId) IsMuted
    | Server_SetMuteSlackDm (Slack.Id Slack.DmChannelId) IsMuted
    | Server_SetMuteSlackDmThread (Slack.Id Slack.DmChannelId) (Id ChannelMessageId) IsMuted
    | Server_DiscordAvatarsLoaded (Discord.Id Discord.UserId) DiscordFrontendUser
      -- The DM is named from the point of view of whoever is receiving this, so the user
      -- that asked for encryption is named separately.
    | Server_E2eeRequested Viewing_DmId ( Id UserId, SessionIdHash )
    | Server_E2eeRequestCancelled Viewing_DmId
    | Server_E2eeRequestDeclined Viewing_DmId (Id UserId)
    | Server_E2eeAccepted Viewing_DmId Time.Posix
    | Server_SetPublicKey (Id UserId) E2eeKey.PublicKey
    | Server_SendEncryptedMessage
        { senderId : Id UserId
        , sender : FrontendUser
        , sentAt : Time.Posix
        , id : Viewing_DmId
        , content : EncryptedData (MessageContent (Id UserId) (Id ChannelId))
        , threadRoute : Message.ThreadRouteWithRepliedTo
        , fileHashes : SeqSet FileHash
        , repliedToData : RepliedToData
        }
    | Server_SendEncryptedEditMessage Time.Posix (Id UserId) Viewing_DmId ThreadRouteWithMessage (SeqSet FileHash) (EncryptedData (MessageContent (Id UserId) (Id ChannelId)))
    | Server_DisableE2ee Time.Posix (Id UserId) Viewing_DmId
    | Server_SetE2eeMlKem Viewing_DmId DmChannel.MlKemExchange
    | Server_EncryptedMessagesUpgraded Viewing_DmId (List ( ThreadRouteWithMessage, EncryptedData (MessageContent (Id UserId) (Id ChannelId)) ))


type LocalChange
    = Local_Invalid
    | Local_Admin AdminChange
      -- The emojis used in the message are worked out by the frontend (less work for the backend and it doesn't matter if the frontend lies)
    | Local_SendMessage Time.Posix Time.Zone GuildOrDmId NonemptyString Message.ThreadRouteWithRepliedTo (SeqDict (Id FileId) Attachment) (List EmojiOrCustomEmoji)
    | Local_Discord_SendMessage Time.Posix Time.Zone DiscordGuildOrDmId NonemptyString ThreadRouteWithMaybeMessage (SeqDict (Id FileId) Attachment)
    | Local_Slack_SendMessage Time.Posix Time.Zone SlackGuildOrDmId ThreadRoute NonemptyString (SeqDict (Id FileId) Attachment)
    | Local_Slack_SendEditMessage Time.Posix Time.Zone SlackGuildOrDmId ThreadRouteWithMessage NonemptyString
    | Local_Slack_UnlinkUser (Slack.Id Slack.UserId)
    | Local_Slack_ReloadUser (Slack.Id Slack.UserId)
    | Local_NewChannel Time.Posix (Id GuildId) ChannelName ChannelDescription
    | Local_EditChannel (Id GuildId) (Id ChannelId) ChannelName ChannelDescription
    | Local_DeleteChannel (Id GuildId) (Id ChannelId)
    | Local_EditGuildName (Id GuildId) GuildName
    | Local_DeleteGuild (Id GuildId)
    | Local_LeaveGuild (Id GuildId)
    | Local_NewInviteLink Time.Posix (Id GuildId) (ToBeFilledInByBackend (SecretId InviteLinkId))
    | Local_DeleteInviteLink (Id GuildId) (SecretId InviteLinkId)
    | Local_BanMember (Id GuildId) (Id UserId)
    | Local_NewGuild Time.Posix GuildName (ToBeFilledInByBackend (Id GuildId))
    | Local_MemberTyping Time.Posix ( AnyGuildOrDmId, ThreadRoute )
    | Local_AddReactionEmoji AnyGuildOrDmId ThreadRouteWithMessage EmojiOrCustomEmoji
    | Local_RemoveReactionEmoji AnyGuildOrDmId ThreadRouteWithMessage EmojiOrCustomEmoji
    | Local_SendEditMessage Time.Posix Time.Zone GuildOrDmId ThreadRouteWithMessage NonemptyString (SeqDict (Id FileId) Attachment)
    | Local_Discord_SendEditGuildMessage Time.Posix Time.Zone (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) ThreadRouteWithMessage NonemptyString
    | Local_Discord_SendEditDmMessage Time.Posix Time.Zone Viewing_DiscordDmId (Id ChannelMessageId) NonemptyString
    | Local_MemberEditTyping Time.Posix AnyGuildOrDmId ThreadRouteWithMessage
    | Local_SetLastViewed AnyGuildOrDmId ThreadRouteWithMessage
    | Local_DeleteMessage AnyGuildOrDmId ThreadRouteWithMessage
    | Local_CurrentlyViewing { markMessagesAsViewed : Bool } SetViewing
    | Local_SetName PersonName
    | Local_LoadChannelMessages GuildOrDmId (PageRequest ChannelMessageId) (ToBeFilledInByBackend DmChannel.LoadedMessages)
    | Local_LoadThreadMessages GuildOrDmId (Id ChannelMessageId) (PageRequest ThreadMessageId) (ToBeFilledInByBackend (SeqDict (Id ThreadMessageId) (Message ThreadMessageId (Id UserId) (Id ChannelId))))
    | Local_Slack_LoadChannelMessages SlackGuildOrDmId (PageRequest ChannelMessageId) (ToBeFilledInByBackend (SeqDict (Id ChannelMessageId) (Message ChannelMessageId (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId))))
    | Local_Slack_LoadThreadMessages SlackGuildOrDmId (Id ChannelMessageId) (PageRequest ThreadMessageId) (ToBeFilledInByBackend (SeqDict (Id ThreadMessageId) (Message ThreadMessageId (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId))))
    | Local_Discord_LoadChannelMessages DiscordGuildOrDmId (PageRequest ChannelMessageId) (ToBeFilledInByBackend (SeqDict (Id ChannelMessageId) (Message ChannelMessageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId))))
    | Local_Discord_LoadThreadMessages DiscordGuildOrDmId (Id ChannelMessageId) (PageRequest ThreadMessageId) (ToBeFilledInByBackend (SeqDict (Id ThreadMessageId) (Message ThreadMessageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId))))
    | Local_SetGuildNotificationLevel (Id GuildId) NotificationLevel
    | Local_SetDiscordGuildNotificationLevel (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId) NotificationLevel
    | Local_SetSlackWorkspaceNotificationLevel (Slack.Id Slack.UserId) (Slack.Id Slack.TeamId) NotificationLevel
    | Local_SetNotificationMode NotificationMode
    | Local_ExpandUserOptionSection UserOptionSection { collapseOthers : Bool }
    | Local_CollapseUserOptionSection UserOptionSection
    | Local_SetSheepGameQuestions (IdArray QuestionId UserSession.SheepGameQuestion)
    | Local_SetEmailNotifications EmailNotifications
    | Local_SetEmbedVisibility EmbedVisibility
    | Local_ScheduleAccountDeletion Time.Posix
    | Local_CancelAccountDeletion
    | Local_RegisterPushSubscription Time.Posix RegisterPushSubscription
    | Local_TextEditor TextEditor.LocalChange
    | Local_UnlinkDiscordUser (Discord.Id Discord.UserId)
    | Local_StartReloadingDiscordUser Time.Posix (Discord.Id Discord.UserId)
    | Local_LinkDiscordAcknowledgementIsChecked Bool
    | Local_LinkSlackAcknowledgementIsChecked Bool
    | Local_SetDomainWhitelist Bool Domain
    | Local_SetEmojiSkinTone (Maybe SkinTone)
    | Local_SetUserColor UserColor
    | Local_AddCustomEmojisAndStickersToUser (SeqSet (Id CustomEmojiId)) (SeqSet (Id StickerId))
    | Local_VoiceChatChange Call.LocalChange
    | Local_Game GuildOrDmId Game.LocalChange
    | Local_Drawing AnyGuildOrDmId Drawing.AnchorType Drawing.LocalChange
    | Local_SetMuteChannel (Id GuildId) (Id ChannelId) IsMuted
    | Local_SetMuteThread (Id GuildId) (Id ChannelId) (Id ChannelMessageId) IsMuted
    | Local_SetMuteDiscordChannel (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) IsMuted
    | Local_SetMuteDiscordThread (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId) (Discord.Id Discord.ChannelId) (Id ChannelMessageId) IsMuted
    | Local_SetMuteGuild (Id GuildId) IsMuted
    | Local_SetMuteDiscordGuild (Discord.Id Discord.UserId) (Discord.Id Discord.GuildId) IsMuted
    | Local_SetMuteSlackWorkspace (Slack.Id Slack.UserId) (Slack.Id Slack.TeamId) IsMuted
    | Local_SetMuteSlackChannel (Slack.Id Slack.UserId) (Slack.Id Slack.TeamId) (Slack.Id Slack.ChannelId) IsMuted
    | Local_SetMuteSlackThread (Slack.Id Slack.UserId) (Slack.Id Slack.TeamId) (Slack.Id Slack.ChannelId) (Id ChannelMessageId) IsMuted
    | Local_SetMuteDiscordDm (Discord.Id Discord.UserId) (Discord.Id Discord.PrivateChannelId) IsMuted
    | Local_SetMuteSlackDm (Slack.Id Slack.UserId) (Slack.Id Slack.DmChannelId) IsMuted
    | Local_SetMuteSlackDmThread (Slack.Id Slack.UserId) (Slack.Id Slack.DmChannelId) (Id ChannelMessageId) IsMuted
    | Local_RequestE2ee Viewing_DmId
    | Local_DeclineE2eeRequestAsInitiator Viewing_DmId
    | Local_DeclineE2eeRequest Viewing_DmId
    | Local_SetPublicKey E2eeKey.PublicKey (ToBeFilledInByBackend (SeqDict Viewing_DmId ChannelDataToEncrypt))
    | Local_EncryptOldMessages Viewing_DmId (List ( ThreadRouteWithMessage, SeqSet FileHash, EncryptedData (MessageContent (Id UserId) (Id ChannelId)) ))
    | Local_DisableE2ee Viewing_DmId (ToBeFilledInByBackend ChannelDataToDecrypt)
    | Local_DecryptOldMessages Viewing_DmId Time.Posix (List ( ThreadRouteWithMessage, MessageContent (Id UserId) (Id ChannelId) ))
    | Local_SetE2eeRisksAccepted Bool
    | Local_SetE2eeMlKem Viewing_DmId DmChannel.MlKemExchange
    | Local_AcceptE2ee Viewing_DmId Time.Posix (ToBeFilledInByBackend (SeqDict Viewing_DmId ChannelDataToEncrypt))
    | -- The second ciphertext is the line the recipient's push notification shows. The
      -- server can't write one for a message it can't read, so the sender encrypts it too.
      Local_SendEncryptedMessage Time.Posix Viewing_DmId (SeqSet FileHash) (EncryptedData (MessageContent (Id UserId) (Id ChannelId))) (EncryptedData String) Message.ThreadRouteWithRepliedTo
    | Local_SendEncryptedEditMessage Time.Posix Viewing_DmId ThreadRouteWithMessage (SeqSet FileHash) (EncryptedData (MessageContent (Id UserId) (Id ChannelId)))


{-| The ciphertext of every message in one conversation, handed to the client that is
turning encryption off so it can put the plain text back.
-}
type alias ChannelDataToDecrypt =
    { channel : SeqDict (Id ChannelMessageId) (EncryptedData (MessageContent (Id UserId) (Id ChannelId)))
    , threads :
        SeqDict
            (Id ChannelMessageId)
            (NonemptyDict (Id ThreadMessageId) (EncryptedData (MessageContent (Id UserId) (Id ChannelId))))
    }


type alias ChannelDataToEncrypt =
    { channel : SeqDict (Id ChannelMessageId) (MessageContent (Id UserId) (Id ChannelId))
    , threads : SeqDict (Id ChannelMessageId) (SeqDict (Id ThreadMessageId) (MessageContent (Id UserId) (Id ChannelId)))
    }
