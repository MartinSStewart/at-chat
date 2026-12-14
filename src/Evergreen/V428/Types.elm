module Evergreen.V428.Types exposing (..)

import Array
import Browser
import Bytes
import Duration
import Effect.Browser.Dom
import Effect.Browser.Navigation
import Effect.File
import Effect.Http
import Effect.Lamdera
import Effect.Time
import Effect.Websocket
import Evergreen.V428.AiChat
import Evergreen.V428.Audio
import Evergreen.V428.BackendMsgLog
import Evergreen.V428.Call
import Evergreen.V428.ChannelDescription
import Evergreen.V428.ChannelName
import Evergreen.V428.Coord
import Evergreen.V428.CssPixels
import Evergreen.V428.CustomEmoji
import Evergreen.V428.Discord
import Evergreen.V428.DiscordAttachmentId
import Evergreen.V428.DiscordUserData
import Evergreen.V428.DmChannel
import Evergreen.V428.DmChannelId
import Evergreen.V428.Drawing
import Evergreen.V428.Editable
import Evergreen.V428.EmailAddress
import Evergreen.V428.Embed
import Evergreen.V428.Emoji
import Evergreen.V428.Encryption
import Evergreen.V428.FileStatus
import Evergreen.V428.Game
import Evergreen.V428.Go
import Evergreen.V428.GuildName
import Evergreen.V428.Id
import Evergreen.V428.IdArray
import Evergreen.V428.ImageEditor
import Evergreen.V428.ImageViewer
import Evergreen.V428.LinkedAndOtherDiscordUsers
import Evergreen.V428.Local
import Evergreen.V428.LocalState
import Evergreen.V428.Log
import Evergreen.V428.LoginForm
import Evergreen.V428.MembersAndOwner
import Evergreen.V428.Message
import Evergreen.V428.MessageInput
import Evergreen.V428.MessageView
import Evergreen.V428.MuteSettings
import Evergreen.V428.MyUi
import Evergreen.V428.NonemptyDict
import Evergreen.V428.NonemptySet
import Evergreen.V428.OneOrGreater
import Evergreen.V428.OneToOne
import Evergreen.V428.Pages.Admin
import Evergreen.V428.Pagination
import Evergreen.V428.PeerToPeer
import Evergreen.V428.PersonName
import Evergreen.V428.Ports
import Evergreen.V428.Postmark
import Evergreen.V428.Range
import Evergreen.V428.RateLimit
import Evergreen.V428.RecoveryLogin
import Evergreen.V428.RichText
import Evergreen.V428.Route
import Evergreen.V428.Scroll
import Evergreen.V428.SecretId
import Evergreen.V428.SessionIdHash
import Evergreen.V428.SetViewing
import Evergreen.V428.SheepGame
import Evergreen.V428.Slack
import Evergreen.V428.Sticker
import Evergreen.V428.TextEditor
import Evergreen.V428.Thread
import Evergreen.V428.ToBackendLog
import Evergreen.V428.Touch
import Evergreen.V428.TwoFactorAuthentication
import Evergreen.V428.Ui.Anim
import Evergreen.V428.User
import Evergreen.V428.UserAgent
import Evergreen.V428.UserColor
import Evergreen.V428.UserSession
import Evergreen.V428.VisibleMessages
import Evergreen.V428.WordSpellingGame
import Evergreen.V428.X25519
import List.Nonempty
import Quantity
import SeqDict
import SeqSet
import String.Nonempty
import Url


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


type ImportChannelError
    = NotAChannelExport


type ImportChannelStatus
    = NotImportingChannel
    | ImportingChannel
    | ImportChannelFailed ImportChannelError
    | ImportedChannel
        { encryptedMessages : Int
        }


type alias EditGuildForm =
    { name : String
    , deleteConfirmation : String
    , showDeleteConfirmation : Bool
    , showLeaveConfirmation : Bool
    , pressedSubmit : Bool
    , importChannel : ImportChannelStatus
    }


type alias NewGuildForm =
    { name : String
    , pressedSubmit : Bool
    }


type E2eeKeysValid
    = E2eeKeys_NotChecked
    | E2eeKeys_Error String
    | E2eeKeys_Valid


type FrontendMsg_
    = UrlClicked Browser.UrlRequest
    | UrlChanged Url.Url
    | GotTime Effect.Time.Posix
    | GotWindowSize Int Int
    | LoginFormMsg Evergreen.V428.LoginForm.Msg
    | RecoveryLoginMsg Evergreen.V428.RecoveryLogin.Msg
    | PressedShowLogin
    | PressedHomePagePreview Int
    | AdminPageMsg Evergreen.V428.Pages.Admin.Msg
    | PressedLogOut Evergreen.V428.SessionIdHash.SessionIdHash
    | ElmUiMsg Evergreen.V428.Ui.Anim.Msg
    | ScrolledToLogSection
    | PressedLink Evergreen.V428.Route.Route
    | SelectedFilesToAttach ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.ThreadRoute ) Effect.File.File (List Effect.File.File)
    | SelectedPeerToPeerFileToShareAgain Evergreen.V428.Id.GuildOrDmId Evergreen.V428.FileStatus.PeerToPeerFile Effect.File.File
    | SentPeerToPeerFile Evergreen.V428.FileStatus.PeerToPeerId (Result Effect.Http.Error ())
    | NewChannelFormChanged (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) NewChannelForm
    | PressedSubmitNewChannel (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) NewChannelForm
    | EditChannelFormChanged (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId) EditChannelForm
    | PressedResetEditChannelChanges (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId)
    | PressedSubmitEditChannelChanges (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId) EditChannelForm
    | PressedDeleteChannel (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId)
    | EditGuildFormChanged (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) EditGuildForm
    | PressedResetEditGuildChanges (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId)
    | PressedSubmitEditGuildChanges (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) EditGuildForm
    | PressedDeleteGuild (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId)
    | PressedImportChannel (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId)
    | SelectedImportChannelFile (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) Effect.File.File
    | GotImportChannelFile
        (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId)
        { fileName : String
        , json : String
        }
    | PressedLeaveGuild (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId)
    | PressedCreateInviteLink (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId)
    | PressedDeleteInviteLink (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.SecretId.SecretId Evergreen.V428.Id.InviteLinkId)
    | PressedBanMember (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    | PressedToggleInviteLinkQrCode (Evergreen.V428.SecretId.SecretId Evergreen.V428.Id.InviteLinkId)
    | FrontendNoOp
    | PressedCopyText String
    | PressedCopyImage String
    | NewGuildFormChanged NewGuildForm
    | PressedSubmitNewGuild NewGuildForm
    | DebouncedTyping
    | GotPingUserPosition Effect.Browser.Dom.HtmlId (Result Effect.Browser.Dom.Error Evergreen.V428.MessageInput.MentionUserDropdown)
    | SetFocus
    | RemoveFocus
    | KeyDown
        { ctrlKey : Bool
        , metaKey : Bool
        , shiftKey : Bool
        , key : String
        }
    | MessageMenu_PressedShowReactionEmojiSelector Evergreen.V428.Id.AnyGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage (Evergreen.V428.Coord.Coord Evergreen.V428.CssPixels.CssPixels)
    | MessageMenu_PressedReactionEmoji Evergreen.V428.Emoji.EmojiOrCustomEmoji
    | MessageMenu_PressedEditMessage Evergreen.V428.Id.AnyGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage
    | EmojiSelectorMsg Evergreen.V428.Emoji.Msg
    | MessageMenu_PressedReply Evergreen.V428.Id.ThreadRouteWithMessage
    | MessageMenu_PressedOpenThread (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId)
    | PressedCloseReplyTo ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.ThreadRoute )
    | CheckedNotificationPermission Evergreen.V428.Ports.NotificationPermission
    | TouchStart Duration.Duration (Evergreen.V428.NonemptyDict.NonemptyDict Int Evergreen.V428.Touch.Touch)
    | TouchMoved Duration.Duration (Evergreen.V428.NonemptyDict.NonemptyDict Int Evergreen.V428.Touch.Touch)
    | TouchEnd Duration.Duration
    | TouchCancel Duration.Duration
    | ChannelSidebarAnimated Duration.Duration
    | MessageMenuAnimated Duration.Duration
    | SetScrollToBottom
    | PressedChannelHeaderBackButton
    | PressedShowMembers
    | PressedHideMembers
    | UserScrolled Evergreen.V428.Id.AnyGuildOrDmId Evergreen.V428.Id.ThreadRoute Evergreen.V428.Scroll.ScrollPosition
    | PressedBody
    | MessageMenu_PressedDeleteMessage Evergreen.V428.Id.AnyGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage
    | MessageMenu_PressedMarkAsUnread Evergreen.V428.Id.AnyGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage
    | MessageMenu_PressedAddCustomEmojisAndStickersToUser (SeqSet.SeqSet (Evergreen.V428.Id.Id Evergreen.V428.Id.CustomEmojiId)) (SeqSet.SeqSet (Evergreen.V428.Id.Id Evergreen.V428.Id.StickerId))
    | MessageMenu_PressedOpenDm (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    | MessageMenu_PressedOpenDiscordDm (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId)
    | ScrolledToMessage
    | MessageMenu_PressedClose
    | MessageMenu_PressedContainer
    | PressedCancelMessageEdit ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.ThreadRoute )
    | CheckMessageAltPress Effect.Time.Posix Evergreen.V428.Id.AnyGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage Bool (Maybe String) (Maybe String) (Maybe Int)
    | PressedShowUserOption
    | PressedCloseOverlay
    | PressedExpandContainer Evergreen.V428.UserSession.UserOptionSection
    | TwoFactorMsg Evergreen.V428.TwoFactorAuthentication.Msg
    | AiChatMsg Evergreen.V428.AiChat.Msg
    | GameMsg Evergreen.V428.Game.Msg
    | CheckedSheepGameSaveDebounce Evergreen.V428.Id.GuildOrDmId (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.SheepGame.Input Int
    | CheckedSheepGameQuestionsDebounce Evergreen.V428.Id.GuildOrDmId Int
    | GoSpectatorMsg Evergreen.V428.Go.SpectatorMsg
    | UserNameEditableMsg (Evergreen.V428.Editable.Msg Evergreen.V428.PersonName.PersonName)
    | ProfilePictureEditorMsg Evergreen.V428.ImageEditor.Msg
    | GuildIconEditorMsg (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) Evergreen.V428.ImageEditor.Msg
    | OneFrameAfterDragEnd
    | GotFileToEncrypt ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.ThreadRoute ) (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId) String Bytes.Bytes
    | GotFileHashName ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.ThreadRoute ) (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId) (Maybe Evergreen.V428.FileStatus.FileMetadata) (Result Effect.Http.Error Evergreen.V428.FileStatus.UploadResponse)
    | PressedDeleteAttachedFile ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.ThreadRoute ) (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId)
    | PressedViewAttachedFileInfo ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.ThreadRoute ) (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId)
    | PressedToggleAttachedFileSpoiler
        ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.ThreadRoute )
        { fileId : Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId
        , removeSpoiler : Bool
        }
    | EditMessage_PressedDeleteAttachedFile ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.ThreadRoute ) (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId)
    | EditMessage_PressedViewAttachedFileInfo ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.ThreadRoute ) (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId)
    | EditMessage_PressedToggleAttachedFileSpoiler
        ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.ThreadRoute )
        { fileId : Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId
        , removeSpoiler : Bool
        }
    | EditMessage_SelectedFilesToAttach ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.ThreadRoute ) Effect.File.File (List Effect.File.File)
    | EditMessage_GotFileHashName ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.ThreadRoute ) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId) (Result Effect.Http.Error Evergreen.V428.FileStatus.UploadResponse)
    | FileUploadProgress ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.ThreadRoute ) (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId) Effect.Http.Progress
    | MessageViewMsg Evergreen.V428.Id.AnyGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage Evergreen.V428.MessageView.MessageViewMsg
    | ImageViewerMsg Evergreen.V428.ImageViewer.Msg
    | GotRegisterPushSubscription Evergreen.V428.Ports.RegisterPushSubscription
    | SelectedNotificationMode Evergreen.V428.UserSession.NotificationMode
    | SelectedEmailNotifications Evergreen.V428.User.EmailNotifications
    | SelectedEmbedVisibility Evergreen.V428.User.EmbedVisibility
    | SelectedDeletedMessageVisibility Evergreen.V428.User.DeletedMessageVisibility
    | PointerDownGuildOrderHandle Evergreen.V428.Id.AnyGuildId Float
    | PointerMovedGuildOrder Float
    | PointerUpGuildOrder
    | PressedDeleteAccount
    | PressedAccountDeletionBanner
    | PressedCloseAccountDeletionBanner
    | PressedGuildNotificationLevel (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) Evergreen.V428.User.NotificationLevel
    | PressedDiscordGuildNotificationLevel (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) Evergreen.V428.User.NotificationLevel
    | PressedSlackWorkspaceNotificationLevel (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) Evergreen.V428.User.NotificationLevel
    | GotStartupData (Result String Evergreen.V428.Ports.StartupData)
    | GotDevicePixelRatio Float
    | PressedCloseImageInfo
    | PressedMemberListBack
    | PressedExportChannel Evergreen.V428.Id.ExportChannelId
    | PressedAddPrivateKeyToAccount
    | PressedCloseNewPrivateKey
    | PressedExpandE2eeSection (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    | PressedE2eeRisksAccepted Bool
    | PressedEnableE2ee (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    | PressedCancelE2eeRequest (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    | PressedDisableE2ee (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    | PressedDeclineE2eeRequest (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    | TypedPrivateKey (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) String
    | PageHasFocusChanged Bool
    | PageFocusSettled
    | GotServiceWorkerMessage String
    | PressedNotification String
    | VisualViewportChanged
        { height : Float
        , top : Float
        }
    | SafeAreaInsetsChanged
        { top : Int
        , bottom : Int
        }
    | TextEditorMsg Evergreen.V428.TextEditor.Msg
    | PressedDiscordAcknowledgment Bool
    | PressedSlackAcknowledgment Bool
    | PressedReloadDiscordUser (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
    | PressedUnlinkDiscordUser (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
    | PressedDiscordGuildMemberLabel
        { currentUserId : Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId
        , otherUserId : Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId
        }
    | TypedDiscordLinkBookmarklet
    | GotVersionNumber (Result () Int)
    | PressedCloseExternalLinkWarning
    | PressedAddDomainToWhitelist Bool
    | TypedDomainWhitelist String
    | PressedSelectNewColor
    | SelectedUserColor Evergreen.V428.UserColor.Selection
    | PressedSubmitUserColor
    | PressedResetUserColor
    | PressedSaveDomainWhitelist
    | PressedResetDomainWhitelist
    | PressedContinueToSite
    | EditMessage_MessageInputMsg Evergreen.V428.Id.AnyGuildOrDmId Evergreen.V428.Id.ThreadRoute Evergreen.V428.MessageInput.Msg
    | MessageInputMsg Evergreen.V428.Id.AnyGuildOrDmId Evergreen.V428.Id.ThreadRoute Evergreen.V428.MessageInput.Msg
    | GotEmojiData (Result Effect.Http.Error Evergreen.V428.Emoji.CachedEmojiData)
    | GotPositionForEmojiSelector_EditMessage (Result Effect.Browser.Dom.Error Effect.Browser.Dom.Element)
    | GotPositionForEmojiSelector_SheepGameInput Evergreen.V428.SheepGame.Input (Result Effect.Browser.Dom.Error Effect.Browser.Dom.Element)
    | EnableToFrontendLogging
    | TextSelectionChanged ( Maybe Effect.Browser.Dom.HtmlId, Maybe ( Evergreen.V428.Range.Range, Evergreen.V428.Range.SelectionDirection ) )
    | DomFocusChanged ( Maybe Effect.Browser.Dom.HtmlId, Maybe ( Evergreen.V428.Range.Range, Evergreen.V428.Range.SelectionDirection ) )
    | PageUpGotViewport (Result Effect.Browser.Dom.Error Effect.Browser.Dom.Viewport)
    | GotVoiceChatSignalFromJs (Result String Evergreen.V428.Call.FromJs)
    | VoiceChatMsg Evergreen.V428.Call.Msg
    | PressedChannelHeaderTab Evergreen.V428.UserSession.ChannelHeaderTab
    | FileDragEnter Duration.Duration
    | FileDragLeave
    | FileDropped (List Effect.File.File)
    | PressedUnregisterServiceWorkers
    | PressedLoadDebugData
    | GotServiceWorkerData String
    | DrawingMsg Evergreen.V428.Drawing.Msg
    | PressedNewMessagesWarning
    | LoadedPopSound (Result Evergreen.V428.Audio.LoadError Evergreen.V428.Audio.Source)
    | PressedShowSearchOverlay
    | TypedSearchOverlay String
    | PressedSearchOverlayArrowKey Int
    | PressedSearchOverlayEnter
    | PressedSearchOverlayResult Evergreen.V428.Route.Route
    | PressedMuteChannel (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId) Evergreen.V428.MuteSettings.IsMuted
    | PressedMuteThread (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.MuteSettings.IsMuted
    | PressedMuteDiscordChannel (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.MuteSettings.IsMuted
    | PressedMuteDiscordThread (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.MuteSettings.IsMuted
    | PressedMarkChannelAsRead Evergreen.V428.Id.AnyGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage
    | PressedMarkAllChannelsAsRead (List ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.ThreadRouteWithMessage ))
    | PressedMuteGuild (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) Evergreen.V428.MuteSettings.IsMuted
    | PressedMuteDiscordGuild (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) Evergreen.V428.MuteSettings.IsMuted
    | PressedMuteSlackWorkspace (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) Evergreen.V428.MuteSettings.IsMuted
    | PressedMuteSlackChannel (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId) Evergreen.V428.MuteSettings.IsMuted
    | PressedMuteSlackThread (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.MuteSettings.IsMuted
    | PressedMuteDiscordDm (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) Evergreen.V428.MuteSettings.IsMuted
    | PressedMuteSlackDm (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.DmChannelId) Evergreen.V428.MuteSettings.IsMuted
    | PressedMuteSlackDmThread (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.DmChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.MuteSettings.IsMuted
    | UnreadOverviewChannelMsg Evergreen.V428.Id.AnyGuildOrDmId (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.MessageView.MessageViewMsg
    | UnreadOverviewThreadMsg Evergreen.V428.Id.AnyGuildOrDmId (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ThreadMessageId) Evergreen.V428.MessageView.MessageViewMsg
    | ValidatedE2eePrivateKey String E2eeKeysValid
    | EncryptionFromJs (Result String (Evergreen.V428.Encryption.FromJs (Evergreen.V428.Message.MessageContent (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId))))
    | TypedSlackCookie String
    | TypedSlackTeamsJson String
    | PressedRemoveSlackTeam (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId)
    | PressedSubmitSlackData
    | PressedUnlinkSlackUser (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId)
    | PressedReloadSlackUser (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId)


type AdminStatusLoginData
    = IsAdminLoginData Evergreen.V428.Pages.Admin.InitAdminData
    | IsAdminButNoData
    | IsNotAdminLoginData


type alias LoginData =
    { session : Evergreen.V428.UserSession.UserSession
    , currentlyViewing : Evergreen.V428.UserSession.Viewing
    , adminData : AdminStatusLoginData
    , twoFactorAuthenticationEnabled : Maybe Effect.Time.Posix
    , guilds : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) Evergreen.V428.LocalState.FrontendGuild
    , dmChannels : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.DmChannel.FrontendDmChannel
    , discordDmChannels : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) Evergreen.V428.DmChannel.DiscordFrontendDmChannel
    , discordGuilds : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) Evergreen.V428.LocalState.DiscordFrontendGuild
    , slackWorkspaces : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) Evergreen.V428.LocalState.SlackFrontendWorkspace
    , slackDmChannels : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.DmChannelId) Evergreen.V428.LocalState.SlackFrontendDmChannel
    , slackUsers : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) Evergreen.V428.UserSession.SlackFrontendUser
    , linkedSlackUsers : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId)
    , slackUsersNeedingAuth : SeqSet.SeqSet (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId)
    , user : Evergreen.V428.User.FrontendCurrentUser
    , otherUsers : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.User.FrontendUser
    , discordUsers : Evergreen.V428.LinkedAndOtherDiscordUsers.LinkedAndOtherDiscordUsers
    , otherSessions : SeqDict.SeqDict Evergreen.V428.SessionIdHash.SessionIdHash Evergreen.V428.UserSession.FrontendUserSession
    , publicVapidKey : String
    , textEditor : Evergreen.V428.TextEditor.LocalState
    , stickers : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.StickerId) Evergreen.V428.Sticker.StickerData
    , customEmojis : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.CustomEmojiId) Evergreen.V428.CustomEmoji.CustomEmojiData
    , voiceChatPeers : SeqDict.SeqDict Evergreen.V428.Call.CallId (Evergreen.V428.NonemptyDict.NonemptyDict ( Evergreen.V428.Id.Id Evergreen.V428.Id.UserId, Effect.Lamdera.ClientId ) Evergreen.V428.Call.RemoteCallData)
    , callRecordings : SeqDict.SeqDict Evergreen.V428.Call.CallId Evergreen.V428.Call.RecordingStatus
    }


type LoadStatus
    = LoadingData
    | LoadSuccess LoginData
    | LoadError


type LoginType
    = LoginWithEmail
    | LoginWithRecoveryPassword


type PublicGoMatch
    = PublicGoMatch_NotLoaded
    | PublicGoMatch_Loading
    | PublicGoMatch_Loaded Evergreen.V428.Go.PublicGoMatchData Evergreen.V428.Go.GameModel
    | PublicGoMatch_Missing


type alias LoadingFrontend =
    { navigationKey : Effect.Browser.Navigation.Key
    , clientId : Maybe Effect.Lamdera.ClientId
    , route : Evergreen.V428.Route.Route
    , windowSize : Evergreen.V428.Coord.Coord Evergreen.V428.CssPixels.CssPixels
    , time : Maybe Effect.Time.Posix
    , loginStatus : LoadStatus
    , loginType : LoginType
    , startupData : Maybe Evergreen.V428.Ports.StartupData
    , publicGoMatch : PublicGoMatch
    , popSound : Result Evergreen.V428.Audio.LoadError Evergreen.V428.Audio.Source
    }


type alias ChannelDataToEncrypt =
    { channel : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.Message.MessageContent (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId))
    , threads : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ThreadMessageId) (Evergreen.V428.Message.MessageContent (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId)))
    }


type alias ChannelDataToDecrypt =
    { channel : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.Encryption.EncryptedData (Evergreen.V428.Message.MessageContent (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId)))
    , threads : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.NonemptyDict.NonemptyDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ThreadMessageId) (Evergreen.V428.Encryption.EncryptedData (Evergreen.V428.Message.MessageContent (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId))))
    }


type LocalChange
    = Local_Invalid
    | Local_Admin Evergreen.V428.Pages.Admin.AdminChange
    | Local_SendMessage Effect.Time.Posix Effect.Time.Zone Evergreen.V428.Id.GuildOrDmId String.Nonempty.NonemptyString Evergreen.V428.Message.ThreadRouteWithRepliedTo (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId) Evergreen.V428.FileStatus.Attachment) (List Evergreen.V428.Emoji.EmojiOrCustomEmoji)
    | Local_Discord_SendMessage Effect.Time.Posix Effect.Time.Zone Evergreen.V428.Id.DiscordGuildOrDmId String.Nonempty.NonemptyString Evergreen.V428.Id.ThreadRouteWithMaybeMessage (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId) Evergreen.V428.FileStatus.Attachment)
    | Local_Slack_SendMessage Effect.Time.Posix Effect.Time.Zone Evergreen.V428.Id.SlackGuildOrDmId Evergreen.V428.Id.ThreadRoute String.Nonempty.NonemptyString (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId) Evergreen.V428.FileStatus.Attachment)
    | Local_Slack_SendEditMessage Effect.Time.Posix Effect.Time.Zone Evergreen.V428.Id.SlackGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage String.Nonempty.NonemptyString
    | Local_Slack_UnlinkUser (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId)
    | Local_Slack_ReloadUser (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId)
    | Local_NewChannel Effect.Time.Posix (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) Evergreen.V428.ChannelName.ChannelName Evergreen.V428.ChannelDescription.ChannelDescription
    | Local_EditChannel (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId) Evergreen.V428.ChannelName.ChannelName Evergreen.V428.ChannelDescription.ChannelDescription
    | Local_DeleteChannel (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId)
    | Local_EditGuildName (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) Evergreen.V428.GuildName.GuildName
    | Local_DeleteGuild (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId)
    | Local_LeaveGuild (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId)
    | Local_NewInviteLink Effect.Time.Posix (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.UserSession.ToBeFilledInByBackend (Evergreen.V428.SecretId.SecretId Evergreen.V428.Id.InviteLinkId))
    | Local_DeleteInviteLink (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.SecretId.SecretId Evergreen.V428.Id.InviteLinkId)
    | Local_BanMember (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    | Local_NewGuild Effect.Time.Posix Evergreen.V428.GuildName.GuildName (Evergreen.V428.UserSession.ToBeFilledInByBackend (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId))
    | Local_MemberTyping Effect.Time.Posix ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.ThreadRoute )
    | Local_AddReactionEmoji Evergreen.V428.Id.AnyGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage Evergreen.V428.Emoji.EmojiOrCustomEmoji
    | Local_RemoveReactionEmoji Evergreen.V428.Id.AnyGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage Evergreen.V428.Emoji.EmojiOrCustomEmoji
    | Local_SendEditMessage Effect.Time.Posix Effect.Time.Zone Evergreen.V428.Id.GuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage String.Nonempty.NonemptyString (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId) Evergreen.V428.FileStatus.Attachment)
    | Local_Discord_SendEditGuildMessage Effect.Time.Posix Effect.Time.Zone (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.Id.ThreadRouteWithMessage String.Nonempty.NonemptyString
    | Local_Discord_SendEditDmMessage Effect.Time.Posix Effect.Time.Zone Evergreen.V428.Id.Viewing_DiscordDmId (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) String.Nonempty.NonemptyString
    | Local_MemberEditTyping Effect.Time.Posix Evergreen.V428.Id.AnyGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage
    | Local_SetLastViewed Evergreen.V428.Id.AnyGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage
    | Local_DeleteMessage Evergreen.V428.Id.AnyGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage
    | Local_CurrentlyViewing
        { markMessagesAsViewed : Bool
        }
        Evergreen.V428.SetViewing.SetViewing
    | Local_SetName Evergreen.V428.PersonName.PersonName
    | Local_LoadChannelMessages Evergreen.V428.Id.GuildOrDmId (Evergreen.V428.VisibleMessages.PageRequest Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.UserSession.ToBeFilledInByBackend Evergreen.V428.DmChannel.LoadedMessages)
    | Local_LoadThreadMessages Evergreen.V428.Id.GuildOrDmId (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.VisibleMessages.PageRequest Evergreen.V428.Id.ThreadMessageId) (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ThreadMessageId) (Evergreen.V428.Message.Message Evergreen.V428.Id.ThreadMessageId (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId))))
    | Local_Slack_LoadChannelMessages Evergreen.V428.Id.SlackGuildOrDmId (Evergreen.V428.VisibleMessages.PageRequest Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.Message.Message Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId))))
    | Local_Slack_LoadThreadMessages Evergreen.V428.Id.SlackGuildOrDmId (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.VisibleMessages.PageRequest Evergreen.V428.Id.ThreadMessageId) (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ThreadMessageId) (Evergreen.V428.Message.Message Evergreen.V428.Id.ThreadMessageId (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId))))
    | Local_Discord_LoadChannelMessages Evergreen.V428.Id.DiscordGuildOrDmId (Evergreen.V428.VisibleMessages.PageRequest Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.Message.Message Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId))))
    | Local_Discord_LoadThreadMessages Evergreen.V428.Id.DiscordGuildOrDmId (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.VisibleMessages.PageRequest Evergreen.V428.Id.ThreadMessageId) (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ThreadMessageId) (Evergreen.V428.Message.Message Evergreen.V428.Id.ThreadMessageId (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId))))
    | Local_SetGuildNotificationLevel (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) Evergreen.V428.User.NotificationLevel
    | Local_SetDiscordGuildNotificationLevel (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) Evergreen.V428.User.NotificationLevel
    | Local_SetSlackWorkspaceNotificationLevel (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) Evergreen.V428.User.NotificationLevel
    | Local_SetNotificationMode Evergreen.V428.UserSession.NotificationMode
    | Local_ExpandUserOptionSection
        Evergreen.V428.UserSession.UserOptionSection
        { collapseOthers : Bool
        }
    | Local_CollapseUserOptionSection Evergreen.V428.UserSession.UserOptionSection
    | Local_SetSheepGameQuestions (Evergreen.V428.IdArray.IdArray Evergreen.V428.Id.QuestionId Evergreen.V428.UserSession.SheepGameQuestion)
    | Local_SetEmailNotifications Evergreen.V428.User.EmailNotifications
    | Local_SetEmbedVisibility Evergreen.V428.User.EmbedVisibility
    | Local_SetDeletedMessageVisibility Evergreen.V428.User.DeletedMessageVisibility
    | Local_ScheduleAccountDeletion Effect.Time.Posix
    | Local_CancelAccountDeletion
    | Local_RegisterPushSubscription Effect.Time.Posix Evergreen.V428.Ports.RegisterPushSubscription
    | Local_TextEditor Evergreen.V428.TextEditor.LocalChange
    | Local_UnlinkDiscordUser (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
    | Local_StartReloadingDiscordUser Effect.Time.Posix (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
    | Local_LinkDiscordAcknowledgementIsChecked Bool
    | Local_LinkSlackAcknowledgementIsChecked Bool
    | Local_SetDomainWhitelist Bool Evergreen.V428.RichText.Domain
    | Local_SetEmojiSkinTone (Maybe Evergreen.V428.Emoji.SkinTone)
    | Local_SetUserColor Evergreen.V428.UserColor.UserColor
    | Local_AddCustomEmojisAndStickersToUser (SeqSet.SeqSet (Evergreen.V428.Id.Id Evergreen.V428.Id.CustomEmojiId)) (SeqSet.SeqSet (Evergreen.V428.Id.Id Evergreen.V428.Id.StickerId))
    | Local_VoiceChatChange Evergreen.V428.Call.LocalChange
    | Local_Game Evergreen.V428.Id.GuildOrDmId Evergreen.V428.Game.LocalChange
    | Local_Drawing Evergreen.V428.Id.AnyGuildOrDmId Evergreen.V428.Drawing.AnchorType Evergreen.V428.Drawing.LocalChange
    | Local_SetMuteChannel (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId) Evergreen.V428.MuteSettings.IsMuted
    | Local_SetMuteThread (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.MuteSettings.IsMuted
    | Local_SetMuteDiscordChannel (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.MuteSettings.IsMuted
    | Local_SetMuteDiscordThread (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.MuteSettings.IsMuted
    | Local_SetMuteGuild (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) Evergreen.V428.MuteSettings.IsMuted
    | Local_SetMuteDiscordGuild (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) Evergreen.V428.MuteSettings.IsMuted
    | Local_SetMuteSlackWorkspace (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) Evergreen.V428.MuteSettings.IsMuted
    | Local_SetMuteSlackChannel (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId) Evergreen.V428.MuteSettings.IsMuted
    | Local_SetMuteSlackThread (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.MuteSettings.IsMuted
    | Local_SetMuteDiscordDm (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) Evergreen.V428.MuteSettings.IsMuted
    | Local_SetMuteSlackDm (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.DmChannelId) Evergreen.V428.MuteSettings.IsMuted
    | Local_SetMuteSlackDmThread (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.DmChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.MuteSettings.IsMuted
    | Local_RequestE2ee Evergreen.V428.Id.Viewing_DmId
    | Local_DeclineE2eeRequestAsInitiator Evergreen.V428.Id.Viewing_DmId
    | Local_DeclineE2eeRequest Evergreen.V428.Id.Viewing_DmId
    | Local_SetPublicKey Evergreen.V428.X25519.PublicKey (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict Evergreen.V428.Id.Viewing_DmId ChannelDataToEncrypt))
    | Local_EncryptOldMessages Evergreen.V428.Id.Viewing_DmId (List ( Evergreen.V428.Id.ThreadRouteWithMessage, SeqSet.SeqSet Evergreen.V428.FileStatus.FileHash, Evergreen.V428.Encryption.EncryptedData (Evergreen.V428.Message.MessageContent (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId)) ))
    | Local_DisableE2ee Evergreen.V428.Id.Viewing_DmId (Evergreen.V428.UserSession.ToBeFilledInByBackend ChannelDataToDecrypt)
    | Local_DecryptOldMessages Evergreen.V428.Id.Viewing_DmId Effect.Time.Posix (List ( Evergreen.V428.Id.ThreadRouteWithMessage, Evergreen.V428.Message.MessageContent (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId) ))
    | Local_SetE2eeRisksAccepted Bool
    | Local_SetGuildOrder (List Evergreen.V428.Id.AnyGuildId)
    | Local_AcceptE2ee Evergreen.V428.Id.Viewing_DmId Effect.Time.Posix (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict Evergreen.V428.Id.Viewing_DmId ChannelDataToEncrypt))
    | Local_SendEncryptedMessage Effect.Time.Posix Evergreen.V428.Id.Viewing_DmId (SeqSet.SeqSet Evergreen.V428.FileStatus.FileHash) (Evergreen.V428.Encryption.EncryptedData (Evergreen.V428.Message.MessageContent (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId))) (Evergreen.V428.Encryption.EncryptedData String) Evergreen.V428.Message.ThreadRouteWithRepliedTo
    | Local_SendEncryptedEditMessage Effect.Time.Posix Evergreen.V428.Id.Viewing_DmId Evergreen.V428.Id.ThreadRouteWithMessage (SeqSet.SeqSet Evergreen.V428.FileStatus.FileHash) (Evergreen.V428.Encryption.EncryptedData (Evergreen.V428.Message.MessageContent (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId)))


type RepliedToData
    = NoReplyData
    | RepliedToMessage (Evergreen.V428.Message.Message Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId))
    | RepliedToThreadMessage (Evergreen.V428.Message.Message Evergreen.V428.Id.ThreadMessageId (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId))
    | RepliedToGame Evergreen.V428.Game.LoadedMatch


type ServerChange
    = Server_SendMessage
        { senderId : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
        , sender : Evergreen.V428.User.FrontendUser
        , sentAt : Effect.Time.Posix
        , guildOrDmId : Evergreen.V428.Id.GuildOrDmId
        , content : List.Nonempty.Nonempty (Evergreen.V428.RichText.RichText (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId))
        , threadRoute : Evergreen.V428.Message.ThreadRouteWithRepliedTo
        , attachedFiles : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId) Evergreen.V428.FileStatus.Attachment
        , stickers : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.StickerId) Evergreen.V428.Sticker.StickerData
        , repliedToData : RepliedToData
        }
    | Server_Slack_SendMessage Effect.Time.Posix Evergreen.V428.Id.SlackGuildOrDmId Evergreen.V428.Id.ThreadRoute (List.Nonempty.Nonempty (Evergreen.V428.RichText.RichText (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId))) (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId) Evergreen.V428.FileStatus.Attachment) (Maybe (Evergreen.V428.Message.Message Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId)))
    | Server_Slack_EditMessage Effect.Time.Posix (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) Evergreen.V428.Id.SlackGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage (List.Nonempty.Nonempty (Evergreen.V428.RichText.RichText (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId)))
    | Server_Slack_DeleteMessage Evergreen.V428.Id.SlackGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage
    | Server_Slack_UnlinkUser (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId)
    | Server_Slack_UserLoaded (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) Evergreen.V428.UserSession.SlackFrontendUser
    | Server_Slack_WorkspaceRenamed (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) String
    | Server_Slack_ChannelRenamed (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId) Evergreen.V428.ChannelName.ChannelName
    | Server_Slack_NeedsAuthAgain (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId)
    | Server_Slack_GotMessageEmbed Evergreen.V428.Id.SlackGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage ( Url.Url, Result () Evergreen.V428.Embed.EmbedData )
    | Server_Slack_LinkedUserLoaded
        (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId)
        (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId)
        { workspaces : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) Evergreen.V428.LocalState.SlackFrontendWorkspace
        , dmChannels : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.DmChannelId) Evergreen.V428.LocalState.SlackFrontendDmChannel
        , users : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) Evergreen.V428.UserSession.SlackFrontendUser
        , customEmojis : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.CustomEmojiId) Evergreen.V428.CustomEmoji.CustomEmojiData
        , markNewDmsAsViewed : Bool
        }
    | Server_Slack_CustomEmojisLoaded (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.CustomEmojiId) Evergreen.V428.CustomEmoji.CustomEmojiData)
    | Server_Slack_CustomEmojiAdded (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) (Evergreen.V428.Id.Id Evergreen.V428.Id.CustomEmojiId) Evergreen.V428.CustomEmoji.CustomEmojiData
    | Server_Slack_AddReactionEmoji (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) Evergreen.V428.Id.SlackGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage Evergreen.V428.Emoji.EmojiOrCustomEmoji
    | Server_Slack_RemoveReactionEmoji (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) Evergreen.V428.Id.SlackGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage Evergreen.V428.Emoji.EmojiOrCustomEmoji
    | Server_Discord_SendMessage Effect.Time.Posix Evergreen.V428.Id.DiscordGuildOrDmId Evergreen.V428.UserSession.DiscordFrontendUser (List.Nonempty.Nonempty (Evergreen.V428.RichText.RichText (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId))) Evergreen.V428.Id.ThreadRouteWithMaybeMessage (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId) Evergreen.V428.FileStatus.Attachment) (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.StickerId) Evergreen.V428.Sticker.StickerData)
    | Server_NewChannel Effect.Time.Posix (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) Evergreen.V428.ChannelName.ChannelName Evergreen.V428.ChannelDescription.ChannelDescription
    | Server_ImportedChannel (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId) Evergreen.V428.LocalState.FrontendChannel
    | Server_EditChannel (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId) Evergreen.V428.ChannelName.ChannelName Evergreen.V428.ChannelDescription.ChannelDescription
    | Server_DeleteChannel (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId)
    | Server_EditGuildName (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) Evergreen.V428.GuildName.GuildName
    | Server_DeleteGuild (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId)
    | Server_NewInviteLink Effect.Time.Posix (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.SecretId.SecretId Evergreen.V428.Id.InviteLinkId)
    | Server_DeleteInviteLink (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.SecretId.SecretId Evergreen.V428.Id.InviteLinkId)
    | Server_MemberJoined Effect.Time.Posix (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) Evergreen.V428.User.FrontendUser
    | Server_MemberLeft (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId)
    | Server_YouJoinedGuildByInvite
        (Result
            Evergreen.V428.LocalState.JoinGuildError
            { guildId : Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId
            , guild : Evergreen.V428.LocalState.FrontendGuild
            , owner : Evergreen.V428.User.FrontendUser
            , members : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.User.FrontendUser
            }
        )
    | Server_MemberTyping Effect.Time.Posix (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.Id.GuildOrDmId Evergreen.V428.Id.ThreadRoute
    | Server_DiscordGuildMemberTyping Effect.Time.Posix (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.Id.ThreadRoute
    | Server_DiscordDmMemberTyping Effect.Time.Posix (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId)
    | Server_AddReactionEmoji (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.Id.GuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage Evergreen.V428.Emoji.EmojiOrCustomEmoji
    | Server_CallRecordingStarted Evergreen.V428.Id.GuildOrDmId (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Effect.Time.Posix (Evergreen.V428.NonemptySet.NonemptySet (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId))
    | Server_CallRecordingUploadProgress Evergreen.V428.Id.GuildOrDmId (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.Message.CallRecordingFile (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId))
    | Server_CallRecordingUploadFinished Evergreen.V428.Id.GuildOrDmId (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    | Server_CallRecordingZipBuilt Evergreen.V428.Id.GuildOrDmId (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.Message.CallRecordingZip
    | Server_RemoveReactionEmoji (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.Id.GuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage Evergreen.V428.Emoji.EmojiOrCustomEmoji
    | Server_DiscordAddReactionGuildEmoji (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.Id.ThreadRouteWithMessage Evergreen.V428.Emoji.EmojiOrCustomEmoji
    | Server_DiscordAddReactionDmEmoji (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.Emoji.EmojiOrCustomEmoji
    | Server_DiscordRemoveReactionGuildEmoji (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.Id.ThreadRouteWithMessage Evergreen.V428.Emoji.EmojiOrCustomEmoji
    | Server_DiscordRemoveReactionDmEmoji (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.Emoji.EmojiOrCustomEmoji
    | Server_SendEditMessage Effect.Time.Posix (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.Id.GuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage (List.Nonempty.Nonempty (Evergreen.V428.RichText.RichText (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId))) (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId) Evergreen.V428.FileStatus.Attachment)
    | Server_DiscordSendEditGuildMessage Effect.Time.Posix (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.Id.ThreadRouteWithMessage (List.Nonempty.Nonempty (Evergreen.V428.RichText.RichText (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId))) Evergreen.V428.Message.ChangeAttachments
    | Server_DiscordSendEditDmMessage Effect.Time.Posix Evergreen.V428.Id.Viewing_DiscordDmId (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (List.Nonempty.Nonempty (Evergreen.V428.RichText.RichText (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId))) Evergreen.V428.Message.ChangeAttachments
    | Server_MemberEditTyping Effect.Time.Posix (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.Id.AnyGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage
    | Server_DeleteMessage Evergreen.V428.Id.AnyGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage
    | Server_DiscordDeleteGuildMessage (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.Id.ThreadRouteWithMessage
    | Server_DiscordForumPostDeleted (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId)
    | Server_DiscordDeleteDmMessage (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId)
    | Server_SetName (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.PersonName.PersonName
    | Server_SetUserColor (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.UserColor.UserColor
    | Server_SetUserIcon (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Maybe Evergreen.V428.FileStatus.FileHash)
    | Server_SetGuildIcon (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Maybe Evergreen.V428.FileStatus.FileHash)
    | Server_PushNotificationsReset String
    | Server_SetGuildNotificationLevel (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) Evergreen.V428.User.NotificationLevel
    | Server_SetDiscordGuildNotificationLevel (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) Evergreen.V428.User.NotificationLevel
    | Server_SetSlackWorkspaceNotificationLevel (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) Evergreen.V428.User.NotificationLevel
    | Server_PushNotificationFailed Evergreen.V428.Ports.SubscribeData Effect.Http.Error
    | Server_NewSession Evergreen.V428.SessionIdHash.SessionIdHash Evergreen.V428.UserSession.FrontendUserSession
    | Server_LoggedOut Evergreen.V428.SessionIdHash.SessionIdHash
    | Server_CurrentlyViewing Evergreen.V428.SessionIdHash.SessionIdHash Effect.Lamdera.ClientId Evergreen.V428.UserSession.Viewing
    | Server_ClientDisconnected Evergreen.V428.SessionIdHash.SessionIdHash Effect.Lamdera.ClientId Effect.Time.Posix
    | Server_TextEditor Evergreen.V428.TextEditor.ServerChange
    | Server_LinkDiscordUser (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) Evergreen.V428.LinkedAndOtherDiscordUsers.DiscordFrontendCurrentUser
    | Server_UnlinkDiscordUser (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
    | Server_DiscordChannelCreated (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Bool Evergreen.V428.ChannelName.ChannelName (Evergreen.V428.Discord.OptionalData (Maybe String)) (List Evergreen.V428.Discord.Overwrite) Int (Maybe (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId))
    | Server_DiscordDmChannelCreated
        (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId)
        (Evergreen.V428.NonemptyDict.NonemptyDict
            (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
            { messagesSent : Int
            }
        )
    | Server_DiscordDmChannelRecipientRemoved (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
    | Server_DiscordNeedsAuthAgain (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
    | Server_DiscordUserLoadingDataIsDone
        (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
        (Result
            Effect.Time.Posix
            { discordGuilds : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) Evergreen.V428.LocalState.DiscordFrontendGuild
            , discordDms : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) Evergreen.V428.DmChannel.DiscordFrontendDmChannel
            , discordUsers : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) Evergreen.V428.UserSession.DiscordFrontendUser
            , markEverythingAsViewed : Bool
            }
        )
    | Server_StartReloadingDiscordUser Effect.Time.Posix (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
    | Server_LoadingDiscordChannelChanged (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Maybe (Evergreen.V428.LocalState.LoadingDiscordChannel Int))
    | Server_LoadAdminData Evergreen.V428.Pages.Admin.InitAdminData
    | Server_NewLog Effect.Time.Posix Evergreen.V428.Log.Log
    | Server_BackupGenerated Evergreen.V428.LocalState.LastBackup
    | Server_GotGuildMessageEmbed (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId) Evergreen.V428.Id.ThreadRouteWithMessage ( Url.Url, Result () Evergreen.V428.Embed.EmbedData )
    | Server_GotDmMessageEmbed (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.Id.ThreadRouteWithMessage ( Url.Url, Result () Evergreen.V428.Embed.EmbedData )
    | Server_GotDiscordGuildMessageEmbed (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.Id.ThreadRouteWithMessage ( Url.Url, Result () Evergreen.V428.Embed.EmbedData )
    | Server_GotDiscordDmMessageEmbed (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) ( Url.Url, Result () Evergreen.V428.Embed.EmbedData )
    | Server_DiscordGuildJoinedOrCreated (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) Evergreen.V428.LocalState.DiscordFrontendGuild
    | Server_DiscordGuildLeftOrDeleted (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId)
    | Server_DiscordUpdateChannel (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) (Evergreen.V428.Discord.OptionalData (Maybe String)) (Evergreen.V428.Discord.OptionalData (Maybe String)) (List Evergreen.V428.Discord.Overwrite) Int (Maybe (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId))
    | Server_DiscordChannelDeleted (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId)
    | Server_DiscordUpdateCategory (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.LocalState.DiscordCategory
    | Server_DiscordCategoryDeleted (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId)
    | Server_DiscordUpdateGuild (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) Evergreen.V428.GuildName.GuildName (Maybe Evergreen.V428.FileStatus.FileHash) (SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.RoleId) Evergreen.V428.LocalState.DiscordRole)
    | Server_DiscordUpdateRole (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.RoleId) Evergreen.V428.LocalState.DiscordRole
    | Server_DiscordUpdateGuildCustomEmojis (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (SeqSet.SeqSet (Evergreen.V428.Id.Id Evergreen.V428.Id.CustomEmojiId))
    | Server_UpdateDiscordMembers
        (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId)
        (Evergreen.V428.MembersAndOwner.MembersAndOwner
            (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
            { joinedAt : Maybe Effect.Time.Posix
            , roles : SeqSet.SeqSet (Evergreen.V428.Discord.Id Evergreen.V428.Discord.RoleId)
            }
        )
    | Server_DiscordGuildMemberJoined Effect.Time.Posix (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) Evergreen.V428.PersonName.PersonName Evergreen.V428.UserColor.UserColor
    | Server_LinkedDiscordUserStickersLoaded (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.StickerId) Evergreen.V428.Sticker.StickerData)
    | Server_LinkedDiscordUserCustomEmojisLoaded (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.CustomEmojiId) Evergreen.V428.CustomEmoji.CustomEmojiData)
    | Server_VoiceChatChange Evergreen.V428.Call.ServerChange
    | Server_Game (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.Id.GuildOrDmId Evergreen.V428.Game.LocalChange
    | Server_Drawing (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.Id.AnyGuildOrDmId Evergreen.V428.Drawing.AnchorType Evergreen.V428.Drawing.LocalChange
    | Server_SetMuteChannel (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId) Evergreen.V428.MuteSettings.IsMuted
    | Server_SetMuteThread (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.MuteSettings.IsMuted
    | Server_SetMuteDiscordChannel (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.MuteSettings.IsMuted
    | Server_SetMuteDiscordThread (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.MuteSettings.IsMuted
    | Server_SetMuteGuild (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) Evergreen.V428.MuteSettings.IsMuted
    | Server_SetGuildOrder (List Evergreen.V428.Id.AnyGuildId)
    | Server_SetMuteDiscordGuild (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) Evergreen.V428.MuteSettings.IsMuted
    | Server_SetMuteSlackWorkspace (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) Evergreen.V428.MuteSettings.IsMuted
    | Server_SetMuteSlackChannel (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId) Evergreen.V428.MuteSettings.IsMuted
    | Server_SetMuteSlackThread (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.MuteSettings.IsMuted
    | Server_SetMuteDiscordDm (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) Evergreen.V428.MuteSettings.IsMuted
    | Server_SetMuteSlackDm (Evergreen.V428.Slack.Id Evergreen.V428.Slack.DmChannelId) Evergreen.V428.MuteSettings.IsMuted
    | Server_SetMuteSlackDmThread (Evergreen.V428.Slack.Id Evergreen.V428.Slack.DmChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.MuteSettings.IsMuted
    | Server_DiscordAvatarsLoaded (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) Evergreen.V428.UserSession.DiscordFrontendUser
    | Server_E2eeRequested Evergreen.V428.Id.Viewing_DmId ( Evergreen.V428.Id.Id Evergreen.V428.Id.UserId, Evergreen.V428.SessionIdHash.SessionIdHash )
    | Server_E2eeRequestCancelled Evergreen.V428.Id.Viewing_DmId
    | Server_E2eeRequestDeclined Evergreen.V428.Id.Viewing_DmId (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    | Server_E2eeAccepted Evergreen.V428.Id.Viewing_DmId Effect.Time.Posix
    | Server_SetPublicKey (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.X25519.PublicKey
    | Server_SendEncryptedMessage
        { senderId : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
        , sender : Evergreen.V428.User.FrontendUser
        , sentAt : Effect.Time.Posix
        , id : Evergreen.V428.Id.Viewing_DmId
        , content : Evergreen.V428.Encryption.EncryptedData (Evergreen.V428.Message.MessageContent (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId))
        , threadRoute : Evergreen.V428.Message.ThreadRouteWithRepliedTo
        , fileHashes : SeqSet.SeqSet Evergreen.V428.FileStatus.FileHash
        , repliedToData : RepliedToData
        }
    | Server_SendEncryptedEditMessage Effect.Time.Posix (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.Id.Viewing_DmId Evergreen.V428.Id.ThreadRouteWithMessage (SeqSet.SeqSet Evergreen.V428.FileStatus.FileHash) (Evergreen.V428.Encryption.EncryptedData (Evergreen.V428.Message.MessageContent (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId)))
    | Server_DisableE2ee Effect.Time.Posix (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.Id.Viewing_DmId


type LocalMsg
    = LocalChange (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) LocalChange
    | ServerChange ServerChange


type alias EditMessage =
    { messageIndex : Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId
    , text : String
    , attachedFiles : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId) Evergreen.V428.FileStatus.FileStatus
    }


type MessageHoverMobileMode
    = MessageMenuClosing (Quantity.Quantity Float Evergreen.V428.CssPixels.CssPixels) (Maybe EditMessage)
    | MessageMenuOpening
        { offset : Quantity.Quantity Float Evergreen.V428.CssPixels.CssPixels
        , targetOffset : Quantity.Quantity Float Evergreen.V428.CssPixels.CssPixels
        }
    | MessageMenuDragging
        { offset : Quantity.Quantity Float Evergreen.V428.CssPixels.CssPixels
        , previousOffset : Quantity.Quantity Float Evergreen.V428.CssPixels.CssPixels
        , time : Effect.Time.Posix
        }
    | MessageMenuFixed (Quantity.Quantity Float Evergreen.V428.CssPixels.CssPixels)


type alias MessageMenuExtraOptions =
    { position : Evergreen.V428.Coord.Coord Evergreen.V428.CssPixels.CssPixels
    , guildOrDmId : Evergreen.V428.Id.AnyGuildOrDmId
    , isThreadStarter : Bool
    , threadRoute : Evergreen.V428.Id.ThreadRouteWithMessage
    , mobileMode : MessageHoverMobileMode
    , imageUrl : Maybe String
    , linkUrl : Maybe String
    }


type MessageHover
    = NoMessageHover
    | MessageHover Evergreen.V428.Id.AnyGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage
    | MessageMenu MessageMenuExtraOptions
    | ReactionPopup Evergreen.V428.Id.AnyGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage Int


type EmojiSelector
    = EmojiSelectorHidden
    | EmojiSelectorForReaction Evergreen.V428.Id.AnyGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage
    | EmojiSelectorForMessage (Maybe Evergreen.V428.Range.Range)
    | EmojiSelectorForEditMessage (Evergreen.V428.Coord.Coord Evergreen.V428.CssPixels.CssPixels) (Maybe Evergreen.V428.Range.Range)
    | EmojiSelectorForSheepGameInput Evergreen.V428.SheepGame.Input (Evergreen.V428.Coord.Coord Evergreen.V428.CssPixels.CssPixels) (Maybe Evergreen.V428.Range.Range)
    | EmojiSelectorForSheepGameReaction Evergreen.V428.Id.GuildOrDmId (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.SheepGame.ReactionTarget
    | EmojiSelectorForWordSpellingGameReaction Evergreen.V428.Id.GuildOrDmId (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.WordSpellingGame.ReactionTarget


type alias RevealedSpoilers =
    { messages : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.NonemptySet.NonemptySet Int)
    , threadMessages : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ThreadMessageId) (Evergreen.V428.NonemptySet.NonemptySet Int))
    }


type LinkSlackWorkspaceError
    = SlackWorkspaceHttpError Evergreen.V428.Slack.HttpError
    | SlackLinkLimitReached


type LinkSlackResult
    = SlackLinkingDisabled
    | LoadedSlackWorkspaces (List.Nonempty.Nonempty (Result LinkSlackWorkspaceError String))


type alias GuildOrderDrag =
    { guildId : Evergreen.V428.Id.AnyGuildId
    , startIndex : Int
    , startY : Float
    , currentY : Float
    }


type alias UserOptionsModel =
    { name : Evergreen.V428.Editable.Model
    , domainWhitelistInput : String
    , debugData :
        Maybe
            { data : String
            , loadedAt : Effect.Time.Posix
            }
    , color : Maybe Evergreen.V428.UserColor.Selection
    , e2eeKeysValid : E2eeKeysValid
    , privateKeyText : String
    , slackCookie : String
    , slackTeamsJson : String
    , removedSlackTeams : SeqSet.SeqSet (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId)
    , pressedSubmitSlackData : Bool
    , linkSlackResult : Maybe LinkSlackResult
    , guildOrderDrag : Maybe GuildOrderDrag
    }


type FileDrag
    = NoFileDrag (Maybe Effect.Time.Posix)
    | FileDragging Effect.Time.Posix Evergreen.V428.OneOrGreater.OneOrGreater


type alias PendingEncryptedMessage =
    { otherUserId : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
    , threadRoute : Evergreen.V428.Message.ThreadRouteWithRepliedTo
    , contentAndEmbeds : Evergreen.V428.Message.MessageContent (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId)
    , draft : String.Nonempty.NonemptyString
    , replyTo : Maybe (Evergreen.V428.Message.RepliedTo Evergreen.V428.Id.ChannelMessageId)
    , filesToUpload : Maybe (Evergreen.V428.NonemptyDict.NonemptyDict (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId) Evergreen.V428.FileStatus.FileStatus)
    }


type alias PendingDecryptedMessage =
    { hash : Evergreen.V428.Encryption.BytesHash
    , id : Evergreen.V428.Id.Viewing_DmId
    , senderId : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
    , threadRoute : Evergreen.V428.Message.ThreadRouteWithRepliedTo
    }


type alias PendingDecryptedManyMessages =
    { messageHashes : List Evergreen.V428.Encryption.BytesHash
    , shiftScrollFrom : Maybe Effect.Browser.Dom.HtmlId
    }


type alias PendingDecryptedOldMessages =
    { id : Evergreen.V428.Id.Viewing_DmId
    , messages : List Evergreen.V428.Id.ThreadRouteWithMessage
    }


type alias PendingEncryptedManyMessages =
    { id : Evergreen.V428.Id.Viewing_DmId
    , messages : List ( Evergreen.V428.Id.ThreadRouteWithMessage, Evergreen.V428.Message.MessageContent (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId) )
    }


type alias PendingEncryptedEdit =
    { id : Evergreen.V428.Id.Viewing_DmId
    , threadRoute : Evergreen.V428.Id.ThreadRouteWithMessage
    , contentAndEmbeds : Evergreen.V428.Message.MessageContent (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId)
    }


type alias PendingEncryptedFile =
    { guildOrDmId : ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.ThreadRoute )
    , fileId : Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId
    }


type alias EncryptionRequests =
    { pendingEncryptedMessages : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Encryption.EncryptManyRequestId) PendingEncryptedMessage
    , nextEncryptionRequestId : Evergreen.V428.Id.Id Evergreen.V428.Encryption.EncryptRequestId
    , pendingDecryptedMessages : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Encryption.DecryptRequestId) PendingDecryptedMessage
    , nextDecryptionRequestId : Evergreen.V428.Id.Id Evergreen.V428.Encryption.DecryptRequestId
    , pendingDecryptedManyMessages : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Encryption.DecryptManyRequestId) PendingDecryptedManyMessages
    , pendingDecryptedOldMessages : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Encryption.DecryptManyRequestId) PendingDecryptedOldMessages
    , nextDecryptManyRequestId : Evergreen.V428.Id.Id Evergreen.V428.Encryption.DecryptManyRequestId
    , pendingEncryptedManyMessages : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Encryption.EncryptManyRequestId) PendingEncryptedManyMessages
    , nextEncryptManyRequestId : Evergreen.V428.Id.Id Evergreen.V428.Encryption.EncryptManyRequestId
    , pendingEncryptedEdits : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Encryption.EncryptRequestId) PendingEncryptedEdit
    , pendingEncryptedFiles : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Encryption.EncryptFileRequestId) PendingEncryptedFile
    , nextEncryptFileRequestId : Evergreen.V428.Id.Id Evergreen.V428.Encryption.EncryptFileRequestId
    }


type alias LoggedIn2 =
    { localState : Evergreen.V428.Local.Local LocalMsg Evergreen.V428.LocalState.LocalState
    , admin : Evergreen.V428.Pages.Admin.Model
    , drafts : SeqDict.SeqDict ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.ThreadRoute ) String.Nonempty.NonemptyString
    , newChannelForm : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) NewChannelForm
    , editChannelForm : SeqDict.SeqDict ( Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId, Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId ) EditChannelForm
    , editGuildForm : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) EditGuildForm
    , newGuildForm : Maybe NewGuildForm
    , typingDebouncer : Bool
    , textInputFocus : Maybe Evergreen.V428.MessageInput.TextInputFocus
    , previousTextInputFocus : Maybe Evergreen.V428.MessageInput.TextInputFocus
    , messageHover : MessageHover
    , showEmojiSelector : EmojiSelector
    , editMessage : SeqDict.SeqDict ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.ThreadRoute ) EditMessage
    , replyTo : SeqDict.SeqDict ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.ThreadRoute ) (Evergreen.V428.Message.RepliedTo Evergreen.V428.Id.ChannelMessageId)
    , revealedSpoilers : SeqDict.SeqDict Evergreen.V428.Id.AnyGuildOrDmId RevealedSpoilers
    , sidebarMode : Evergreen.V428.Route.ChannelSidebarMode
    , userOptions : Maybe UserOptionsModel
    , twoFactor : Evergreen.V428.TwoFactorAuthentication.TwoFactorState
    , filesToUpload : SeqDict.SeqDict ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.ThreadRoute ) (Evergreen.V428.NonemptyDict.NonemptyDict (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId) Evergreen.V428.FileStatus.FileStatus)
    , showFileToUploadInfo : Maybe Evergreen.V428.FileStatus.FileDataWithImage
    , isReloading : Bool
    , channelScrollPosition : Evergreen.V428.Scroll.ScrollPosition
    , textEditor : Evergreen.V428.TextEditor.Model
    , profilePictureEditor : Evergreen.V428.ImageEditor.Model
    , guildIconEditor : Maybe ( Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId, Evergreen.V428.ImageEditor.Model )
    , externalLinkWarning : Maybe Url.Url
    , emojiSelector : Evergreen.V428.Emoji.Model
    , voiceChat : Evergreen.V428.Call.Model
    , games : SeqDict.SeqDict Evergreen.V428.Id.GuildOrDmId Evergreen.V428.Game.Model
    , fileDragOverCount : FileDrag
    , drawingMode : Evergreen.V428.Drawing.Model
    , newMessagesWhileNotScrolledToBottom : Int
    , showInviteLinkQrCode : Maybe (Evergreen.V428.SecretId.SecretId Evergreen.V428.Id.InviteLinkId)
    , searchOverlayQuery : String
    , searchOverlaySelection : Int
    , showNewPrivateKey : Maybe Evergreen.V428.X25519.PrivateKey
    , e2eeError : Maybe String
    , e2eePrivateKeyText : String
    , e2eeKeysOnThisDevice : SeqSet.SeqSet (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    , encryptionRequests : EncryptionRequests
    , e2eeSectionsExpanded : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Bool
    , typedTextCounter : Int
    , accountDeletionBannerClosed : Bool
    }


type LoginStatus
    = LoggedIn LoggedIn2
    | NotLoggedIn
        { loginForm : Maybe Evergreen.V428.LoginForm.LoginForm
        , recoveryLogin : Evergreen.V428.RecoveryLogin.Model
        , useInviteAfterLoggedIn : Maybe (Evergreen.V428.SecretId.SecretId Evergreen.V428.Id.InviteLinkId)
        , textInputFocus :
            Maybe
                { htmlId : Effect.Browser.Dom.HtmlId
                , selection : Evergreen.V428.Range.Range
                , direction : Evergreen.V428.Range.SelectionDirection
                }
        }


type LoginResult
    = LoginSuccess LoginData
    | LoginTokenInvalid Int
    | NeedsTwoFactorToken
    | NeedsAccountSetup
    | RecoveryPasswordInvalid
    | UserIsDeleted


type LinkDiscordFailure
    = LinkDiscordHttpError Evergreen.V428.Discord.HttpError
    | LinkDiscordLimitReached


type ToFrontend
    = CheckLoginResponse LoginType (Result () LoginData)
    | LoginWithTokenResponse LoginResult
    | GetLoginTokenRateLimited
    | SignupsDisabledResponse
    | LoggedOutSession
    | AdminToFrontend Evergreen.V428.Pages.Admin.ToFrontend
    | LocalChangeResponse Evergreen.V428.Local.ChangeId LocalChange
    | ChangeBroadcast LocalMsg
    | TwoFactorAuthenticationToFrontend Evergreen.V428.TwoFactorAuthentication.ToFrontend
    | AiChatToFrontend Evergreen.V428.AiChat.ToFrontend
    | YouConnected Effect.Lamdera.ClientId
    | ReloadDataResponse (Result () LoginData)
    | PeerToPeerDownloadResponse (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.FileStatus.PeerToPeerId (Maybe String)
    | PeerToPeerSendFileRequest Evergreen.V428.FileStatus.PeerToPeerId String
    | LinkDiscordResponse (Result LinkDiscordFailure ())
    | LinkSlackResponse LinkSlackResult
    | ProfilePictureEditorToFrontend Evergreen.V428.ImageEditor.ToFrontend
    | GetPublicGoMatchResponse (Result () Evergreen.V428.Go.PublicGoMatchResponse)
    | ExportChannelResponse
        { fileName : String
        , json : String
        }
    | ImportChannelResponse
        (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId)
        (Result
            ImportChannelError
            { encryptedMessages : Int
            }
        )


type alias LoadedFrontend =
    { navigationKey : Effect.Browser.Navigation.Key
    , clientId : Effect.Lamdera.ClientId
    , route : Evergreen.V428.Route.Route
    , time : Effect.Time.Posix
    , timezone : Effect.Time.Zone
    , windowSize : Evergreen.V428.Coord.Coord Evergreen.V428.CssPixels.CssPixels
    , visualViewportHeight : Int
    , visualViewportTop : Int
    , loginStatus : LoginStatus
    , loginType : LoginType
    , elmUiState : Evergreen.V428.Ui.Anim.State
    , lastCopied : Maybe Evergreen.V428.MyUi.LastCopy
    , drag : Evergreen.V428.Touch.Drag
    , dragPrevious : Evergreen.V428.Touch.Drag
    , aiChatModel : Evergreen.V428.AiChat.FrontendModel
    , pageHasFocus : Bool
    , versionNumber : Maybe Int
    , emojiData : Maybe Evergreen.V428.Emoji.CachedEmojiData
    , publicGoMatch : PublicGoMatch
    , imageViewer : Maybe Evergreen.V428.ImageViewer.Model
    , toFrontendLogs : Maybe (Array.Array ToFrontend)
    , popSound : Result Evergreen.V428.Audio.LoadError Evergreen.V428.Audio.Source
    , startupData : Evergreen.V428.Ports.StartupData
    , homePagePreview :
        { index : Int
        , changedAt : Effect.Time.Posix
        , rotate : Bool
        }
    }


type FrontendModel_
    = Loading LoadingFrontend
    | Loaded LoadedFrontend


type alias FrontendModel =
    Evergreen.V428.Audio.Model FrontendMsg_ FrontendModel_


type alias WaitingForLoginTokenData =
    { creationTime : Effect.Time.Posix
    , userId : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
    , loginAttempts : Int
    , loginCode : Int
    }


type LoginTokenData
    = WaitingForLoginToken WaitingForLoginTokenData
    | WaitingForTwoFactorToken
        { creationTime : Effect.Time.Posix
        , userId : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
        , loginAttempts : Int
        }
    | WaitingForLoginTokenForSignup
        { creationTime : Effect.Time.Posix
        , emailAddress : Evergreen.V428.EmailAddress.EmailAddress
        , loginAttempts : Int
        , loginCode : Int
        }
    | WaitingForUserDataForSignup
        { creationTime : Effect.Time.Posix
        , emailAddress : Evergreen.V428.EmailAddress.EmailAddress
        }


type alias SlackBackendChannel =
    { name : Evergreen.V428.ChannelName.ChannelName
    , isPrivate : Bool
    , linkedMembers : SeqSet.SeqSet (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId)
    , messages : Evergreen.V428.IdArray.IdArray Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Message.Message Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId))
    , linkedMessageIds : Evergreen.V428.OneToOne.OneToOne (Evergreen.V428.Slack.Id Evergreen.V428.Slack.MessageId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId)
    , threads : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.Thread.SlackBackendThread
    }


type alias SlackBackendWorkspace =
    { name : String
    , domain : String
    , icon : Maybe Evergreen.V428.FileStatus.FileHash
    , channels : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId) SlackBackendChannel
    , customEmojis : SeqDict.SeqDict String (Evergreen.V428.Id.Id Evergreen.V428.Id.CustomEmojiId)
    }


type alias SlackBasicUserData =
    { user : Evergreen.V428.Slack.User
    , icon : Maybe Evergreen.V428.FileStatus.FileHash
    }


type alias SlackLinkedUser =
    { user : Evergreen.V428.Slack.User
    , icon : Maybe Evergreen.V428.FileStatus.FileHash
    , linkedTo : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
    , linkedAt : Effect.Time.Posix
    , token : Evergreen.V428.Slack.SlackToken
    , cookie : Evergreen.V428.Slack.SlackCookie
    , websocket : Maybe Effect.Websocket.Connection
    , reconnect :
        { failedAttempts : Int
        , seed : Int
        }
    , needsAuthAgain : Bool
    }


type SlackUserData
    = SlackBasicData SlackBasicUserData
    | SlackFullData SlackLinkedUser


type alias SlackFileData =
    { fileHash : Evergreen.V428.FileStatus.FileHash
    , metadata : Maybe Evergreen.V428.FileStatus.FileMetadata
    }


type alias SlackDmChannel =
    { teamId : Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId
    , members : Evergreen.V428.NonemptySet.NonemptySet (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId)
    , messages : Evergreen.V428.IdArray.IdArray Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Message.Message Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId))
    , linkedMessageIds : Evergreen.V428.OneToOne.OneToOne (Evergreen.V428.Slack.Id Evergreen.V428.Slack.MessageId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId)
    , threads : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.Thread.SlackBackendThread
    }


type alias DiscordAttachmentData =
    { fileHash : Evergreen.V428.FileStatus.FileHash
    , metadata : Maybe Evergreen.V428.FileStatus.FileMetadata
    }


type alias ExportStateProgress =
    { baseModel : Bytes.Bytes
    , remainingGuilds : List ( Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId, Evergreen.V428.LocalState.BackendGuild )
    , remainingGuildChannels : List ( Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId, Evergreen.V428.LocalState.BackendChannel )
    , encodedGuildCount : Int
    , encodedGuilds : List Bytes.Bytes
    , remainingDmChannels : List ( Evergreen.V428.DmChannelId.DmChannelId, Evergreen.V428.DmChannel.BackendDmChannel )
    , encodedDmChannels : List Bytes.Bytes
    , remainingDiscordGuilds : List ( Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId, Evergreen.V428.LocalState.DiscordBackendGuild )
    , remainingDiscordGuildChannels : List ( Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId, Evergreen.V428.LocalState.DiscordBackendChannel )
    , encodedDiscordGuildCount : Int
    , encodedDiscordGuilds : List Bytes.Bytes
    , remainingDiscordDmChannels : List ( Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId, Evergreen.V428.DmChannel.DiscordDmChannel )
    , encodedDiscordDmChannels : List Bytes.Bytes
    }


type alias ExportState =
    { progress : ExportStateProgress
    , exportSubset : Evergreen.V428.Pages.Admin.ExportSubset
    , clientId : Effect.Lamdera.ClientId
    }


type alias LastBackupData =
    { backup : Evergreen.V428.LocalState.LastBackup
    , bytes : Bytes.Bytes
    }


type alias DownloadBackupState =
    { contents : Evergreen.V428.LocalState.BackupContents
    , remainingBytes : Bytes.Bytes
    , totalBytes : Int
    , clientId : Effect.Lamdera.ClientId
    }


type alias UploadBackupState =
    { totalBytes : Int
    , receivedBytes : Int
    , chunks : List Bytes.Bytes
    , clientId : Effect.Lamdera.ClientId
    }


type BackupTransfer
    = BackupDownload DownloadBackupState
    | BackupUpload UploadBackupState


type alias PendingGatewayReconnect =
    { delay : Duration.Duration
    , gatewayUrl : String
    }


type alias BackendModel =
    { users : Evergreen.V428.NonemptyDict.NonemptyDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.User.BackendUser
    , sessions : SeqDict.SeqDict Effect.Lamdera.SessionId Evergreen.V428.UserSession.UserSession
    , connections : SeqDict.SeqDict Effect.Lamdera.SessionId (Evergreen.V428.NonemptyDict.NonemptyDict Effect.Lamdera.ClientId Evergreen.V428.LocalState.ConnectionData)
    , secretCounter : Int
    , pendingLogins : SeqDict.SeqDict Effect.Lamdera.SessionId LoginTokenData
    , logs :
        Array.Array
            { time : Effect.Time.Posix
            , log : Evergreen.V428.Log.Log
            }
    , emailNotificationsEnabled : Bool
    , lastErrorLogEmail : Effect.Time.Posix
    , twoFactorAuthentication : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.TwoFactorAuthentication.TwoFactorAuthentication
    , twoFactorAuthenticationSetup : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.TwoFactorAuthentication.TwoFactorAuthenticationSetup
    , nextGuildId : Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId
    , guilds : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) Evergreen.V428.LocalState.BackendGuild
    , deletedGuilds : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) Evergreen.V428.LocalState.DeletedBackendGuild
    , isInitialized : Bool
    , discordGuilds : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) Evergreen.V428.LocalState.DiscordBackendGuild
    , orphanedDiscordGuildsLastHour : SeqSet.SeqSet (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId)
    , dmChannels : SeqDict.SeqDict Evergreen.V428.DmChannelId.DmChannelId Evergreen.V428.DmChannel.BackendDmChannel
    , discordDmChannels : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) Evergreen.V428.DmChannel.DiscordDmChannel
    , slackWorkspaces : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) SlackBackendWorkspace
    , slackUsers : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) SlackUserData
    , slackFiles : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.FileId) SlackFileData
    , slackDmChannels : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.DmChannelId) SlackDmChannel
    , orphanedSlackWorkspacesLastHour : SeqSet.SeqSet (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId)
    , orphanedSlackDmChannelsLastHour : SeqSet.SeqSet (Evergreen.V428.Slack.Id Evergreen.V428.Slack.DmChannelId)
    , files : SeqDict.SeqDict Evergreen.V428.FileStatus.FileHash Evergreen.V428.FileStatus.BackendFileData
    , orphanedFilesLastHour : SeqSet.SeqSet Evergreen.V428.FileStatus.FileHash
    , privateVapidKey : Evergreen.V428.LocalState.PrivateVapidKey
    , publicVapidKey : String
    , openRouterKey : Maybe String
    , notifyAdminsToken : Maybe String
    , notifyAdminsBotUserId : Maybe (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    , textEditor : Evergreen.V428.TextEditor.LocalState
    , discordUsers : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) Evergreen.V428.DiscordUserData.DiscordUserData
    , pendingDiscordCreateMessages : SeqDict.SeqDict ( Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId, Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId ) ( Effect.Lamdera.ClientId, Evergreen.V428.Local.ChangeId, Effect.Time.Zone )
    , pendingDiscordCreateDmMessages : SeqDict.SeqDict Evergreen.V428.Id.Viewing_DiscordDmId ( Effect.Lamdera.ClientId, Evergreen.V428.Local.ChangeId, Effect.Time.Zone )
    , discordAttachments : SeqDict.SeqDict Evergreen.V428.DiscordAttachmentId.DiscordAttachmentId DiscordAttachmentData
    , loadingDiscordChannels : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.LocalState.LoadingDiscordChannel Evergreen.V428.LocalState.DiscordChannelReload)
    , signupsEnabled : Bool
    , discordLinkingEnabled : Bool
    , slackLinkingEnabled : Bool
    , exportState : Maybe ExportState
    , lastBackup : Maybe LastBackupData
    , discordLinkLimit : Maybe Int
    , slackLinkLimit : Maybe Int
    , downloadBackupState : Maybe BackupTransfer
    , scheduledExportState : Maybe ExportStateProgress
    , lastScheduledExportTime : Maybe Effect.Time.Posix
    , sendMessageRateLimits : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Array.Array Effect.Time.Posix)
    , peerToPeerRateLimits : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Array.Array Effect.Time.Posix)
    , sessionRateLimits : Evergreen.V428.RateLimit.SessionRateLimits
    , toBackendLogs : Array.Array Evergreen.V428.ToBackendLog.ToBackendLogData
    , backendMsgLogs : Array.Array Evergreen.V428.BackendMsgLog.BackendMsgLogData
    , stickers : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.StickerId) Evergreen.V428.Sticker.StickerData
    , discordStickers : Evergreen.V428.OneToOne.OneToOne (Evergreen.V428.Discord.Id Evergreen.V428.Discord.StickerId) (Evergreen.V428.Id.Id Evergreen.V428.Id.StickerId)
    , customEmojis : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.CustomEmojiId) Evergreen.V428.CustomEmoji.CustomEmojiData
    , discordCustomEmojis : Evergreen.V428.OneToOne.OneToOne Evergreen.V428.RichText.DiscordCustomEmojiIdAndName (Evergreen.V428.Id.Id Evergreen.V428.Id.CustomEmojiId)
    , postmarkApiKey : Evergreen.V428.Postmark.ApiKey
    , serverSecret : Evergreen.V428.SecretId.SecretId Evergreen.V428.SecretId.ServerSecret
    , serverSecretRegeneratedAt : Maybe Effect.Time.Posix
    , websocketCloseEvents : Array.Array Evergreen.V428.LocalState.WebsocketClosedEvent
    , goMatchPublicIds : Evergreen.V428.OneToOne.OneToOne (Evergreen.V428.SecretId.SecretId Evergreen.V428.Id.GamePublicId) ( Evergreen.V428.DmChannelId.GuildOrFullDmId, Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId )
    , wordSpellingGameEnglish : Evergreen.V428.WordSpellingGame.WordList
    , wordSpellingGameSwedish : Evergreen.V428.WordSpellingGame.WordList
    , pendingGatewayReconnects : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) PendingGatewayReconnect
    , pendingSlackSends : SeqDict.SeqDict ( Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId, String ) Int
    , pendingSlackUserLookups : SeqSet.SeqSet (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId)
    , refreshingSlackConversations : SeqSet.SeqSet (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId)
    , pendingSlackReconnects : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) Duration.Duration
    , callRecordings : SeqDict.SeqDict Evergreen.V428.Call.SharedCallId Evergreen.V428.Call.RecordingStatus
    }


type alias FrontendMsg =
    Evergreen.V428.Audio.Msg FrontendMsg_


type InitialLoadRequest
    = InitialLoadRequested_Guild (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId) Evergreen.V428.Id.ThreadRoute (Maybe Evergreen.V428.UserSession.ChannelHeaderTab)
    | InitialLoadRequested_Dm Evergreen.V428.DmChannelId.DmChannelId Evergreen.V428.Id.ThreadRoute (Maybe Evergreen.V428.UserSession.ChannelHeaderTab)
    | InitialLoadRequested_DiscordGuild (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.Id.ThreadRoute
    | InitialLoadRequested_DiscordDm (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId)
    | InitialLoadRequested_Admin (Maybe (Evergreen.V428.Id.Id Evergreen.V428.Pagination.PageId))
    | InitialLoadRequested_None


type ToBackend
    = CheckLoginRequest InitialLoadRequest
    | LoginWithTokenRequest InitialLoadRequest Int Evergreen.V428.UserAgent.UserAgent
    | LoginWithTwoFactorRequest InitialLoadRequest Int Evergreen.V428.UserAgent.UserAgent
    | GetLoginTokenRequest Evergreen.V428.EmailAddress.EmailAddress
    | LoginWithRecoveryPasswordRequest InitialLoadRequest String Evergreen.V428.UserAgent.UserAgent
    | AdminToBackend Evergreen.V428.Pages.Admin.ToBackend
    | LogOutRequest Evergreen.V428.SessionIdHash.SessionIdHash
    | LocalModelChangeRequest Evergreen.V428.Local.ChangeId LocalChange
    | TwoFactorToBackend Evergreen.V428.TwoFactorAuthentication.ToBackend
    | JoinGuildByInviteRequest (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.SecretId.SecretId Evergreen.V428.Id.InviteLinkId)
    | FinishUserCreationRequest InitialLoadRequest Evergreen.V428.PersonName.PersonName Evergreen.V428.UserAgent.UserAgent
    | AiChatToBackend Evergreen.V428.AiChat.ToBackend
    | ReloadDataRequest InitialLoadRequest
    | LinkDiscordRequest Evergreen.V428.Discord.UserAuth
    | LinkSlackRequest Evergreen.V428.Slack.SlackData
    | ProfilePictureEditorToBackend Evergreen.V428.ImageEditor.ToBackend
    | AdminDataRequest (Maybe (Evergreen.V428.Id.Id Evergreen.V428.Pagination.PageId))
    | GetPublicGoMatchRequest (Evergreen.V428.SecretId.SecretId Evergreen.V428.Id.GamePublicId)
    | ExportChannelRequest Evergreen.V428.Id.ExportChannelId
    | ImportChannelRequest
        (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId)
        { fileName : String
        , json : String
        }
    | SharePeerToPeerFileRequest Evergreen.V428.FileStatus.PeerToPeerId Evergreen.V428.PeerToPeer.SharedFile
    | PeerToPeerDownloadRequest Evergreen.V428.Id.GuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.FileStatus.PeerToPeerId


type alias LoadedSlackWorkspace =
    { channels : List ( Evergreen.V428.Slack.Channel, Evergreen.V428.Slack.History )
    , dmChannels : List ( Evergreen.V428.Slack.DmChannel, Evergreen.V428.Slack.History )
    , users : List ( Evergreen.V428.Slack.User, Maybe Evergreen.V428.FileStatus.FileHash )
    , selfIcon : Maybe Evergreen.V428.FileStatus.FileHash
    , workspaceIcon : Maybe Evergreen.V428.FileStatus.FileHash
    , files : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.FileId) SlackFileData
    , customEmojis : List ( String, Evergreen.V428.Slack.CustomEmojiSource )
    }


type MessageFromGuildOrDm
    = MessageFromGuildOrDm_Guild (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId)
    | MessageFromGuildOrDm_Dm (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId)


type BackendMsg
    = SentLoginEmail Effect.Time.Posix Evergreen.V428.EmailAddress.EmailAddress (Result Evergreen.V428.Postmark.SendEmailError ())
    | UserConnected Effect.Lamdera.SessionId Effect.Lamdera.ClientId
    | UserDisconnected Effect.Lamdera.SessionId Effect.Lamdera.ClientId
    | UserDisconnectedWithTime Effect.Lamdera.SessionId Effect.Lamdera.ClientId Effect.Time.Posix
    | RecordingRequestTick Effect.Time.Posix
    | BackendGotTime Effect.Lamdera.SessionId Effect.Lamdera.ClientId ToBackend Effect.Time.Posix
    | SentLogErrorEmail Effect.Time.Posix Evergreen.V428.EmailAddress.EmailAddress (Result Evergreen.V428.Postmark.SendEmailError ())
    | SentNotificationEmail Effect.Time.Posix Evergreen.V428.EmailAddress.EmailAddress (Result Evergreen.V428.Postmark.SendEmailError ())
    | DiscordUserWebsocketMsg (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Result ( Effect.Websocket.CloseEventCode, String ) String)
    | SentDiscordGuildMessage Effect.Time.Posix Evergreen.V428.Local.ChangeId Effect.Lamdera.SessionId Effect.Lamdera.ClientId (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.Id.ThreadRouteWithMaybeMessage (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Result Evergreen.V428.Discord.HttpError Evergreen.V428.Discord.Message)
    | SentDiscordDmMessage Effect.Time.Posix Evergreen.V428.Local.ChangeId Effect.Lamdera.SessionId Effect.Lamdera.ClientId (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Result Evergreen.V428.Discord.HttpError Evergreen.V428.Discord.Message)
    | SentSlackMessage Effect.Time.Posix Evergreen.V428.Local.ChangeId Effect.Lamdera.ClientId Effect.Time.Zone Evergreen.V428.Id.SlackGuildOrDmId Evergreen.V428.Id.ThreadRoute String.Nonempty.NonemptyString (List.Nonempty.Nonempty (Evergreen.V428.RichText.RichText (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId))) (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId) Evergreen.V428.FileStatus.Attachment) (Result Evergreen.V428.Slack.HttpError ( Evergreen.V428.Slack.Id Evergreen.V428.Slack.MessageId, List ( Evergreen.V428.Slack.Id Evergreen.V428.Slack.FileId, Evergreen.V428.FileStatus.FileData ) ))
    | SlackWebsocketCreatedHandle (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) Effect.Websocket.Connection
    | SlackWebsocketClosedByBackend
    | SlackWebsocketMsg (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Result ( Effect.Websocket.CloseEventCode, String ) String)
    | SlackWebsocketSentData (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Result Effect.Websocket.SendError ())
    | SlackWebsocketReconnectTick
    | DeletedDiscordGuildMessage Effect.Time.Posix (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.Id.ThreadRouteWithMessage (Evergreen.V428.Discord.Id Evergreen.V428.Discord.MessageId) (Result Evergreen.V428.Discord.HttpError ())
    | DeletedDiscordDmMessage Effect.Time.Posix (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.MessageId) (Result Evergreen.V428.Discord.HttpError ())
    | EditedDiscordGuildMessage Effect.Time.Posix (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.Id.ThreadRouteWithMessage (Evergreen.V428.Discord.Id Evergreen.V428.Discord.MessageId) (Result Evergreen.V428.Discord.HttpError ())
    | EditedDiscordDmMessage Effect.Time.Posix (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.MessageId) (Result Evergreen.V428.Discord.HttpError ())
    | DiscordAddedReactionToGuildMessage Effect.Time.Posix (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.Id.ThreadRouteWithMessage (Evergreen.V428.Discord.Id Evergreen.V428.Discord.MessageId) Evergreen.V428.Emoji.EmojiOrCustomEmoji (Result Evergreen.V428.Discord.HttpError ())
    | DiscordAddedReactionToDmMessage Effect.Time.Posix (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.MessageId) Evergreen.V428.Emoji.EmojiOrCustomEmoji (Result Evergreen.V428.Discord.HttpError ())
    | DiscordRemovedReactionToGuildMessage Effect.Time.Posix (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.Id.ThreadRouteWithMessage (Evergreen.V428.Discord.Id Evergreen.V428.Discord.MessageId) Evergreen.V428.Emoji.EmojiOrCustomEmoji (Result Evergreen.V428.Discord.HttpError ())
    | DiscordRemovedReactionToDmMessage Effect.Time.Posix (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.MessageId) Evergreen.V428.Emoji.EmojiOrCustomEmoji (Result Evergreen.V428.Discord.HttpError ())
    | DiscordTypingIndicatorSent
    | AiChatBackendMsg Evergreen.V428.AiChat.BackendMsg
    | GotDiscordUserAvatars (Result Evergreen.V428.Discord.HttpError (List ( Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId, Maybe Evergreen.V428.FileStatus.UploadResponse ))) Effect.Time.Posix
    | SentNotification Effect.Lamdera.SessionId (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Effect.Time.Posix Evergreen.V428.Ports.SubscribeData (Result Effect.Http.Error ())
    | GotVapidKeys (Result Effect.Http.Error String)
    | GotSlackUser (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Result Evergreen.V428.Slack.HttpError ( Evergreen.V428.Slack.User, Maybe Evergreen.V428.FileStatus.FileHash ))
    | GotChangedSlackUser Evergreen.V428.Slack.User (Maybe Evergreen.V428.FileStatus.FileHash)
    | SlackMessageFilesUploaded (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) Evergreen.V428.Slack.WebsocketEvent (SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.FileId) SlackFileData)
    | SlackChangedReaction Effect.Time.Posix Evergreen.V428.Id.SlackGuildOrDmId (Result Evergreen.V428.Slack.HttpError ())
    | SlackDeletedMessage Effect.Time.Posix Evergreen.V428.Id.SlackGuildOrDmId (Result Evergreen.V428.Slack.HttpError ())
    | SlackEditedMessage Effect.Time.Posix Evergreen.V428.Id.SlackGuildOrDmId (Result Evergreen.V428.Slack.HttpError ())
    | LinkSlackUserStep1 Effect.Time.Posix Effect.Lamdera.ClientId (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.Slack.SlackCookie (List.Nonempty.Nonempty ( Evergreen.V428.Slack.SlackToken, Result Evergreen.V428.Slack.HttpError Evergreen.V428.Slack.UserBoot ))
    | LinkSlackUserStep2 Effect.Time.Posix (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Result Evergreen.V428.Slack.HttpError LoadedSlackWorkspace)
    | CaughtUpSlackMessages (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (List Evergreen.V428.Slack.WebsocketEvent)
    | CheckedSlackAuth (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Result Evergreen.V428.Slack.HttpError Evergreen.V428.Slack.UserBoot)
    | RefreshedSlackConversations (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Result ( Effect.Time.Posix, Evergreen.V428.Slack.HttpError ) ( Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId, LoadedSlackWorkspace ))
    | LinkDiscordUserStep1 Effect.Time.Posix Effect.Lamdera.ClientId (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.Discord.UserAuth (Result Evergreen.V428.Discord.HttpError Evergreen.V428.Discord.User)
    | ReloadDiscordUserStep1 Effect.Time.Posix Effect.Lamdera.ClientId (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Result Evergreen.V428.Discord.HttpError Evergreen.V428.Discord.User)
    | HandleReadyDataStep2
        Effect.Time.Posix
        (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
        (Result
            Evergreen.V428.Discord.HttpError
            { dmChannels :
                List
                    { dmChannelId : Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId
                    , members : List (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
                    , messages : List Evergreen.V428.Discord.Message
                    }
            , guilds :
                List
                    ( Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId
                    , { guild : Evergreen.V428.Discord.GatewayGuild
                      , channels : List Evergreen.V428.Discord.Channel
                      , icon : Maybe Evergreen.V428.FileStatus.UploadResponse
                      }
                    )
            , channelMessages : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.LocalState.DiscordChannelReload
            , attachments : List (Result Effect.Http.Error ( Evergreen.V428.DiscordAttachmentId.DiscordAttachmentId, Evergreen.V428.FileStatus.UploadResponse ))
            }
        )
    | WebsocketCreatedHandleForUser (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) Effect.Websocket.Connection
    | WebsocketClosedByBackendForUser (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Maybe PendingGatewayReconnect) Evergreen.V428.LocalState.WebsocketClosedEvent
    | GatewayReconnectTick
    | WebsocketSentDataForUser (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Result Effect.Websocket.SendError ())
    | DiscordMessageCreate_AttachmentsUploaded Evergreen.V428.Discord.Message (List.Nonempty.Nonempty (Result Effect.Http.Error ( Evergreen.V428.Discord.Id Evergreen.V428.Discord.AttachmentId, Evergreen.V428.FileStatus.UploadResponse )))
    | DiscordMessageUpdate_AttachmentsUploaded Evergreen.V428.Discord.UserMessageUpdate (List.Nonempty.Nonempty (Result Effect.Http.Error ( Evergreen.V428.Discord.Id Evergreen.V428.Discord.AttachmentId, Evergreen.V428.FileStatus.UploadResponse )))
    | ReloadedDiscordGuildChannel (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) (List (Result Effect.Http.Error ( Evergreen.V428.DiscordAttachmentId.DiscordAttachmentId, Evergreen.V428.FileStatus.UploadResponse )))
    | ReloadedDiscordDmChannel (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) (List (Result Effect.Http.Error ( Evergreen.V428.DiscordAttachmentId.DiscordAttachmentId, Evergreen.V428.FileStatus.UploadResponse )))
    | ExportBackendStep Effect.Time.Posix
    | DownloadBackupChunkStep
    | ScheduledExportBackendStep Effect.Time.Posix
    | GotDiscordGuildChannelMessages Effect.Time.Posix (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) (Result Evergreen.V428.Discord.HttpError Evergreen.V428.LocalState.DiscordChannelReload)
    | GotDiscordDmChannelMessages Effect.Time.Posix (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) (Result Evergreen.V428.Discord.HttpError (List Evergreen.V428.Discord.Message))
    | GotTimeForFailedToParseDiscordWebsocket (Maybe String) String Effect.Time.Posix
    | GotTimeForDiscordForumPostRenamed Evergreen.V428.Discord.Channel Effect.Time.Posix
    | GotTimeForDiscordGuildBan Evergreen.V428.Discord.GuildBanAdd Effect.Time.Posix
    | GotGuildMessageEmbed (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId) Evergreen.V428.Id.ThreadRouteWithMessage ( Url.Url, Result Effect.Http.Error Evergreen.V428.Embed.EmbedData )
    | GotDmMessageEmbed Evergreen.V428.DmChannelId.DmChannelId Evergreen.V428.Id.ThreadRouteWithMessage ( Url.Url, Result Effect.Http.Error Evergreen.V428.Embed.EmbedData )
    | SlackGotMessageEmbed Evergreen.V428.Id.SlackGuildOrDmId Evergreen.V428.Id.ThreadRouteWithMessage ( Url.Url, Result Effect.Http.Error Evergreen.V428.Embed.EmbedData )
    | DiscordGotGuildMessageEmbed (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.Id.ThreadRouteWithMessage ( Url.Url, Result Effect.Http.Error Evergreen.V428.Embed.EmbedData )
    | DiscordGotDmMessageEmbed (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) ( Url.Url, Result Effect.Http.Error Evergreen.V428.Embed.EmbedData )
    | DiscordGotDataForJoinedOrCreatedGuild
        (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
        (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId)
        Effect.Time.Posix
        (Result
            Evergreen.V428.Discord.HttpError
            { guild : Evergreen.V428.Discord.GatewayGuild
            , channels : List Evergreen.V428.Discord.Channel
            , icon : Maybe Evergreen.V428.FileStatus.UploadResponse
            }
        )
    | DiscordGotGuildIcon (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Maybe Evergreen.V428.FileStatus.UploadResponse)
    | ToBackendCompleted
        Evergreen.V428.ToBackendLog.ToBackendLog
        (Maybe (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId))
        { startTime : Effect.Time.Posix
        , endTime : Effect.Time.Posix
        }
    | GotTimeForBackendMsg Effect.Time.Posix BackendMsg
    | BackendMsgCompleted
        Evergreen.V428.BackendMsgLog.BackendMsgLog
        { startTime : Effect.Time.Posix
        , endTime : Effect.Time.Posix
        }
    | GotDiscordReadyDataStickers (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (List ( Evergreen.V428.Id.Id Evergreen.V428.Id.StickerId, Result Effect.Http.Error Evergreen.V428.FileStatus.UploadResponse )) Effect.Time.Posix
    | GotDiscordCatchUpMessages (List Evergreen.V428.Discord.Message) (List (Result Effect.Http.Error ( Evergreen.V428.DiscordAttachmentId.DiscordAttachmentId, Evergreen.V428.FileStatus.UploadResponse )))
    | GotDiscordMessageStickers MessageFromGuildOrDm (List ( Evergreen.V428.Id.Id Evergreen.V428.Id.StickerId, Result Effect.Http.Error Evergreen.V428.FileStatus.UploadResponse )) Effect.Time.Posix
    | GotDiscordReadyDataCustomEmojis (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (List ( Evergreen.V428.Id.Id Evergreen.V428.Id.CustomEmojiId, Result Effect.Http.Error Evergreen.V428.FileStatus.UploadResponse )) Effect.Time.Posix
    | GotSlackCustomEmojis (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) (List ( Evergreen.V428.Id.Id Evergreen.V428.Id.CustomEmojiId, Result Effect.Http.Error Evergreen.V428.FileStatus.UploadResponse )) Effect.Time.Posix
    | GotDiscordMessageCustomEmojis MessageFromGuildOrDm (List ( Evergreen.V428.Id.Id Evergreen.V428.Id.CustomEmojiId, Result Effect.Http.Error Evergreen.V428.FileStatus.UploadResponse )) Effect.Time.Posix
    | HourlyUpdate Effect.Time.Posix
    | GotDiscordStandardStickerPacks Effect.Time.Posix (Result Evergreen.V428.Discord.HttpError (List Evergreen.V428.Discord.StickerPack))
    | ScheduledExportUploadResult Effect.Time.Posix Int (Result Effect.Http.Error ())
    | RegeneratedServerSecret Effect.Time.Posix Evergreen.V428.Local.ChangeId Effect.Lamdera.ClientId (Result Effect.Http.Error (Evergreen.V428.SecretId.SecretId Evergreen.V428.SecretId.ServerSecret))
    | DeletedOrphanedFiles Effect.Time.Posix Evergreen.V428.Local.ChangeId Effect.Lamdera.ClientId (List Evergreen.V428.FileStatus.FileHash) (Result Effect.Http.Error ())
    | HourlyDeletedOrphanedFiles Effect.Time.Posix (List Evergreen.V428.FileStatus.FileHash) (Result Effect.Http.Error ())
    | ReloadedDiscordGuildForAdmin Effect.Time.Posix Evergreen.V428.Local.ChangeId Effect.Lamdera.ClientId (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Result Evergreen.V428.Discord.HttpError ( Evergreen.V428.Discord.Guild, List Evergreen.V428.Discord.Channel2 ))
    | GotTimeForWebsocketListenClose (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) Effect.Websocket.CloseEventCode String Effect.Time.Posix
    | Rpc_GotFileUpload Evergreen.V428.FileStatus.FileHash Int (Maybe (Evergreen.V428.Coord.Coord Evergreen.V428.CssPixels.CssPixels))
    | GotEnglishWordList (Result Effect.Http.Error String)
    | GotSwedishWordList (Result Effect.Http.Error String)
    | Rpc_UserJoinedCall Effect.Time.Posix Effect.Lamdera.SessionId Effect.Lamdera.ClientId (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.Call.CallId
    | Rpc_NotifyAdmins Effect.Time.Posix (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) String.Nonempty.NonemptyString
    | Rpc_RecordingUploadProgress Evergreen.V428.Call.SharedCallId Effect.Time.Posix (Evergreen.V428.Message.CallRecordingFile (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId))
    | Rpc_RecordingUploadFinished Evergreen.V428.Call.SharedCallId Effect.Time.Posix (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    | Rpc_RecordingZipBuilt Evergreen.V428.Call.SharedCallId Effect.Time.Posix Evergreen.V428.Message.CallRecordingZip
