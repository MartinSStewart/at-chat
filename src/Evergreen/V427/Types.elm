module Evergreen.V427.Types exposing (..)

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
import Evergreen.V427.AiChat
import Evergreen.V427.Audio
import Evergreen.V427.BackendMsgLog
import Evergreen.V427.Call
import Evergreen.V427.ChannelDescription
import Evergreen.V427.ChannelName
import Evergreen.V427.Coord
import Evergreen.V427.CssPixels
import Evergreen.V427.CustomEmoji
import Evergreen.V427.Discord
import Evergreen.V427.DiscordAttachmentId
import Evergreen.V427.DiscordUserData
import Evergreen.V427.DmChannel
import Evergreen.V427.DmChannelId
import Evergreen.V427.Drawing
import Evergreen.V427.Editable
import Evergreen.V427.EmailAddress
import Evergreen.V427.Embed
import Evergreen.V427.Emoji
import Evergreen.V427.Encryption
import Evergreen.V427.FileStatus
import Evergreen.V427.Game
import Evergreen.V427.Go
import Evergreen.V427.GuildName
import Evergreen.V427.Id
import Evergreen.V427.IdArray
import Evergreen.V427.ImageEditor
import Evergreen.V427.ImageViewer
import Evergreen.V427.LinkedAndOtherDiscordUsers
import Evergreen.V427.Local
import Evergreen.V427.LocalState
import Evergreen.V427.Log
import Evergreen.V427.LoginForm
import Evergreen.V427.MembersAndOwner
import Evergreen.V427.Message
import Evergreen.V427.MessageInput
import Evergreen.V427.MessageView
import Evergreen.V427.MuteSettings
import Evergreen.V427.MyUi
import Evergreen.V427.NonemptyDict
import Evergreen.V427.NonemptySet
import Evergreen.V427.OneOrGreater
import Evergreen.V427.OneToOne
import Evergreen.V427.Pages.Admin
import Evergreen.V427.Pagination
import Evergreen.V427.PeerToPeer
import Evergreen.V427.PersonName
import Evergreen.V427.Ports
import Evergreen.V427.Postmark
import Evergreen.V427.Range
import Evergreen.V427.RateLimit
import Evergreen.V427.RecoveryLogin
import Evergreen.V427.RichText
import Evergreen.V427.Route
import Evergreen.V427.Scroll
import Evergreen.V427.SecretId
import Evergreen.V427.SessionIdHash
import Evergreen.V427.SetViewing
import Evergreen.V427.SheepGame
import Evergreen.V427.Slack
import Evergreen.V427.Sticker
import Evergreen.V427.TextEditor
import Evergreen.V427.Thread
import Evergreen.V427.ToBackendLog
import Evergreen.V427.Touch
import Evergreen.V427.TwoFactorAuthentication
import Evergreen.V427.Ui.Anim
import Evergreen.V427.User
import Evergreen.V427.UserAgent
import Evergreen.V427.UserColor
import Evergreen.V427.UserSession
import Evergreen.V427.VisibleMessages
import Evergreen.V427.WordSpellingGame
import Evergreen.V427.X25519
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
    | LoginFormMsg Evergreen.V427.LoginForm.Msg
    | RecoveryLoginMsg Evergreen.V427.RecoveryLogin.Msg
    | PressedShowLogin
    | PressedHomePagePreview Int
    | AdminPageMsg Evergreen.V427.Pages.Admin.Msg
    | PressedLogOut Evergreen.V427.SessionIdHash.SessionIdHash
    | ElmUiMsg Evergreen.V427.Ui.Anim.Msg
    | ScrolledToLogSection
    | PressedLink Evergreen.V427.Route.Route
    | SelectedFilesToAttach ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.ThreadRoute ) Effect.File.File (List Effect.File.File)
    | SelectedPeerToPeerFileToShareAgain Evergreen.V427.Id.GuildOrDmId Evergreen.V427.FileStatus.PeerToPeerFile Effect.File.File
    | SentPeerToPeerFile Evergreen.V427.FileStatus.PeerToPeerId (Result Effect.Http.Error ())
    | NewChannelFormChanged (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) NewChannelForm
    | PressedSubmitNewChannel (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) NewChannelForm
    | EditChannelFormChanged (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId) EditChannelForm
    | PressedResetEditChannelChanges (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId)
    | PressedSubmitEditChannelChanges (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId) EditChannelForm
    | PressedDeleteChannel (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId)
    | EditGuildFormChanged (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) EditGuildForm
    | PressedResetEditGuildChanges (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId)
    | PressedSubmitEditGuildChanges (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) EditGuildForm
    | PressedDeleteGuild (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId)
    | PressedImportChannel (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId)
    | SelectedImportChannelFile (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) Effect.File.File
    | GotImportChannelFile
        (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId)
        { fileName : String
        , json : String
        }
    | PressedLeaveGuild (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId)
    | PressedCreateInviteLink (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId)
    | PressedDeleteInviteLink (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.SecretId.SecretId Evergreen.V427.Id.InviteLinkId)
    | PressedBanMember (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    | PressedToggleInviteLinkQrCode (Evergreen.V427.SecretId.SecretId Evergreen.V427.Id.InviteLinkId)
    | FrontendNoOp
    | PressedCopyText String
    | PressedCopyImage String
    | NewGuildFormChanged NewGuildForm
    | PressedSubmitNewGuild NewGuildForm
    | DebouncedTyping
    | GotPingUserPosition Effect.Browser.Dom.HtmlId (Result Effect.Browser.Dom.Error Evergreen.V427.MessageInput.MentionUserDropdown)
    | SetFocus
    | RemoveFocus
    | KeyDown
        { ctrlKey : Bool
        , metaKey : Bool
        , shiftKey : Bool
        , key : String
        }
    | MessageMenu_PressedShowReactionEmojiSelector Evergreen.V427.Id.AnyGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage (Evergreen.V427.Coord.Coord Evergreen.V427.CssPixels.CssPixels)
    | MessageMenu_PressedReactionEmoji Evergreen.V427.Emoji.EmojiOrCustomEmoji
    | MessageMenu_PressedEditMessage Evergreen.V427.Id.AnyGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage
    | EmojiSelectorMsg Evergreen.V427.Emoji.Msg
    | MessageMenu_PressedReply Evergreen.V427.Id.ThreadRouteWithMessage
    | MessageMenu_PressedOpenThread (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId)
    | PressedCloseReplyTo ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.ThreadRoute )
    | CheckedNotificationPermission Evergreen.V427.Ports.NotificationPermission
    | TouchStart Duration.Duration (Evergreen.V427.NonemptyDict.NonemptyDict Int Evergreen.V427.Touch.Touch)
    | TouchMoved Duration.Duration (Evergreen.V427.NonemptyDict.NonemptyDict Int Evergreen.V427.Touch.Touch)
    | TouchEnd Duration.Duration
    | TouchCancel Duration.Duration
    | ChannelSidebarAnimated Duration.Duration
    | MessageMenuAnimated Duration.Duration
    | SetScrollToBottom
    | PressedChannelHeaderBackButton
    | PressedShowMembers
    | PressedHideMembers
    | UserScrolled Evergreen.V427.Id.AnyGuildOrDmId Evergreen.V427.Id.ThreadRoute Evergreen.V427.Scroll.ScrollPosition
    | PressedBody
    | MessageMenu_PressedDeleteMessage Evergreen.V427.Id.AnyGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage
    | MessageMenu_PressedMarkAsUnread Evergreen.V427.Id.AnyGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage
    | MessageMenu_PressedAddCustomEmojisAndStickersToUser (SeqSet.SeqSet (Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId)) (SeqSet.SeqSet (Evergreen.V427.Id.Id Evergreen.V427.Id.StickerId))
    | MessageMenu_PressedOpenDm (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    | MessageMenu_PressedOpenDiscordDm (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId)
    | ScrolledToMessage
    | MessageMenu_PressedClose
    | MessageMenu_PressedContainer
    | PressedCancelMessageEdit ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.ThreadRoute )
    | CheckMessageAltPress Effect.Time.Posix Evergreen.V427.Id.AnyGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage Bool (Maybe String) (Maybe String) (Maybe Int)
    | PressedShowUserOption
    | PressedCloseOverlay
    | PressedExpandContainer Evergreen.V427.UserSession.UserOptionSection
    | TwoFactorMsg Evergreen.V427.TwoFactorAuthentication.Msg
    | AiChatMsg Evergreen.V427.AiChat.Msg
    | GameMsg Evergreen.V427.Game.Msg
    | CheckedSheepGameSaveDebounce Evergreen.V427.Id.GuildOrDmId (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.SheepGame.Input Int
    | CheckedSheepGameQuestionsDebounce Evergreen.V427.Id.GuildOrDmId Int
    | GoSpectatorMsg Evergreen.V427.Go.SpectatorMsg
    | UserNameEditableMsg (Evergreen.V427.Editable.Msg Evergreen.V427.PersonName.PersonName)
    | ProfilePictureEditorMsg Evergreen.V427.ImageEditor.Msg
    | GuildIconEditorMsg (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) Evergreen.V427.ImageEditor.Msg
    | OneFrameAfterDragEnd
    | GotFileToEncrypt ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.ThreadRoute ) (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId) String Bytes.Bytes
    | GotFileHashName ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.ThreadRoute ) (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId) (Maybe Evergreen.V427.FileStatus.FileMetadata) (Result Effect.Http.Error Evergreen.V427.FileStatus.UploadResponse)
    | PressedDeleteAttachedFile ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.ThreadRoute ) (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId)
    | PressedViewAttachedFileInfo ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.ThreadRoute ) (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId)
    | PressedToggleAttachedFileSpoiler
        ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.ThreadRoute )
        { fileId : Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId
        , removeSpoiler : Bool
        }
    | EditMessage_PressedDeleteAttachedFile ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.ThreadRoute ) (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId)
    | EditMessage_PressedViewAttachedFileInfo ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.ThreadRoute ) (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId)
    | EditMessage_PressedToggleAttachedFileSpoiler
        ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.ThreadRoute )
        { fileId : Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId
        , removeSpoiler : Bool
        }
    | EditMessage_SelectedFilesToAttach ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.ThreadRoute ) Effect.File.File (List Effect.File.File)
    | EditMessage_GotFileHashName ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.ThreadRoute ) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId) (Result Effect.Http.Error Evergreen.V427.FileStatus.UploadResponse)
    | FileUploadProgress ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.ThreadRoute ) (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId) Effect.Http.Progress
    | MessageViewMsg Evergreen.V427.Id.AnyGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage Evergreen.V427.MessageView.MessageViewMsg
    | ImageViewerMsg Evergreen.V427.ImageViewer.Msg
    | GotRegisterPushSubscription Evergreen.V427.Ports.RegisterPushSubscription
    | SelectedNotificationMode Evergreen.V427.UserSession.NotificationMode
    | SelectedEmailNotifications Evergreen.V427.User.EmailNotifications
    | SelectedEmbedVisibility Evergreen.V427.User.EmbedVisibility
    | SelectedDeletedMessageVisibility Evergreen.V427.User.DeletedMessageVisibility
    | PointerDownGuildOrderHandle Evergreen.V427.Id.AnyGuildId Float
    | PointerMovedGuildOrder Float
    | PointerUpGuildOrder
    | PressedDeleteAccount
    | PressedAccountDeletionBanner
    | PressedCloseAccountDeletionBanner
    | PressedGuildNotificationLevel (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) Evergreen.V427.User.NotificationLevel
    | PressedDiscordGuildNotificationLevel (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) Evergreen.V427.User.NotificationLevel
    | PressedSlackWorkspaceNotificationLevel (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) Evergreen.V427.User.NotificationLevel
    | GotStartupData (Result String Evergreen.V427.Ports.StartupData)
    | GotDevicePixelRatio Float
    | PressedCloseImageInfo
    | PressedMemberListBack
    | PressedExportChannel Evergreen.V427.Id.ExportChannelId
    | PressedAddPrivateKeyToAccount
    | PressedCloseNewPrivateKey
    | PressedExpandE2eeSection (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    | PressedE2eeRisksAccepted Bool
    | PressedEnableE2ee (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    | PressedCancelE2eeRequest (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    | PressedDisableE2ee (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    | PressedDeclineE2eeRequest (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    | TypedPrivateKey (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) String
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
    | TextEditorMsg Evergreen.V427.TextEditor.Msg
    | PressedDiscordAcknowledgment Bool
    | PressedSlackAcknowledgment Bool
    | PressedReloadDiscordUser (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
    | PressedUnlinkDiscordUser (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
    | PressedDiscordGuildMemberLabel
        { currentUserId : Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId
        , otherUserId : Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId
        }
    | TypedDiscordLinkBookmarklet
    | GotVersionNumber (Result () Int)
    | PressedCloseExternalLinkWarning
    | PressedAddDomainToWhitelist Bool
    | TypedDomainWhitelist String
    | PressedSelectNewColor
    | SelectedUserColor Evergreen.V427.UserColor.Selection
    | PressedSubmitUserColor
    | PressedResetUserColor
    | PressedSaveDomainWhitelist
    | PressedResetDomainWhitelist
    | PressedContinueToSite
    | EditMessage_MessageInputMsg Evergreen.V427.Id.AnyGuildOrDmId Evergreen.V427.Id.ThreadRoute Evergreen.V427.MessageInput.Msg
    | MessageInputMsg Evergreen.V427.Id.AnyGuildOrDmId Evergreen.V427.Id.ThreadRoute Evergreen.V427.MessageInput.Msg
    | GotEmojiData (Result Effect.Http.Error Evergreen.V427.Emoji.CachedEmojiData)
    | GotPositionForEmojiSelector_EditMessage (Result Effect.Browser.Dom.Error Effect.Browser.Dom.Element)
    | GotPositionForEmojiSelector_SheepGameInput Evergreen.V427.SheepGame.Input (Result Effect.Browser.Dom.Error Effect.Browser.Dom.Element)
    | EnableToFrontendLogging
    | TextSelectionChanged ( Maybe Effect.Browser.Dom.HtmlId, Maybe ( Evergreen.V427.Range.Range, Evergreen.V427.Range.SelectionDirection ) )
    | DomFocusChanged ( Maybe Effect.Browser.Dom.HtmlId, Maybe ( Evergreen.V427.Range.Range, Evergreen.V427.Range.SelectionDirection ) )
    | PageUpGotViewport (Result Effect.Browser.Dom.Error Effect.Browser.Dom.Viewport)
    | GotVoiceChatSignalFromJs (Result String Evergreen.V427.Call.FromJs)
    | VoiceChatMsg Evergreen.V427.Call.Msg
    | PressedChannelHeaderTab Evergreen.V427.UserSession.ChannelHeaderTab
    | FileDragEnter Duration.Duration
    | FileDragLeave
    | FileDropped (List Effect.File.File)
    | PressedUnregisterServiceWorkers
    | PressedLoadDebugData
    | GotServiceWorkerData String
    | DrawingMsg Evergreen.V427.Drawing.Msg
    | PressedNewMessagesWarning
    | LoadedPopSound (Result Evergreen.V427.Audio.LoadError Evergreen.V427.Audio.Source)
    | PressedShowSearchOverlay
    | TypedSearchOverlay String
    | PressedSearchOverlayArrowKey Int
    | PressedSearchOverlayEnter
    | PressedSearchOverlayResult Evergreen.V427.Route.Route
    | PressedMuteChannel (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId) Evergreen.V427.MuteSettings.IsMuted
    | PressedMuteThread (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.MuteSettings.IsMuted
    | PressedMuteDiscordChannel (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.MuteSettings.IsMuted
    | PressedMuteDiscordThread (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.MuteSettings.IsMuted
    | PressedMarkChannelAsRead Evergreen.V427.Id.AnyGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage
    | PressedMarkAllChannelsAsRead (List ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.ThreadRouteWithMessage ))
    | PressedMuteGuild (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) Evergreen.V427.MuteSettings.IsMuted
    | PressedMuteDiscordGuild (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) Evergreen.V427.MuteSettings.IsMuted
    | PressedMuteSlackWorkspace (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) Evergreen.V427.MuteSettings.IsMuted
    | PressedMuteSlackChannel (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId) Evergreen.V427.MuteSettings.IsMuted
    | PressedMuteSlackThread (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.MuteSettings.IsMuted
    | PressedMuteDiscordDm (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) Evergreen.V427.MuteSettings.IsMuted
    | PressedMuteSlackDm (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.DmChannelId) Evergreen.V427.MuteSettings.IsMuted
    | PressedMuteSlackDmThread (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.DmChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.MuteSettings.IsMuted
    | UnreadOverviewChannelMsg Evergreen.V427.Id.AnyGuildOrDmId (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.MessageView.MessageViewMsg
    | UnreadOverviewThreadMsg Evergreen.V427.Id.AnyGuildOrDmId (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ThreadMessageId) Evergreen.V427.MessageView.MessageViewMsg
    | ValidatedE2eePrivateKey String E2eeKeysValid
    | EncryptionFromJs (Result String (Evergreen.V427.Encryption.FromJs (Evergreen.V427.Message.MessageContent (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId))))
    | TypedSlackCookie String
    | TypedSlackTeamsJson String
    | PressedRemoveSlackTeam (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId)
    | PressedSubmitSlackData
    | PressedUnlinkSlackUser (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId)
    | PressedReloadSlackUser (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId)


type AdminStatusLoginData
    = IsAdminLoginData Evergreen.V427.Pages.Admin.InitAdminData
    | IsAdminButNoData
    | IsNotAdminLoginData


type alias LoginData =
    { session : Evergreen.V427.UserSession.UserSession
    , currentlyViewing : Evergreen.V427.UserSession.Viewing
    , adminData : AdminStatusLoginData
    , twoFactorAuthenticationEnabled : Maybe Effect.Time.Posix
    , guilds : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) Evergreen.V427.LocalState.FrontendGuild
    , dmChannels : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.DmChannel.FrontendDmChannel
    , discordDmChannels : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) Evergreen.V427.DmChannel.DiscordFrontendDmChannel
    , discordGuilds : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) Evergreen.V427.LocalState.DiscordFrontendGuild
    , slackWorkspaces : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) Evergreen.V427.LocalState.SlackFrontendWorkspace
    , slackDmChannels : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.DmChannelId) Evergreen.V427.LocalState.SlackFrontendDmChannel
    , slackUsers : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) Evergreen.V427.UserSession.SlackFrontendUser
    , linkedSlackUsers : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId)
    , slackUsersNeedingAuth : SeqSet.SeqSet (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId)
    , user : Evergreen.V427.User.FrontendCurrentUser
    , otherUsers : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.User.FrontendUser
    , discordUsers : Evergreen.V427.LinkedAndOtherDiscordUsers.LinkedAndOtherDiscordUsers
    , otherSessions : SeqDict.SeqDict Evergreen.V427.SessionIdHash.SessionIdHash Evergreen.V427.UserSession.FrontendUserSession
    , publicVapidKey : String
    , textEditor : Evergreen.V427.TextEditor.LocalState
    , stickers : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.StickerId) Evergreen.V427.Sticker.StickerData
    , customEmojis : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId) Evergreen.V427.CustomEmoji.CustomEmojiData
    , voiceChatPeers : SeqDict.SeqDict Evergreen.V427.Call.CallId (Evergreen.V427.NonemptyDict.NonemptyDict ( Evergreen.V427.Id.Id Evergreen.V427.Id.UserId, Effect.Lamdera.ClientId ) Evergreen.V427.Call.RemoteCallData)
    , callRecordings : SeqDict.SeqDict Evergreen.V427.Call.CallId Evergreen.V427.Call.RecordingStatus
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
    | PublicGoMatch_Loaded Evergreen.V427.Go.PublicGoMatchData Evergreen.V427.Go.GameModel
    | PublicGoMatch_Missing


type alias LoadingFrontend =
    { navigationKey : Effect.Browser.Navigation.Key
    , clientId : Maybe Effect.Lamdera.ClientId
    , route : Evergreen.V427.Route.Route
    , windowSize : Evergreen.V427.Coord.Coord Evergreen.V427.CssPixels.CssPixels
    , time : Maybe Effect.Time.Posix
    , loginStatus : LoadStatus
    , loginType : LoginType
    , startupData : Maybe Evergreen.V427.Ports.StartupData
    , publicGoMatch : PublicGoMatch
    , popSound : Result Evergreen.V427.Audio.LoadError Evergreen.V427.Audio.Source
    }


type alias ChannelDataToEncrypt =
    { channel : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.Message.MessageContent (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId))
    , threads : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ThreadMessageId) (Evergreen.V427.Message.MessageContent (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId)))
    }


type alias ChannelDataToDecrypt =
    { channel : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.Encryption.EncryptedData (Evergreen.V427.Message.MessageContent (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId)))
    , threads : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.NonemptyDict.NonemptyDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ThreadMessageId) (Evergreen.V427.Encryption.EncryptedData (Evergreen.V427.Message.MessageContent (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId))))
    }


type LocalChange
    = Local_Invalid
    | Local_Admin Evergreen.V427.Pages.Admin.AdminChange
    | Local_SendMessage Effect.Time.Posix Effect.Time.Zone Evergreen.V427.Id.GuildOrDmId String.Nonempty.NonemptyString Evergreen.V427.Message.ThreadRouteWithRepliedTo (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId) Evergreen.V427.FileStatus.Attachment) (List Evergreen.V427.Emoji.EmojiOrCustomEmoji)
    | Local_Discord_SendMessage Effect.Time.Posix Effect.Time.Zone Evergreen.V427.Id.DiscordGuildOrDmId String.Nonempty.NonemptyString Evergreen.V427.Id.ThreadRouteWithMaybeMessage (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId) Evergreen.V427.FileStatus.Attachment)
    | Local_Slack_SendMessage Effect.Time.Posix Effect.Time.Zone Evergreen.V427.Id.SlackGuildOrDmId Evergreen.V427.Id.ThreadRoute String.Nonempty.NonemptyString (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId) Evergreen.V427.FileStatus.Attachment)
    | Local_Slack_SendEditMessage Effect.Time.Posix Effect.Time.Zone Evergreen.V427.Id.SlackGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage String.Nonempty.NonemptyString
    | Local_Slack_UnlinkUser (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId)
    | Local_Slack_ReloadUser (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId)
    | Local_NewChannel Effect.Time.Posix (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) Evergreen.V427.ChannelName.ChannelName Evergreen.V427.ChannelDescription.ChannelDescription
    | Local_EditChannel (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId) Evergreen.V427.ChannelName.ChannelName Evergreen.V427.ChannelDescription.ChannelDescription
    | Local_DeleteChannel (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId)
    | Local_EditGuildName (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) Evergreen.V427.GuildName.GuildName
    | Local_DeleteGuild (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId)
    | Local_LeaveGuild (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId)
    | Local_NewInviteLink Effect.Time.Posix (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.UserSession.ToBeFilledInByBackend (Evergreen.V427.SecretId.SecretId Evergreen.V427.Id.InviteLinkId))
    | Local_DeleteInviteLink (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.SecretId.SecretId Evergreen.V427.Id.InviteLinkId)
    | Local_BanMember (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    | Local_NewGuild Effect.Time.Posix Evergreen.V427.GuildName.GuildName (Evergreen.V427.UserSession.ToBeFilledInByBackend (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId))
    | Local_MemberTyping Effect.Time.Posix ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.ThreadRoute )
    | Local_AddReactionEmoji Evergreen.V427.Id.AnyGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage Evergreen.V427.Emoji.EmojiOrCustomEmoji
    | Local_RemoveReactionEmoji Evergreen.V427.Id.AnyGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage Evergreen.V427.Emoji.EmojiOrCustomEmoji
    | Local_SendEditMessage Effect.Time.Posix Effect.Time.Zone Evergreen.V427.Id.GuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage String.Nonempty.NonemptyString (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId) Evergreen.V427.FileStatus.Attachment)
    | Local_Discord_SendEditGuildMessage Effect.Time.Posix Effect.Time.Zone (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.Id.ThreadRouteWithMessage String.Nonempty.NonemptyString
    | Local_Discord_SendEditDmMessage Effect.Time.Posix Effect.Time.Zone Evergreen.V427.Id.Viewing_DiscordDmId (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) String.Nonempty.NonemptyString
    | Local_MemberEditTyping Effect.Time.Posix Evergreen.V427.Id.AnyGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage
    | Local_SetLastViewed Evergreen.V427.Id.AnyGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage
    | Local_DeleteMessage Evergreen.V427.Id.AnyGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage
    | Local_CurrentlyViewing
        { markMessagesAsViewed : Bool
        }
        Evergreen.V427.SetViewing.SetViewing
    | Local_SetName Evergreen.V427.PersonName.PersonName
    | Local_LoadChannelMessages Evergreen.V427.Id.GuildOrDmId (Evergreen.V427.VisibleMessages.PageRequest Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.UserSession.ToBeFilledInByBackend Evergreen.V427.DmChannel.LoadedMessages)
    | Local_LoadThreadMessages Evergreen.V427.Id.GuildOrDmId (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.VisibleMessages.PageRequest Evergreen.V427.Id.ThreadMessageId) (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ThreadMessageId) (Evergreen.V427.Message.Message Evergreen.V427.Id.ThreadMessageId (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId))))
    | Local_Slack_LoadChannelMessages Evergreen.V427.Id.SlackGuildOrDmId (Evergreen.V427.VisibleMessages.PageRequest Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.Message.Message Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId))))
    | Local_Slack_LoadThreadMessages Evergreen.V427.Id.SlackGuildOrDmId (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.VisibleMessages.PageRequest Evergreen.V427.Id.ThreadMessageId) (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ThreadMessageId) (Evergreen.V427.Message.Message Evergreen.V427.Id.ThreadMessageId (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId))))
    | Local_Discord_LoadChannelMessages Evergreen.V427.Id.DiscordGuildOrDmId (Evergreen.V427.VisibleMessages.PageRequest Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.Message.Message Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId))))
    | Local_Discord_LoadThreadMessages Evergreen.V427.Id.DiscordGuildOrDmId (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.VisibleMessages.PageRequest Evergreen.V427.Id.ThreadMessageId) (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ThreadMessageId) (Evergreen.V427.Message.Message Evergreen.V427.Id.ThreadMessageId (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId))))
    | Local_SetGuildNotificationLevel (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) Evergreen.V427.User.NotificationLevel
    | Local_SetDiscordGuildNotificationLevel (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) Evergreen.V427.User.NotificationLevel
    | Local_SetSlackWorkspaceNotificationLevel (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) Evergreen.V427.User.NotificationLevel
    | Local_SetNotificationMode Evergreen.V427.UserSession.NotificationMode
    | Local_ExpandUserOptionSection
        Evergreen.V427.UserSession.UserOptionSection
        { collapseOthers : Bool
        }
    | Local_CollapseUserOptionSection Evergreen.V427.UserSession.UserOptionSection
    | Local_SetSheepGameQuestions (Evergreen.V427.IdArray.IdArray Evergreen.V427.Id.QuestionId Evergreen.V427.UserSession.SheepGameQuestion)
    | Local_SetEmailNotifications Evergreen.V427.User.EmailNotifications
    | Local_SetEmbedVisibility Evergreen.V427.User.EmbedVisibility
    | Local_SetDeletedMessageVisibility Evergreen.V427.User.DeletedMessageVisibility
    | Local_ScheduleAccountDeletion Effect.Time.Posix
    | Local_CancelAccountDeletion
    | Local_RegisterPushSubscription Effect.Time.Posix Evergreen.V427.Ports.RegisterPushSubscription
    | Local_TextEditor Evergreen.V427.TextEditor.LocalChange
    | Local_UnlinkDiscordUser (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
    | Local_StartReloadingDiscordUser Effect.Time.Posix (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
    | Local_LinkDiscordAcknowledgementIsChecked Bool
    | Local_LinkSlackAcknowledgementIsChecked Bool
    | Local_SetDomainWhitelist Bool Evergreen.V427.RichText.Domain
    | Local_SetEmojiSkinTone (Maybe Evergreen.V427.Emoji.SkinTone)
    | Local_SetUserColor Evergreen.V427.UserColor.UserColor
    | Local_AddCustomEmojisAndStickersToUser (SeqSet.SeqSet (Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId)) (SeqSet.SeqSet (Evergreen.V427.Id.Id Evergreen.V427.Id.StickerId))
    | Local_VoiceChatChange Evergreen.V427.Call.LocalChange
    | Local_Game Evergreen.V427.Id.GuildOrDmId Evergreen.V427.Game.LocalChange
    | Local_Drawing Evergreen.V427.Id.AnyGuildOrDmId Evergreen.V427.Drawing.AnchorType Evergreen.V427.Drawing.LocalChange
    | Local_SetMuteChannel (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId) Evergreen.V427.MuteSettings.IsMuted
    | Local_SetMuteThread (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.MuteSettings.IsMuted
    | Local_SetMuteDiscordChannel (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.MuteSettings.IsMuted
    | Local_SetMuteDiscordThread (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.MuteSettings.IsMuted
    | Local_SetMuteGuild (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) Evergreen.V427.MuteSettings.IsMuted
    | Local_SetMuteDiscordGuild (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) Evergreen.V427.MuteSettings.IsMuted
    | Local_SetMuteSlackWorkspace (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) Evergreen.V427.MuteSettings.IsMuted
    | Local_SetMuteSlackChannel (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId) Evergreen.V427.MuteSettings.IsMuted
    | Local_SetMuteSlackThread (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.MuteSettings.IsMuted
    | Local_SetMuteDiscordDm (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) Evergreen.V427.MuteSettings.IsMuted
    | Local_SetMuteSlackDm (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.DmChannelId) Evergreen.V427.MuteSettings.IsMuted
    | Local_SetMuteSlackDmThread (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.DmChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.MuteSettings.IsMuted
    | Local_RequestE2ee Evergreen.V427.Id.Viewing_DmId
    | Local_DeclineE2eeRequestAsInitiator Evergreen.V427.Id.Viewing_DmId
    | Local_DeclineE2eeRequest Evergreen.V427.Id.Viewing_DmId
    | Local_SetPublicKey Evergreen.V427.X25519.PublicKey (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict Evergreen.V427.Id.Viewing_DmId ChannelDataToEncrypt))
    | Local_EncryptOldMessages Evergreen.V427.Id.Viewing_DmId (List ( Evergreen.V427.Id.ThreadRouteWithMessage, SeqSet.SeqSet Evergreen.V427.FileStatus.FileHash, Evergreen.V427.Encryption.EncryptedData (Evergreen.V427.Message.MessageContent (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId)) ))
    | Local_DisableE2ee Evergreen.V427.Id.Viewing_DmId (Evergreen.V427.UserSession.ToBeFilledInByBackend ChannelDataToDecrypt)
    | Local_DecryptOldMessages Evergreen.V427.Id.Viewing_DmId Effect.Time.Posix (List ( Evergreen.V427.Id.ThreadRouteWithMessage, Evergreen.V427.Message.MessageContent (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId) ))
    | Local_SetE2eeRisksAccepted Bool
    | Local_SetGuildOrder (List Evergreen.V427.Id.AnyGuildId)
    | Local_AcceptE2ee Evergreen.V427.Id.Viewing_DmId Effect.Time.Posix (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict Evergreen.V427.Id.Viewing_DmId ChannelDataToEncrypt))
    | Local_SendEncryptedMessage Effect.Time.Posix Evergreen.V427.Id.Viewing_DmId (SeqSet.SeqSet Evergreen.V427.FileStatus.FileHash) (Evergreen.V427.Encryption.EncryptedData (Evergreen.V427.Message.MessageContent (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId))) (Evergreen.V427.Encryption.EncryptedData String) Evergreen.V427.Message.ThreadRouteWithRepliedTo
    | Local_SendEncryptedEditMessage Effect.Time.Posix Evergreen.V427.Id.Viewing_DmId Evergreen.V427.Id.ThreadRouteWithMessage (SeqSet.SeqSet Evergreen.V427.FileStatus.FileHash) (Evergreen.V427.Encryption.EncryptedData (Evergreen.V427.Message.MessageContent (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId)))


type RepliedToData
    = NoReplyData
    | RepliedToMessage (Evergreen.V427.Message.Message Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId))
    | RepliedToThreadMessage (Evergreen.V427.Message.Message Evergreen.V427.Id.ThreadMessageId (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId))
    | RepliedToGame Evergreen.V427.Game.LoadedMatch


type ServerChange
    = Server_SendMessage
        { senderId : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
        , sender : Evergreen.V427.User.FrontendUser
        , sentAt : Effect.Time.Posix
        , guildOrDmId : Evergreen.V427.Id.GuildOrDmId
        , content : List.Nonempty.Nonempty (Evergreen.V427.RichText.RichText (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId))
        , threadRoute : Evergreen.V427.Message.ThreadRouteWithRepliedTo
        , attachedFiles : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId) Evergreen.V427.FileStatus.Attachment
        , stickers : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.StickerId) Evergreen.V427.Sticker.StickerData
        , repliedToData : RepliedToData
        }
    | Server_Slack_SendMessage Effect.Time.Posix Evergreen.V427.Id.SlackGuildOrDmId Evergreen.V427.Id.ThreadRoute (List.Nonempty.Nonempty (Evergreen.V427.RichText.RichText (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId))) (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId) Evergreen.V427.FileStatus.Attachment) (Maybe (Evergreen.V427.Message.Message Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId)))
    | Server_Slack_EditMessage Effect.Time.Posix (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) Evergreen.V427.Id.SlackGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage (List.Nonempty.Nonempty (Evergreen.V427.RichText.RichText (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId)))
    | Server_Slack_DeleteMessage Evergreen.V427.Id.SlackGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage
    | Server_Slack_UnlinkUser (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId)
    | Server_Slack_UserLoaded (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) Evergreen.V427.UserSession.SlackFrontendUser
    | Server_Slack_WorkspaceRenamed (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) String
    | Server_Slack_ChannelRenamed (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId) Evergreen.V427.ChannelName.ChannelName
    | Server_Slack_NeedsAuthAgain (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId)
    | Server_Slack_GotMessageEmbed Evergreen.V427.Id.SlackGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage ( Url.Url, Result () Evergreen.V427.Embed.EmbedData )
    | Server_Slack_LinkedUserLoaded
        (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId)
        (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId)
        { workspaces : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) Evergreen.V427.LocalState.SlackFrontendWorkspace
        , dmChannels : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.DmChannelId) Evergreen.V427.LocalState.SlackFrontendDmChannel
        , users : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) Evergreen.V427.UserSession.SlackFrontendUser
        , customEmojis : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId) Evergreen.V427.CustomEmoji.CustomEmojiData
        , markNewDmsAsViewed : Bool
        }
    | Server_Slack_CustomEmojisLoaded (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId) Evergreen.V427.CustomEmoji.CustomEmojiData)
    | Server_Slack_CustomEmojiAdded (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) (Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId) Evergreen.V427.CustomEmoji.CustomEmojiData
    | Server_Slack_AddReactionEmoji (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) Evergreen.V427.Id.SlackGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage Evergreen.V427.Emoji.EmojiOrCustomEmoji
    | Server_Slack_RemoveReactionEmoji (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) Evergreen.V427.Id.SlackGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage Evergreen.V427.Emoji.EmojiOrCustomEmoji
    | Server_Discord_SendMessage Effect.Time.Posix Evergreen.V427.Id.DiscordGuildOrDmId Evergreen.V427.UserSession.DiscordFrontendUser (List.Nonempty.Nonempty (Evergreen.V427.RichText.RichText (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId))) Evergreen.V427.Id.ThreadRouteWithMaybeMessage (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId) Evergreen.V427.FileStatus.Attachment) (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.StickerId) Evergreen.V427.Sticker.StickerData)
    | Server_NewChannel Effect.Time.Posix (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) Evergreen.V427.ChannelName.ChannelName Evergreen.V427.ChannelDescription.ChannelDescription
    | Server_ImportedChannel (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId) Evergreen.V427.LocalState.FrontendChannel
    | Server_EditChannel (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId) Evergreen.V427.ChannelName.ChannelName Evergreen.V427.ChannelDescription.ChannelDescription
    | Server_DeleteChannel (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId)
    | Server_EditGuildName (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) Evergreen.V427.GuildName.GuildName
    | Server_DeleteGuild (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId)
    | Server_NewInviteLink Effect.Time.Posix (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.SecretId.SecretId Evergreen.V427.Id.InviteLinkId)
    | Server_DeleteInviteLink (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.SecretId.SecretId Evergreen.V427.Id.InviteLinkId)
    | Server_MemberJoined Effect.Time.Posix (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) Evergreen.V427.User.FrontendUser
    | Server_MemberLeft (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId)
    | Server_YouJoinedGuildByInvite
        (Result
            Evergreen.V427.LocalState.JoinGuildError
            { guildId : Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId
            , guild : Evergreen.V427.LocalState.FrontendGuild
            , owner : Evergreen.V427.User.FrontendUser
            , members : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.User.FrontendUser
            }
        )
    | Server_MemberTyping Effect.Time.Posix (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.Id.GuildOrDmId Evergreen.V427.Id.ThreadRoute
    | Server_DiscordGuildMemberTyping Effect.Time.Posix (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.Id.ThreadRoute
    | Server_DiscordDmMemberTyping Effect.Time.Posix (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId)
    | Server_AddReactionEmoji (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.Id.GuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage Evergreen.V427.Emoji.EmojiOrCustomEmoji
    | Server_CallRecordingStarted Evergreen.V427.Id.GuildOrDmId (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Effect.Time.Posix (Evergreen.V427.NonemptySet.NonemptySet (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId))
    | Server_CallRecordingUploadProgress Evergreen.V427.Id.GuildOrDmId (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.Message.CallRecordingFile (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId))
    | Server_CallRecordingUploadFinished Evergreen.V427.Id.GuildOrDmId (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    | Server_CallRecordingZipBuilt Evergreen.V427.Id.GuildOrDmId (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.Message.CallRecordingZip
    | Server_RemoveReactionEmoji (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.Id.GuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage Evergreen.V427.Emoji.EmojiOrCustomEmoji
    | Server_DiscordAddReactionGuildEmoji (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.Id.ThreadRouteWithMessage Evergreen.V427.Emoji.EmojiOrCustomEmoji
    | Server_DiscordAddReactionDmEmoji (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.Emoji.EmojiOrCustomEmoji
    | Server_DiscordRemoveReactionGuildEmoji (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.Id.ThreadRouteWithMessage Evergreen.V427.Emoji.EmojiOrCustomEmoji
    | Server_DiscordRemoveReactionDmEmoji (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.Emoji.EmojiOrCustomEmoji
    | Server_SendEditMessage Effect.Time.Posix (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.Id.GuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage (List.Nonempty.Nonempty (Evergreen.V427.RichText.RichText (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId))) (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId) Evergreen.V427.FileStatus.Attachment)
    | Server_DiscordSendEditGuildMessage Effect.Time.Posix (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.Id.ThreadRouteWithMessage (List.Nonempty.Nonempty (Evergreen.V427.RichText.RichText (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId))) Evergreen.V427.Message.ChangeAttachments
    | Server_DiscordSendEditDmMessage Effect.Time.Posix Evergreen.V427.Id.Viewing_DiscordDmId (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (List.Nonempty.Nonempty (Evergreen.V427.RichText.RichText (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId))) Evergreen.V427.Message.ChangeAttachments
    | Server_MemberEditTyping Effect.Time.Posix (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.Id.AnyGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage
    | Server_DeleteMessage Evergreen.V427.Id.AnyGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage
    | Server_DiscordDeleteGuildMessage (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.Id.ThreadRouteWithMessage
    | Server_DiscordForumPostDeleted (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId)
    | Server_DiscordDeleteDmMessage (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId)
    | Server_SetName (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.PersonName.PersonName
    | Server_SetUserColor (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.UserColor.UserColor
    | Server_SetUserIcon (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Maybe Evergreen.V427.FileStatus.FileHash)
    | Server_SetGuildIcon (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Maybe Evergreen.V427.FileStatus.FileHash)
    | Server_PushNotificationsReset String
    | Server_SetGuildNotificationLevel (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) Evergreen.V427.User.NotificationLevel
    | Server_SetDiscordGuildNotificationLevel (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) Evergreen.V427.User.NotificationLevel
    | Server_SetSlackWorkspaceNotificationLevel (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) Evergreen.V427.User.NotificationLevel
    | Server_PushNotificationFailed Evergreen.V427.Ports.SubscribeData Effect.Http.Error
    | Server_NewSession Evergreen.V427.SessionIdHash.SessionIdHash Evergreen.V427.UserSession.FrontendUserSession
    | Server_LoggedOut Evergreen.V427.SessionIdHash.SessionIdHash
    | Server_CurrentlyViewing Evergreen.V427.SessionIdHash.SessionIdHash Effect.Lamdera.ClientId Evergreen.V427.UserSession.Viewing
    | Server_ClientDisconnected Evergreen.V427.SessionIdHash.SessionIdHash Effect.Lamdera.ClientId Effect.Time.Posix
    | Server_TextEditor Evergreen.V427.TextEditor.ServerChange
    | Server_LinkDiscordUser (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) Evergreen.V427.LinkedAndOtherDiscordUsers.DiscordFrontendCurrentUser
    | Server_UnlinkDiscordUser (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
    | Server_DiscordChannelCreated (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Bool Evergreen.V427.ChannelName.ChannelName (Evergreen.V427.Discord.OptionalData (Maybe String)) (List Evergreen.V427.Discord.Overwrite) Int (Maybe (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId))
    | Server_DiscordDmChannelCreated
        (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId)
        (Evergreen.V427.NonemptyDict.NonemptyDict
            (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
            { messagesSent : Int
            }
        )
    | Server_DiscordDmChannelRecipientRemoved (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
    | Server_DiscordNeedsAuthAgain (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
    | Server_DiscordUserLoadingDataIsDone
        (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
        (Result
            Effect.Time.Posix
            { discordGuilds : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) Evergreen.V427.LocalState.DiscordFrontendGuild
            , discordDms : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) Evergreen.V427.DmChannel.DiscordFrontendDmChannel
            , discordUsers : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) Evergreen.V427.UserSession.DiscordFrontendUser
            , markEverythingAsViewed : Bool
            }
        )
    | Server_StartReloadingDiscordUser Effect.Time.Posix (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
    | Server_LoadingDiscordChannelChanged (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Maybe (Evergreen.V427.LocalState.LoadingDiscordChannel Int))
    | Server_LoadAdminData Evergreen.V427.Pages.Admin.InitAdminData
    | Server_NewLog Effect.Time.Posix Evergreen.V427.Log.Log
    | Server_BackupGenerated Evergreen.V427.LocalState.LastBackup
    | Server_GotGuildMessageEmbed (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId) Evergreen.V427.Id.ThreadRouteWithMessage ( Url.Url, Result () Evergreen.V427.Embed.EmbedData )
    | Server_GotDmMessageEmbed (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.Id.ThreadRouteWithMessage ( Url.Url, Result () Evergreen.V427.Embed.EmbedData )
    | Server_GotDiscordGuildMessageEmbed (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.Id.ThreadRouteWithMessage ( Url.Url, Result () Evergreen.V427.Embed.EmbedData )
    | Server_GotDiscordDmMessageEmbed (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) ( Url.Url, Result () Evergreen.V427.Embed.EmbedData )
    | Server_DiscordGuildJoinedOrCreated (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) Evergreen.V427.LocalState.DiscordFrontendGuild
    | Server_DiscordGuildLeftOrDeleted (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId)
    | Server_DiscordUpdateChannel (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) (Evergreen.V427.Discord.OptionalData (Maybe String)) (Evergreen.V427.Discord.OptionalData (Maybe String)) (List Evergreen.V427.Discord.Overwrite) Int (Maybe (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId))
    | Server_DiscordChannelDeleted (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId)
    | Server_DiscordUpdateCategory (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.LocalState.DiscordCategory
    | Server_DiscordCategoryDeleted (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId)
    | Server_DiscordUpdateGuild (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) Evergreen.V427.GuildName.GuildName (Maybe Evergreen.V427.FileStatus.FileHash) (SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.RoleId) Evergreen.V427.LocalState.DiscordRole)
    | Server_DiscordUpdateRole (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.RoleId) Evergreen.V427.LocalState.DiscordRole
    | Server_DiscordUpdateGuildCustomEmojis (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (SeqSet.SeqSet (Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId))
    | Server_UpdateDiscordMembers
        (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId)
        (Evergreen.V427.MembersAndOwner.MembersAndOwner
            (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
            { joinedAt : Maybe Effect.Time.Posix
            , roles : SeqSet.SeqSet (Evergreen.V427.Discord.Id Evergreen.V427.Discord.RoleId)
            }
        )
    | Server_DiscordGuildMemberJoined Effect.Time.Posix (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) Evergreen.V427.PersonName.PersonName Evergreen.V427.UserColor.UserColor
    | Server_LinkedDiscordUserStickersLoaded (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.StickerId) Evergreen.V427.Sticker.StickerData)
    | Server_LinkedDiscordUserCustomEmojisLoaded (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId) Evergreen.V427.CustomEmoji.CustomEmojiData)
    | Server_VoiceChatChange Evergreen.V427.Call.ServerChange
    | Server_Game (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.Id.GuildOrDmId Evergreen.V427.Game.LocalChange
    | Server_Drawing (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.Id.AnyGuildOrDmId Evergreen.V427.Drawing.AnchorType Evergreen.V427.Drawing.LocalChange
    | Server_SetMuteChannel (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId) Evergreen.V427.MuteSettings.IsMuted
    | Server_SetMuteThread (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.MuteSettings.IsMuted
    | Server_SetMuteDiscordChannel (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.MuteSettings.IsMuted
    | Server_SetMuteDiscordThread (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.MuteSettings.IsMuted
    | Server_SetMuteGuild (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) Evergreen.V427.MuteSettings.IsMuted
    | Server_SetGuildOrder (List Evergreen.V427.Id.AnyGuildId)
    | Server_SetMuteDiscordGuild (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) Evergreen.V427.MuteSettings.IsMuted
    | Server_SetMuteSlackWorkspace (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) Evergreen.V427.MuteSettings.IsMuted
    | Server_SetMuteSlackChannel (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId) Evergreen.V427.MuteSettings.IsMuted
    | Server_SetMuteSlackThread (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.MuteSettings.IsMuted
    | Server_SetMuteDiscordDm (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) Evergreen.V427.MuteSettings.IsMuted
    | Server_SetMuteSlackDm (Evergreen.V427.Slack.Id Evergreen.V427.Slack.DmChannelId) Evergreen.V427.MuteSettings.IsMuted
    | Server_SetMuteSlackDmThread (Evergreen.V427.Slack.Id Evergreen.V427.Slack.DmChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.MuteSettings.IsMuted
    | Server_DiscordAvatarsLoaded (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) Evergreen.V427.UserSession.DiscordFrontendUser
    | Server_E2eeRequested Evergreen.V427.Id.Viewing_DmId ( Evergreen.V427.Id.Id Evergreen.V427.Id.UserId, Evergreen.V427.SessionIdHash.SessionIdHash )
    | Server_E2eeRequestCancelled Evergreen.V427.Id.Viewing_DmId
    | Server_E2eeRequestDeclined Evergreen.V427.Id.Viewing_DmId (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    | Server_E2eeAccepted Evergreen.V427.Id.Viewing_DmId Effect.Time.Posix
    | Server_SetPublicKey (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.X25519.PublicKey
    | Server_SendEncryptedMessage
        { senderId : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
        , sender : Evergreen.V427.User.FrontendUser
        , sentAt : Effect.Time.Posix
        , id : Evergreen.V427.Id.Viewing_DmId
        , content : Evergreen.V427.Encryption.EncryptedData (Evergreen.V427.Message.MessageContent (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId))
        , threadRoute : Evergreen.V427.Message.ThreadRouteWithRepliedTo
        , fileHashes : SeqSet.SeqSet Evergreen.V427.FileStatus.FileHash
        , repliedToData : RepliedToData
        }
    | Server_SendEncryptedEditMessage Effect.Time.Posix (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.Id.Viewing_DmId Evergreen.V427.Id.ThreadRouteWithMessage (SeqSet.SeqSet Evergreen.V427.FileStatus.FileHash) (Evergreen.V427.Encryption.EncryptedData (Evergreen.V427.Message.MessageContent (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId)))
    | Server_DisableE2ee Effect.Time.Posix (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.Id.Viewing_DmId


type LocalMsg
    = LocalChange (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) LocalChange
    | ServerChange ServerChange


type alias EditMessage =
    { messageIndex : Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId
    , text : String
    , attachedFiles : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId) Evergreen.V427.FileStatus.FileStatus
    }


type MessageHoverMobileMode
    = MessageMenuClosing (Quantity.Quantity Float Evergreen.V427.CssPixels.CssPixels) (Maybe EditMessage)
    | MessageMenuOpening
        { offset : Quantity.Quantity Float Evergreen.V427.CssPixels.CssPixels
        , targetOffset : Quantity.Quantity Float Evergreen.V427.CssPixels.CssPixels
        }
    | MessageMenuDragging
        { offset : Quantity.Quantity Float Evergreen.V427.CssPixels.CssPixels
        , previousOffset : Quantity.Quantity Float Evergreen.V427.CssPixels.CssPixels
        , time : Effect.Time.Posix
        }
    | MessageMenuFixed (Quantity.Quantity Float Evergreen.V427.CssPixels.CssPixels)


type alias MessageMenuExtraOptions =
    { position : Evergreen.V427.Coord.Coord Evergreen.V427.CssPixels.CssPixels
    , guildOrDmId : Evergreen.V427.Id.AnyGuildOrDmId
    , isThreadStarter : Bool
    , threadRoute : Evergreen.V427.Id.ThreadRouteWithMessage
    , mobileMode : MessageHoverMobileMode
    , imageUrl : Maybe String
    , linkUrl : Maybe String
    }


type MessageHover
    = NoMessageHover
    | MessageHover Evergreen.V427.Id.AnyGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage
    | MessageMenu MessageMenuExtraOptions
    | ReactionPopup Evergreen.V427.Id.AnyGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage Int


type EmojiSelector
    = EmojiSelectorHidden
    | EmojiSelectorForReaction Evergreen.V427.Id.AnyGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage
    | EmojiSelectorForMessage (Maybe Evergreen.V427.Range.Range)
    | EmojiSelectorForEditMessage (Evergreen.V427.Coord.Coord Evergreen.V427.CssPixels.CssPixels) (Maybe Evergreen.V427.Range.Range)
    | EmojiSelectorForSheepGameInput Evergreen.V427.SheepGame.Input (Evergreen.V427.Coord.Coord Evergreen.V427.CssPixels.CssPixels) (Maybe Evergreen.V427.Range.Range)
    | EmojiSelectorForSheepGameReaction Evergreen.V427.Id.GuildOrDmId (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.SheepGame.ReactionTarget
    | EmojiSelectorForWordSpellingGameReaction Evergreen.V427.Id.GuildOrDmId (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.WordSpellingGame.ReactionTarget


type alias RevealedSpoilers =
    { messages : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.NonemptySet.NonemptySet Int)
    , threadMessages : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ThreadMessageId) (Evergreen.V427.NonemptySet.NonemptySet Int))
    }


type LinkSlackWorkspaceError
    = SlackWorkspaceHttpError Evergreen.V427.Slack.HttpError
    | SlackLinkLimitReached


type LinkSlackResult
    = SlackLinkingDisabled
    | LoadedSlackWorkspaces (List.Nonempty.Nonempty (Result LinkSlackWorkspaceError String))


type alias GuildOrderDrag =
    { guildId : Evergreen.V427.Id.AnyGuildId
    , startIndex : Int
    , startY : Float
    , currentY : Float
    }


type alias UserOptionsModel =
    { name : Evergreen.V427.Editable.Model
    , domainWhitelistInput : String
    , debugData :
        Maybe
            { data : String
            , loadedAt : Effect.Time.Posix
            }
    , color : Maybe Evergreen.V427.UserColor.Selection
    , e2eeKeysValid : E2eeKeysValid
    , privateKeyText : String
    , slackCookie : String
    , slackTeamsJson : String
    , removedSlackTeams : SeqSet.SeqSet (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId)
    , pressedSubmitSlackData : Bool
    , linkSlackResult : Maybe LinkSlackResult
    , guildOrderDrag : Maybe GuildOrderDrag
    }


type FileDrag
    = NoFileDrag (Maybe Effect.Time.Posix)
    | FileDragging Effect.Time.Posix Evergreen.V427.OneOrGreater.OneOrGreater


type alias PendingEncryptedMessage =
    { otherUserId : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
    , threadRoute : Evergreen.V427.Message.ThreadRouteWithRepliedTo
    , contentAndEmbeds : Evergreen.V427.Message.MessageContent (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId)
    , draft : String.Nonempty.NonemptyString
    , replyTo : Maybe (Evergreen.V427.Message.RepliedTo Evergreen.V427.Id.ChannelMessageId)
    , filesToUpload : Maybe (Evergreen.V427.NonemptyDict.NonemptyDict (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId) Evergreen.V427.FileStatus.FileStatus)
    }


type alias PendingDecryptedMessage =
    { hash : Evergreen.V427.Encryption.BytesHash
    , id : Evergreen.V427.Id.Viewing_DmId
    , senderId : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
    , threadRoute : Evergreen.V427.Message.ThreadRouteWithRepliedTo
    }


type alias PendingDecryptedManyMessages =
    { messageHashes : List Evergreen.V427.Encryption.BytesHash
    , shiftScrollFrom : Maybe Effect.Browser.Dom.HtmlId
    }


type alias PendingDecryptedOldMessages =
    { id : Evergreen.V427.Id.Viewing_DmId
    , messages : List Evergreen.V427.Id.ThreadRouteWithMessage
    }


type alias PendingEncryptedManyMessages =
    { id : Evergreen.V427.Id.Viewing_DmId
    , messages : List ( Evergreen.V427.Id.ThreadRouteWithMessage, Evergreen.V427.Message.MessageContent (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId) )
    }


type alias PendingEncryptedEdit =
    { id : Evergreen.V427.Id.Viewing_DmId
    , threadRoute : Evergreen.V427.Id.ThreadRouteWithMessage
    , contentAndEmbeds : Evergreen.V427.Message.MessageContent (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId)
    }


type alias PendingEncryptedFile =
    { guildOrDmId : ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.ThreadRoute )
    , fileId : Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId
    }


type alias EncryptionRequests =
    { pendingEncryptedMessages : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Encryption.EncryptManyRequestId) PendingEncryptedMessage
    , nextEncryptionRequestId : Evergreen.V427.Id.Id Evergreen.V427.Encryption.EncryptRequestId
    , pendingDecryptedMessages : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Encryption.DecryptRequestId) PendingDecryptedMessage
    , nextDecryptionRequestId : Evergreen.V427.Id.Id Evergreen.V427.Encryption.DecryptRequestId
    , pendingDecryptedManyMessages : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Encryption.DecryptManyRequestId) PendingDecryptedManyMessages
    , pendingDecryptedOldMessages : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Encryption.DecryptManyRequestId) PendingDecryptedOldMessages
    , nextDecryptManyRequestId : Evergreen.V427.Id.Id Evergreen.V427.Encryption.DecryptManyRequestId
    , pendingEncryptedManyMessages : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Encryption.EncryptManyRequestId) PendingEncryptedManyMessages
    , nextEncryptManyRequestId : Evergreen.V427.Id.Id Evergreen.V427.Encryption.EncryptManyRequestId
    , pendingEncryptedEdits : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Encryption.EncryptRequestId) PendingEncryptedEdit
    , pendingEncryptedFiles : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Encryption.EncryptFileRequestId) PendingEncryptedFile
    , nextEncryptFileRequestId : Evergreen.V427.Id.Id Evergreen.V427.Encryption.EncryptFileRequestId
    }


type alias LoggedIn2 =
    { localState : Evergreen.V427.Local.Local LocalMsg Evergreen.V427.LocalState.LocalState
    , admin : Evergreen.V427.Pages.Admin.Model
    , drafts : SeqDict.SeqDict ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.ThreadRoute ) String.Nonempty.NonemptyString
    , newChannelForm : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) NewChannelForm
    , editChannelForm : SeqDict.SeqDict ( Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId, Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId ) EditChannelForm
    , editGuildForm : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) EditGuildForm
    , newGuildForm : Maybe NewGuildForm
    , typingDebouncer : Bool
    , textInputFocus : Maybe Evergreen.V427.MessageInput.TextInputFocus
    , previousTextInputFocus : Maybe Evergreen.V427.MessageInput.TextInputFocus
    , messageHover : MessageHover
    , showEmojiSelector : EmojiSelector
    , editMessage : SeqDict.SeqDict ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.ThreadRoute ) EditMessage
    , replyTo : SeqDict.SeqDict ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.ThreadRoute ) (Evergreen.V427.Message.RepliedTo Evergreen.V427.Id.ChannelMessageId)
    , revealedSpoilers : SeqDict.SeqDict Evergreen.V427.Id.AnyGuildOrDmId RevealedSpoilers
    , sidebarMode : Evergreen.V427.Route.ChannelSidebarMode
    , userOptions : Maybe UserOptionsModel
    , twoFactor : Evergreen.V427.TwoFactorAuthentication.TwoFactorState
    , filesToUpload : SeqDict.SeqDict ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.ThreadRoute ) (Evergreen.V427.NonemptyDict.NonemptyDict (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId) Evergreen.V427.FileStatus.FileStatus)
    , showFileToUploadInfo : Maybe Evergreen.V427.FileStatus.FileDataWithImage
    , isReloading : Bool
    , channelScrollPosition : Evergreen.V427.Scroll.ScrollPosition
    , textEditor : Evergreen.V427.TextEditor.Model
    , profilePictureEditor : Evergreen.V427.ImageEditor.Model
    , guildIconEditor : Maybe ( Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId, Evergreen.V427.ImageEditor.Model )
    , externalLinkWarning : Maybe Url.Url
    , emojiSelector : Evergreen.V427.Emoji.Model
    , voiceChat : Evergreen.V427.Call.Model
    , games : SeqDict.SeqDict Evergreen.V427.Id.GuildOrDmId Evergreen.V427.Game.Model
    , fileDragOverCount : FileDrag
    , drawingMode : Evergreen.V427.Drawing.Model
    , newMessagesWhileNotScrolledToBottom : Int
    , showInviteLinkQrCode : Maybe (Evergreen.V427.SecretId.SecretId Evergreen.V427.Id.InviteLinkId)
    , searchOverlayQuery : String
    , searchOverlaySelection : Int
    , showNewPrivateKey : Maybe Evergreen.V427.X25519.PrivateKey
    , e2eeError : Maybe String
    , e2eePrivateKeyText : String
    , e2eeKeysOnThisDevice : SeqSet.SeqSet (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    , encryptionRequests : EncryptionRequests
    , e2eeSectionsExpanded : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Bool
    , typedTextCounter : Int
    , accountDeletionBannerClosed : Bool
    }


type LoginStatus
    = LoggedIn LoggedIn2
    | NotLoggedIn
        { loginForm : Maybe Evergreen.V427.LoginForm.LoginForm
        , recoveryLogin : Evergreen.V427.RecoveryLogin.Model
        , useInviteAfterLoggedIn : Maybe (Evergreen.V427.SecretId.SecretId Evergreen.V427.Id.InviteLinkId)
        , textInputFocus :
            Maybe
                { htmlId : Effect.Browser.Dom.HtmlId
                , selection : Evergreen.V427.Range.Range
                , direction : Evergreen.V427.Range.SelectionDirection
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
    = LinkDiscordHttpError Evergreen.V427.Discord.HttpError
    | LinkDiscordLimitReached


type ToFrontend
    = CheckLoginResponse LoginType (Result () LoginData)
    | LoginWithTokenResponse LoginResult
    | GetLoginTokenRateLimited
    | SignupsDisabledResponse
    | LoggedOutSession
    | AdminToFrontend Evergreen.V427.Pages.Admin.ToFrontend
    | LocalChangeResponse Evergreen.V427.Local.ChangeId LocalChange
    | ChangeBroadcast LocalMsg
    | TwoFactorAuthenticationToFrontend Evergreen.V427.TwoFactorAuthentication.ToFrontend
    | AiChatToFrontend Evergreen.V427.AiChat.ToFrontend
    | YouConnected Effect.Lamdera.ClientId
    | ReloadDataResponse (Result () LoginData)
    | PeerToPeerDownloadResponse (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.FileStatus.PeerToPeerId (Maybe String)
    | PeerToPeerSendFileRequest Evergreen.V427.FileStatus.PeerToPeerId String
    | LinkDiscordResponse (Result LinkDiscordFailure ())
    | LinkSlackResponse LinkSlackResult
    | ProfilePictureEditorToFrontend Evergreen.V427.ImageEditor.ToFrontend
    | GetPublicGoMatchResponse (Result () Evergreen.V427.Go.PublicGoMatchResponse)
    | ExportChannelResponse
        { fileName : String
        , json : String
        }
    | ImportChannelResponse
        (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId)
        (Result
            ImportChannelError
            { encryptedMessages : Int
            }
        )


type alias LoadedFrontend =
    { navigationKey : Effect.Browser.Navigation.Key
    , clientId : Effect.Lamdera.ClientId
    , route : Evergreen.V427.Route.Route
    , time : Effect.Time.Posix
    , timezone : Effect.Time.Zone
    , windowSize : Evergreen.V427.Coord.Coord Evergreen.V427.CssPixels.CssPixels
    , visualViewportHeight : Int
    , visualViewportTop : Int
    , loginStatus : LoginStatus
    , loginType : LoginType
    , elmUiState : Evergreen.V427.Ui.Anim.State
    , lastCopied : Maybe Evergreen.V427.MyUi.LastCopy
    , drag : Evergreen.V427.Touch.Drag
    , dragPrevious : Evergreen.V427.Touch.Drag
    , aiChatModel : Evergreen.V427.AiChat.FrontendModel
    , pageHasFocus : Bool
    , versionNumber : Maybe Int
    , emojiData : Maybe Evergreen.V427.Emoji.CachedEmojiData
    , publicGoMatch : PublicGoMatch
    , imageViewer : Maybe Evergreen.V427.ImageViewer.Model
    , toFrontendLogs : Maybe (Array.Array ToFrontend)
    , popSound : Result Evergreen.V427.Audio.LoadError Evergreen.V427.Audio.Source
    , startupData : Evergreen.V427.Ports.StartupData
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
    Evergreen.V427.Audio.Model FrontendMsg_ FrontendModel_


type alias WaitingForLoginTokenData =
    { creationTime : Effect.Time.Posix
    , userId : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
    , loginAttempts : Int
    , loginCode : Int
    }


type LoginTokenData
    = WaitingForLoginToken WaitingForLoginTokenData
    | WaitingForTwoFactorToken
        { creationTime : Effect.Time.Posix
        , userId : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
        , loginAttempts : Int
        }
    | WaitingForLoginTokenForSignup
        { creationTime : Effect.Time.Posix
        , emailAddress : Evergreen.V427.EmailAddress.EmailAddress
        , loginAttempts : Int
        , loginCode : Int
        }
    | WaitingForUserDataForSignup
        { creationTime : Effect.Time.Posix
        , emailAddress : Evergreen.V427.EmailAddress.EmailAddress
        }


type alias SlackBackendChannel =
    { name : Evergreen.V427.ChannelName.ChannelName
    , isPrivate : Bool
    , linkedMembers : SeqSet.SeqSet (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId)
    , messages : Evergreen.V427.IdArray.IdArray Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Message.Message Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId))
    , linkedMessageIds : Evergreen.V427.OneToOne.OneToOne (Evergreen.V427.Slack.Id Evergreen.V427.Slack.MessageId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId)
    , threads : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.Thread.SlackBackendThread
    }


type alias SlackBackendWorkspace =
    { name : String
    , domain : String
    , icon : Maybe Evergreen.V427.FileStatus.FileHash
    , channels : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId) SlackBackendChannel
    , customEmojis : SeqDict.SeqDict String (Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId)
    }


type alias SlackBasicUserData =
    { user : Evergreen.V427.Slack.User
    , icon : Maybe Evergreen.V427.FileStatus.FileHash
    }


type alias SlackLinkedUser =
    { user : Evergreen.V427.Slack.User
    , icon : Maybe Evergreen.V427.FileStatus.FileHash
    , linkedTo : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
    , linkedAt : Effect.Time.Posix
    , token : Evergreen.V427.Slack.SlackToken
    , cookie : Evergreen.V427.Slack.SlackCookie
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
    { fileHash : Evergreen.V427.FileStatus.FileHash
    , metadata : Maybe Evergreen.V427.FileStatus.FileMetadata
    }


type alias SlackDmChannel =
    { teamId : Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId
    , members : Evergreen.V427.NonemptySet.NonemptySet (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId)
    , messages : Evergreen.V427.IdArray.IdArray Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Message.Message Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId))
    , linkedMessageIds : Evergreen.V427.OneToOne.OneToOne (Evergreen.V427.Slack.Id Evergreen.V427.Slack.MessageId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId)
    , threads : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.Thread.SlackBackendThread
    }


type alias DiscordAttachmentData =
    { fileHash : Evergreen.V427.FileStatus.FileHash
    , metadata : Maybe Evergreen.V427.FileStatus.FileMetadata
    }


type alias ExportStateProgress =
    { baseModel : Bytes.Bytes
    , remainingGuilds : List ( Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId, Evergreen.V427.LocalState.BackendGuild )
    , remainingGuildChannels : List ( Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId, Evergreen.V427.LocalState.BackendChannel )
    , encodedGuildCount : Int
    , encodedGuilds : List Bytes.Bytes
    , remainingDmChannels : List ( Evergreen.V427.DmChannelId.DmChannelId, Evergreen.V427.DmChannel.BackendDmChannel )
    , encodedDmChannels : List Bytes.Bytes
    , remainingDiscordGuilds : List ( Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId, Evergreen.V427.LocalState.DiscordBackendGuild )
    , remainingDiscordGuildChannels : List ( Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId, Evergreen.V427.LocalState.DiscordBackendChannel )
    , encodedDiscordGuildCount : Int
    , encodedDiscordGuilds : List Bytes.Bytes
    , remainingDiscordDmChannels : List ( Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId, Evergreen.V427.DmChannel.DiscordDmChannel )
    , encodedDiscordDmChannels : List Bytes.Bytes
    }


type alias ExportState =
    { progress : ExportStateProgress
    , exportSubset : Evergreen.V427.Pages.Admin.ExportSubset
    , clientId : Effect.Lamdera.ClientId
    }


type alias LastBackupData =
    { backup : Evergreen.V427.LocalState.LastBackup
    , bytes : Bytes.Bytes
    }


type alias DownloadBackupState =
    { contents : Evergreen.V427.LocalState.BackupContents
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
    { users : Evergreen.V427.NonemptyDict.NonemptyDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.User.BackendUser
    , sessions : SeqDict.SeqDict Effect.Lamdera.SessionId Evergreen.V427.UserSession.UserSession
    , connections : SeqDict.SeqDict Effect.Lamdera.SessionId (Evergreen.V427.NonemptyDict.NonemptyDict Effect.Lamdera.ClientId Evergreen.V427.LocalState.ConnectionData)
    , secretCounter : Int
    , pendingLogins : SeqDict.SeqDict Effect.Lamdera.SessionId LoginTokenData
    , logs :
        Array.Array
            { time : Effect.Time.Posix
            , log : Evergreen.V427.Log.Log
            }
    , emailNotificationsEnabled : Bool
    , lastErrorLogEmail : Effect.Time.Posix
    , twoFactorAuthentication : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.TwoFactorAuthentication.TwoFactorAuthentication
    , twoFactorAuthenticationSetup : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.TwoFactorAuthentication.TwoFactorAuthenticationSetup
    , nextGuildId : Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId
    , guilds : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) Evergreen.V427.LocalState.BackendGuild
    , deletedGuilds : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) Evergreen.V427.LocalState.DeletedBackendGuild
    , isInitialized : Bool
    , discordGuilds : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) Evergreen.V427.LocalState.DiscordBackendGuild
    , orphanedDiscordGuildsLastHour : SeqSet.SeqSet (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId)
    , dmChannels : SeqDict.SeqDict Evergreen.V427.DmChannelId.DmChannelId Evergreen.V427.DmChannel.BackendDmChannel
    , discordDmChannels : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) Evergreen.V427.DmChannel.DiscordDmChannel
    , slackWorkspaces : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) SlackBackendWorkspace
    , slackUsers : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) SlackUserData
    , slackFiles : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.FileId) SlackFileData
    , slackDmChannels : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.DmChannelId) SlackDmChannel
    , orphanedSlackWorkspacesLastHour : SeqSet.SeqSet (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId)
    , orphanedSlackDmChannelsLastHour : SeqSet.SeqSet (Evergreen.V427.Slack.Id Evergreen.V427.Slack.DmChannelId)
    , files : SeqDict.SeqDict Evergreen.V427.FileStatus.FileHash Evergreen.V427.FileStatus.BackendFileData
    , orphanedFilesLastHour : SeqSet.SeqSet Evergreen.V427.FileStatus.FileHash
    , privateVapidKey : Evergreen.V427.LocalState.PrivateVapidKey
    , publicVapidKey : String
    , openRouterKey : Maybe String
    , notifyAdminsToken : Maybe String
    , notifyAdminsBotUserId : Maybe (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    , textEditor : Evergreen.V427.TextEditor.LocalState
    , discordUsers : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) Evergreen.V427.DiscordUserData.DiscordUserData
    , pendingDiscordCreateMessages : SeqDict.SeqDict ( Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId, Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId ) ( Effect.Lamdera.ClientId, Evergreen.V427.Local.ChangeId, Effect.Time.Zone )
    , pendingDiscordCreateDmMessages : SeqDict.SeqDict Evergreen.V427.Id.Viewing_DiscordDmId ( Effect.Lamdera.ClientId, Evergreen.V427.Local.ChangeId, Effect.Time.Zone )
    , discordAttachments : SeqDict.SeqDict Evergreen.V427.DiscordAttachmentId.DiscordAttachmentId DiscordAttachmentData
    , loadingDiscordChannels : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.LocalState.LoadingDiscordChannel Evergreen.V427.LocalState.DiscordChannelReload)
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
    , sendMessageRateLimits : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Array.Array Effect.Time.Posix)
    , peerToPeerRateLimits : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Array.Array Effect.Time.Posix)
    , sessionRateLimits : Evergreen.V427.RateLimit.SessionRateLimits
    , toBackendLogs : Array.Array Evergreen.V427.ToBackendLog.ToBackendLogData
    , backendMsgLogs : Array.Array Evergreen.V427.BackendMsgLog.BackendMsgLogData
    , stickers : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.StickerId) Evergreen.V427.Sticker.StickerData
    , discordStickers : Evergreen.V427.OneToOne.OneToOne (Evergreen.V427.Discord.Id Evergreen.V427.Discord.StickerId) (Evergreen.V427.Id.Id Evergreen.V427.Id.StickerId)
    , customEmojis : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId) Evergreen.V427.CustomEmoji.CustomEmojiData
    , discordCustomEmojis : Evergreen.V427.OneToOne.OneToOne Evergreen.V427.RichText.DiscordCustomEmojiIdAndName (Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId)
    , postmarkApiKey : Evergreen.V427.Postmark.ApiKey
    , serverSecret : Evergreen.V427.SecretId.SecretId Evergreen.V427.SecretId.ServerSecret
    , serverSecretRegeneratedAt : Maybe Effect.Time.Posix
    , websocketCloseEvents : Array.Array Evergreen.V427.LocalState.WebsocketClosedEvent
    , goMatchPublicIds : Evergreen.V427.OneToOne.OneToOne (Evergreen.V427.SecretId.SecretId Evergreen.V427.Id.GamePublicId) ( Evergreen.V427.DmChannelId.GuildOrFullDmId, Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId )
    , wordSpellingGameEnglish : Evergreen.V427.WordSpellingGame.WordList
    , wordSpellingGameSwedish : Evergreen.V427.WordSpellingGame.WordList
    , pendingGatewayReconnects : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) PendingGatewayReconnect
    , pendingSlackSends : SeqDict.SeqDict ( Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId, String ) Int
    , pendingSlackUserLookups : SeqSet.SeqSet (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId)
    , refreshingSlackConversations : SeqSet.SeqSet (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId)
    , pendingSlackReconnects : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) Duration.Duration
    , callRecordings : SeqDict.SeqDict Evergreen.V427.Call.SharedCallId Evergreen.V427.Call.RecordingStatus
    }


type alias FrontendMsg =
    Evergreen.V427.Audio.Msg FrontendMsg_


type InitialLoadRequest
    = InitialLoadRequested_Guild (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId) Evergreen.V427.Id.ThreadRoute (Maybe Evergreen.V427.UserSession.ChannelHeaderTab)
    | InitialLoadRequested_Dm Evergreen.V427.DmChannelId.DmChannelId Evergreen.V427.Id.ThreadRoute (Maybe Evergreen.V427.UserSession.ChannelHeaderTab)
    | InitialLoadRequested_DiscordGuild (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.Id.ThreadRoute
    | InitialLoadRequested_DiscordDm (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId)
    | InitialLoadRequested_Admin (Maybe (Evergreen.V427.Id.Id Evergreen.V427.Pagination.PageId))
    | InitialLoadRequested_None


type ToBackend
    = CheckLoginRequest InitialLoadRequest
    | LoginWithTokenRequest InitialLoadRequest Int Evergreen.V427.UserAgent.UserAgent
    | LoginWithTwoFactorRequest InitialLoadRequest Int Evergreen.V427.UserAgent.UserAgent
    | GetLoginTokenRequest Evergreen.V427.EmailAddress.EmailAddress
    | LoginWithRecoveryPasswordRequest InitialLoadRequest String Evergreen.V427.UserAgent.UserAgent
    | AdminToBackend Evergreen.V427.Pages.Admin.ToBackend
    | LogOutRequest Evergreen.V427.SessionIdHash.SessionIdHash
    | LocalModelChangeRequest Evergreen.V427.Local.ChangeId LocalChange
    | TwoFactorToBackend Evergreen.V427.TwoFactorAuthentication.ToBackend
    | JoinGuildByInviteRequest (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.SecretId.SecretId Evergreen.V427.Id.InviteLinkId)
    | FinishUserCreationRequest InitialLoadRequest Evergreen.V427.PersonName.PersonName Evergreen.V427.UserAgent.UserAgent
    | AiChatToBackend Evergreen.V427.AiChat.ToBackend
    | ReloadDataRequest InitialLoadRequest
    | LinkDiscordRequest Evergreen.V427.Discord.UserAuth
    | LinkSlackRequest Evergreen.V427.Slack.SlackData
    | ProfilePictureEditorToBackend Evergreen.V427.ImageEditor.ToBackend
    | AdminDataRequest (Maybe (Evergreen.V427.Id.Id Evergreen.V427.Pagination.PageId))
    | GetPublicGoMatchRequest (Evergreen.V427.SecretId.SecretId Evergreen.V427.Id.GamePublicId)
    | ExportChannelRequest Evergreen.V427.Id.ExportChannelId
    | ImportChannelRequest
        (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId)
        { fileName : String
        , json : String
        }
    | SharePeerToPeerFileRequest Evergreen.V427.FileStatus.PeerToPeerId Evergreen.V427.PeerToPeer.SharedFile
    | PeerToPeerDownloadRequest Evergreen.V427.Id.GuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.FileStatus.PeerToPeerId


type alias LoadedSlackWorkspace =
    { channels : List ( Evergreen.V427.Slack.Channel, Evergreen.V427.Slack.History )
    , dmChannels : List ( Evergreen.V427.Slack.DmChannel, Evergreen.V427.Slack.History )
    , users : List ( Evergreen.V427.Slack.User, Maybe Evergreen.V427.FileStatus.FileHash )
    , selfIcon : Maybe Evergreen.V427.FileStatus.FileHash
    , workspaceIcon : Maybe Evergreen.V427.FileStatus.FileHash
    , files : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.FileId) SlackFileData
    , customEmojis : List ( String, Evergreen.V427.Slack.CustomEmojiSource )
    }


type MessageFromGuildOrDm
    = MessageFromGuildOrDm_Guild (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId)
    | MessageFromGuildOrDm_Dm (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId)


type BackendMsg
    = SentLoginEmail Effect.Time.Posix Evergreen.V427.EmailAddress.EmailAddress (Result Evergreen.V427.Postmark.SendEmailError ())
    | UserConnected Effect.Lamdera.SessionId Effect.Lamdera.ClientId
    | UserDisconnected Effect.Lamdera.SessionId Effect.Lamdera.ClientId
    | UserDisconnectedWithTime Effect.Lamdera.SessionId Effect.Lamdera.ClientId Effect.Time.Posix
    | RecordingRequestTick Effect.Time.Posix
    | BackendGotTime Effect.Lamdera.SessionId Effect.Lamdera.ClientId ToBackend Effect.Time.Posix
    | SentLogErrorEmail Effect.Time.Posix Evergreen.V427.EmailAddress.EmailAddress (Result Evergreen.V427.Postmark.SendEmailError ())
    | SentNotificationEmail Effect.Time.Posix Evergreen.V427.EmailAddress.EmailAddress (Result Evergreen.V427.Postmark.SendEmailError ())
    | DiscordUserWebsocketMsg (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Result ( Effect.Websocket.CloseEventCode, String ) String)
    | SentDiscordGuildMessage Effect.Time.Posix Evergreen.V427.Local.ChangeId Effect.Lamdera.SessionId Effect.Lamdera.ClientId (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.Id.ThreadRouteWithMaybeMessage (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Result Evergreen.V427.Discord.HttpError Evergreen.V427.Discord.Message)
    | SentDiscordDmMessage Effect.Time.Posix Evergreen.V427.Local.ChangeId Effect.Lamdera.SessionId Effect.Lamdera.ClientId (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Result Evergreen.V427.Discord.HttpError Evergreen.V427.Discord.Message)
    | SentSlackMessage Effect.Time.Posix Evergreen.V427.Local.ChangeId Effect.Lamdera.ClientId Effect.Time.Zone Evergreen.V427.Id.SlackGuildOrDmId Evergreen.V427.Id.ThreadRoute String.Nonempty.NonemptyString (List.Nonempty.Nonempty (Evergreen.V427.RichText.RichText (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId))) (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId) Evergreen.V427.FileStatus.Attachment) (Result Evergreen.V427.Slack.HttpError ( Evergreen.V427.Slack.Id Evergreen.V427.Slack.MessageId, List ( Evergreen.V427.Slack.Id Evergreen.V427.Slack.FileId, Evergreen.V427.FileStatus.FileData ) ))
    | SlackWebsocketCreatedHandle (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) Effect.Websocket.Connection
    | SlackWebsocketClosedByBackend
    | SlackWebsocketMsg (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Result ( Effect.Websocket.CloseEventCode, String ) String)
    | SlackWebsocketSentData (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Result Effect.Websocket.SendError ())
    | SlackWebsocketReconnectTick
    | DeletedDiscordGuildMessage Effect.Time.Posix (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.Id.ThreadRouteWithMessage (Evergreen.V427.Discord.Id Evergreen.V427.Discord.MessageId) (Result Evergreen.V427.Discord.HttpError ())
    | DeletedDiscordDmMessage Effect.Time.Posix (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.MessageId) (Result Evergreen.V427.Discord.HttpError ())
    | EditedDiscordGuildMessage Effect.Time.Posix (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.Id.ThreadRouteWithMessage (Evergreen.V427.Discord.Id Evergreen.V427.Discord.MessageId) (Result Evergreen.V427.Discord.HttpError ())
    | EditedDiscordDmMessage Effect.Time.Posix (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.MessageId) (Result Evergreen.V427.Discord.HttpError ())
    | DiscordAddedReactionToGuildMessage Effect.Time.Posix (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.Id.ThreadRouteWithMessage (Evergreen.V427.Discord.Id Evergreen.V427.Discord.MessageId) Evergreen.V427.Emoji.EmojiOrCustomEmoji (Result Evergreen.V427.Discord.HttpError ())
    | DiscordAddedReactionToDmMessage Effect.Time.Posix (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.MessageId) Evergreen.V427.Emoji.EmojiOrCustomEmoji (Result Evergreen.V427.Discord.HttpError ())
    | DiscordRemovedReactionToGuildMessage Effect.Time.Posix (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.Id.ThreadRouteWithMessage (Evergreen.V427.Discord.Id Evergreen.V427.Discord.MessageId) Evergreen.V427.Emoji.EmojiOrCustomEmoji (Result Evergreen.V427.Discord.HttpError ())
    | DiscordRemovedReactionToDmMessage Effect.Time.Posix (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.MessageId) Evergreen.V427.Emoji.EmojiOrCustomEmoji (Result Evergreen.V427.Discord.HttpError ())
    | DiscordTypingIndicatorSent
    | AiChatBackendMsg Evergreen.V427.AiChat.BackendMsg
    | GotDiscordUserAvatars (Result Evergreen.V427.Discord.HttpError (List ( Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId, Maybe Evergreen.V427.FileStatus.UploadResponse ))) Effect.Time.Posix
    | SentNotification Effect.Lamdera.SessionId (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Effect.Time.Posix Evergreen.V427.Ports.SubscribeData (Result Effect.Http.Error ())
    | GotVapidKeys (Result Effect.Http.Error String)
    | GotSlackUser (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Result Evergreen.V427.Slack.HttpError ( Evergreen.V427.Slack.User, Maybe Evergreen.V427.FileStatus.FileHash ))
    | GotChangedSlackUser Evergreen.V427.Slack.User (Maybe Evergreen.V427.FileStatus.FileHash)
    | SlackMessageFilesUploaded (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) Evergreen.V427.Slack.WebsocketEvent (SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.FileId) SlackFileData)
    | SlackChangedReaction Effect.Time.Posix Evergreen.V427.Id.SlackGuildOrDmId (Result Evergreen.V427.Slack.HttpError ())
    | SlackDeletedMessage Effect.Time.Posix Evergreen.V427.Id.SlackGuildOrDmId (Result Evergreen.V427.Slack.HttpError ())
    | SlackEditedMessage Effect.Time.Posix Evergreen.V427.Id.SlackGuildOrDmId (Result Evergreen.V427.Slack.HttpError ())
    | LinkSlackUserStep1 Effect.Time.Posix Effect.Lamdera.ClientId (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.Slack.SlackCookie (List.Nonempty.Nonempty ( Evergreen.V427.Slack.SlackToken, Result Evergreen.V427.Slack.HttpError Evergreen.V427.Slack.UserBoot ))
    | LinkSlackUserStep2 Effect.Time.Posix (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Result Evergreen.V427.Slack.HttpError LoadedSlackWorkspace)
    | CaughtUpSlackMessages (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (List Evergreen.V427.Slack.WebsocketEvent)
    | CheckedSlackAuth (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Result Evergreen.V427.Slack.HttpError Evergreen.V427.Slack.UserBoot)
    | RefreshedSlackConversations (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Result ( Effect.Time.Posix, Evergreen.V427.Slack.HttpError ) ( Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId, LoadedSlackWorkspace ))
    | LinkDiscordUserStep1 Effect.Time.Posix Effect.Lamdera.ClientId (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.Discord.UserAuth (Result Evergreen.V427.Discord.HttpError Evergreen.V427.Discord.User)
    | ReloadDiscordUserStep1 Effect.Time.Posix Effect.Lamdera.ClientId (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Result Evergreen.V427.Discord.HttpError Evergreen.V427.Discord.User)
    | HandleReadyDataStep2
        Effect.Time.Posix
        (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
        (Result
            Evergreen.V427.Discord.HttpError
            { dmChannels :
                List
                    { dmChannelId : Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId
                    , members : List (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
                    , messages : List Evergreen.V427.Discord.Message
                    }
            , guilds :
                List
                    ( Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId
                    , { guild : Evergreen.V427.Discord.GatewayGuild
                      , channels : List Evergreen.V427.Discord.Channel
                      , icon : Maybe Evergreen.V427.FileStatus.UploadResponse
                      }
                    )
            , channelMessages : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.LocalState.DiscordChannelReload
            , attachments : List (Result Effect.Http.Error ( Evergreen.V427.DiscordAttachmentId.DiscordAttachmentId, Evergreen.V427.FileStatus.UploadResponse ))
            }
        )
    | WebsocketCreatedHandleForUser (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) Effect.Websocket.Connection
    | WebsocketClosedByBackendForUser (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Maybe PendingGatewayReconnect) Evergreen.V427.LocalState.WebsocketClosedEvent
    | GatewayReconnectTick
    | WebsocketSentDataForUser (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Result Effect.Websocket.SendError ())
    | DiscordMessageCreate_AttachmentsUploaded Evergreen.V427.Discord.Message (List.Nonempty.Nonempty (Result Effect.Http.Error ( Evergreen.V427.Discord.Id Evergreen.V427.Discord.AttachmentId, Evergreen.V427.FileStatus.UploadResponse )))
    | DiscordMessageUpdate_AttachmentsUploaded Evergreen.V427.Discord.UserMessageUpdate (List.Nonempty.Nonempty (Result Effect.Http.Error ( Evergreen.V427.Discord.Id Evergreen.V427.Discord.AttachmentId, Evergreen.V427.FileStatus.UploadResponse )))
    | ReloadedDiscordGuildChannel (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) (List (Result Effect.Http.Error ( Evergreen.V427.DiscordAttachmentId.DiscordAttachmentId, Evergreen.V427.FileStatus.UploadResponse )))
    | ReloadedDiscordDmChannel (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) (List (Result Effect.Http.Error ( Evergreen.V427.DiscordAttachmentId.DiscordAttachmentId, Evergreen.V427.FileStatus.UploadResponse )))
    | ExportBackendStep Effect.Time.Posix
    | DownloadBackupChunkStep
    | ScheduledExportBackendStep Effect.Time.Posix
    | GotDiscordGuildChannelMessages Effect.Time.Posix (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) (Result Evergreen.V427.Discord.HttpError Evergreen.V427.LocalState.DiscordChannelReload)
    | GotDiscordDmChannelMessages Effect.Time.Posix (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) (Result Evergreen.V427.Discord.HttpError (List Evergreen.V427.Discord.Message))
    | GotTimeForFailedToParseDiscordWebsocket (Maybe String) String Effect.Time.Posix
    | GotTimeForDiscordForumPostRenamed Evergreen.V427.Discord.Channel Effect.Time.Posix
    | GotTimeForDiscordGuildBan Evergreen.V427.Discord.GuildBanAdd Effect.Time.Posix
    | GotGuildMessageEmbed (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId) Evergreen.V427.Id.ThreadRouteWithMessage ( Url.Url, Result Effect.Http.Error Evergreen.V427.Embed.EmbedData )
    | GotDmMessageEmbed Evergreen.V427.DmChannelId.DmChannelId Evergreen.V427.Id.ThreadRouteWithMessage ( Url.Url, Result Effect.Http.Error Evergreen.V427.Embed.EmbedData )
    | SlackGotMessageEmbed Evergreen.V427.Id.SlackGuildOrDmId Evergreen.V427.Id.ThreadRouteWithMessage ( Url.Url, Result Effect.Http.Error Evergreen.V427.Embed.EmbedData )
    | DiscordGotGuildMessageEmbed (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.Id.ThreadRouteWithMessage ( Url.Url, Result Effect.Http.Error Evergreen.V427.Embed.EmbedData )
    | DiscordGotDmMessageEmbed (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) ( Url.Url, Result Effect.Http.Error Evergreen.V427.Embed.EmbedData )
    | DiscordGotDataForJoinedOrCreatedGuild
        (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
        (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId)
        Effect.Time.Posix
        (Result
            Evergreen.V427.Discord.HttpError
            { guild : Evergreen.V427.Discord.GatewayGuild
            , channels : List Evergreen.V427.Discord.Channel
            , icon : Maybe Evergreen.V427.FileStatus.UploadResponse
            }
        )
    | DiscordGotGuildIcon (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Maybe Evergreen.V427.FileStatus.UploadResponse)
    | ToBackendCompleted
        Evergreen.V427.ToBackendLog.ToBackendLog
        (Maybe (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId))
        { startTime : Effect.Time.Posix
        , endTime : Effect.Time.Posix
        }
    | GotTimeForBackendMsg Effect.Time.Posix BackendMsg
    | BackendMsgCompleted
        Evergreen.V427.BackendMsgLog.BackendMsgLog
        { startTime : Effect.Time.Posix
        , endTime : Effect.Time.Posix
        }
    | GotDiscordReadyDataStickers (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (List ( Evergreen.V427.Id.Id Evergreen.V427.Id.StickerId, Result Effect.Http.Error Evergreen.V427.FileStatus.UploadResponse )) Effect.Time.Posix
    | GotDiscordCatchUpMessages (List Evergreen.V427.Discord.Message) (List (Result Effect.Http.Error ( Evergreen.V427.DiscordAttachmentId.DiscordAttachmentId, Evergreen.V427.FileStatus.UploadResponse )))
    | GotDiscordMessageStickers MessageFromGuildOrDm (List ( Evergreen.V427.Id.Id Evergreen.V427.Id.StickerId, Result Effect.Http.Error Evergreen.V427.FileStatus.UploadResponse )) Effect.Time.Posix
    | GotDiscordReadyDataCustomEmojis (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (List ( Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId, Result Effect.Http.Error Evergreen.V427.FileStatus.UploadResponse )) Effect.Time.Posix
    | GotSlackCustomEmojis (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) (List ( Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId, Result Effect.Http.Error Evergreen.V427.FileStatus.UploadResponse )) Effect.Time.Posix
    | GotDiscordMessageCustomEmojis MessageFromGuildOrDm (List ( Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId, Result Effect.Http.Error Evergreen.V427.FileStatus.UploadResponse )) Effect.Time.Posix
    | HourlyUpdate Effect.Time.Posix
    | GotDiscordStandardStickerPacks Effect.Time.Posix (Result Evergreen.V427.Discord.HttpError (List Evergreen.V427.Discord.StickerPack))
    | ScheduledExportUploadResult Effect.Time.Posix Int (Result Effect.Http.Error ())
    | RegeneratedServerSecret Effect.Time.Posix Evergreen.V427.Local.ChangeId Effect.Lamdera.ClientId (Result Effect.Http.Error (Evergreen.V427.SecretId.SecretId Evergreen.V427.SecretId.ServerSecret))
    | DeletedOrphanedFiles Effect.Time.Posix Evergreen.V427.Local.ChangeId Effect.Lamdera.ClientId (List Evergreen.V427.FileStatus.FileHash) (Result Effect.Http.Error ())
    | HourlyDeletedOrphanedFiles Effect.Time.Posix (List Evergreen.V427.FileStatus.FileHash) (Result Effect.Http.Error ())
    | ReloadedDiscordGuildForAdmin Effect.Time.Posix Evergreen.V427.Local.ChangeId Effect.Lamdera.ClientId (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Result Evergreen.V427.Discord.HttpError ( Evergreen.V427.Discord.Guild, List Evergreen.V427.Discord.Channel2 ))
    | GotTimeForWebsocketListenClose (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) Effect.Websocket.CloseEventCode String Effect.Time.Posix
    | Rpc_GotFileUpload Evergreen.V427.FileStatus.FileHash Int (Maybe (Evergreen.V427.Coord.Coord Evergreen.V427.CssPixels.CssPixels))
    | GotEnglishWordList (Result Effect.Http.Error String)
    | GotSwedishWordList (Result Effect.Http.Error String)
    | Rpc_UserJoinedCall Effect.Time.Posix Effect.Lamdera.SessionId Effect.Lamdera.ClientId (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.Call.CallId
    | Rpc_NotifyAdmins Effect.Time.Posix (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) String.Nonempty.NonemptyString
    | Rpc_RecordingUploadProgress Evergreen.V427.Call.SharedCallId Effect.Time.Posix (Evergreen.V427.Message.CallRecordingFile (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId))
    | Rpc_RecordingUploadFinished Evergreen.V427.Call.SharedCallId Effect.Time.Posix (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    | Rpc_RecordingZipBuilt Evergreen.V427.Call.SharedCallId Effect.Time.Posix Evergreen.V427.Message.CallRecordingZip
