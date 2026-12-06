module Frontend exposing
    ( app
    , app_
    , discordLinkLimitReachedText
    , discordLinkServerErrorText
    , goMatchNotFoundText
    )

import AiChat
import Array
import Audio exposing (AudioCmd, AudioData)
import Browser exposing (UrlRequest(..))
import Browser.Navigation
import Bytes exposing (Bytes)
import Call exposing (MediaDevicesStatus(..))
import ChannelDescription
import ChannelName
import Coord exposing (Coord)
import CssPixels exposing (CssPixels)
import CustomEmoji
import Discord
import DmChannel
import DmChannelId
import Drawing
import Duration exposing (Duration, Seconds)
import E2eeKey
import Editable
import Effect.Browser.Dom as Dom exposing (HtmlId)
import Effect.Browser.Events
import Effect.Browser.Navigation as BrowserNavigation exposing (Key)
import Effect.Command as Command exposing (Command, FrontendOnly)
import Effect.File as File
import Effect.File.Download
import Effect.File.Select
import Effect.Http as Http
import Effect.Lamdera as Lamdera exposing (ClientId)
import Effect.Process as Process
import Effect.Subscription as Subscription exposing (Subscription)
import Effect.Task as Task
import Effect.Time as Time
import Emoji exposing (CachedEmojiData, EmojiOrCustomEmoji(..), EmojiOrSticker(..))
import Encryption exposing (BytesHash, EncryptManyRequestId)
import FileStatus exposing (Attachment, FileId, FileStatus(..), PeerToPeerFile)
import FrontendExtra
import Game
import Go
import GuildColumn
import GuildName
import Html exposing (Html)
import Html.Attributes
import Id exposing (AnyGuildOrDmId(..), ChannelId, ChannelMessageId, DiscordGuildOrDmId(..), GuildOrDmId(..), Id, SlackGuildOrDmId(..), ThreadRoute(..), ThreadRouteWithMaybeMessage(..), ThreadRouteWithMessage(..), UserId, Viewing_DmId)
import ImageEditor
import ImageViewer
import Json.Decode
import Lamdera as LamderaCore
import LinkedAndOtherDiscordUsers
import List.Extra
import List.Nonempty exposing (Nonempty(..))
import Local exposing (Local)
import LocalState exposing (AdminStatus(..), LocalState)
import LoginForm
import Message exposing (Message(..), MessageContent)
import MessageArray exposing (MessageArray)
import MessageDropdown
import MessageInput exposing (NameSoFar(..), TextInputFocus)
import MessageMenu
import MessageView
import MlKem
import MyUi exposing (Copied(..))
import NonemptyDict exposing (NonemptyDict)
import NonemptySet
import OneOrGreater
import Pages.Admin
import Pages.Guild exposing (DmChannelSelection(..))
import Pages.Home
import Pages.Privacy
import Pagination
import PeerToPeer
import PersonName
import Point2d exposing (Point2d)
import Ports exposing (PwaStatus(..))
import Quantity exposing (Quantity, Rate, Unitless)
import Range exposing (Range, SelectionDirection)
import RecoveryLogin
import RichText exposing (RichText)
import Route exposing (ChannelRoute(..), ChannelSidebarMode(..), ChannelsVisibleOnMobile(..), DiscordChannelRoute(..), LinkDiscordError(..), Route(..), ShowChannelSettings(..), SlackChannelRoute(..), ThreadRouteWithFriends(..))
import SafeFloat exposing (SafeFloat)
import Scroll exposing (ScrollPosition(..))
import SearchOverlay
import SeqDict exposing (SeqDict)
import SeqDictHelper
import SeqSet exposing (SeqSet)
import SetViewing exposing (SetViewing(..))
import SheepGame
import Slack
import Sticker
import String.Extra
import String.Nonempty exposing (NonemptyString)
import TextEditor
import Toop exposing (T4(..))
import Touch exposing (Drag(..), DragTarget(..), ScreenCoordinate, Touch)
import TwoFactorAuthentication
import Types exposing (ChannelDataToEncrypt, EmojiSelector(..), EncryptionRequests, FileDrag(..), FrontendModel, FrontendModel_(..), FrontendMsg, FrontendMsg_(..), ImportChannelStatus(..), InitialLoadRequest(..), LinkDiscordFailure(..), LoadStatus(..), LoadedFrontend, LoadingFrontend, LocalChange(..), LocalMsg(..), LoggedIn2, LoginData, LoginResult(..), LoginStatus(..), LoginType(..), MessageHover(..), MessageHoverMobileMode(..), PendingDecryptedManyMessages, PendingEncryptedFile, PendingEncryptedMessage, PendingHybridSecret, PublicGoMatch(..), RepliedToData(..), ServerChange(..), ToBackend(..), ToFrontend(..), UserOptionsModel)
import Ui exposing (Element)
import Ui.Anim
import Ui.Font
import Ui.Lazy
import Url exposing (Url)
import User exposing (FrontendUser)
import UserAgent
import UserColor
import UserOptions
import UserSession exposing (ChannelHeaderTab(..), LastViewedGuild(..), NotificationMode(..), ToBeFilledInByBackend(..), UserOptionSection(..))
import Vector2d
import VisibleMessages exposing (PageRequest(..), VisibleMessages)
import WordSpellingGame
import X25519


discordLinkServerErrorText : String
discordLinkServerErrorText =
    "Failed to link your Discord account due to a server error"


discordLinkLimitReachedText : String
discordLinkLimitReachedText =
    "Sorry, too many people have already linked Discord accounts. We starting with only a small number of slots to make sure nothing breaks."


discordLinkExpiredText : String
discordLinkExpiredText =
    "This Discord link has expired"


goMatchNotFoundText : String
goMatchNotFoundText =
    "Go match not found"


app :
    { init : Url -> Browser.Navigation.Key -> ( FrontendModel, Cmd FrontendMsg )
    , view : FrontendModel -> Browser.Document FrontendMsg
    , update : FrontendMsg -> FrontendModel -> ( FrontendModel, Cmd FrontendMsg )
    , updateFromBackend : ToFrontend -> FrontendModel -> ( FrontendModel, Cmd FrontendMsg )
    , subscriptions : FrontendModel -> Sub FrontendMsg
    , onUrlRequest : UrlRequest -> FrontendMsg
    , onUrlChange : Url -> FrontendMsg
    }
app =
    Lamdera.frontend LamderaCore.sendToBackend app_


app_ :
    { init : Url -> Key -> ( FrontendModel, Command FrontendOnly ToBackend FrontendMsg )
    , onUrlRequest : UrlRequest -> FrontendMsg
    , onUrlChange : Url -> FrontendMsg
    , update : FrontendMsg -> FrontendModel -> ( FrontendModel, Command FrontendOnly ToBackend FrontendMsg )
    , updateFromBackend : ToFrontend -> FrontendModel -> ( FrontendModel, Command FrontendOnly ToBackend FrontendMsg )
    , subscriptions : FrontendModel -> Subscription FrontendOnly FrontendMsg
    , view : FrontendModel -> Browser.Document FrontendMsg
    }
app_ =
    Audio.lamderaFrontendWithAudio
        { init = init
        , onUrlRequest = onUrlRequest
        , onUrlChange = onUrlChange
        , update = update
        , updateFromBackend = updateFromBackend
        , subscriptions = subscriptions
        , view = view
        , audio = FrontendExtra.audio
        , audioPort = { toJS = Ports.audioPortToJS, fromJS = Ports.audioPortFromJS }
        }


{-| LocalUser keeps a copy of the device pixel ratio so that ascii art can pick a font size
that lands on whole device pixels without messageView needing another parameter. That copy
has to be kept in step with the real value, which changes when the page is zoomed or moved
to a screen with a different pixel density.
-}
setDevicePixelRatio : Float -> LoadedFrontend -> LoadedFrontend
setDevicePixelRatio devicePixelRatio model =
    let
        startupData : Ports.StartupData
        startupData =
            model.startupData
    in
    { model
        | startupData = { startupData | devicePixelRatio = devicePixelRatio }
        , loginStatus =
            case model.loginStatus of
                LoggedIn loggedIn ->
                    LoggedIn
                        { loggedIn
                            | localState =
                                Local.mapModel
                                    (\local ->
                                        let
                                            localUser : User.LocalUser
                                            localUser =
                                                local.localUser
                                        in
                                        { local
                                            | localUser = { localUser | devicePixelRatio = devicePixelRatio }
                                        }
                                    )
                                    loggedIn.localState
                        }

                NotLoggedIn _ ->
                    model.loginStatus
    }


{-| LocalUser keeps a copy of the safe-area insets for the same reason it keeps the device pixel
ratio: so lazily rendered views can read them without taking another parameter. Rotating the
device changes them.
-}
setSafeAreaInsets : { top : Int, bottom : Int } -> LoadedFrontend -> LoadedFrontend
setSafeAreaInsets insets model =
    let
        startupData : Ports.StartupData
        startupData =
            model.startupData
    in
    { model
        | startupData = { startupData | safeAreaInsetTop = insets.top, safeAreaInsetBottom = insets.bottom }
        , loginStatus =
            case model.loginStatus of
                LoggedIn loggedIn ->
                    LoggedIn
                        { loggedIn
                            | localState =
                                Local.mapModel
                                    (\local ->
                                        let
                                            localUser : User.LocalUser
                                            localUser =
                                                local.localUser
                                        in
                                        { local
                                            | localUser =
                                                { localUser
                                                    | safeAreaInsetTop = insets.top
                                                    , safeAreaInsetBottom = insets.bottom
                                                }
                                        }
                                    )
                                    loggedIn.localState
                        }

                NotLoggedIn _ ->
                    model.loginStatus
    }


{-| LocalUser keeps a copy of the emoji data so that a reaction can name the emoji it
shows without messageView needing another parameter. It arrives once, after the rest of
the page has loaded, so both copies are filled in when it does.
-}
setEmojiData : CachedEmojiData -> LoadedFrontend -> LoadedFrontend
setEmojiData emojiData model =
    { model
        | emojiData = Just emojiData
        , loginStatus =
            case model.loginStatus of
                LoggedIn loggedIn ->
                    LoggedIn
                        { loggedIn
                            | localState =
                                Local.mapModel
                                    (\local ->
                                        let
                                            localUser : User.LocalUser
                                            localUser =
                                                local.localUser
                                        in
                                        { local
                                            | localUser = { localUser | emojiData = Just emojiData }
                                        }
                                    )
                                    loggedIn.localState
                        }

                NotLoggedIn _ ->
                    model.loginStatus
    }


checkAppVersion : Command FrontendOnly toMsg FrontendMsg_
checkAppVersion =
    Http.get
        { url = "/_i"
        , expect =
            Http.expectJson
                (\result -> Result.mapError (\_ -> ()) result |> GotVersionNumber)
                (Json.Decode.field "v" Json.Decode.int)
        }


subscriptions : AudioData -> FrontendModel_ -> Subscription FrontendOnly FrontendMsg_
subscriptions _ model =
    Subscription.batch
        [ Effect.Browser.Events.onResize GotWindowSize
        , Time.every Duration.second GotTime
        , Effect.Browser.Events.onKeyDown
            (Json.Decode.map4
                (\ctrlKey metaKey shiftKey key ->
                    KeyDown { ctrlKey = ctrlKey, metaKey = metaKey, shiftKey = shiftKey, key = key }
                )
                (Json.Decode.field "ctrlKey" Json.Decode.bool)
                (Json.Decode.field "metaKey" Json.Decode.bool)
                (Json.Decode.field "shiftKey" Json.Decode.bool)
                (Json.Decode.field "key" Json.Decode.string)
            )
        , Ports.checkNotificationPermissionResponse CheckedNotificationPermission
        , AiChat.subscriptions |> Subscription.map AiChatMsg
        , Ports.startupDataSub GotStartupData
        , Ports.gotDevicePixelRatio GotDevicePixelRatio
        , Ports.pageHasFocus PageHasFocusChanged
        , Ports.serviceWorkerMessage GotServiceWorkerMessage
        , Ports.notificationClicked PressedNotification
        , Ports.serviceWorkerData GotServiceWorkerData
        , Ports.visualViewportChanged VisualViewportChanged
        , Ports.safeAreaInsetsChanged SafeAreaInsetsChanged
        , Ports.selectionChanged TextSelectionChanged
        , Ports.focusChanged DomFocusChanged
        , Call.fromJs GotVoiceChatSignalFromJs
        , Encryption.fromJs Message.contentAndEmbedsCodec EncryptionFromJs
        , case model of
            Loading _ ->
                Subscription.none

            Loaded loaded ->
                Subscription.batch
                    [ case loaded.imageViewer of
                        Just imageViewer ->
                            ImageViewer.subscriptions loaded.windowSize imageViewer |> Subscription.map ImageViewerMsg

                        Nothing ->
                            Subscription.none
                    , case loaded.loginStatus of
                        LoggedIn loggedIn ->
                            Subscription.batch
                                [ SeqDict.foldl
                                    (\guildOrDmId filesToUpload list ->
                                        NonemptyDict.foldl
                                            (\fileId fileStatus list2 ->
                                                case fileStatus of
                                                    FileUploading _ _ _ _ ->
                                                        Http.track
                                                            (FileStatus.uploadTrackerId guildOrDmId fileId)
                                                            (FileUploadProgress guildOrDmId fileId)
                                                            :: list2

                                                    FileUploaded _ ->
                                                        list2

                                                    FilePeerToPeer _ ->
                                                        list2

                                                    FileError _ _ _ _ _ ->
                                                        list2
                                            )
                                            list
                                            filesToUpload
                                    )
                                    []
                                    loggedIn.filesToUpload
                                    |> Subscription.batch
                                , if FrontendExtra.fileDragOverlayOpacity loggedIn loaded <= 0 then
                                    Subscription.none

                                  else
                                    Effect.Browser.Events.onAnimationFrame GotTime
                                , case FrontendExtra.currentGame (Local.model loggedIn.localState) loaded of
                                    Just { guildOrDmId, matchId, match } ->
                                        if
                                            Game.isAnimating
                                                loaded.time
                                                loaded.windowSize
                                                matchId
                                                match
                                                (SeqDict.get guildOrDmId loggedIn.games |> Maybe.withDefault Game.initModel)
                                        then
                                            Effect.Browser.Events.onAnimationFrame GotTime

                                        else
                                            Subscription.none

                                    Nothing ->
                                        Subscription.none
                                , case loggedIn.sidebarMode of
                                    ChannelSidebarDragging _ ->
                                        Subscription.none

                                    ChannelSidebarNotDragging { offset } ->
                                        if offset == FrontendExtra.channelSidebarTarget loaded.route then
                                            Subscription.none

                                        else
                                            Effect.Browser.Events.onAnimationFrameDelta ChannelSidebarAnimated
                                , case loggedIn.messageHover of
                                    NoMessageHover ->
                                        Subscription.none

                                    MessageHover _ _ ->
                                        Subscription.none

                                    ReactionPopup _ _ _ ->
                                        Subscription.none

                                    MessageMenu messageMenuExtraOptions ->
                                        case messageMenuExtraOptions.mobileMode of
                                            MessageMenuClosing _ _ ->
                                                Effect.Browser.Events.onAnimationFrameDelta MessageMenuAnimated

                                            MessageMenuOpening _ ->
                                                Effect.Browser.Events.onAnimationFrameDelta MessageMenuAnimated

                                            MessageMenuDragging _ ->
                                                Subscription.none

                                            MessageMenuFixed _ ->
                                                Subscription.none
                                , Call.debugDataSubscription loggedIn.voiceChat
                                    |> Subscription.map VoiceChatMsg
                                , ImageEditor.subscriptions |> Subscription.map ProfilePictureEditorMsg
                                , case loggedIn.guildIconEditor of
                                    Just ( guildId, _ ) ->
                                        ImageEditor.subscriptions |> Subscription.map (GuildIconEditorMsg guildId)

                                    Nothing ->
                                        Subscription.none
                                ]

                        NotLoggedIn _ ->
                            Subscription.none
                    ]
        , Ports.registerPushSubscription GotRegisterPushSubscription
        ]


onUrlRequest : UrlRequest -> FrontendMsg_
onUrlRequest =
    UrlClicked


onUrlChange : Url -> FrontendMsg_
onUrlChange =
    UrlChanged


init : Url -> Key -> ( FrontendModel_, Command FrontendOnly ToBackend FrontendMsg_, AudioCmd FrontendMsg_ )
init url key =
    let
        route : Route
        route =
            Route.decode url
    in
    ( Loading
        { navigationKey = key
        , clientId = Nothing
        , route = route
        , windowSize = Coord.xy 1920 1080
        , time = Nothing
        , loginStatus = LoadingData
        , loginType = LoginWithEmail
        , startupData = Nothing
        , publicGoMatch =
            case route of
                PublicGoMatchRoute _ ->
                    PublicGoMatch_Loading

                _ ->
                    PublicGoMatch_NotLoaded
        , popSound = Err Audio.UnknownError
        }
    , Command.batch
        [ BrowserNavigation.replaceUrl key (Route.encode route)
        , Task.perform (\{ viewport } -> GotWindowSize (round viewport.width) (round viewport.height)) Dom.getViewport
        , Lamdera.sendToBackend
            (CheckLoginRequest (routeToInitialDataRequest route))
        , case route of
            PublicGoMatchRoute goMatchPublicId ->
                Lamdera.sendToBackend (GetPublicGoMatchRequest goMatchPublicId)

            _ ->
                Command.none
        , Ports.loadStartupData
        ]
    , Audio.loadAudio LoadedPopSound "/cacheable/pop.mp3"
    )


initLoadedFrontend :
    LoadingFrontend
    -> ClientId
    -> Time.Posix
    -> Ports.StartupData
    -> Result () LoginData
    -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_, AudioCmd FrontendMsg_ )
initLoadedFrontend loading clientId time startupData loginResult =
    let
        ( loginStatus, cmdB ) =
            case loginResult of
                Ok loginData ->
                    -- The emoji data is requested as part of this same load, so it's
                    -- always still on its way at this point.
                    FrontendExtra.loadedInitHelper startupData Nothing loginData loading |> Tuple.mapFirst LoggedIn

                Err () ->
                    ( NotLoggedIn
                        { loginForm = Nothing
                        , recoveryLogin = RecoveryLogin.init
                        , useInviteAfterLoggedIn = Nothing
                        , textInputFocus = Nothing
                        }
                    , Command.batch [ Ports.clearBrowserStorage, Ports.setAppBadge 0 ]
                    )

        ( aiChatModel, aiChatCmd ) =
            AiChat.init

        route : Route
        route =
            case loginStatus of
                LoggedIn loggedIn ->
                    startupRoute loading loggedIn

                NotLoggedIn _ ->
                    loading.route

        model : LoadedFrontend
        model =
            { navigationKey = loading.navigationKey
            , clientId = clientId
            , route = route
            , time = time
            , timezone = startupData.timezone
            , windowSize = loading.windowSize
            , visualViewportHeight = Coord.yRaw loading.windowSize
            , visualViewportTop = 0
            , loginStatus = loginStatus
            , loginType = loading.loginType
            , elmUiState = Ui.Anim.init
            , lastCopied = Nothing
            , drag = NoDrag
            , dragPrevious = NoDrag
            , aiChatModel = aiChatModel
            , pageHasFocus = True
            , versionNumber = Nothing
            , emojiData = Nothing
            , publicGoMatch = loading.publicGoMatch
            , imageViewer = Nothing
            , toFrontendLogs = Nothing
            , popSound = loading.popSound
            , startupData = startupData
            , homePagePreview = { index = 0, changedAt = time, rotate = True }
            }

        ( model2, cmdA ) =
            FrontendExtra.routeRequest Nothing model.route model
    in
    ( model2
    , Command.batch
        [ cmdB
        , cmdA
        , if route == loading.route then
            Command.none

          else
            FrontendExtra.routeReplace model2 route
        , Command.map AiChatToBackend AiChatMsg aiChatCmd
        , checkAppVersion
        , if callPreviewShown model2 then
            Pages.Home.callPreviewImages

          else
            Command.none
        , case loginResult of
            Ok _ ->
                Ports.registerServiceWorker

            Err _ ->
                Command.none
        , Emoji.requestEmojiData GotEmojiData
        ]
    , Audio.cmdNone
    )


startupRoute : LoadingFrontend -> LoggedIn2 -> Route
startupRoute loading loggedIn =
    case loading.route of
        HomePageRoute overlay ->
            if MyUi.isMobile loading then
                loading.route

            else
                let
                    local : LocalState
                    local =
                        Local.model loggedIn.localState
                in
                case local.localUser.session.lastViewedGuild of
                    Just (LastViewedGuild guildId) ->
                        case SeqDict.get guildId local.guilds of
                            Just guild ->
                                GuildColumn.guildRoute local.localUser guildId guild |> Route.setOverlay overlay

                            Nothing ->
                                loading.route

                    Just (LastViewedDiscordGuild guildId) ->
                        case SeqDict.get guildId local.discordGuilds of
                            Just guild ->
                                case GuildColumn.discordGuildCurrentUserId local.localUser guild of
                                    Just discordUserId ->
                                        GuildColumn.discordGuildRoute local.localUser discordUserId guildId guild
                                            |> Route.setOverlay overlay

                                    Nothing ->
                                        loading.route

                            Nothing ->
                                loading.route

                    Just (LastViewedSlackWorkspace teamId) ->
                        case SeqDict.get teamId local.slackWorkspaces of
                            Just workspace ->
                                case GuildColumn.slackWorkspaceCurrentUserId local.localUser teamId of
                                    Just slackUserId ->
                                        case GuildColumn.slackWorkspaceRoute local.localUser slackUserId teamId workspace of
                                            Just workspaceRoute ->
                                                Route.setOverlay overlay workspaceRoute

                                            Nothing ->
                                                loading.route

                                    Nothing ->
                                        loading.route

                            Nothing ->
                                loading.route

                    Nothing ->
                        loading.route

        _ ->
            loading.route


tryInitLoadedFrontend : LoadingFrontend -> ( FrontendModel_, Command FrontendOnly ToBackend FrontendMsg_, AudioCmd FrontendMsg_ )
tryInitLoadedFrontend loading =
    let
        maybeLoginStatus =
            case loading.loginStatus of
                LoadingData ->
                    Nothing

                LoadSuccess loginData ->
                    Just (Ok loginData)

                LoadError ->
                    Just (Err ())
    in
    case T4 loading.clientId loading.time maybeLoginStatus loading.startupData of
        T4 (Just clientId) (Just time) (Just loginStatus) (Just startupData) ->
            let
                ( loaded, audioCmd, cmd ) =
                    initLoadedFrontend loading clientId time startupData loginStatus
            in
            ( Loaded loaded, audioCmd, cmd )

        _ ->
            ( Loading loading, Command.none, Audio.cmdNone )


update : AudioData -> FrontendMsg_ -> FrontendModel_ -> ( FrontendModel_, Command FrontendOnly ToBackend FrontendMsg_, AudioCmd FrontendMsg_ )
update _ msg model =
    case model of
        Loading loading ->
            case msg of
                GotWindowSize width height ->
                    ( Loading { loading | windowSize = Coord.xy width height }, Command.none, Audio.cmdNone )

                GotStartupData (Ok startupData) ->
                    tryInitLoadedFrontend
                        { loading | startupData = Just startupData, time = Just startupData.loadStartupDataTime }

                GotStartupData (Err error) ->
                    let
                        _ =
                            Debug.log "GotStartupData failed!" error
                    in
                    ( model, Command.none, Audio.cmdNone )

                LoadedPopSound result ->
                    ( Loading { loading | popSound = result }, Command.none, Audio.cmdNone )

                _ ->
                    ( model, Command.none, Audio.cmdNone )

        Loaded loaded ->
            -- We only care about the user accidentally triggering button presses while dragging on mobile.
            -- On desktop it's less of an issue and it's kind of annoying when clicking a button and nothing happens because you slightly moved the cursor and it counted as a drag
            case ( MyUi.isMobile loaded && FrontendExtra.isPressMsg msg, loaded.dragPrevious ) of
                ( True, Dragging _ ) ->
                    ( model, Command.none, Audio.cmdNone )

                ( True, _ ) ->
                    let
                        ( loadedNew, cmd ) =
                            updateLoaded msg loaded
                    in
                    ( case loadedNew.loginStatus of
                        LoggedIn loggedIn ->
                            { loadedNew
                                | loginStatus = LoggedIn { loggedIn | previousTextInputFocus = Nothing }
                            }
                                |> Loaded

                        NotLoggedIn _ ->
                            Loaded loadedNew
                    , Command.batch
                        [ cmd
                        , checkCallDisplayModeChange loaded loadedNew
                        , checkCallPreviewShown loaded loadedNew
                        , checkCallRecordingChange loaded loadedNew
                        ]
                    , Audio.cmdNone
                    )

                _ ->
                    let
                        ( loadedNew, cmd ) =
                            updateLoaded msg loaded
                    in
                    ( Loaded loadedNew
                    , Command.batch
                        [ cmd
                        , checkCallDisplayModeChange loaded loadedNew
                        , checkCallPreviewShown loaded loadedNew
                        , checkCallRecordingChange loaded loadedNew
                        ]
                    , Audio.cmdNone
                    )


{-| Opening or closing the virtual keyboard changes how much bottom padding the conversation has,
and resizing it doesn't move the scroll position with it, so someone reading the newest messages
would otherwise end up scrolled a little way up.
-}
stayAtBottomOfConversation : LoadedFrontend -> Command FrontendOnly toMsg FrontendMsg_
stayAtBottomOfConversation model =
    case model.loginStatus of
        LoggedIn loggedIn ->
            Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn.channelScrollPosition

        NotLoggedIn _ ->
            Command.none


parseDomainWhitelistInput : String -> SeqSet RichText.Domain
parseDomainWhitelistInput text =
    String.split "," text
        |> List.filterMap
            (\text2 ->
                case Url.fromString ("https://" ++ String.trim text2) of
                    Just url ->
                        RichText.urlToDomain url |> Just

                    Nothing ->
                        Nothing
            )
        |> SeqSet.fromList


updateLoaded : FrontendMsg_ -> LoadedFrontend -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
updateLoaded msg model =
    case msg of
        UrlClicked urlRequest ->
            case urlRequest of
                Internal url ->
                    let
                        route : Route
                        route =
                            Route.decode url

                        isSameRoute : Bool
                        isSameRoute =
                            model.route == route
                    in
                    ( model
                    , Command.batch
                        [ if isSameRoute then
                            BrowserNavigation.replaceUrl model.navigationKey (Route.encode route)

                          else
                            BrowserNavigation.pushUrl model.navigationKey (Route.encode route)
                        ]
                    )

                External url ->
                    ( model, BrowserNavigation.load url )

        UrlChanged url ->
            FrontendExtra.routeRequest (Just model.route) (Route.decode url) model

        GotTime time ->
            ( { model | time = time }
            , -- A big gap between once-per-second ticks means the page was suspended (OS
              -- sleep or browser tab freezing). A new version might have been deployed in
              -- the meantime and no focus/visibility event fires in the OS sleep case.
              if model.pageHasFocus && (Duration.from model.time time |> Quantity.greaterThan (Duration.seconds 10)) then
                checkAppVersion

              else
                Command.none
            )

        GotWindowSize width height ->
            ( { model
                | windowSize = Coord.xy width height
                , loginStatus =
                    case model.loginStatus of
                        LoggedIn loggedIn ->
                            LoggedIn { loggedIn | drawingMode = Drawing.resetAnchor loggedIn.drawingMode }

                        NotLoggedIn _ ->
                            model.loginStatus
              }
            , Command.batch [ Ports.requestDevicePixelRatio, stayAtBottomOfConversation model ]
            )

        PressedShowLogin ->
            case model.loginStatus of
                LoggedIn _ ->
                    ( model, Command.none )

                NotLoggedIn notLoggedIn ->
                    ( { model
                        | loginStatus =
                            NotLoggedIn
                                { notLoggedIn
                                    | loginForm =
                                        case notLoggedIn.loginForm of
                                            Just _ ->
                                                notLoggedIn.loginForm

                                            Nothing ->
                                                Just LoginForm.init
                                }
                      }
                    , Command.none
                    )

        PressedHomePagePreview index ->
            ( { model | homePagePreview = { index = index, changedAt = model.time, rotate = False } }
            , Command.none
            )

        AdminPageMsg adminPageMsg ->
            case model.loginStatus of
                LoggedIn loggedIn ->
                    case (Local.model loggedIn.localState).adminData of
                        IsAdmin adminData ->
                            let
                                ( newAdmin, cmd, outMsg ) =
                                    Pages.Admin.update
                                        model.navigationKey
                                        model.time
                                        adminData
                                        (Local.model loggedIn.localState)
                                        adminPageMsg
                                        loggedIn.admin

                                loggedIn2 : LoggedIn2
                                loggedIn2 =
                                    { loggedIn | admin = newAdmin }
                            in
                            case outMsg of
                                Pages.Admin.AdminChange adminChange ->
                                    let
                                        ( loggedIn3, cmd2 ) =
                                            FrontendExtra.handleLocalChange
                                                model.time
                                                (Local_Admin adminChange |> Just)
                                                loggedIn2
                                                (Command.map AdminToBackend AdminPageMsg cmd)
                                    in
                                    ( { model | loginStatus = LoggedIn loggedIn3 }, cmd2 )

                                Pages.Admin.AdminChanges adminChanges ->
                                    let
                                        ( loggedIn3, cmd2 ) =
                                            List.foldl
                                                (\adminChange ( loggedIn4, cmd3 ) ->
                                                    FrontendExtra.handleLocalChange
                                                        model.time
                                                        (Local_Admin adminChange |> Just)
                                                        loggedIn4
                                                        cmd3
                                                )
                                                ( loggedIn2, Command.map AdminToBackend AdminPageMsg cmd )
                                                adminChanges
                                    in
                                    ( { model | loginStatus = LoggedIn loggedIn3 }, cmd2 )

                                Pages.Admin.NoOutMsg ->
                                    ( { model | loginStatus = LoggedIn loggedIn2 }
                                    , Command.map AdminToBackend AdminPageMsg cmd
                                    )

                                Pages.Admin.GoToHomepage ->
                                    FrontendExtra.routePush { model | loginStatus = LoggedIn loggedIn2 } (HomePageRoute Nothing)

                                Pages.Admin.CopyToClipboard text ->
                                    ( { model | lastCopied = Just { copiedAt = model.time, copied = CopiedText text } }
                                    , Ports.copyToClipboard text
                                    )

                        _ ->
                            ( model, Command.none )

                NotLoggedIn _ ->
                    ( model, Command.none )

        LoginFormMsg loginFormMsg ->
            case model.loginStatus of
                LoggedIn _ ->
                    ( model, Command.none )

                NotLoggedIn notLoggedIn ->
                    let
                        requestMessagesFor : InitialLoadRequest
                        requestMessagesFor =
                            routeToInitialDataRequest model.route
                    in
                    case
                        LoginForm.update
                            (\email -> GetLoginTokenRequest email |> Lamdera.sendToBackend)
                            (\loginToken ->
                                LoginWithTokenRequest requestMessagesFor loginToken model.startupData.userAgent
                                    |> Lamdera.sendToBackend
                            )
                            (\loginToken ->
                                LoginWithTwoFactorRequest requestMessagesFor loginToken model.startupData.userAgent
                                    |> Lamdera.sendToBackend
                            )
                            (\name ->
                                FinishUserCreationRequest requestMessagesFor name model.startupData.userAgent
                                    |> Lamdera.sendToBackend
                            )
                            loginFormMsg
                            (Maybe.withDefault LoginForm.init notLoggedIn.loginForm)
                    of
                        Just ( newLoginForm, cmd ) ->
                            ( { model
                                | loginStatus = NotLoggedIn { notLoggedIn | loginForm = Just newLoginForm }
                              }
                            , Command.map identity LoginFormMsg cmd
                            )

                        Nothing ->
                            let
                                model2 : LoadedFrontend
                                model2 =
                                    { model | loginStatus = NotLoggedIn { notLoggedIn | loginForm = Nothing } }
                            in
                            if Route.requiresLogin model2.route then
                                FrontendExtra.routePush model2 (HomePageRoute Nothing)

                            else
                                ( model2
                                , FrontendExtra.routeReplace
                                    model2
                                    (HomePageRoute Nothing)
                                )

        RecoveryLoginMsg recoveryLoginMsg ->
            case model.loginStatus of
                LoggedIn _ ->
                    ( model, Command.none )

                NotLoggedIn notLoggedIn ->
                    let
                        ( recoveryLogin, cmd ) =
                            RecoveryLogin.update
                                (\password ->
                                    LoginWithRecoveryPasswordRequest
                                        (routeToInitialDataRequest model.route)
                                        password
                                        model.startupData.userAgent
                                        |> Lamdera.sendToBackend
                                )
                                recoveryLoginMsg
                                notLoggedIn.recoveryLogin
                    in
                    ( { model | loginStatus = NotLoggedIn { notLoggedIn | recoveryLogin = recoveryLogin } }
                    , Command.map identity RecoveryLoginMsg cmd
                    )

        PressedLogOut sessionId ->
            ( model, Lamdera.sendToBackend (LogOutRequest sessionId) )

        ScrolledToLogSection ->
            ( model, Command.none )

        ElmUiMsg elmUiMsg ->
            ( { model | elmUiState = Ui.Anim.update ElmUiMsg elmUiMsg model.elmUiState }, Command.none )

        PressedLink route ->
            FrontendExtra.routePush model route

        DebouncedTyping ->
            FrontendExtra.updateLoggedIn
                (\loggedIn -> ( { loggedIn | typingDebouncer = True }, Command.none ))
                model

        SelectedFilesToAttach ( guildOrDmId, threadRoute ) file files ->
            FrontendExtra.gotFiles guildOrDmId threadRoute (Nonempty file files) model

        SelectedPeerToPeerFileToShareAgain guildOrDmId peerToPeerFile file ->
            -- The name is left unchecked since it may well have been renamed since.
            if File.size file == peerToPeerFile.fileSize then
                FrontendExtra.updateLoggedIn
                    (\loggedIn ->
                        FrontendExtra.sharePeerToPeerFile guildOrDmId peerToPeerFile file loggedIn
                    )
                    model

            else
                FrontendExtra.updateLoggedIn
                    (\loggedIn ->
                        ( FrontendExtra.mapPeerToPeer
                            (\peerToPeer ->
                                { peerToPeer
                                    | pickedDifferentFile =
                                        SeqSet.insert peerToPeerFile.peerToPeerId peerToPeer.pickedDifferentFile
                                }
                            )
                            loggedIn
                        , Command.none
                        )
                    )
                    model

        SentPeerToPeerFile peerToPeerId _ ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( FrontendExtra.mapPeerToPeer
                        (\peerToPeer ->
                            { peerToPeer
                                | sending =
                                    SeqDict.update
                                        peerToPeerId
                                        (\maybeCount ->
                                            case maybeCount of
                                                Just count ->
                                                    if count > 1 then
                                                        Just (count - 1)

                                                    else
                                                        Nothing

                                                Nothing ->
                                                    Nothing
                                        )
                                        peerToPeer.sending
                            }
                        )
                        loggedIn
                    , Command.none
                    )
                )
                model

        NewChannelFormChanged guildId newChannelForm ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn
                        | newChannelForm =
                            SeqDict.insert guildId newChannelForm loggedIn.newChannelForm
                      }
                    , Command.none
                    )
                )
                model

        PressedSubmitNewChannel guildId newChannelForm ->
            case model.loginStatus of
                LoggedIn loggedIn ->
                    case Result.map2 Tuple.pair (ChannelName.fromString newChannelForm.name) (ChannelDescription.fromString newChannelForm.description) of
                        Ok ( channelName, channelDescription ) ->
                            let
                                oldLoggedIn : LoggedIn2
                                oldLoggedIn =
                                    loggedIn

                                ( loggedIn2, cmd ) =
                                    FrontendExtra.handleLocalChange
                                        model.time
                                        (Local_NewChannel model.time guildId channelName channelDescription |> Just)
                                        { loggedIn
                                            | newChannelForm =
                                                SeqDict.remove guildId loggedIn.newChannelForm
                                        }
                                        Command.none

                                nextChannelId : Id ChannelId
                                nextChannelId =
                                    case SeqDict.get guildId (Local.model oldLoggedIn.localState).guilds of
                                        Just guild ->
                                            Id.nextId guild.channels

                                        Nothing ->
                                            Id.fromInt 0

                                ( model2, routeCmd ) =
                                    FrontendExtra.routePush
                                        { model | loginStatus = LoggedIn loggedIn2 }
                                        (GuildRoute
                                            guildId
                                            (ChannelRoute nextChannelId (NoThreadWithFriends Nothing HideChannelSettings) Nothing)
                                            ChannelsHiddenOnMobile
                                            Nothing
                                        )
                            in
                            ( model2, Command.batch [ routeCmd, cmd ] )

                        Err _ ->
                            ( { model
                                | loginStatus =
                                    LoggedIn
                                        { loggedIn
                                            | newChannelForm =
                                                SeqDict.insert
                                                    guildId
                                                    { newChannelForm | pressedSubmit = True }
                                                    loggedIn.newChannelForm
                                        }
                              }
                            , Command.none
                            )

                NotLoggedIn _ ->
                    ( model, Command.none )

        EditChannelFormChanged guildId channelId form ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn
                        | editChannelForm =
                            SeqDict.insert
                                ( guildId, channelId )
                                form
                                loggedIn.editChannelForm
                      }
                    , Command.none
                    )
                )
                model

        PressedResetEditChannelChanges guildId channelId ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn
                        | editChannelForm =
                            SeqDict.remove ( guildId, channelId ) loggedIn.editChannelForm
                      }
                    , Command.none
                    )
                )
                model

        PressedSubmitEditChannelChanges guildId channelId form ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    case ( ChannelName.fromString form.name, ChannelDescription.fromString form.description ) of
                        ( Ok channelName, Ok channelDescription ) ->
                            FrontendExtra.handleLocalChange
                                model.time
                                (Local_EditChannel guildId channelId channelName channelDescription |> Just)
                                { loggedIn
                                    | editChannelForm =
                                        SeqDict.remove ( guildId, channelId ) loggedIn.editChannelForm
                                }
                                Command.none

                        _ ->
                            ( { loggedIn
                                | editChannelForm =
                                    SeqDict.insert
                                        ( guildId, channelId )
                                        { form | pressedSubmit = True }
                                        loggedIn.editChannelForm
                              }
                            , Command.none
                            )
                )
                model

        PressedDeleteChannel guildId channelId ->
            case model.loginStatus of
                LoggedIn loggedIn ->
                    let
                        local : LocalState
                        local =
                            Local.model loggedIn.localState

                        ( model2, cmd ) =
                            case SeqDict.get guildId local.guilds of
                                Just guild ->
                                    FrontendExtra.routePush
                                        model
                                        (GuildRoute
                                            guildId
                                            (ChannelRoute
                                                (LocalState.announcementChannel guild)
                                                (NoThreadWithFriends Nothing HideChannelSettings)
                                                Nothing
                                            )
                                            ChannelsVisibleOnMobile
                                            Nothing
                                        )

                                Nothing ->
                                    ( model, Command.none )

                        ( loggedIn2, cmd2 ) =
                            FrontendExtra.handleLocalChange
                                model2.time
                                (Local_DeleteChannel guildId channelId |> Just)
                                { loggedIn
                                    | drafts =
                                        SeqDict.remove
                                            ( GuildOrDmId (GuildOrDmId_Guild { guildId = guildId, channelId = channelId }), NoThread )
                                            loggedIn.drafts
                                    , editChannelForm =
                                        SeqDict.remove ( guildId, channelId ) loggedIn.editChannelForm
                                }
                                cmd
                    in
                    ( { model | loginStatus = LoggedIn loggedIn2 }, cmd2 )

                NotLoggedIn _ ->
                    ( model, Command.none )

        EditGuildFormChanged guildId form ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn
                        | editGuildForm = SeqDict.insert guildId form loggedIn.editGuildForm
                      }
                    , Command.none
                    )
                )
                model

        PressedResetEditGuildChanges guildId ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn
                        | editGuildForm = SeqDict.remove guildId loggedIn.editGuildForm
                      }
                    , Command.none
                    )
                )
                model

        PressedSubmitEditGuildChanges guildId form ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    case GuildName.fromString form.name of
                        Ok guildName ->
                            FrontendExtra.handleLocalChange
                                model.time
                                (Local_EditGuildName guildId guildName |> Just)
                                { loggedIn
                                    | editGuildForm = SeqDict.remove guildId loggedIn.editGuildForm
                                }
                                Command.none

                        Err _ ->
                            ( { loggedIn
                                | editGuildForm =
                                    SeqDict.insert guildId { form | pressedSubmit = True } loggedIn.editGuildForm
                              }
                            , Command.none
                            )
                )
                model

        PressedDeleteGuild guildId ->
            case model.loginStatus of
                LoggedIn loggedIn ->
                    let
                        ( model2, cmd ) =
                            FrontendExtra.routePush model (HomePageRoute Nothing)

                        ( loggedIn2, cmd2 ) =
                            FrontendExtra.handleLocalChange
                                model2.time
                                (Local_DeleteGuild guildId |> Just)
                                { loggedIn
                                    | editGuildForm = SeqDict.remove guildId loggedIn.editGuildForm
                                }
                                cmd
                    in
                    ( { model | loginStatus = LoggedIn loggedIn2 }, cmd2 )

                NotLoggedIn _ ->
                    ( model, Command.none )

        PressedLeaveGuild guildId ->
            case model.loginStatus of
                LoggedIn loggedIn ->
                    let
                        ( model2, cmd ) =
                            FrontendExtra.routePush model (HomePageRoute Nothing)

                        ( loggedIn2, cmd2 ) =
                            FrontendExtra.handleLocalChange
                                model2.time
                                (Local_LeaveGuild guildId |> Just)
                                { loggedIn
                                    | editGuildForm = SeqDict.remove guildId loggedIn.editGuildForm
                                }
                                cmd
                    in
                    ( { model | loginStatus = LoggedIn loggedIn2 }, cmd2 )

                NotLoggedIn _ ->
                    ( model, Command.none )

        PressedCreateInviteLink guildId ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_NewInviteLink model.time guildId EmptyPlaceholder |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedDeleteInviteLink guildId inviteLinkId ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_DeleteInviteLink guildId inviteLinkId |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedBanMember guildId userId ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_BanMember guildId userId |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedToggleInviteLinkQrCode inviteLinkId ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn
                        | showInviteLinkQrCode =
                            if Just inviteLinkId == loggedIn.showInviteLinkQrCode then
                                Nothing

                            else
                                Just inviteLinkId
                      }
                    , Command.none
                    )
                )
                model

        FrontendNoOp ->
            ( model, Command.none )

        PressedCopyText text ->
            copyText text model

        PressedCopyImage imageUrl ->
            ( { model | lastCopied = Just { copiedAt = model.time, copied = CopiedImage imageUrl } }
            , Ports.copyImageToClipboard imageUrl
            )

        NewGuildFormChanged newGuildForm ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn | newGuildForm = Just newGuildForm }
                    , Command.none
                    )
                )
                model

        PressedSubmitNewGuild newGuildForm ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    case GuildName.fromString newGuildForm.name of
                        Ok guildName ->
                            FrontendExtra.handleLocalChange
                                model.time
                                (Local_NewGuild model.time guildName EmptyPlaceholder |> Just)
                                -- The form is left as is until the backend replies with the new
                                -- guild and we navigate to it
                                loggedIn
                                Command.none

                        Err _ ->
                            ( { loggedIn | newGuildForm = Just { newGuildForm | pressedSubmit = True } }
                            , Command.none
                            )
                )
                model

        GotPingUserPosition htmlId result ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( case result of
                        Ok ok ->
                            case loggedIn.textInputFocus of
                                Just textInputFocus ->
                                    if textInputFocus.htmlId == htmlId then
                                        { loggedIn
                                            | textInputFocus = Just { textInputFocus | dropdown = Just ok }
                                            , previousTextInputFocus = loggedIn.textInputFocus
                                        }

                                    else
                                        loggedIn

                                Nothing ->
                                    loggedIn

                        Err _ ->
                            loggedIn
                    , Command.none
                    )
                )
                model

        SetFocus ->
            ( model, Command.none )

        RemoveFocus ->
            ( model, Command.none )

        KeyDown { ctrlKey, metaKey, shiftKey, key } ->
            let
                ctrlOrMeta =
                    ctrlKey || metaKey
            in
            case ( ctrlOrMeta, shiftKey, key ) of
                ( _, _, "Escape" ) ->
                    FrontendExtra.handleEscapeKey model

                ( True, False, "z" ) ->
                    FrontendExtra.handleUndo model

                ( True, True, "z" ) ->
                    FrontendExtra.handleRedo model

                ( True, _, "y" ) ->
                    FrontendExtra.handleRedo model

                ( True, False, "k" ) ->
                    toggleSearchOverlay model

                ( True, False, "K" ) ->
                    toggleSearchOverlay model

                _ ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            if loggedIn.textInputFocus /= Nothing || Route.toOverlay model.route == Just Route.SearchOverlay then
                                ( loggedIn, Command.none )

                            else
                                case FrontendExtra.currentGame (Local.model loggedIn.localState) model of
                                    Just { guildOrDmId, matchId, match } ->
                                        ( { loggedIn
                                            | games =
                                                SeqDict.update
                                                    guildOrDmId
                                                    (Game.pressedKey matchId key match)
                                                    loggedIn.games
                                          }
                                        , Command.none
                                        )

                                    Nothing ->
                                        ( loggedIn, Command.none )
                        )
                        model

        MessageMenu_PressedShowReactionEmojiSelector guildOrDmId threadRoute _ ->
            showReactionEmojiSelector guildOrDmId threadRoute model

        MessageMenu_PressedReactionEmoji emoji ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    case loggedIn.messageHover of
                        NoMessageHover ->
                            ( loggedIn, Command.none )

                        MessageMenu data ->
                            MessageMenu.close model loggedIn
                                |> toggleReactionEmoji emoji data.guildOrDmId data.threadRoute model

                        MessageHover guildOrDmId threadRoute ->
                            MessageMenu.close model loggedIn
                                |> toggleReactionEmoji emoji guildOrDmId threadRoute model

                        ReactionPopup _ _ _ ->
                            ( loggedIn, Command.none )
                )
                model

        MessageMenu_PressedEditMessage guildOrDmId threadRoute ->
            pressedEditMessage guildOrDmId threadRoute model

        EmojiSelectorMsg emojiMsg ->
            case emojiMsg of
                Emoji.PressedSelectEmoji emojiOrSticker ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            let
                                loggedIn2 =
                                    { loggedIn | emojiSelector = Emoji.selectorInit }
                            in
                            case loggedIn2.showEmojiSelector of
                                EmojiSelectorHidden ->
                                    ( loggedIn2, Command.none )

                                EmojiSelectorForReaction guildOrDmId threadRoute ->
                                    case emojiOrSticker of
                                        EmojiOrSticker_UnicodeEmoji emoji ->
                                            FrontendExtra.handleLocalChange
                                                model.time
                                                (Local_AddReactionEmoji guildOrDmId threadRoute (EmojiOrCustomEmoji_Emoji emoji) |> Just)
                                                { loggedIn2 | showEmojiSelector = EmojiSelectorHidden }
                                                (Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn2.channelScrollPosition)

                                        EmojiOrSticker_Sticker _ ->
                                            ( loggedIn2, Command.none )

                                        EmojiOrSticker_CustomEmoji customEmojiId ->
                                            FrontendExtra.handleLocalChange
                                                model.time
                                                (Local_AddReactionEmoji guildOrDmId threadRoute (EmojiOrCustomEmoji_CustomEmoji customEmojiId) |> Just)
                                                { loggedIn2 | showEmojiSelector = EmojiSelectorHidden }
                                                (Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn2.channelScrollPosition)

                                EmojiSelectorForMessage maybeSelection ->
                                    insertEmojiOrSticker Pages.Guild.channelTextInputId maybeSelection emojiOrSticker model loggedIn2

                                EmojiSelectorForEditMessage _ maybeSelection ->
                                    insertEmojiOrSticker MessageMenu.editMessageTextInputId maybeSelection emojiOrSticker model loggedIn2

                                EmojiSelectorForSheepGameInput input _ maybeSelection ->
                                    insertEmojiOrSticker
                                        (SheepGame.inputId input)
                                        maybeSelection
                                        emojiOrSticker
                                        model
                                        loggedIn2

                                EmojiSelectorForSheepGameReaction guildOrDmId matchId target ->
                                    case emojiOrSticker of
                                        EmojiOrSticker_UnicodeEmoji emoji ->
                                            addSheepGameReaction
                                                guildOrDmId
                                                matchId
                                                target
                                                (EmojiOrCustomEmoji_Emoji emoji)
                                                model
                                                loggedIn2

                                        EmojiOrSticker_CustomEmoji customEmojiId ->
                                            addSheepGameReaction
                                                guildOrDmId
                                                matchId
                                                target
                                                (EmojiOrCustomEmoji_CustomEmoji customEmojiId)
                                                model
                                                loggedIn2

                                        EmojiOrSticker_Sticker _ ->
                                            ( loggedIn2, Command.none )

                                EmojiSelectorForWordSpellingGameReaction guildOrDmId matchId target ->
                                    case emojiOrSticker of
                                        EmojiOrSticker_UnicodeEmoji emoji ->
                                            addWordSpellingGameReaction
                                                guildOrDmId
                                                matchId
                                                target
                                                (EmojiOrCustomEmoji_Emoji emoji)
                                                model
                                                loggedIn2

                                        EmojiOrSticker_CustomEmoji customEmojiId ->
                                            addWordSpellingGameReaction
                                                guildOrDmId
                                                matchId
                                                target
                                                (EmojiOrCustomEmoji_CustomEmoji customEmojiId)
                                                model
                                                loggedIn2

                                        EmojiOrSticker_Sticker _ ->
                                            ( loggedIn2, Command.none )
                        )
                        model

                Emoji.PressedContainer ->
                    ( model, Command.none )

                Emoji.PressedCategory category offset ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            let
                                emojiSelector =
                                    loggedIn.emojiSelector
                            in
                            ( { loggedIn | emojiSelector = { emojiSelector | category = category } }
                            , Dom.setViewportOf Emoji.scrollContainerId 0 (toFloat offset)
                                |> Task.attempt (\_ -> FrontendNoOp)
                            )
                        )
                        model

                Emoji.ScrolledToCategory category ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            let
                                emojiSelector =
                                    loggedIn.emojiSelector
                            in
                            ( { loggedIn | emojiSelector = { emojiSelector | category = category } }
                            , Command.none
                            )
                        )
                        model

                Emoji.PressedSkinTone skinTone ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            FrontendExtra.handleLocalChange
                                model.time
                                (Local_SetEmojiSkinTone skinTone |> Just)
                                loggedIn
                                Command.none
                        )
                        model

                Emoji.MouseEnteredEmoji index emoji ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            let
                                emojiSelector =
                                    loggedIn.emojiSelector
                            in
                            ( { loggedIn
                                | emojiSelector =
                                    { emojiSelector | emojiHovered = Just { index = index, emoji = emoji } }
                              }
                            , Command.none
                            )
                        )
                        model

                Emoji.KeyboardMovedHover index emoji ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            let
                                emojiSelector =
                                    loggedIn.emojiSelector
                            in
                            ( { loggedIn
                                | emojiSelector =
                                    { emojiSelector | emojiHovered = Just { index = index, emoji = emoji } }
                              }
                            , scrollEmojiIntoView index
                            )
                        )
                        model

                Emoji.ClearEmojiHover ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            let
                                emojiSelector =
                                    loggedIn.emojiSelector
                            in
                            ( { loggedIn | emojiSelector = { emojiSelector | emojiHovered = Nothing } }
                            , Command.none
                            )
                        )
                        model

                Emoji.TypedSearchText text ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            ( { loggedIn | emojiSelector = Emoji.setSearch text loggedIn.emojiSelector }, Command.none )
                        )
                        model

                Emoji.PressedClearSearch ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            ( { loggedIn | emojiSelector = Emoji.setSearch "" loggedIn.emojiSelector }, Command.none )
                        )
                        model

                Emoji.NoOp ->
                    ( model, Command.none )

        MessageMenu_PressedReply threadRoute ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    case Route.toGuildOrDmId (Local.model loggedIn.localState).localUser.session.userId model.route of
                        Just ( guildOrDmId, _ ) ->
                            pressedReply guildOrDmId threadRoute loggedIn model

                        Nothing ->
                            ( loggedIn, Command.none )
                )
                model

        MessageMenu_PressedOpenThread messageIndex ->
            case ( model.route, model.loginStatus ) of
                ( GuildRoute guildId (ChannelRoute channelId (NoThreadWithFriends _ _) _) _ _, LoggedIn loggedIn ) ->
                    FrontendExtra.routePush
                        { model | loginStatus = MessageMenu.close model loggedIn |> LoggedIn }
                        (GuildRoute
                            guildId
                            (ChannelRoute channelId (ViewThreadWithFriends messageIndex Nothing HideChannelSettings) Nothing)
                            ChannelsHiddenOnMobile
                            Nothing
                        )

                ( DmRoute dmRoute, LoggedIn loggedIn ) ->
                    case dmRoute.threadRoute of
                        NoThreadWithFriends _ _ ->
                            FrontendExtra.routePush
                                { model | loginStatus = MessageMenu.close model loggedIn |> LoggedIn }
                                (DmRoute { dmRoute | threadRoute = ViewThreadWithFriends messageIndex Nothing HideChannelSettings })

                        ViewThreadWithFriends _ _ _ ->
                            ( model, Command.none )

                ( DiscordGuildRoute guildRoute, LoggedIn loggedIn ) ->
                    case guildRoute.channelRoute of
                        DiscordChannel_ChannelRoute channelId (NoThreadWithFriends _ _) _ ->
                            FrontendExtra.routePush
                                { model | loginStatus = MessageMenu.close model loggedIn |> LoggedIn }
                                (DiscordGuildRoute
                                    { guildRoute
                                        | channelRoute =
                                            DiscordChannel_ChannelRoute
                                                channelId
                                                (ViewThreadWithFriends messageIndex Nothing HideChannelSettings)
                                                Nothing
                                    }
                                )

                        _ ->
                            ( model, Command.none )

                ( DiscordDmRoute _, LoggedIn _ ) ->
                    ( model, Command.none )

                ( SlackWorkspaceRoute routeData, LoggedIn loggedIn ) ->
                    case routeData.channelRoute of
                        SlackChannel_ChannelRoute channelId (NoThreadWithMaybeMessage _) _ ->
                            FrontendExtra.routePush
                                { model | loginStatus = MessageMenu.close model loggedIn |> LoggedIn }
                                (SlackWorkspaceRoute
                                    { routeData
                                        | channelRoute =
                                            SlackChannel_ChannelRoute
                                                channelId
                                                (ViewThreadWithMaybeMessage messageIndex Nothing)
                                                HideChannelSettings
                                    }
                                )

                        SlackChannel_ChannelRoute _ (ViewThreadWithMaybeMessage _ _) _ ->
                            ( model, Command.none )

                        SlackChannel_WorkspaceSettingsRoute ->
                            ( model, Command.none )

                ( SlackDmRoute routeData, LoggedIn loggedIn ) ->
                    case routeData.threadRoute of
                        NoThreadWithMaybeMessage _ ->
                            FrontendExtra.routePush
                                { model | loginStatus = MessageMenu.close model loggedIn |> LoggedIn }
                                (SlackDmRoute { routeData | threadRoute = ViewThreadWithMaybeMessage messageIndex Nothing })

                        ViewThreadWithMaybeMessage _ _ ->
                            ( model, Command.none )

                _ ->
                    ( model, Command.none )

        PressedCloseReplyTo guildOrDmId ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn | replyTo = SeqDict.remove guildOrDmId loggedIn.replyTo }
                    , FrontendExtra.setFocus model Pages.Guild.channelTextInputId
                    )
                )
                model

        CheckedNotificationPermission notificationPermission ->
            let
                startupData =
                    model.startupData
            in
            ( { model | startupData = { startupData | notificationPermission = notificationPermission } }, Command.none )

        TouchStart timeStamp touches ->
            touchStart Nothing Nothing Nothing Nothing (Duration.addTo model.startupData.timeOrigin timeStamp) touches model

        TouchMoved timeStamp newTouches ->
            let
                time : Time.Posix
                time =
                    Duration.addTo model.startupData.timeOrigin timeStamp
            in
            case model.drag of
                Dragging dragging ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            let
                                averageMove : { x : Float, y : Float }
                                averageMove =
                                    Touch.averageTouchMove dragging.touches newTouches |> Vector2d.unwrap
                            in
                            ( case dragging.target of
                                Drag_CallThumbnail ->
                                    { loggedIn
                                        | voiceChat =
                                            Call.dragThumbnail
                                                (MyUi.isMobile model)
                                                averageMove
                                                model.windowSize
                                                loggedIn.voiceChat
                                    }

                                Drag_Game ->
                                    loggedIn

                                Drag_Channel ->
                                    case ( loggedIn.showFileToUploadInfo, loggedIn.messageHover ) of
                                        ( Just _, _ ) ->
                                            loggedIn

                                        ( Nothing, MessageMenu messageMenu ) ->
                                            if dragging.horizontalStart then
                                                loggedIn

                                            else
                                                let
                                                    previousOffset =
                                                        Types.messageMenuMobileOffset messageMenu.mobileMode

                                                    offset =
                                                        Quantity.min
                                                            (MessageMenu.mobileMenuMaxHeight
                                                                messageMenu
                                                                (Local.model loggedIn.localState)
                                                                model
                                                            )
                                                            (Quantity.plus
                                                                (CssPixels.cssPixels -averageMove.y)
                                                                previousOffset
                                                            )
                                                in
                                                { loggedIn
                                                    | messageHover =
                                                        MessageMenu
                                                            { messageMenu
                                                                | mobileMode =
                                                                    { offset = offset
                                                                    , previousOffset = previousOffset
                                                                    , time = time
                                                                    }
                                                                        |> MessageMenuDragging
                                                            }
                                                }

                                        _ ->
                                            if dragging.horizontalStart then
                                                let
                                                    tHorizontal : Float
                                                    tHorizontal =
                                                        averageMove.x / toFloat (Coord.xRaw model.windowSize)
                                                in
                                                { loggedIn
                                                    | sidebarMode =
                                                        case ( loggedIn.textInputFocus, isTouchingTextInput dragging.touches ) of
                                                            ( Just _, True ) ->
                                                                loggedIn.sidebarMode

                                                            _ ->
                                                                dragChannelSidebar
                                                                    (channelSidebarDragRange model.route)
                                                                    time
                                                                    tHorizontal
                                                                    loggedIn.sidebarMode
                                                }

                                            else
                                                loggedIn
                            , Command.none
                            )
                        )
                        { model | drag = Dragging { dragging | touches = newTouches }, dragPrevious = model.drag }

                NoDrag ->
                    ( model, Command.none )

                DragStart _ startTouches ->
                    let
                        averageMove : { x : Float, y : Float }
                        averageMove =
                            Touch.averageTouchMove startTouches newTouches |> Vector2d.unwrap

                        horizontalStart : Bool
                        horizontalStart =
                            abs averageMove.x > abs averageMove.y
                    in
                    case dragTarget startTouches model of
                        Just target ->
                            FrontendExtra.updateLoggedIn
                                (\loggedIn ->
                                    ( case target of
                                        Drag_CallThumbnail ->
                                            { loggedIn
                                                | voiceChat =
                                                    Call.dragThumbnail
                                                        (MyUi.isMobile model)
                                                        averageMove
                                                        model.windowSize
                                                        loggedIn.voiceChat
                                            }

                                        Drag_Channel ->
                                            if horizontalStart then
                                                let
                                                    tHorizontal : Float
                                                    tHorizontal =
                                                        averageMove.x / toFloat (Coord.xRaw model.windowSize)
                                                in
                                                { loggedIn
                                                    | sidebarMode =
                                                        case ( loggedIn.textInputFocus, isTouchingTextInput startTouches ) of
                                                            ( Just _, True ) ->
                                                                loggedIn.sidebarMode

                                                            _ ->
                                                                dragChannelSidebar (channelSidebarDragRange model.route) time tHorizontal loggedIn.sidebarMode
                                                }

                                            else
                                                loggedIn

                                        Drag_Game ->
                                            case FrontendExtra.currentGame (Local.model loggedIn.localState) model of
                                                Just { guildOrDmId, matchId, match } ->
                                                    { loggedIn
                                                        | games =
                                                            SeqDict.updateIfExists
                                                                guildOrDmId
                                                                (Game.dragStart
                                                                    time
                                                                    model.windowSize
                                                                    (Local.model loggedIn.localState).localUser.session.userId
                                                                    (Touch.removeSafeAreaTopInset
                                                                        model.startupData.safeAreaInsetTop
                                                                        startTouches
                                                                    )
                                                                    matchId
                                                                    match
                                                                )
                                                                loggedIn.games
                                                    }

                                                Nothing ->
                                                    loggedIn
                                    , Command.none
                                    )
                                )
                                { model
                                    | drag =
                                        Dragging
                                            { horizontalStart = horizontalStart
                                            , touches = startTouches
                                            , target = target
                                            }
                                    , dragPrevious = model.drag
                                }

                        Nothing ->
                            ( model, Command.none )

        TouchEnd timeStamp ->
            handleTouchEnd (Duration.addTo model.startupData.timeOrigin timeStamp) model

        TouchCancel timeStamp ->
            handleTouchEnd (Duration.addTo model.startupData.timeOrigin timeStamp) model

        ChannelSidebarAnimated elapsedTime ->
            case model.loginStatus of
                LoggedIn loggedIn ->
                    case loggedIn.sidebarMode of
                        ChannelSidebarDragging _ ->
                            ( model, Command.none )

                        ChannelSidebarNotDragging { offset } ->
                            let
                                target : Float
                                target =
                                    FrontendExtra.channelSidebarTarget model.route

                                step : Float
                                step =
                                    Quantity.unwrap (Quantity.for elapsedTime sidebarSpeed)

                                offset2 : Float
                                offset2 =
                                    if offset < target then
                                        min target (offset + step)

                                    else
                                        max target (offset - step)
                            in
                            ( { model
                                | loginStatus =
                                    { loggedIn | sidebarMode = ChannelSidebarNotDragging { offset = offset2 } }
                                        |> LoggedIn
                              }
                            , if target > 1 then
                                -- The conversation view's text input is going off screen,
                                -- so let go of the keyboard it's holding open
                                Dom.blur Pages.Guild.channelTextInputId |> Task.attempt (\_ -> RemoveFocus)

                              else
                                Command.none
                            )

                NotLoggedIn _ ->
                    ( model, Command.none )

        SetScrollToBottom ->
            ( model, Command.none )

        PressedChannelHeaderBackButton ->
            startClosingChannelSidebar model

        PressedShowMembers ->
            setShowMembers ShowChannelSettings model

        PressedHideMembers ->
            setShowMembers HideChannelSettings model

        UserScrolled guildOrDmId threadRoute scrollPosition ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    let
                        local : LocalState
                        local =
                            Local.model loggedIn.localState

                        loadNewer : ( LoggedIn2, Command FrontendOnly ToBackend FrontendMsg_ )
                        loadNewer =
                            case loadNewerMessages guildOrDmId threadRoute local of
                                Just localChange ->
                                    -- Not ScrolledToBottom, since the bottom of what's loaded
                                    -- isn't the bottom of the conversation
                                    FrontendExtra.handleLocalChange
                                        model.time
                                        (Just localChange)
                                        { loggedIn | channelScrollPosition = ScrolledCloseToBottom }
                                        Command.none

                                Nothing ->
                                    -- Already loading
                                    ( loggedIn, Command.none )
                    in
                    case scrollPosition of
                        ScrolledToTop ->
                            FrontendExtra.handleLocalChange
                                model.time
                                (loadOlderMessages guildOrDmId threadRoute local)
                                { loggedIn | channelScrollPosition = scrollPosition }
                                Command.none

                        ScrolledToBottom ->
                            if FrontendExtra.isShowingNewestMessages guildOrDmId threadRoute local then
                                -- Scrolling to the bottom yourself means you've seen the messages
                                -- that arrived while the conversation stayed where it was
                                ( { loggedIn | channelScrollPosition = scrollPosition, newMessagesWhileNotScrolledToBottom = 0 }
                                , Command.none
                                )

                            else
                                loadNewer

                        ScrolledCloseToBottom ->
                            if FrontendExtra.isShowingNewestMessages guildOrDmId threadRoute local then
                                ( { loggedIn | channelScrollPosition = scrollPosition }, Command.none )

                            else
                                loadNewer

                        ScrolledToMiddle ->
                            ( { loggedIn | channelScrollPosition = scrollPosition }, Command.none )
                )
                model

        PressedBody ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( MessageMenu.close
                        model
                        { loggedIn | showEmojiSelector = EmojiSelectorHidden }
                    , Command.none
                    )
                )
                model

        MessageMenu_PressedDeleteMessage guildOrDmId messageIndex ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Just (Local_DeleteMessage guildOrDmId messageIndex))
                        (MessageMenu.close model loggedIn)
                        Command.none
                )
                model

        MessageMenu_PressedMarkAsUnread guildOrDmId threadRoute ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_SetLastViewed
                            guildOrDmId
                            (case threadRoute of
                                ViewThreadWithMessage threadMessageId messageId ->
                                    ViewThreadWithMessage threadMessageId (messageBefore messageId)

                                NoThreadWithMessage messageId ->
                                    NoThreadWithMessage (messageBefore messageId)
                            )
                            |> Just
                        )
                        (MessageMenu.close model loggedIn)
                        Command.none
                )
                model

        MessageMenu_PressedAddCustomEmojisAndStickersToUser customEmojiIds stickerIds ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Just (Local_AddCustomEmojisAndStickersToUser customEmojiIds stickerIds))
                        (MessageMenu.close model loggedIn)
                        Command.none
                )
                model

        MessageMenu_PressedOpenDm otherUserId ->
            case model.loginStatus of
                LoggedIn loggedIn ->
                    FrontendExtra.routePush
                        model
                        (Route.DmRoute
                            { channelId =
                                DmChannelId.fromUserIds
                                    otherUserId
                                    (Local.model loggedIn.localState).localUser.session.userId
                            , threadRoute = NoThreadWithFriends Nothing HideChannelSettings
                            , tab = Nothing
                            , channelsVisible = ChannelsHiddenOnMobile
                            , overlay = Nothing
                            }
                        )

                NotLoggedIn _ ->
                    ( model, Command.none )

        MessageMenu_PressedOpenDiscordDm currentUserId channelId ->
            case model.loginStatus of
                LoggedIn _ ->
                    FrontendExtra.routePush
                        model
                        (Route.DiscordDmRoute
                            { currentDiscordUserId = currentUserId
                            , channelId = channelId
                            , viewingMessage = Nothing
                            , showMembersTab = HideChannelSettings
                            , tab = Nothing
                            , channelsVisible = ChannelsHiddenOnMobile
                            , overlay = Nothing
                            }
                        )

                NotLoggedIn _ ->
                    ( model, Command.none )

        ScrolledToMessage ->
            ( model, Command.none )

        MessageMenu_PressedClose ->
            FrontendExtra.updateLoggedIn (\loggedIn -> ( MessageMenu.close model loggedIn, Command.none )) model

        MessageMenu_PressedContainer ->
            ( model, Command.none )

        PressedCancelMessageEdit guildOrDmId ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn | editMessage = SeqDict.remove guildOrDmId loggedIn.editMessage }
                    , Command.none
                    )
                )
                model

        CheckMessageAltPress startTime guildOrDmId threadRoute isThreadStarter maybeImageUrl maybeLinkUrl maybeReactionIndex ->
            case model.drag of
                DragStart dragStart _ ->
                    if startTime == dragStart then
                        FrontendExtra.updateLoggedIn
                            (\loggedIn ->
                                ( case maybeReactionIndex of
                                    Just reactionIndex ->
                                        { loggedIn | messageHover = ReactionPopup guildOrDmId threadRoute reactionIndex }

                                    Nothing ->
                                        handleAltPressedMessage
                                            guildOrDmId
                                            threadRoute
                                            isThreadStarter
                                            maybeImageUrl
                                            maybeLinkUrl
                                            Coord.origin
                                            loggedIn
                                            (Local.model loggedIn.localState)
                                            model
                                , Ports.hapticFeedback
                                )
                            )
                            model

                    else
                        ( model, Command.none )

                NoDrag ->
                    ( model, Command.none )

                Dragging _ ->
                    ( model, Command.none )

        MessageMenuAnimated elapsedTime ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn
                        | messageHover =
                            case loggedIn.messageHover of
                                NoMessageHover ->
                                    loggedIn.messageHover

                                MessageHover _ _ ->
                                    loggedIn.messageHover

                                ReactionPopup _ _ _ ->
                                    loggedIn.messageHover

                                MessageMenu messageMenu ->
                                    case messageMenu.mobileMode of
                                        MessageMenuOpening { offset, targetOffset } ->
                                            let
                                                delta : Quantity Float CssPixels
                                                delta =
                                                    Quantity.for elapsedTime MessageMenu.messageMenuSpeed

                                                offsetNext : Quantity Float CssPixels
                                                offsetNext =
                                                    if offset |> Quantity.lessThan targetOffset then
                                                        offset |> Quantity.plus delta

                                                    else
                                                        offset |> Quantity.minus delta
                                            in
                                            { messageMenu
                                                | mobileMode =
                                                    if
                                                        (offsetNext |> Quantity.lessThan targetOffset)
                                                            == (offset |> Quantity.lessThan targetOffset)
                                                    then
                                                        MessageMenuOpening { offset = offsetNext, targetOffset = targetOffset }

                                                    else
                                                        MessageMenuFixed targetOffset
                                            }
                                                |> MessageMenu

                                        MessageMenuClosing offset maybeEdit ->
                                            let
                                                offsetNext : Quantity Float CssPixels
                                                offsetNext =
                                                    offset
                                                        |> Quantity.minus (Quantity.for elapsedTime MessageMenu.messageMenuSpeed)
                                            in
                                            if offsetNext |> Quantity.lessThanOrEqualToZero then
                                                NoMessageHover

                                            else
                                                { messageMenu | mobileMode = MessageMenuClosing offsetNext maybeEdit }
                                                    |> MessageMenu

                                        MessageMenuDragging _ ->
                                            MessageMenu messageMenu

                                        MessageMenuFixed _ ->
                                            MessageMenu messageMenu
                      }
                    , Command.none
                    )
                )
                model

        PressedShowUserOption ->
            FrontendExtra.routePush model (Route.setOverlay (Just Route.UserOptionsOverlay) model.route)

        PressedCloseOverlay ->
            FrontendExtra.routePush model (Route.setOverlay Nothing model.route)

        PressedExpandContainer section ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (if
                            SeqSet.member
                                section
                                (Local.model loggedIn.localState).localUser.session.expandedUserOptions
                         then
                            Local_CollapseUserOptionSection section |> Just

                         else
                            Local_ExpandUserOptionSection section { collapseOthers = False } |> Just
                        )
                        loggedIn
                        Command.none
                )
                model

        TwoFactorMsg twoFactorMsg ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    let
                        ( twoFactor2, cmd ) =
                            TwoFactorAuthentication.update twoFactorMsg loggedIn.twoFactor
                    in
                    ( { loggedIn | twoFactor = twoFactor2 }, Command.map TwoFactorToBackend TwoFactorMsg cmd )
                )
                model

        AiChatMsg aiChatMsg ->
            let
                ( aiChatModel2, aiChatCmd ) =
                    AiChat.update aiChatMsg model.aiChatModel
            in
            ( { model | aiChatModel = aiChatModel2 }
            , Command.map AiChatToBackend AiChatMsg aiChatCmd
            )

        GameMsg gameMsg ->
            case model.loginStatus of
                LoggedIn loggedIn ->
                    let
                        local =
                            Local.model loggedIn.localState
                    in
                    case FrontendExtra.currentGamesTab local model.route of
                        Just gamesTab ->
                            let
                                ( gameModel2, outMsgs ) =
                                    Game.update
                                        model.time
                                        model.windowSize
                                        local.localUser
                                        gamesTab.guildOrDmId
                                        gameMsg
                                        gamesTab.newMatchId
                                        (case gamesTab.maybeMatchId of
                                            Just matchId ->
                                                case SeqDict.get matchId gamesTab.channelGames of
                                                    Just matchData ->
                                                        Just ( matchId, matchData )

                                                    Nothing ->
                                                        Nothing

                                            Nothing ->
                                                Nothing
                                        )
                                        (SeqDict.get gamesTab.guildOrDmId loggedIn.games |> Maybe.withDefault Game.initModel)

                                ( loggedIn2, localChangeCmd ) =
                                    List.foldl
                                        (\outMsg ( accLoggedIn, accCmd ) ->
                                            case outMsg of
                                                Game.OutLocalChange change ->
                                                    FrontendExtra.handleLocalChange
                                                        model.time
                                                        (Just (Local_Game gamesTab.guildOrDmId change))
                                                        accLoggedIn
                                                        accCmd

                                                Game.SaveSheepGameQuestions questions ->
                                                    FrontendExtra.handleLocalChange
                                                        model.time
                                                        (Just (Local_SetSheepGameQuestions questions))
                                                        accLoggedIn
                                                        accCmd

                                                _ ->
                                                    ( accLoggedIn, accCmd )
                                        )
                                        ( { loggedIn
                                            | games =
                                                SeqDict.update gamesTab.guildOrDmId (\_ -> Just gameModel2) loggedIn.games
                                          }
                                        , Command.none
                                        )
                                        outMsgs

                                ( model2, effectCmd ) =
                                    handleGameOutMsgs outMsgs { model | loginStatus = LoggedIn loggedIn2 }
                            in
                            ( model2, Command.batch [ localChangeCmd, Command.batch (List.reverse effectCmd) ] )

                        Nothing ->
                            ( model, Command.none )

                NotLoggedIn _ ->
                    ( model, Command.none )

        CheckedSheepGameSaveDebounce guildOrDmId matchId input counter ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (SeqDict.get guildOrDmId loggedIn.games
                            |> Maybe.andThen
                                (Game.sheepGameInputToSave
                                    model.time
                                    (Local.model loggedIn.localState).localUser
                                    matchId
                                    input
                                    counter
                                )
                            |> Maybe.map (Local_Game guildOrDmId)
                        )
                        loggedIn
                        Command.none
                )
                model

        CheckedSheepGameQuestionsDebounce guildOrDmId counter ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (SeqDict.get guildOrDmId loggedIn.games
                            |> Maybe.andThen (Game.sheepGameQuestionsToSave counter)
                            |> Maybe.map Local_SetSheepGameQuestions
                        )
                        loggedIn
                        Command.none
                )
                model

        UserNameEditableMsg editableMsg ->
            handleEditable
                editableMsg
                (\userOptions value -> { userOptions | name = value })
                (\value loggedIn -> FrontendExtra.handleLocalChange model.time (Just (Local_SetName value)) loggedIn Command.none)
                model

        OneFrameAfterDragEnd ->
            ( { model | dragPrevious = model.drag }, Command.none )

        GotFileToEncrypt guildOrDmId fileId contentType bytes ->
            FrontendExtra.updateLoggedIn
                (FrontendExtra.startEncryptingFile guildOrDmId fileId contentType bytes)
                model

        GotFileHashName guildOrDmId fileStatusId clientMetadata result ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    let
                        filesToUpload : SeqDict ( AnyGuildOrDmId, ThreadRoute ) (NonemptyDict (Id FileId) FileStatus)
                        filesToUpload =
                            SeqDict.updateIfExists
                                guildOrDmId
                                (NonemptyDict.updateIfExists fileStatusId (FileStatus.addFileHash clientMetadata result))
                                loggedIn.filesToUpload
                    in
                    ( { loggedIn | filesToUpload = filesToUpload }
                      -- The key is only worth leaving with the service worker now that the
                      -- upload has come back with the address the ciphertext sits at.
                    , case
                        SeqDict.get guildOrDmId filesToUpload
                            |> Maybe.andThen (NonemptyDict.get fileStatusId)
                      of
                        Just (FileUploaded fileData) ->
                            case FileStatus.fileKey fileData of
                                Just key ->
                                    Encryption.storeFileKeys [ key ]

                                Nothing ->
                                    Command.none

                        Just (FileUploading _ _ _ _) ->
                            Command.none

                        Just (FilePeerToPeer _) ->
                            Command.none

                        Just (FileError _ _ _ _ _) ->
                            Command.none

                        Nothing ->
                            Command.none
                    )
                )
                model

        PressedDeleteAttachedFile guildOrDmId fileId ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    let
                        local =
                            Local.model loggedIn.localState

                        allUsers =
                            User.allUsers local.localUser

                        removeFile : SeqDict ( channelId, Maybe (Id ChannelMessageId) ) { name : String } -> NonemptyString -> Maybe NonemptyString
                        removeFile channels draft =
                            case
                                RichText.fromNonemptyString local.localUser.timezone allUsers channels draft
                                    |> RichText.removeAttachedFile (\a -> a == fileId)
                            of
                                Just richText ->
                                    RichText.toString local.localUser.timezone False allUsers channels richText
                                        |> String.Nonempty.fromString

                                Nothing ->
                                    Nothing
                    in
                    ( { loggedIn
                        | filesToUpload =
                            SeqDict.update
                                guildOrDmId
                                (\maybe ->
                                    case maybe of
                                        Just dict ->
                                            NonemptyDict.toSeqDict dict
                                                |> SeqDict.remove fileId
                                                |> NonemptyDict.fromSeqDict

                                        Nothing ->
                                            Nothing
                                )
                                loggedIn.filesToUpload
                        , drafts =
                            SeqDict.update
                                guildOrDmId
                                (\maybe ->
                                    case maybe of
                                        Just draft ->
                                            case Tuple.first guildOrDmId of
                                                GuildOrDmId guildOrDmId2 ->
                                                    removeFile (LocalState.channelMentions guildOrDmId2 local) draft

                                                DiscordGuildOrDmId guildOrDmId2 ->
                                                    removeFile (LocalState.discordChannelMentions guildOrDmId2 local) draft

                                                SlackGuildOrDmId guildOrDmId2 ->
                                                    removeFile (LocalState.slackChannelMentions guildOrDmId2 local) draft

                                        Nothing ->
                                            Nothing
                                )
                                loggedIn.drafts
                      }
                    , Http.cancel (FileStatus.uploadTrackerId guildOrDmId fileId)
                    )
                )
                model

        EditMessage_PressedDeleteAttachedFile guildOrDmId fileId ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    let
                        local =
                            Local.model loggedIn.localState

                        allUsers =
                            User.allUsers local.localUser

                        removeFile : SeqDict ( channelId, Maybe (Id ChannelMessageId) ) { name : String } -> NonemptyString -> String -> String
                        removeFile channels nonempty text =
                            case
                                RichText.fromNonemptyString local.localUser.timezone allUsers channels nonempty
                                    |> RichText.removeAttachedFile (\a -> a == fileId)
                            of
                                Just richText ->
                                    RichText.toString local.localUser.timezone False allUsers channels richText

                                Nothing ->
                                    text
                    in
                    ( case SeqDict.get guildOrDmId loggedIn.editMessage of
                        Just edit ->
                            { loggedIn
                                | editMessage =
                                    SeqDict.insert
                                        guildOrDmId
                                        { edit
                                            | text =
                                                case String.Nonempty.fromString edit.text of
                                                    Just nonempty ->
                                                        case Tuple.first guildOrDmId of
                                                            GuildOrDmId guildOrDmId2 ->
                                                                removeFile (LocalState.channelMentions guildOrDmId2 local) nonempty edit.text

                                                            DiscordGuildOrDmId guildOrDmId2 ->
                                                                removeFile (LocalState.discordChannelMentions guildOrDmId2 local) nonempty edit.text

                                                            SlackGuildOrDmId guildOrDmId2 ->
                                                                removeFile (LocalState.slackChannelMentions guildOrDmId2 local) nonempty edit.text

                                                    Nothing ->
                                                        edit.text
                                            , attachedFiles = SeqDict.remove fileId edit.attachedFiles
                                        }
                                        loggedIn.editMessage
                            }

                        Nothing ->
                            loggedIn
                    , Http.cancel (FileStatus.uploadTrackerId guildOrDmId fileId)
                    )
                )
                model

        EditMessage_SelectedFilesToAttach guildOrDmId file files ->
            FrontendExtra.editMessage_gotFiles guildOrDmId (Nonempty file files) model

        EditMessage_GotFileHashName guildOrDmId messageIndex fileId result ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn
                        | editMessage =
                            SeqDict.updateIfExists
                                guildOrDmId
                                (\edit ->
                                    if edit.messageIndex == messageIndex then
                                        { edit
                                            | attachedFiles =
                                                SeqDict.updateIfExists
                                                    fileId
                                                    (FileStatus.addFileHash Nothing result)
                                                    edit.attachedFiles
                                        }

                                    else
                                        edit
                                )
                                loggedIn.editMessage
                      }
                    , Command.none
                    )
                )
                model

        FileUploadProgress guildOrDmId fileId progress ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn
                        | filesToUpload =
                            SeqDict.updateIfExists
                                guildOrDmId
                                (NonemptyDict.updateIfExists
                                    fileId
                                    (\fileStatus ->
                                        case fileStatus of
                                            FileUploading fileName fileSize contentType isEncrypted ->
                                                FileUploading
                                                    fileName
                                                    (case progress of
                                                        Http.Sending progress2 ->
                                                            progress2

                                                        Http.Receiving { received } ->
                                                            { sent = received, size = fileSize.size }
                                                    )
                                                    contentType
                                                    isEncrypted

                                            FileUploaded _ ->
                                                fileStatus

                                            FilePeerToPeer _ ->
                                                fileStatus

                                            FileError _ _ _ _ _ ->
                                                fileStatus
                                    )
                                )
                                loggedIn.filesToUpload
                      }
                    , Command.none
                    )
                )
                model

        ImageViewerMsg imageViewerMsg ->
            ( { model | imageViewer = Maybe.andThen (ImageViewer.update model.windowSize imageViewerMsg) model.imageViewer }
            , Command.none
            )

        MessageViewMsg guildOrDmId threadRoute messageViewMsg ->
            case messageViewMsg of
                MessageView.MessageView_PressedSpoiler spoilerIndex ->
                    handleRevealSpoilers guildOrDmId threadRoute spoilerIndex model

                MessageView.MessageView_MouseEnteredMessage ->
                    handleMouseEnteredMessage guildOrDmId threadRoute model

                MessageView.MessageView_MouseExitedMessage ->
                    handleMouseExitedMessage guildOrDmId threadRoute model

                MessageView.MessageView_TouchStart timeStamp isThreadStarter maybeImageUrl maybeLinkUrl maybeReactionIndex touches ->
                    touchStart
                        (Just ( guildOrDmId, threadRoute, isThreadStarter ))
                        maybeImageUrl
                        maybeLinkUrl
                        maybeReactionIndex
                        (Duration.addTo model.startupData.timeOrigin timeStamp)
                        touches
                        model

                MessageView.MessageView_AltPressedMessage isThreadStarter maybeImageUrl maybeLinkUrl maybeReactionIndex clickedAt ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            ( case ( maybeReactionIndex, MyUi.isMobile model, model.drag ) of
                                -- A long press on Android opens the context menu as well
                                ( Just reactionIndex, True, DragStart _ _ ) ->
                                    { loggedIn | messageHover = ReactionPopup guildOrDmId threadRoute reactionIndex }

                                _ ->
                                    handleAltPressedMessage
                                        guildOrDmId
                                        threadRoute
                                        isThreadStarter
                                        maybeImageUrl
                                        maybeLinkUrl
                                        clickedAt
                                        loggedIn
                                        (Local.model loggedIn.localState)
                                        model
                            , Command.none
                            )
                        )
                        model

                MessageView.MessageView_PressedReactionEmoji_Remove emoji ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            if isReleasingReactionLongPress guildOrDmId threadRoute loggedIn then
                                ( loggedIn, Command.none )

                            else
                                FrontendExtra.handleLocalChange
                                    model.time
                                    (Local_RemoveReactionEmoji guildOrDmId threadRoute emoji |> Just)
                                    loggedIn
                                    Command.none
                        )
                        model

                MessageView.MessageView_PressedReactionEmoji_Add emoji ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            if isReleasingReactionLongPress guildOrDmId threadRoute loggedIn then
                                ( loggedIn, Command.none )

                            else
                                FrontendExtra.handleLocalChange
                                    model.time
                                    (Local_AddReactionEmoji guildOrDmId threadRoute emoji |> Just)
                                    loggedIn
                                    (Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn.channelScrollPosition)
                        )
                        model

                MessageView.MessageView_PressedReplyLink ->
                    case model.loginStatus of
                        LoggedIn loggedIn ->
                            case guildOrDmId of
                                GuildOrDmId guildOrDmId2 ->
                                    case LocalState.guildOrDmIdToMessage guildOrDmId2 threadRoute (Local.model loggedIn.localState) of
                                        Just ( _, maybeRepliedTo ) ->
                                            case ( guildOrDmId2, maybeRepliedTo ) of
                                                ( GuildOrDmId_Guild { guildId, channelId }, Message.ViewThreadWithRepliedTo threadId (Just repliedTo) ) ->
                                                    FrontendExtra.routePush
                                                        model
                                                        (GuildRoute
                                                            guildId
                                                            (ChannelRoute
                                                                channelId
                                                                (ViewThreadWithFriends threadId (Just repliedTo) HideChannelSettings)
                                                                Nothing
                                                            )
                                                            ChannelsHiddenOnMobile
                                                            Nothing
                                                        )

                                                ( GuildOrDmId_Guild { guildId, channelId }, Message.NoThreadWithRepliedTo (Message.RepliedToMessage repliedTo) ) ->
                                                    FrontendExtra.routePush
                                                        model
                                                        (GuildRoute
                                                            guildId
                                                            (ChannelRoute
                                                                channelId
                                                                (NoThreadWithFriends (Just repliedTo) HideChannelSettings)
                                                                Nothing
                                                            )
                                                            ChannelsHiddenOnMobile
                                                            Nothing
                                                        )

                                                ( GuildOrDmId_Dm { otherUserId }, Message.ViewThreadWithRepliedTo threadId (Just repliedTo) ) ->
                                                    FrontendExtra.routePush
                                                        model
                                                        (DmRoute
                                                            { channelId =
                                                                DmChannelId.fromUserIds
                                                                    (Local.model loggedIn.localState |> .localUser |> .session |> .userId)
                                                                    otherUserId
                                                            , threadRoute =
                                                                ViewThreadWithFriends threadId (Just repliedTo) HideChannelSettings
                                                            , tab = Nothing
                                                            , channelsVisible = ChannelsHiddenOnMobile
                                                            , overlay = Nothing
                                                            }
                                                        )

                                                ( GuildOrDmId_Dm { otherUserId }, Message.NoThreadWithRepliedTo (Message.RepliedToMessage repliedTo) ) ->
                                                    FrontendExtra.routePush
                                                        model
                                                        (DmRoute
                                                            { channelId =
                                                                DmChannelId.fromUserIds
                                                                    (Local.model loggedIn.localState |> .localUser |> .session |> .userId)
                                                                    otherUserId
                                                            , threadRoute =
                                                                NoThreadWithFriends (Just repliedTo) HideChannelSettings
                                                            , tab = Nothing
                                                            , channelsVisible = ChannelsHiddenOnMobile
                                                            , overlay = Nothing
                                                            }
                                                        )

                                                ( _, Message.NoThreadWithRepliedTo (Message.RepliedToGame matchId repliedToGame) ) ->
                                                    FrontendExtra.routePush
                                                        model
                                                        (Route.setChannelHeaderTab
                                                            (Just (ChannelHeaderTab_Games (Just matchId) (Just repliedToGame)))
                                                            model.route
                                                        )

                                                _ ->
                                                    ( model, Command.none )

                                        _ ->
                                            ( model, Command.none )

                                DiscordGuildOrDmId guildOrDmId2 ->
                                    case LocalState.discordGuildOrDmIdToMessage guildOrDmId2 threadRoute (Local.model loggedIn.localState) of
                                        Just ( _, maybeRepliedTo ) ->
                                            case ( guildOrDmId2, maybeRepliedTo ) of
                                                ( DiscordGuildOrDmId_Guild { currentUserId, guildId, channelId }, ViewThreadWithMaybeMessage threadId (Just repliedTo) ) ->
                                                    FrontendExtra.routePush
                                                        model
                                                        ({ currentDiscordUserId = currentUserId
                                                         , guildId = guildId
                                                         , channelRoute =
                                                            DiscordChannel_ChannelRoute
                                                                channelId
                                                                (ViewThreadWithFriends threadId (Just repliedTo) HideChannelSettings)
                                                                Nothing
                                                         , channelsVisible = ChannelsHiddenOnMobile
                                                         , overlay = Nothing
                                                         }
                                                            |> DiscordGuildRoute
                                                        )

                                                ( DiscordGuildOrDmId_Guild { currentUserId, guildId, channelId }, NoThreadWithMaybeMessage (Just repliedTo) ) ->
                                                    FrontendExtra.routePush
                                                        model
                                                        ({ currentDiscordUserId = currentUserId
                                                         , guildId = guildId
                                                         , channelRoute =
                                                            DiscordChannel_ChannelRoute
                                                                channelId
                                                                (NoThreadWithFriends (Just repliedTo) HideChannelSettings)
                                                                Nothing
                                                         , channelsVisible = ChannelsHiddenOnMobile
                                                         , overlay = Nothing
                                                         }
                                                            |> DiscordGuildRoute
                                                        )

                                                ( DiscordGuildOrDmId_Dm { currentUserId, channelId }, NoThreadWithMaybeMessage (Just repliedTo) ) ->
                                                    FrontendExtra.routePush
                                                        model
                                                        (DiscordDmRoute
                                                            { currentDiscordUserId = currentUserId
                                                            , channelId = channelId
                                                            , viewingMessage = Just repliedTo
                                                            , showMembersTab = HideChannelSettings
                                                            , tab = Nothing
                                                            , channelsVisible = ChannelsHiddenOnMobile
                                                            , overlay = Nothing
                                                            }
                                                        )

                                                _ ->
                                                    ( model, Command.none )

                                        _ ->
                                            ( model, Command.none )

                                SlackGuildOrDmId _ ->
                                    ( model, Command.none )

                        NotLoggedIn _ ->
                            ( model, Command.none )

                MessageView.MessageViewMsg_PressedShowReactionEmojiSelector ->
                    showReactionEmojiSelector guildOrDmId threadRoute model

                MessageView.MessageViewMsg_PressedEditMessage ->
                    pressedEditMessage guildOrDmId threadRoute model

                MessageView.MessageViewMsg_PressedReply ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn -> pressedReply guildOrDmId threadRoute loggedIn model)
                        model

                MessageView.MessageViewMsg_PressedShowFullMenu isThreadStarter clickedAt ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            let
                                local : LocalState
                                local =
                                    Local.model loggedIn.localState
                            in
                            ( { loggedIn
                                | messageHover =
                                    MessageMenu
                                        { position = clickedAt
                                        , guildOrDmId = guildOrDmId
                                        , threadRoute = threadRoute
                                        , isThreadStarter = isThreadStarter
                                        , imageUrl = Nothing
                                        , linkUrl = Nothing
                                        , mobileMode =
                                            MessageMenuOpening
                                                { offset = Quantity.zero
                                                , targetOffset =
                                                    MessageMenu.mobileMenuOpeningOffset
                                                        guildOrDmId
                                                        threadRoute
                                                        isThreadStarter
                                                        Nothing
                                                        Nothing
                                                        local
                                                        model
                                                }
                                        }
                              }
                            , Command.none
                            )
                        )
                        model

                MessageView.MessageView_PressedViewThreadLink ->
                    case ( guildOrDmId, threadRoute ) of
                        ( GuildOrDmId (GuildOrDmId_Guild { guildId, channelId }), NoThreadWithMessage messageId ) ->
                            FrontendExtra.routePush
                                model
                                (GuildRoute
                                    guildId
                                    (ChannelRoute channelId (ViewThreadWithFriends messageId Nothing HideChannelSettings) Nothing)
                                    ChannelsHiddenOnMobile
                                    Nothing
                                )

                        ( GuildOrDmId (GuildOrDmId_Dm { otherUserId }), NoThreadWithMessage messageId ) ->
                            case model.loginStatus of
                                LoggedIn loggedIn ->
                                    { channelId =
                                        DmChannelId.fromUserIds
                                            (Local.model loggedIn.localState |> .localUser |> .session |> .userId)
                                            otherUserId
                                    , threadRoute = ViewThreadWithFriends messageId Nothing HideChannelSettings
                                    , tab = Nothing
                                    , channelsVisible = ChannelsHiddenOnMobile
                                    , overlay = Nothing
                                    }
                                        |> DmRoute
                                        |> FrontendExtra.routePush model

                                NotLoggedIn _ ->
                                    ( model, Command.none )

                        ( DiscordGuildOrDmId (DiscordGuildOrDmId_Guild { currentUserId, guildId, channelId }), NoThreadWithMessage messageId ) ->
                            FrontendExtra.routePush
                                model
                                ({ currentDiscordUserId = currentUserId
                                 , guildId = guildId
                                 , channelRoute =
                                    DiscordChannel_ChannelRoute
                                        channelId
                                        (ViewThreadWithFriends messageId Nothing HideChannelSettings)
                                        Nothing
                                 , channelsVisible = ChannelsHiddenOnMobile
                                 , overlay = Nothing
                                 }
                                    |> DiscordGuildRoute
                                )

                        ( DiscordGuildOrDmId (DiscordGuildOrDmId_Dm { currentUserId, channelId }), NoThreadWithMessage _ ) ->
                            FrontendExtra.routePush
                                model
                                (DiscordDmRoute
                                    { currentDiscordUserId = currentUserId
                                    , channelId = channelId
                                    , viewingMessage = Nothing
                                    , showMembersTab = HideChannelSettings
                                    , tab = Nothing
                                    , channelsVisible = ChannelsHiddenOnMobile
                                    , overlay = Nothing
                                    }
                                )

                        ( SlackGuildOrDmId (SlackGuildOrDmId_Workspace { currentUserId, teamId, channelId }), NoThreadWithMessage messageId ) ->
                            FrontendExtra.routePush
                                model
                                (SlackWorkspaceRoute
                                    { currentSlackUserId = currentUserId
                                    , teamId = teamId
                                    , channelRoute = SlackChannel_ChannelRoute channelId (ViewThreadWithMaybeMessage messageId Nothing) HideChannelSettings
                                    , channelsVisible = ChannelsHiddenOnMobile
                                    , overlay = Nothing
                                    }
                                )

                        ( SlackGuildOrDmId (SlackGuildOrDmId_Dm { currentUserId, channelId }), NoThreadWithMessage messageId ) ->
                            FrontendExtra.routePush
                                model
                                (SlackDmRoute
                                    { currentSlackUserId = currentUserId
                                    , channelId = channelId
                                    , threadRoute = ViewThreadWithMaybeMessage messageId Nothing
                                    , showMembersTab = HideChannelSettings
                                    , channelsVisible = ChannelsHiddenOnMobile
                                    , overlay = Nothing
                                    }
                                )

                        _ ->
                            ( model, Command.none )

                MessageView.MessageView_PressedNonWhitelistLink url ->
                    handlePressedNonWhitelistLink url model

                MessageView.MessageView_PressedImage { imageId, fileUrl, imageSize, position, displayWidth } ->
                    case Route.toChannelHeaderTab model.route of
                        Just ChannelHeaderTab_Draw ->
                            let
                                displayHeight : Float
                                displayHeight =
                                    if Coord.xRaw imageSize > 0 then
                                        displayWidth * toFloat (Coord.yRaw imageSize) / toFloat (Coord.xRaw imageSize)

                                    else
                                        displayWidth
                            in
                            selectDrawingAnchor
                                guildOrDmId
                                (Drawing.MessageAnchor
                                    threadRoute
                                    (case imageId of
                                        RichText.PressedAttachedFileImage fileId ->
                                            Drawing.ImageAttachmentAnchor fileId

                                        RichText.PressedEmbedImage embedIndex ->
                                            Drawing.EmbedImageAnchor embedIndex
                                    )
                                )
                                position
                                ( displayWidth / 2, displayHeight / 2 )
                                -- Strokes on images are stored in the image's full resolution
                                -- coordinates so they stay aligned when the image is scaled
                                -- down to fit smaller screens
                                (if displayWidth > 0 then
                                    toFloat (Coord.xRaw imageSize) / displayWidth

                                 else
                                    1
                                )
                                model

                        _ ->
                            ( { model | imageViewer = Just (ImageViewer.init { url = fileUrl, imageSize = imageSize }) }
                            , Command.none
                            )

                MessageView.MessageView_NoOp ->
                    ( model, Command.none )

                MessageView.MessageViewMsg_PressedReactionEmoji emoji ->
                    FrontendExtra.updateLoggedIn (toggleReactionEmoji emoji guildOrDmId threadRoute model) model

                MessageView.MessageViewMsg_PressedCallStartedCard ->
                    case model.route of
                        DmRoute dmRoute ->
                            FrontendExtra.routePush model (DmRoute { dmRoute | tab = Just ChannelHeaderTab_VoiceChat })

                        HomePageRoute _ ->
                            ( model, Command.none )

                        AdminRoute _ ->
                            ( model, Command.none )

                        NewGuildRoute ->
                            ( model, Command.none )

                        GuildRoute guildId channelRoute channelsVisible overlay ->
                            case channelRoute of
                                ChannelRoute channelId (NoThreadWithFriends a b) _ ->
                                    FrontendExtra.routePush
                                        model
                                        (GuildRoute
                                            guildId
                                            (ChannelRoute
                                                channelId
                                                (NoThreadWithFriends a b)
                                                (Just ChannelHeaderTab_VoiceChat)
                                            )
                                            channelsVisible
                                            overlay
                                        )

                                ChannelRoute _ (ViewThreadWithFriends _ _ _) _ ->
                                    ( model, Command.none )

                                NewChannelRoute ->
                                    ( model, Command.none )

                                GuildSettingsRoute ->
                                    ( model, Command.none )

                                JoinRoute _ ->
                                    ( model, Command.none )

                        DiscordGuildRoute _ ->
                            ( model, Command.none )

                        DiscordDmRoute _ ->
                            ( model, Command.none )

                        AiChatRoute ->
                            ( model, Command.none )

                        TextEditorRoute ->
                            ( model, Command.none )

                        PrivacyRoute ->
                            ( model, Command.none )

                        LinkDiscord _ ->
                            ( model, Command.none )

                        PublicGoMatchRoute _ ->
                            ( model, Command.none )

                        SlackWorkspaceRoute _ ->
                            ( model, Command.none )

                        SlackDmRoute _ ->
                            ( model, Command.none )

                MessageView.MessageViewMsg_PressedGameStartedCard ->
                    case threadRoute of
                        NoThreadWithMessage messageId ->
                            let
                                newRoute : Route
                                newRoute =
                                    Route.setChannelHeaderTab
                                        (Just (ChannelHeaderTab_Games (Just messageId) Nothing))
                                        model.route
                            in
                            if newRoute == model.route then
                                ( model, Command.none )

                            else
                                FrontendExtra.routePush model newRoute

                        ViewThreadWithMessage _ _ ->
                            ( model, Command.none )

                MessageView.MessageView_PressedUserIconAnchor elementPosition anchorHalfSize ->
                    case Route.toChannelHeaderTab model.route of
                        Just ChannelHeaderTab_Draw ->
                            selectDrawingAnchor
                                guildOrDmId
                                (Drawing.MessageAnchor threadRoute Drawing.UserIconAnchor)
                                elementPosition
                                anchorHalfSize
                                1
                                model

                        _ ->
                            ( model, Command.none )

                MessageView.MessageView_PressedTimestamp elementPosition anchorHalfSize ->
                    case Route.toChannelHeaderTab model.route of
                        Just ChannelHeaderTab_Draw ->
                            selectDrawingAnchor
                                guildOrDmId
                                (Drawing.MessageAnchor threadRoute Drawing.TimestampAnchor)
                                elementPosition
                                anchorHalfSize
                                1
                                model

                        _ ->
                            ( model, Command.none )

                MessageView.MessageView_PressedDateDivider date elementPosition anchorHalfSize ->
                    case Route.toChannelHeaderTab model.route of
                        Just ChannelHeaderTab_Draw ->
                            selectDrawingAnchor
                                guildOrDmId
                                (Drawing.DateDividerAnchor (Id.threadRouteWithoutMessage threadRoute) date)
                                elementPosition
                                anchorHalfSize
                                1
                                model

                        _ ->
                            ( model, Command.none )

                MessageView.MessageView_PressedCardAnchor elementPosition anchorHalfSize ->
                    case Route.toChannelHeaderTab model.route of
                        Just ChannelHeaderTab_Draw ->
                            selectDrawingAnchor
                                guildOrDmId
                                (Drawing.MessageAnchor threadRoute Drawing.CardAnchor)
                                elementPosition
                                anchorHalfSize
                                1
                                model

                        _ ->
                            ( model, Command.none )

                MessageView.MessageView_PressedUserIconButton otherUserId ->
                    handlePressedUserIconButton otherUserId model

                MessageView.MessageView_PressedDiscordUserIconButton otherUserId ->
                    handlePressedDiscordUserIconButton otherUserId model

                MessageView.MessageView_PressedChannelMention channelId threadRoute2 ->
                    handlePressedChannelMention guildOrDmId channelId threadRoute2 model

                MessageView.MessageView_PressedDiscordChannelMention channelId threadRoute2 ->
                    handlePressedDiscordChannelMention guildOrDmId channelId threadRoute2 model

                MessageView.MessageView_PressedCopyCode text ->
                    copyText text model

                MessageView.MessageView_PressedPeerToPeerFile uploader peerToPeerFile ->
                    handlePressedPeerToPeerFile guildOrDmId threadRoute uploader peerToPeerFile model

        GotRegisterPushSubscription result ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_RegisterPushSubscription model.time result |> Just)
                        loggedIn
                        Command.none
                )
                model

        SelectedNotificationMode notificationMode ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_SetNotificationMode notificationMode |> Just)
                        loggedIn
                        (case notificationMode of
                            NoNotifications ->
                                Command.none

                            NotifyWhenRunning ->
                                Ports.requestNotificationPermission

                            PushNotifications ->
                                -- Registering the push subscription asks for notification permission
                                -- itself, since Safari on iOS needs that to happen before it awaits
                                -- anything. Asking here too would race it for the same prompt.
                                Ports.registerPushSubscriptionToJs (Local.model loggedIn.localState).publicVapidKey
                        )
                )
                model

        SelectedEmailNotifications emailNotifications ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_SetEmailNotifications emailNotifications |> Just)
                        loggedIn
                        Command.none
                )
                model

        SelectedEmbedVisibility embedVisibility ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_SetEmbedVisibility embedVisibility |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedDeleteAccount ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    case (Local.model loggedIn.localState).localUser.user.deleteAccountAt of
                        Just _ ->
                            FrontendExtra.handleLocalChange
                                model.time
                                (Just Local_CancelAccountDeletion)
                                loggedIn
                                Command.none

                        Nothing ->
                            FrontendExtra.handleLocalChange
                                model.time
                                (Just (Local_ScheduleAccountDeletion (Duration.addTo model.time (Duration.weeks User.accountDeletionDelayInWeeks))))
                                { loggedIn | accountDeletionBannerClosed = False }
                                Command.none
                )
                model

        PressedAccountDeletionBanner ->
            FrontendExtra.openUserOptionsAndExpandContainer UserOption_Settings model

        PressedCloseAccountDeletionBanner ->
            FrontendExtra.updateLoggedIn
                (\loggedIn -> ( { loggedIn | accountDeletionBannerClosed = True }, Command.none ))
                model

        ProfilePictureEditorMsg imageEditorMsg ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    let
                        ( newImageEditor, cmd ) =
                            ImageEditor.update
                                ImageEditor.ChangeUserAvatarRequest
                                model.windowSize
                                imageEditorMsg
                                loggedIn.profilePictureEditor
                    in
                    ( { loggedIn | profilePictureEditor = newImageEditor }
                    , Command.map ProfilePictureEditorToBackend ProfilePictureEditorMsg cmd
                    )
                )
                model

        GuildIconEditorMsg guildId imageEditorMsg ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    let
                        currentEditor : ImageEditor.Model
                        currentEditor =
                            case loggedIn.guildIconEditor of
                                Just ( existingGuildId, editor ) ->
                                    if existingGuildId == guildId then
                                        editor

                                    else
                                        ImageEditor.init

                                Nothing ->
                                    ImageEditor.init

                        ( newImageEditor, cmd ) =
                            ImageEditor.update
                                (ImageEditor.ChangeGuildIconRequest guildId)
                                model.windowSize
                                imageEditorMsg
                                currentEditor
                    in
                    ( { loggedIn | guildIconEditor = Just ( guildId, newImageEditor ) }
                    , Command.map ProfilePictureEditorToBackend (GuildIconEditorMsg guildId) cmd
                    )
                )
                model

        PressedGuildNotificationLevel guildId notificationLevel ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_SetGuildNotificationLevel guildId notificationLevel |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedDiscordGuildNotificationLevel userId guildId notificationLevel ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_SetDiscordGuildNotificationLevel userId guildId notificationLevel |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedSlackWorkspaceNotificationLevel slackUserId teamId notificationLevel ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_SetSlackWorkspaceNotificationLevel slackUserId teamId notificationLevel |> Just)
                        loggedIn
                        Command.none
                )
                model

        GotStartupData startupData ->
            case startupData of
                Ok startupData2 ->
                    ( { model | startupData = startupData2 }
                        |> setDevicePixelRatio startupData2.devicePixelRatio
                        |> setSafeAreaInsets { top = startupData2.safeAreaInsetTop, bottom = startupData2.safeAreaInsetBottom }
                    , Command.none
                    )

                Err error ->
                    let
                        _ =
                            Debug.log "GotStartupData failed! (after loading)" error
                    in
                    ( model, Command.none )

        GotDevicePixelRatio devicePixelRatio ->
            ( setDevicePixelRatio devicePixelRatio model, Command.none )

        PressedViewAttachedFileInfo guildOrDmId fileId ->
            viewImageInfo guildOrDmId fileId model

        EditMessage_PressedViewAttachedFileInfo guildOrDmId fileId ->
            viewImageInfo guildOrDmId fileId model

        PressedCloseImageInfo ->
            FrontendExtra.updateLoggedIn
                (\loggedIn -> ( { loggedIn | showFileToUploadInfo = Nothing }, Command.none ))
                model

        PressedMemberListBack ->
            startClosingChannelSidebar model

        PressedExportChannel exportChannelId ->
            ( model, Lamdera.sendToBackend (ExportChannelRequest exportChannelId) )

        PressedImportChannel guildId ->
            ( model
            , Effect.File.Select.file [ "application/json" ] (SelectedImportChannelFile guildId)
            )

        SelectedImportChannelFile guildId file ->
            ( model
            , File.toString file
                |> Task.perform
                    (\json -> GotImportChannelFile guildId { fileName = File.name file, json = json })
            )

        GotImportChannelFile guildId file ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( Pages.Guild.setImportChannelStatus
                        guildId
                        ImportingChannel
                        (Local.model loggedIn.localState)
                        loggedIn
                    , Lamdera.sendToBackend (ImportChannelRequest guildId file)
                    )
                )
                model

        PressedAddPrivateKeyToAccount ->
            case
                E2eeKey.fromRandomWords
                    (List.indexedMap
                        (\index value -> (index + 1) * Time.posixToMillis model.time + value)
                        model.startupData.randomSeed
                    )
            of
                Just privateKey ->
                    let
                        startupData : Ports.StartupData
                        startupData =
                            model.startupData
                    in
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            FrontendExtra.handleLocalChange
                                model.time
                                (Local_SetPublicKey (E2eeKey.publicKey privateKey) EmptyPlaceholder |> Just)
                                { loggedIn | showNewPrivateKey = Just privateKey }
                                Command.none
                        )
                        -- The words that went into this key are dropped so that generating a
                        -- second key cannot come out the same as the first.
                        { model
                            | startupData =
                                { startupData | randomSeed = List.drop 16 startupData.randomSeed }
                        }

                Nothing ->
                    ( model, Command.none )

        PressedCloseNewPrivateKey ->
            FrontendExtra.updateLoggedIn
                (\loggedIn -> ( { loggedIn | showNewPrivateKey = Nothing }, Command.none ))
                model

        PressedExpandE2eeSection otherUserId ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    let
                        isExpanded : Bool
                        isExpanded =
                            Pages.Guild.e2eeSectionIsExpanded
                                otherUserId
                                (Local.model loggedIn.localState)
                                loggedIn
                    in
                    ( { loggedIn
                        | e2eeSectionsExpanded =
                            SeqDict.insert otherUserId (not isExpanded) loggedIn.e2eeSectionsExpanded
                      }
                    , Command.none
                    )
                )
                model

        PressedE2eeRisksAccepted isChecked ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_SetE2eeRisksAccepted isChecked |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedEnableE2ee otherUserId ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_RequestE2ee { otherUserId = otherUserId } |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedCancelE2eeRequest otherUserId ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_DeclineE2eeRequestAsInitiator { otherUserId = otherUserId } |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedDisableE2ee otherUserId ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_DisableE2ee { otherUserId = otherUserId } EmptyPlaceholder |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedDeclineE2eeRequest otherUserId ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_DeclineE2eeRequest { otherUserId = otherUserId } |> Just)
                        loggedIn
                        Command.none
                )
                model

        TypedPrivateKey otherUserId text ->
            let
                trimmed : String
                trimmed =
                    String.trim text

                -- A key from before ML-KEM was added gets an ML-KEM half from these words,
                -- and they're dropped afterwards for the same reason as in
                -- PressedAddPrivateKeyToAccount.
                randomWords : List Int
                randomWords =
                    model.startupData.randomSeed

                model2 : LoadedFrontend
                model2 =
                    case E2eeKey.parse trimmed of
                        Ok (E2eeKey.LegacyKey _) ->
                            let
                                startupData : Ports.StartupData
                                startupData =
                                    model.startupData
                            in
                            { model | startupData = { startupData | randomSeed = List.drop 8 startupData.randomSeed } }

                        Ok (E2eeKey.HybridKey _) ->
                            model

                        Err _ ->
                            model
            in
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    if String.endsWith "=" trimmed then
                        let
                            local : LocalState
                            local =
                                Local.model loggedIn.localState

                            result : Result String ( E2eeKey.PrivateKey, Bool )
                            result =
                                case User.privateKeyForAccount trimmed local.localUser.user of
                                    Ok (E2eeKey.HybridKey privateKey) ->
                                        Ok ( privateKey, False )

                                    Ok (E2eeKey.LegacyKey x25519Key) ->
                                        case
                                            E2eeKey.addMlKem
                                                (List.indexedMap
                                                    (\index value -> (index + 1) * Time.posixToMillis model2.time + value)
                                                    randomWords
                                                )
                                                x25519Key
                                        of
                                            Just privateKey ->
                                                Ok ( privateKey, True )

                                            Nothing ->
                                                Err "Couldn't add post-quantum encryption to this key. Try reloading the page."

                                    Err error ->
                                        Err error
                        in
                        case result of
                            Ok ( privateKey, isUpgrade ) ->
                                case keysFromPrivateKey model2.time otherUserId privateKey loggedIn of
                                    Ok keys ->
                                        let
                                            toEncrypt : List ( Id EncryptManyRequestId, OldMessagesToEncrypt )
                                            toEncrypt =
                                                conversationsToEncrypt
                                                    loggedIn.encryptionRequests.nextEncryptManyRequestId
                                                    (locallyLoadedMessagesToEncrypt local)

                                            loggedIn2 : LoggedIn2
                                            loggedIn2 =
                                                FrontendExtra.mapEncryptionRequests
                                                    (rememberEncryptManyRequests toEncrypt)
                                                    { loggedIn
                                                        | e2eeError = Nothing
                                                        , e2eePrivateKeyText = ""
                                                        , showNewPrivateKey =
                                                            if isUpgrade then
                                                                Just privateKey

                                                            else
                                                                loggedIn.showNewPrivateKey
                                                        , pendingHybridSecrets =
                                                            SeqDict.union keys.newExchanges loggedIn.pendingHybridSecrets
                                                    }
                                        in
                                        -- The new ML-KEM exchanges go to the server once it has
                                        -- this public key, which matters for a key that's only
                                        -- just had its ML-KEM half added (see afterChangeConfirmed).
                                        FrontendExtra.handleLocalChange
                                            model2.time
                                            (Local_SetPublicKey (E2eeKey.publicKey privateKey) EmptyPlaceholder |> Just)
                                            loggedIn2
                                            (keys.commands
                                                ++ List.map encryptConversation toEncrypt
                                                |> Command.batch
                                            )

                                    Err error ->
                                        ( { loggedIn | e2eeError = Just error, e2eePrivateKeyText = text }, Command.none )

                            Err error ->
                                ( { loggedIn | e2eeError = Just error, e2eePrivateKeyText = text }, Command.none )

                    else
                        ( { loggedIn | e2eeError = Nothing, e2eePrivateKeyText = text }, Command.none )
                )
                model2

        EncryptionFromJs result ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    case result of
                        Ok (Encryption.FromJs_SharedSecretStored otherUserId keyVersion) ->
                            let
                                loggedIn2 : LoggedIn2
                                loggedIn2 =
                                    { loggedIn
                                        | e2eeKeysOnThisDevice =
                                            Encryption.insertKey keyVersion otherUserId loggedIn.e2eeKeysOnThisDevice
                                    }

                                local : LocalState
                                local =
                                    Local.model loggedIn2.localState

                                {- The messages that arrived while the key was missing are still
                                   sitting there encrypted, so they are decrypted now that the key
                                   is on this device. Without this the conversation only becomes
                                   readable after a reload, which is when the backlog is decrypted.
                                -}
                                stillEncrypted : List (Encryption.EncryptedData (MessageContent (Id UserId) (Id ChannelId)))
                                stillEncrypted =
                                    case SeqDict.get otherUserId local.dmChannels of
                                        Just dmChannel ->
                                            FrontendExtra.encryptedMessagesIn dmChannel
                                                |> List.filter (\data -> Encryption.keyVersion data == keyVersion)

                                        Nothing ->
                                            []

                                ( loggedIn3, decryptCmd ) =
                                    case stillEncrypted of
                                        [] ->
                                            ( loggedIn2, Command.none )

                                        _ ->
                                            ( FrontendExtra.mapEncryptionRequests
                                                (rememberDecryptManyRequest
                                                    { messageHashes = List.map Encryption.hash stillEncrypted
                                                    , shiftScrollFrom = Nothing
                                                    }
                                                )
                                                loggedIn2
                                            , Encryption.decryptManyMessages
                                                loggedIn2.encryptionRequests.nextDecryptManyRequestId
                                                { otherUserId = otherUserId }
                                                stillEncrypted
                                            )
                            in
                            case keyVersion of
                                Encryption.X25519Only ->
                                    let
                                        acceptE2ee : Bool
                                        acceptE2ee =
                                            case SeqDict.get otherUserId local.dmChannels of
                                                Just dmChannel ->
                                                    case dmChannel.e2ee of
                                                        DmChannel.E2eeRequestedBy ( requestedBy, _ ) ->
                                                            requestedBy /= local.localUser.session.userId || otherUserId == local.localUser.session.userId

                                                        DmChannel.E2eeDeclinedBy _ ->
                                                            False

                                                        DmChannel.E2eeDisabled _ ->
                                                            False

                                                        DmChannel.E2eeEnabled _ ->
                                                            False

                                                Nothing ->
                                                    False
                                    in
                                    if acceptE2ee then
                                        FrontendExtra.handleLocalChange
                                            model.time
                                            (Local_AcceptE2ee { otherUserId = otherUserId } model.time EmptyPlaceholder |> Just)
                                            loggedIn3
                                            decryptCmd

                                    else
                                        ( loggedIn3, decryptCmd )

                                Encryption.X25519AndMlKem ->
                                    ( loggedIn3
                                    , Command.batch
                                        [ decryptCmd
                                        , Lamdera.sendToBackend (MessagesToUpgradeRequest { otherUserId = otherUserId })
                                        ]
                                    )

                        Ok (Encryption.FromJs_MessagesUpgraded requestId results) ->
                            case SeqDict.get requestId loggedIn.encryptionRequests.pendingUpgrades of
                                Just pending ->
                                    let
                                        upgraded : List ( ThreadRouteWithMessage, BytesHash, Encryption.EncryptedData (MessageContent (Id UserId) (Id ChannelId)) )
                                        upgraded =
                                            List.map2 Tuple.pair pending.messages results
                                                |> List.filterMap
                                                    (\( ( threadRoute, oldHash ), upgradeResult ) ->
                                                        case upgradeResult of
                                                            Ok content ->
                                                                Just ( threadRoute, oldHash, content )

                                                            Err () ->
                                                                Nothing
                                                    )

                                        loggedIn2 : LoggedIn2
                                        loggedIn2 =
                                            FrontendExtra.mapEncryptionRequests (forgetUpgradeRequest requestId) loggedIn
                                    in
                                    case upgraded of
                                        [] ->
                                            ( loggedIn2, Command.none )

                                        _ ->
                                            ( loggedIn2
                                            , UpgradedEncryptedMessagesRequest pending.id upgraded |> Lamdera.sendToBackend
                                            )

                                Nothing ->
                                    ( loggedIn, Command.none )

                        Ok (Encryption.FromJs_MessagesUpgradeFailed requestId _) ->
                            ( FrontendExtra.mapEncryptionRequests (forgetUpgradeRequest requestId) loggedIn
                            , Command.none
                            )

                        Ok (Encryption.FromJs_SharedSecretFailed _ error) ->
                            ( { loggedIn | e2eeError = Just error }, Command.none )

                        Ok (Encryption.FromJs_NewMessageEncrypted requestId cipherText) ->
                            case SeqDict.get requestId loggedIn.encryptionRequests.pendingEncryptedEdits of
                                Just pending ->
                                    FrontendExtra.handleLocalChange
                                        model.time
                                        (Local_SendEncryptedEditMessage
                                            model.time
                                            pending.id
                                            pending.threadRoute
                                            (FileStatus.storedFiles pending.contentAndEmbeds.attachedFiles
                                                |> SeqDict.values
                                                |> List.map .fileHash
                                                |> SeqSet.fromList
                                            )
                                            cipherText
                                            |> Just
                                        )
                                        (FrontendExtra.fileDecryptedMessages
                                            [ ( Encryption.hash cipherText, Ok pending.contentAndEmbeds ) ]
                                            (FrontendExtra.mapEncryptionRequests
                                                (forgetEncryptRequest requestId)
                                                loggedIn
                                            )
                                        )
                                        (FrontendExtra.storeDecryptedFileKeys [ Ok pending.contentAndEmbeds ])

                                Nothing ->
                                    ( loggedIn, Command.none )

                        Ok (Encryption.FromJs_NewMessageEncryptFailed requestId error) ->
                            -- The draft is deliberately left where it is, so that a
                            -- message that could not be encrypted is not also lost.
                            ( FrontendExtra.mapEncryptionRequests
                                (forgetEncryptRequest requestId)
                                { loggedIn | e2eeError = Just error }
                            , Command.none
                            )

                        Ok (Encryption.FromJs_NewMessageDecrypted requestId contentAndEmbeds) ->
                            FrontendExtra.handleDecryptedMessage requestId (Ok contentAndEmbeds) model loggedIn

                        Ok (Encryption.FromJs_NewMessageDecryptFailed requestId) ->
                            FrontendExtra.handleDecryptedMessage requestId (Err ()) model loggedIn

                        Ok (Encryption.FromJs_ManyMessagesDecrypted requestId results) ->
                            case SeqDict.get requestId loggedIn.encryptionRequests.pendingDecryptedOldMessages of
                                Just pending ->
                                    let
                                        decrypted : List ( ThreadRouteWithMessage, MessageContent (Id UserId) (Id ChannelId) )
                                        decrypted =
                                            List.map2 Tuple.pair pending.messages results
                                                |> List.filterMap
                                                    (\( threadRoute, decryptResult ) ->
                                                        case decryptResult of
                                                            Ok content ->
                                                                Just ( threadRoute, content )

                                                            Err () ->
                                                                Nothing
                                                    )
                                    in
                                    FrontendExtra.handleLocalChange
                                        model.time
                                        (Local_DecryptOldMessages pending.id model.time decrypted |> Just)
                                        (FrontendExtra.mapEncryptionRequests
                                            (forgetDecryptOldMessagesRequest requestId)
                                            loggedIn
                                        )
                                        (FrontendExtra.storeDecryptedFileKeys
                                            (List.map (\( _, content ) -> Ok content) decrypted)
                                        )

                                Nothing ->
                                    handleManyMessagesDecrypted requestId results loggedIn

                        Ok (Encryption.FromJs_ManyMessagesEncrypted requestId encrypted) ->
                            case
                                ( SeqDict.get requestId loggedIn.encryptionRequests.pendingEncryptedMessages
                                , encrypted
                                )
                            of
                                ( Just pending, [ cipherText, notification ] ) ->
                                    FrontendExtra.handleLocalChange
                                        model.time
                                        (Local_SendEncryptedMessage
                                            model.time
                                            { otherUserId = pending.otherUserId }
                                            (FileStatus.storedFiles pending.contentAndEmbeds.attachedFiles
                                                |> SeqDict.values
                                                |> List.map .fileHash
                                                |> SeqSet.fromList
                                            )
                                            cipherText
                                            (Encryption.notificationText notification)
                                            pending.threadRoute
                                            |> Just
                                        )
                                        (FrontendExtra.fileDecryptedMessages
                                            [ ( Encryption.hash cipherText, Ok pending.contentAndEmbeds ) ]
                                            (FrontendExtra.mapEncryptionRequests
                                                (forgetEncryptManyRequest requestId)
                                                loggedIn
                                            )
                                        )
                                        (Command.batch
                                            [ Scroll.toBottomOfChannel
                                                Pages.Guild.conversationContainerId
                                                SetScrollToBottom
                                            , FrontendExtra.storeDecryptedFileKeys [ Ok pending.contentAndEmbeds ]
                                            ]
                                        )

                                _ ->
                                    manyMessagesEncrypted requestId encrypted model loggedIn

                        Ok (Encryption.FromJs_ManyMessagesEncryptFailed requestId error) ->
                            ( FrontendExtra.mapEncryptionRequests
                                (forgetEncryptManyRequest requestId)
                                (case SeqDict.get requestId loggedIn.encryptionRequests.pendingEncryptedMessages of
                                    Just pending ->
                                        restoreUnsentMessage pending { loggedIn | e2eeError = Just error }

                                    Nothing ->
                                        { loggedIn | e2eeError = Just error }
                                )
                            , Command.none
                            )

                        Ok (Encryption.FromJs_FileEncrypted requestId encrypted) ->
                            case
                                SeqDict.get requestId loggedIn.encryptionRequests.pendingEncryptedFiles
                                    |> Maybe.andThen (stillAttached loggedIn)
                            of
                                Just { guildOrDmId, fileId } ->
                                    ( FrontendExtra.mapEncryptionRequests
                                        (forgetEncryptFileRequest requestId)
                                        { loggedIn
                                            | filesToUpload =
                                                SeqDict.updateIfExists
                                                    guildOrDmId
                                                    (NonemptyDict.updateIfExists
                                                        fileId
                                                        (fileEncrypted encrypted)
                                                    )
                                                    loggedIn.filesToUpload
                                        }
                                    , FileStatus.uploadEncryptedFile
                                        (GotFileHashName
                                            guildOrDmId
                                            fileId
                                            (Maybe.map FileStatus.measuredFileMetadata encrypted.measured)
                                        )
                                        guildOrDmId
                                        fileId
                                        { cipherText = encrypted.data
                                        , thumbnail = encrypted.thumbnail
                                        }
                                    )

                                Nothing ->
                                    ( FrontendExtra.mapEncryptionRequests
                                        (forgetEncryptFileRequest requestId)
                                        loggedIn
                                    , Command.none
                                    )

                        Ok (Encryption.FromJs_FileEncryptFailed requestId error) ->
                            ( FrontendExtra.mapEncryptionRequests
                                (forgetEncryptFileRequest requestId)
                                { loggedIn
                                    | e2eeError = Just error
                                    , filesToUpload =
                                        case
                                            SeqDict.get
                                                requestId
                                                loggedIn.encryptionRequests.pendingEncryptedFiles
                                        of
                                            Just { guildOrDmId, fileId } ->
                                                SeqDict.updateIfExists
                                                    guildOrDmId
                                                    (NonemptyDict.updateIfExists
                                                        fileId
                                                        (FileStatus.addFileHash Nothing (Err (Http.BadBody error)))
                                                    )
                                                    loggedIn.filesToUpload

                                            Nothing ->
                                                loggedIn.filesToUpload
                                }
                            , Command.none
                            )

                        Err error ->
                            ( { loggedIn | e2eeError = Just error }, Command.none )
                )
                model

        PageHasFocusChanged hasFocus ->
            let
                ( model2, cmd ) =
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            FrontendExtra.handleLocalChange
                                model.time
                                (if hasFocus then
                                    Local_CurrentlyViewing
                                        { markMessagesAsViewed = True }
                                        (LocalState.routeToViewing (MyUi.isMobile model) model.route (Local.model loggedIn.localState))
                                        |> Just

                                 else
                                    Local_CurrentlyViewing { markMessagesAsViewed = False } StopViewingChannel |> Just
                                )
                                { loggedIn | messageHover = NoMessageHover }
                                Command.none
                        )
                        { model | pageHasFocus = hasFocus }
            in
            ( model2
            , Command.batch
                [ cmd
                , if hasFocus then
                    Command.batch
                        [ Process.sleep (Duration.milliseconds 100) |> Task.perform (\() -> PageFocusSettled)
                        , Ports.setFavicon "/favicon.ico"
                        , Ports.closeNotifications
                        , Ports.registerServiceWorker
                        , checkAppVersion
                        , Ports.loadStartupData
                        ]

                  else
                    Command.none
                ]
            )

        PageFocusSettled ->
            ( model
            , case model.loginStatus of
                LoggedIn loggedIn ->
                    if loggedIn.textInputFocus == Nothing then
                        FrontendExtra.setFocus model Pages.Guild.channelTextInputId

                    else
                        Command.none

                NotLoggedIn _ ->
                    Command.none
            )

        GotServiceWorkerMessage url ->
            case Url.fromString url of
                Just url2 ->
                    FrontendExtra.routePush model (Route.decode url2)

                Nothing ->
                    ( model, Command.none )

        PressedNotification url ->
            case Url.fromString url of
                Just url2 ->
                    FrontendExtra.routePush model (Route.decode url2)

                Nothing ->
                    ( model, Command.none )

        VisualViewportChanged visualViewport ->
            ( { model | visualViewportHeight = round visualViewport.height, visualViewportTop = round visualViewport.top }
            , if round visualViewport.height == model.visualViewportHeight then
                Command.none

              else
                stayAtBottomOfConversation model
            )

        SafeAreaInsetsChanged insets ->
            ( setSafeAreaInsets insets model, Command.none )

        TextEditorMsg textEditorMsg ->
            case model.loginStatus of
                LoggedIn loggedIn ->
                    let
                        local =
                            Local.model loggedIn.localState

                        ( textEditor, outMsg ) =
                            TextEditor.update
                                local.localUser.session.userId
                                textEditorMsg
                                loggedIn.textEditor
                                local.textEditor
                    in
                    case outMsg of
                        TextEditor.OutMsg_LocalChange localChange ->
                            let
                                ( loggedIn2, cmds ) =
                                    FrontendExtra.handleLocalChange
                                        model.time
                                        (Local_TextEditor localChange |> Just)
                                        { loggedIn | textEditor = textEditor }
                                        Command.none
                            in
                            ( { model | loginStatus = LoggedIn loggedIn2 }, cmds )

                        TextEditor.OutMsg_Back ->
                            FrontendExtra.routePush model (Route.HomePageRoute Nothing)

                        TextEditor.NoOutMsg ->
                            ( { model | loginStatus = LoggedIn { loggedIn | textEditor = textEditor } }, Command.none )

                NotLoggedIn _ ->
                    ( model, Command.none )

        PressedSlackAcknowledgment checked ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Just (Local_LinkSlackAcknowledgementIsChecked checked))
                        loggedIn
                        Command.none
                )
                model

        PressedDiscordAcknowledgment checked ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Just (Local_LinkDiscordAcknowledgementIsChecked checked))
                        loggedIn
                        Command.none
                )
                model

        PressedReloadDiscordUser discordUserId ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_StartReloadingDiscordUser model.time discordUserId |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedReloadSlackUser slackUserId ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_Slack_ReloadUser slackUserId |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedUnlinkSlackUser slackUserId ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_Slack_UnlinkUser slackUserId |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedUnlinkDiscordUser discordUserId ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_UnlinkDiscordUser discordUserId |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedDiscordGuildMemberLabel data ->
            case model.loginStatus of
                LoggedIn loggedIn ->
                    let
                        local : LocalState
                        local =
                            Local.model loggedIn.localState
                    in
                    case
                        List.Extra.find
                            (\( _, channel ) ->
                                NonemptySet.unorderedEquals
                                    (NonemptySet.fromNonemptyList (Nonempty data.currentUserId [ data.otherUserId ]))
                                    (NonemptySet.fromNonemptyList (NonemptyDict.keys channel.members))
                            )
                            (SeqDict.toList local.discordDmChannels)
                    of
                        Just ( channelId, _ ) ->
                            FrontendExtra.routePush
                                model
                                (DiscordDmRoute
                                    { currentDiscordUserId = data.currentUserId
                                    , channelId = channelId
                                    , viewingMessage = Nothing
                                    , showMembersTab = HideChannelSettings
                                    , tab = Nothing
                                    , channelsVisible = ChannelsHiddenOnMobile
                                    , overlay = Nothing
                                    }
                                )

                        Nothing ->
                            ( model, Command.none )

                NotLoggedIn _ ->
                    ( model, Command.none )

        TypedDiscordLinkBookmarklet ->
            ( model, Command.none )

        GotVersionNumber result ->
            case ( result, model.versionNumber ) of
                ( Ok version, Just previousVersion ) ->
                    if version == previousVersion then
                        ( model, Command.none )

                    else
                        ( model, BrowserNavigation.reload )

                ( Ok version, Nothing ) ->
                    ( { model | versionNumber = Just version }, Command.none )

                ( Err _, _ ) ->
                    ( model, Command.none )

        PressedCloseExternalLinkWarning ->
            FrontendExtra.updateLoggedIn
                (\loggedIn -> ( { loggedIn | externalLinkWarning = Nothing }, Command.none ))
                model

        PressedAddDomainToWhitelist isChecked ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    case loggedIn.externalLinkWarning of
                        Just url ->
                            FrontendExtra.handleLocalChange
                                model.time
                                (Just (Local_SetDomainWhitelist isChecked (RichText.urlToDomain url)))
                                loggedIn
                                Command.none

                        Nothing ->
                            ( loggedIn, Command.none )
                )
                model

        TypedDomainWhitelist newText ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    case loggedIn.userOptions of
                        Just userOptions ->
                            ( { loggedIn
                                | userOptions =
                                    Just { userOptions | domainWhitelistInput = newText }
                              }
                            , Command.none
                            )

                        Nothing ->
                            ( loggedIn, Command.none )
                )
                model

        PressedSelectNewColor ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    case loggedIn.userOptions of
                        Just userOptions ->
                            ( { loggedIn
                                | userOptions =
                                    Just
                                        { userOptions
                                            | color =
                                                (Local.model loggedIn.localState).localUser.user.color
                                                    |> UserColor.startPicking
                                                    |> Just
                                        }
                              }
                            , Command.none
                            )

                        Nothing ->
                            ( loggedIn, Command.none )
                )
                model

        SelectedUserColor selection ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    case loggedIn.userOptions of
                        Just userOptions ->
                            ( { loggedIn | userOptions = Just { userOptions | color = Just selection } }
                            , Command.none
                            )

                        Nothing ->
                            ( loggedIn, Command.none )
                )
                model

        PressedSubmitUserColor ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    case loggedIn.userOptions of
                        Just userOptions ->
                            -- Saving is the end of picking, so the grid goes away again.
                            FrontendExtra.handleLocalChange
                                model.time
                                (Maybe.map (\selection -> Local_SetUserColor (UserColor.picked selection)) userOptions.color)
                                { loggedIn | userOptions = Just { userOptions | color = Nothing } }
                                Command.none

                        Nothing ->
                            ( loggedIn, Command.none )
                )
                model

        PressedResetUserColor ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    case loggedIn.userOptions of
                        Just userOptions ->
                            ( { loggedIn | userOptions = Just { userOptions | color = Nothing } }
                            , Command.none
                            )

                        Nothing ->
                            ( loggedIn, Command.none )
                )
                model

        PressedSaveDomainWhitelist ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    case loggedIn.userOptions of
                        Just userOptions ->
                            let
                                oldDomains : SeqSet RichText.Domain
                                oldDomains =
                                    (Local.model loggedIn.localState).localUser.user.domainWhitelist

                                newDomains : SeqSet RichText.Domain
                                newDomains =
                                    parseDomainWhitelistInput userOptions.domainWhitelistInput
                            in
                            List.foldl
                                (\domain ( l, cmds ) ->
                                    FrontendExtra.handleLocalChange
                                        model.time
                                        (Just (Local_SetDomainWhitelist True domain))
                                        l
                                        cmds
                                )
                                ( loggedIn, Command.none )
                                (SeqSet.toList (SeqSet.diff newDomains oldDomains))
                                |> (\acc ->
                                        List.foldl
                                            (\domain ( l, cmds ) ->
                                                FrontendExtra.handleLocalChange
                                                    model.time
                                                    (Just (Local_SetDomainWhitelist False domain))
                                                    l
                                                    cmds
                                            )
                                            acc
                                            (SeqSet.toList (SeqSet.diff oldDomains newDomains))
                                   )
                                |> Tuple.mapFirst
                                    (\l ->
                                        { l
                                            | userOptions =
                                                Maybe.map
                                                    (\uo ->
                                                        { uo
                                                            | domainWhitelistInput =
                                                                UserOptions.domainWhitelistToString
                                                                    (Local.model l.localState).localUser.user.domainWhitelist
                                                        }
                                                    )
                                                    l.userOptions
                                        }
                                    )

                        Nothing ->
                            ( loggedIn, Command.none )
                )
                model

        PressedResetDomainWhitelist ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    case loggedIn.userOptions of
                        Just userOptions ->
                            ( { loggedIn
                                | userOptions =
                                    Just
                                        { userOptions
                                            | domainWhitelistInput =
                                                UserOptions.domainWhitelistToString
                                                    (Local.model loggedIn.localState).localUser.user.domainWhitelist
                                        }
                              }
                            , Command.none
                            )

                        Nothing ->
                            ( loggedIn, Command.none )
                )
                model

        PressedContinueToSite ->
            FrontendExtra.updateLoggedIn
                (\loggedIn -> ( { loggedIn | externalLinkWarning = Nothing }, Command.none ))
                model

        EditMessage_MessageInputMsg guildOrDmId threadRoute messageInputMsg ->
            case messageInputMsg of
                MessageInput.PressedTextInput ->
                    FrontendExtra.handlePressedTextInput model

                MessageInput.TypedMessage text ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            case SeqDict.get ( guildOrDmId, threadRoute ) loggedIn.editMessage of
                                Just edit ->
                                    case MessageInput.largePastedText edit.text text of
                                        Just largePaste ->
                                            FrontendExtra.editMessage_gotPastedText
                                                ( guildOrDmId, threadRoute )
                                                largePaste
                                                loggedIn

                                        Nothing ->
                                            let
                                                oldTypingDebouncer : Bool
                                                oldTypingDebouncer =
                                                    loggedIn.typingDebouncer

                                                loggedIn2 : LoggedIn2
                                                loggedIn2 =
                                                    { loggedIn
                                                        | editMessage =
                                                            SeqDict.insert
                                                                ( guildOrDmId, threadRoute )
                                                                { edit | text = text }
                                                                loggedIn.editMessage
                                                        , typingDebouncer = False
                                                        , typedTextCounter = loggedIn.typedTextCounter + 1
                                                    }
                                            in
                                            FrontendExtra.handleLocalChange
                                                model.time
                                                (if oldTypingDebouncer then
                                                    --Local_MemberEditTyping model.time guildOrDmId edit.messageIndex |> Just
                                                    Local_MemberEditTyping
                                                        model.time
                                                        guildOrDmId
                                                        (case threadRoute of
                                                            ViewThread threadId ->
                                                                ViewThreadWithMessage threadId (Id.changeType edit.messageIndex)

                                                            NoThread ->
                                                                NoThreadWithMessage edit.messageIndex
                                                        )
                                                        |> Just

                                                 else
                                                    Nothing
                                                )
                                                { loggedIn2
                                                    | messageHover =
                                                        case loggedIn2.messageHover of
                                                            NoMessageHover ->
                                                                loggedIn2.messageHover

                                                            MessageHover _ _ ->
                                                                loggedIn2.messageHover

                                                            ReactionPopup _ _ _ ->
                                                                loggedIn2.messageHover

                                                            MessageMenu extraOptions ->
                                                                { extraOptions
                                                                    | mobileMode =
                                                                        MessageMenu.mobileMenuMaxHeight
                                                                            extraOptions
                                                                            (Local.model loggedIn2.localState)
                                                                            model
                                                                            |> MessageMenuFixed
                                                                }
                                                                    |> MessageMenu
                                                }
                                                (Command.batch
                                                    [ Process.sleep (Duration.seconds 1) |> Task.perform (\() -> DebouncedTyping)
                                                    , removePartialStickers loggedIn2.textInputFocus MessageMenu.editMessageTextInputId text
                                                    ]
                                                )

                                Nothing ->
                                    ( loggedIn, Command.none )
                        )
                        model

                MessageInput.PressedSendMessage { charsLeft } ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            case SeqDict.get ( guildOrDmId, threadRoute ) loggedIn.editMessage of
                                Just edit ->
                                    if charsLeft < 0 || FileStatus.hasUploadingFile edit.attachedFiles then
                                        ( loggedIn, Command.none )

                                    else
                                        let
                                            local : LocalState
                                            local =
                                                Local.model loggedIn.localState

                                            editedRichText : Maybe (Nonempty (RichText (Id UserId) (Id ChannelId)))
                                            editedRichText =
                                                case
                                                    ( String.Nonempty.fromString edit.text
                                                    , LocalState.guildOrDmIdToMessage
                                                        (case guildOrDmId of
                                                            GuildOrDmId guildOrDmId2 ->
                                                                guildOrDmId2

                                                            DiscordGuildOrDmId _ ->
                                                                GuildOrDmId_Dm { otherUserId = local.localUser.session.userId }

                                                            SlackGuildOrDmId _ ->
                                                                GuildOrDmId_Dm { otherUserId = local.localUser.session.userId }
                                                        )
                                                        (Id.threadRouteWithMessage edit.messageIndex threadRoute)
                                                        local
                                                    )
                                                of
                                                    ( Just nonempty, Just ( message, _ ) ) ->
                                                        let
                                                            richText : Nonempty (RichText (Id UserId) (Id ChannelId))
                                                            richText =
                                                                RichText.fromNonemptyString
                                                                    local.localUser.timezone
                                                                    (User.allUsers local.localUser)
                                                                    SeqDict.empty
                                                                    nonempty
                                                        in
                                                        if message.content.content == richText then
                                                            Nothing

                                                        else
                                                            Just richText

                                                    _ ->
                                                        Nothing

                                            editWasSent : LoggedIn2 -> LoggedIn2
                                            editWasSent loggedIn2 =
                                                if MyUi.isMobile model then
                                                    MessageMenu.close model loggedIn2

                                                else
                                                    { loggedIn2
                                                        | editMessage =
                                                            SeqDict.remove ( guildOrDmId, threadRoute ) loggedIn2.editMessage
                                                    }
                                        in
                                        case
                                            ( FrontendExtra.encryptedDmOtherUser guildOrDmId local loggedIn
                                            , editedRichText
                                            )
                                        of
                                            ( Just dmId, Just richText ) ->
                                                -- The edit goes past the browser before it is
                                                -- sent, the same way the message itself did.
                                                startEncryptingEdit
                                                    dmId
                                                    (case threadRoute of
                                                        ViewThread threadId ->
                                                            ViewThreadWithMessage threadId (Id.changeType edit.messageIndex)

                                                        NoThread ->
                                                            NoThreadWithMessage edit.messageIndex
                                                    )
                                                    { content = richText
                                                    , embeds = Array.empty
                                                    , attachedFiles = FileStatus.readyAttachments edit.attachedFiles
                                                    }
                                                    (editWasSent loggedIn)
                                                    |> Tuple.mapSecond
                                                        (\cmd ->
                                                            Command.batch
                                                                [ cmd
                                                                , FrontendExtra.setFocus model Pages.Guild.channelTextInputId
                                                                ]
                                                        )

                                            ( Just _, Nothing ) ->
                                                ( editWasSent loggedIn
                                                , FrontendExtra.setFocus model Pages.Guild.channelTextInputId
                                                )

                                            ( Nothing, _ ) ->
                                                FrontendExtra.handleLocalChange
                                                    model.time
                                                    (case guildOrDmId of
                                                        GuildOrDmId guildOrDmId2 ->
                                                            case
                                                                ( String.Nonempty.fromString edit.text
                                                                , LocalState.guildOrDmIdToMessage
                                                                    guildOrDmId2
                                                                    (Id.threadRouteWithMessage edit.messageIndex threadRoute)
                                                                    local
                                                                )
                                                            of
                                                                ( Just nonempty, Just ( message, _ ) ) ->
                                                                    let
                                                                        richText : Nonempty (RichText (Id UserId) (Id ChannelId))
                                                                        richText =
                                                                            RichText.fromNonemptyString
                                                                                local.localUser.timezone
                                                                                (User.allUsers local.localUser)
                                                                                (LocalState.channelMentions guildOrDmId2 local)
                                                                                nonempty
                                                                    in
                                                                    if message.content.content == richText then
                                                                        Nothing

                                                                    else
                                                                        Local_SendEditMessage
                                                                            model.time
                                                                            model.timezone
                                                                            guildOrDmId2
                                                                            (case threadRoute of
                                                                                ViewThread threadId ->
                                                                                    ViewThreadWithMessage threadId (Id.changeType edit.messageIndex)

                                                                                NoThread ->
                                                                                    NoThreadWithMessage edit.messageIndex
                                                                            )
                                                                            nonempty
                                                                            (FileStatus.readyAttachments edit.attachedFiles)
                                                                            |> Just

                                                                _ ->
                                                                    Nothing

                                                        DiscordGuildOrDmId guildOrDmId2 ->
                                                            case
                                                                ( String.Nonempty.fromString edit.text
                                                                , LocalState.discordGuildOrDmIdToMessage
                                                                    guildOrDmId2
                                                                    (Id.threadRouteWithMessage edit.messageIndex threadRoute)
                                                                    local
                                                                )
                                                            of
                                                                ( Just nonempty, Just ( message, _ ) ) ->
                                                                    let
                                                                        richText : Nonempty (RichText (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId))
                                                                        richText =
                                                                            RichText.fromNonemptyString
                                                                                local.localUser.timezone
                                                                                (LinkedAndOtherDiscordUsers.allDiscordUsers local.localUser.discordUsers)
                                                                                (LocalState.discordChannelMentions guildOrDmId2 local)
                                                                                nonempty
                                                                    in
                                                                    if message.content.content == richText then
                                                                        Nothing

                                                                    else
                                                                        case guildOrDmId2 of
                                                                            DiscordGuildOrDmId_Guild { currentUserId, guildId, channelId } ->
                                                                                Local_Discord_SendEditGuildMessage
                                                                                    model.time
                                                                                    model.timezone
                                                                                    currentUserId
                                                                                    guildId
                                                                                    channelId
                                                                                    (case threadRoute of
                                                                                        ViewThread threadId ->
                                                                                            ViewThreadWithMessage threadId (Id.changeType edit.messageIndex)

                                                                                        NoThread ->
                                                                                            NoThreadWithMessage edit.messageIndex
                                                                                    )
                                                                                    nonempty
                                                                                    |> Just

                                                                            DiscordGuildOrDmId_Dm data ->
                                                                                Local_Discord_SendEditDmMessage
                                                                                    model.time
                                                                                    model.timezone
                                                                                    data
                                                                                    edit.messageIndex
                                                                                    nonempty
                                                                                    |> Just

                                                                _ ->
                                                                    Nothing

                                                        SlackGuildOrDmId guildOrDmId2 ->
                                                            case
                                                                ( String.Nonempty.fromString edit.text
                                                                , LocalState.slackGuildOrDmIdToMessage
                                                                    guildOrDmId2
                                                                    (Id.threadRouteWithMessage edit.messageIndex threadRoute)
                                                                    local
                                                                )
                                                            of
                                                                ( Just nonempty, Just message ) ->
                                                                    let
                                                                        richText : Nonempty (RichText (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId))
                                                                        richText =
                                                                            RichText.fromNonemptyString
                                                                                local.localUser.timezone
                                                                                local.localUser.slackUsers
                                                                                (LocalState.slackChannelMentions guildOrDmId2 local)
                                                                                nonempty
                                                                    in
                                                                    if message.content.content == richText then
                                                                        Nothing

                                                                    else
                                                                        Local_Slack_SendEditMessage
                                                                            model.time
                                                                            model.timezone
                                                                            guildOrDmId2
                                                                            (Id.threadRouteWithMessage edit.messageIndex threadRoute)
                                                                            nonempty
                                                                            |> Just

                                                                _ ->
                                                                    Nothing
                                                    )
                                                    (if MyUi.isMobile model then
                                                        MessageMenu.close model loggedIn

                                                     else
                                                        { loggedIn
                                                            | editMessage = SeqDict.remove ( guildOrDmId, threadRoute ) loggedIn.editMessage
                                                        }
                                                    )
                                                    (FrontendExtra.setFocus model Pages.Guild.channelTextInputId)

                                Nothing ->
                                    ( loggedIn, Command.none )
                        )
                        model

                MessageInput.TypedArrowInDropdown index ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            ( { loggedIn
                                | textInputFocus =
                                    case loggedIn.textInputFocus of
                                        Just textInputFocus ->
                                            case
                                                FrontendExtra.pingUserNameSoFar
                                                    MessageMenu.editMessageTextInputId
                                                    textInputFocus.selection
                                                    guildOrDmId
                                                    threadRoute
                                                    loggedIn
                                            of
                                                Just nameSoFar ->
                                                    { textInputFocus
                                                        | dropdown =
                                                            MessageDropdown.pressedArrowInDropdown
                                                                (MyUi.isMobile model)
                                                                model.timezone
                                                                model.time
                                                                nameSoFar
                                                                guildOrDmId
                                                                index
                                                                textInputFocus.dropdown
                                                                model.emojiData
                                                                (Local.model loggedIn.localState)
                                                    }
                                                        |> Just

                                                Nothing ->
                                                    loggedIn.textInputFocus

                                        Nothing ->
                                            loggedIn.textInputFocus
                                , previousTextInputFocus = loggedIn.textInputFocus
                              }
                            , Command.none
                            )
                        )
                        model

                MessageInput.TypedArrowUpInEmptyInput ->
                    ( model, Command.none )

                MessageInput.PressedDropdownItem dropdownIndex ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            case ( SeqDict.get ( guildOrDmId, threadRoute ) loggedIn.editMessage, loggedIn.textInputFocus ) of
                                ( Just edit, Just textInputFocus ) ->
                                    case
                                        ( String.Nonempty.fromString edit.text
                                        , FrontendExtra.pingUserNameSoFar
                                            MessageMenu.editMessageTextInputId
                                            textInputFocus.selection
                                            guildOrDmId
                                            threadRoute
                                            loggedIn
                                        )
                                    of
                                        ( Just nonempty, Just nameSoFar ) ->
                                            let
                                                ( pingUser, text2, cmd ) =
                                                    MessageDropdown.pressedDropdownItem
                                                        SetFocus
                                                        (MyUi.isMobile model)
                                                        model.time
                                                        nameSoFar
                                                        guildOrDmId
                                                        MessageMenu.editMessageTextInputId
                                                        dropdownIndex
                                                        textInputFocus.dropdown
                                                        model.emojiData
                                                        (Local.model loggedIn.localState)
                                                        nonempty
                                            in
                                            ( { loggedIn
                                                | textInputFocus = Just { textInputFocus | dropdown = pingUser }
                                                , previousTextInputFocus = loggedIn.textInputFocus
                                                , editMessage =
                                                    SeqDict.insert
                                                        ( guildOrDmId, threadRoute )
                                                        { edit | text = String.Nonempty.toString text2 }
                                                        loggedIn.editMessage
                                              }
                                            , cmd
                                            )

                                        _ ->
                                            ( loggedIn, Command.none )

                                _ ->
                                    ( loggedIn, Command.none )
                        )
                        model

                MessageInput.PressedPingDropdownContainer ->
                    ( model, FrontendExtra.setFocus model MessageMenu.editMessageTextInputId )

                MessageInput.PressedUploadFile ->
                    ( model, Effect.File.Select.files [] (EditMessage_SelectedFilesToAttach ( guildOrDmId, threadRoute )) )

                MessageInput.OnPasteFiles files ->
                    FrontendExtra.editMessage_gotFiles ( guildOrDmId, threadRoute ) files model

                MessageInput.PressedOpenEmojiSelector ->
                    ( model
                    , Dom.getElement MessageMenu.editMessageTextInputId
                        |> Task.attempt GotPositionForEmojiSelector_EditMessage
                    )

                MessageInput.TypedPageUp ->
                    pageUpOrDownScroll True model

                MessageInput.TypedPageDown ->
                    pageUpOrDownScroll False model

                MessageInput.TypedTabInCodeBlock range ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            ( { loggedIn
                                | editMessage =
                                    SeqDict.update
                                        ( guildOrDmId, threadRoute )
                                        (Maybe.map
                                            (\edit -> { edit | text = MessageInput.insertTab range edit.text })
                                        )
                                        loggedIn.editMessage
                                , typedTextCounter = loggedIn.typedTextCounter + 1
                              }
                            , Ports.execCommand
                                { htmlId = MessageMenu.editMessageTextInputId
                                , commands = [ Ports.InsertText MessageInput.tabText range ]
                                }
                            )
                        )
                        model

                MessageInput.IgnoredKeyPress ->
                    ( model, Command.none )

                MessageInput.IgnoreTouchStart ->
                    ( model, Command.none )

        PageUpGotViewport result ->
            case result of
                Ok viewport ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            let
                                local =
                                    Local.model loggedIn.localState
                            in
                            case
                                ( Route.toGuildOrDmId local.localUser.session.userId model.route
                                , viewport.viewport.y - 0.9 * (toFloat (Coord.yRaw model.windowSize) - MyUi.channelHeaderHeight) < Scroll.closeToTop
                                )
                            of
                                ( Just ( guildOrDmId, threadRoute ), True ) ->
                                    FrontendExtra.handleLocalChange
                                        model.time
                                        (loadOlderMessages guildOrDmId threadRoute local)
                                        loggedIn
                                        Command.none

                                _ ->
                                    ( loggedIn, Command.none )
                        )
                        model

                Err _ ->
                    ( model, Command.none )

        GotPositionForEmojiSelector_EditMessage result ->
            case result of
                Ok ok ->
                    pressedOpenEmojiSelector
                        MessageMenu.editMessageTextInputId
                        (EmojiSelectorForEditMessage (Coord.xy (round ok.element.x) (round ok.element.y)))
                        model

                Err _ ->
                    ( model, Command.none )

        GotPositionForEmojiSelector_SheepGameInput input result ->
            case result of
                Ok ok ->
                    pressedOpenEmojiSelector
                        (SheepGame.inputId input)
                        -- The selector is drawn under the input, so what it's positioned
                        -- against is the bottom of it rather than the top.
                        (EmojiSelectorForSheepGameInput
                            input
                            (Coord.xy (round ok.element.x) (round (ok.element.y + ok.element.height)))
                        )
                        model

                Err _ ->
                    ( model, Command.none )

        MessageInputMsg guildOrDmId threadRoute messageInputMsg ->
            case messageInputMsg of
                MessageInput.PressedTextInput ->
                    FrontendExtra.handlePressedTextInput model

                MessageInput.TypedMessage text ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            case
                                MessageInput.largePastedText
                                    (SeqDict.get ( guildOrDmId, threadRoute ) loggedIn.drafts
                                        |> Maybe.map String.Nonempty.toString
                                        |> Maybe.withDefault ""
                                    )
                                    text
                            of
                                Just largePaste ->
                                    FrontendExtra.gotPastedText guildOrDmId threadRoute largePaste loggedIn

                                Nothing ->
                                    FrontendExtra.handleLocalChange
                                        model.time
                                        (if loggedIn.typingDebouncer then
                                            Local_MemberTyping model.time ( guildOrDmId, threadRoute ) |> Just

                                         else
                                            Nothing
                                        )
                                        { loggedIn
                                            | drafts =
                                                case String.Nonempty.fromString text of
                                                    Just nonempty ->
                                                        SeqDict.insert ( guildOrDmId, threadRoute ) nonempty loggedIn.drafts

                                                    Nothing ->
                                                        SeqDict.remove ( guildOrDmId, threadRoute ) loggedIn.drafts
                                            , typingDebouncer = False
                                            , typedTextCounter = loggedIn.typedTextCounter + 1
                                        }
                                        (Command.batch
                                            [ Process.sleep Pages.Guild.typingDebouncerDelay |> Task.perform (\() -> DebouncedTyping)
                                            , Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn.channelScrollPosition
                                            , removePartialStickers loggedIn.textInputFocus Pages.Guild.channelTextInputId text
                                            ]
                                        )
                        )
                        model

                MessageInput.PressedSendMessage { charsLeft } ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            let
                                guildOrDmIdWithThread : ( AnyGuildOrDmId, ThreadRoute )
                                guildOrDmIdWithThread =
                                    ( guildOrDmId, threadRoute )
                            in
                            case SeqDict.get guildOrDmIdWithThread loggedIn.drafts of
                                Just draft ->
                                    let
                                        local : LocalState
                                        local =
                                            Local.model loggedIn.localState

                                        nonempty : NonemptyString
                                        nonempty =
                                            User.redactPrivateKeys local.localUser.user draft

                                        safeToSend : Bool
                                        safeToSend =
                                            (charsLeft >= 0)
                                                && (case SeqDict.get guildOrDmIdWithThread loggedIn.filesToUpload of
                                                        Just dict ->
                                                            NonemptyDict.toSeqDict dict
                                                                |> FileStatus.hasUploadingFile
                                                                |> not

                                                        Nothing ->
                                                            True
                                                   )
                                                && (case guildOrDmId of
                                                        GuildOrDmId _ ->
                                                            True

                                                        DiscordGuildOrDmId guildOrDmId2 ->
                                                            LocalState.canSendDiscordMessage local guildOrDmId2 == Ok ()

                                                        SlackGuildOrDmId _ ->
                                                            True
                                                   )
                                    in
                                    if not safeToSend then
                                        ( loggedIn, Command.none )

                                    else
                                        (case FrontendExtra.encryptedDmOtherUser guildOrDmId local loggedIn of
                                            Just dmId ->
                                                startEncryptingMessage
                                                    dmId
                                                    threadRoute
                                                    draft
                                                    { content =
                                                        RichText.fromNonemptyString
                                                            local.localUser.timezone
                                                            (User.allUsers local.localUser)
                                                            SeqDict.empty
                                                            nonempty
                                                    , embeds = Array.empty
                                                    , attachedFiles =
                                                        case SeqDict.get guildOrDmIdWithThread loggedIn.filesToUpload of
                                                            Just dict ->
                                                                NonemptyDict.toSeqDict dict |> FileStatus.readyAttachments

                                                            Nothing ->
                                                                SeqDict.empty
                                                    }
                                                    loggedIn

                                            Nothing ->
                                                FrontendExtra.handleLocalChange
                                                    model.time
                                                    ((case guildOrDmId of
                                                        GuildOrDmId guildOrDmId2 ->
                                                            Local_SendMessage
                                                                model.time
                                                                model.timezone
                                                                guildOrDmId2
                                                                nonempty
                                                                (sendMessageThreadRoute guildOrDmIdWithThread threadRoute loggedIn)
                                                                (case SeqDict.get guildOrDmIdWithThread loggedIn.filesToUpload of
                                                                    Just dict ->
                                                                        NonemptyDict.toSeqDict dict |> FileStatus.readyAttachments

                                                                    Nothing ->
                                                                        SeqDict.empty
                                                                )
                                                                (case model.emojiData of
                                                                    Just emojiData2 ->
                                                                        RichText.fromNonemptyString Time.utc SeqDict.empty SeqDict.empty nonempty
                                                                            |> RichText.emojisAndCustomEmojis emojiData2
                                                                            |> SeqSet.fromList
                                                                            |> SeqSet.toList

                                                                    Nothing ->
                                                                        []
                                                                )

                                                        DiscordGuildOrDmId guildOrDmId2 ->
                                                            Local_Discord_SendMessage
                                                                model.time
                                                                model.timezone
                                                                guildOrDmId2
                                                                nonempty
                                                                (case threadRoute of
                                                                    ViewThread threadId ->
                                                                        ViewThreadWithMaybeMessage
                                                                            threadId
                                                                            (repliedToMessage guildOrDmIdWithThread loggedIn |> Maybe.map Id.changeType)

                                                                    NoThread ->
                                                                        NoThreadWithMaybeMessage
                                                                            (repliedToMessage guildOrDmIdWithThread loggedIn)
                                                                )
                                                                (case SeqDict.get guildOrDmIdWithThread loggedIn.filesToUpload of
                                                                    Just dict ->
                                                                        NonemptyDict.toSeqDict dict |> FileStatus.readyAttachments

                                                                    Nothing ->
                                                                        SeqDict.empty
                                                                )

                                                        SlackGuildOrDmId guildOrDmId2 ->
                                                            Local_Slack_SendMessage
                                                                model.time
                                                                model.timezone
                                                                guildOrDmId2
                                                                threadRoute
                                                                nonempty
                                                                (case SeqDict.get guildOrDmIdWithThread loggedIn.filesToUpload of
                                                                    Just dict ->
                                                                        NonemptyDict.toSeqDict dict |> FileStatus.readyAttachments

                                                                    Nothing ->
                                                                        SeqDict.empty
                                                                )
                                                     )
                                                        |> Just
                                                    )
                                                    { loggedIn
                                                        | drafts = SeqDict.remove guildOrDmIdWithThread loggedIn.drafts
                                                        , replyTo = SeqDict.remove guildOrDmIdWithThread loggedIn.replyTo
                                                        , filesToUpload = SeqDict.remove guildOrDmIdWithThread loggedIn.filesToUpload
                                                    }
                                                    (if MyUi.isMobile model then
                                                        Scroll.toBottomOfChannelSmooth Pages.Guild.conversationContainerId SetScrollToBottom

                                                     else
                                                        Scroll.toBottomOfChannel Pages.Guild.conversationContainerId SetScrollToBottom
                                                    )
                                        )
                                            |> (\( loggedIn2, cmd ) ->
                                                    -- The message just sent goes in after the newest message, so
                                                    -- it's only visible once the newest messages are
                                                    let
                                                        ( loggedIn3, jumpCmd ) =
                                                            FrontendExtra.jumpToNewest model.time guildOrDmId threadRoute loggedIn2
                                                    in
                                                    ( loggedIn3, Command.batch [ cmd, jumpCmd ] )
                                               )

                                Nothing ->
                                    ( loggedIn, Command.none )
                        )
                        model

                MessageInput.TypedArrowInDropdown index ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            ( { loggedIn
                                | textInputFocus =
                                    case loggedIn.textInputFocus of
                                        Just textInputFocus ->
                                            case
                                                FrontendExtra.pingUserNameSoFar
                                                    Pages.Guild.channelTextInputId
                                                    textInputFocus.selection
                                                    guildOrDmId
                                                    threadRoute
                                                    loggedIn
                                            of
                                                Just nameSoFar ->
                                                    { textInputFocus
                                                        | dropdown =
                                                            MessageDropdown.pressedArrowInDropdown
                                                                (MyUi.isMobile model)
                                                                model.timezone
                                                                model.time
                                                                nameSoFar
                                                                guildOrDmId
                                                                index
                                                                textInputFocus.dropdown
                                                                model.emojiData
                                                                (Local.model loggedIn.localState)
                                                    }
                                                        |> Just

                                                Nothing ->
                                                    loggedIn.textInputFocus

                                        Nothing ->
                                            loggedIn.textInputFocus
                                , previousTextInputFocus = loggedIn.textInputFocus
                              }
                            , Command.none
                            )
                        )
                        model

                MessageInput.TypedArrowUpInEmptyInput ->
                    FrontendExtra.handlePressedArrowUpInEmptyInput model guildOrDmId threadRoute

                MessageInput.PressedDropdownItem index ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            case ( SeqDict.get ( guildOrDmId, threadRoute ) loggedIn.drafts, loggedIn.textInputFocus ) of
                                ( Just text, Just textInputFocus ) ->
                                    case
                                        FrontendExtra.pingUserNameSoFar
                                            Pages.Guild.channelTextInputId
                                            textInputFocus.selection
                                            guildOrDmId
                                            threadRoute
                                            loggedIn
                                    of
                                        Just nameSoFar ->
                                            let
                                                ( pingUser, text2, cmd ) =
                                                    MessageDropdown.pressedDropdownItem
                                                        SetFocus
                                                        (MyUi.isMobile model)
                                                        model.time
                                                        nameSoFar
                                                        guildOrDmId
                                                        Pages.Guild.channelTextInputId
                                                        index
                                                        textInputFocus.dropdown
                                                        model.emojiData
                                                        (Local.model loggedIn.localState)
                                                        text
                                            in
                                            ( { loggedIn
                                                | textInputFocus = Just { textInputFocus | dropdown = pingUser }
                                                , previousTextInputFocus = loggedIn.textInputFocus
                                                , drafts = SeqDict.insert ( guildOrDmId, threadRoute ) text2 loggedIn.drafts
                                              }
                                            , cmd
                                            )

                                        Nothing ->
                                            ( loggedIn, Command.none )

                                _ ->
                                    ( loggedIn, Command.none )
                        )
                        model

                MessageInput.PressedPingDropdownContainer ->
                    ( model, FrontendExtra.setFocus model Pages.Guild.channelTextInputId )

                MessageInput.PressedUploadFile ->
                    ( model, Effect.File.Select.files [] (SelectedFilesToAttach ( guildOrDmId, threadRoute )) )

                MessageInput.OnPasteFiles files ->
                    FrontendExtra.gotFiles guildOrDmId threadRoute files model

                MessageInput.PressedOpenEmojiSelector ->
                    pressedOpenEmojiSelector Pages.Guild.channelTextInputId EmojiSelectorForMessage model

                MessageInput.TypedPageUp ->
                    pageUpOrDownScroll True model

                MessageInput.TypedPageDown ->
                    pageUpOrDownScroll False model

                MessageInput.TypedTabInCodeBlock range ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            ( { loggedIn
                                | drafts =
                                    SeqDict.update
                                        ( guildOrDmId, threadRoute )
                                        (Maybe.map
                                            (\draft ->
                                                MessageInput.insertTab range (String.Nonempty.toString draft)
                                                    |> String.Nonempty.fromString
                                                    |> Maybe.withDefault draft
                                            )
                                        )
                                        loggedIn.drafts
                                , typedTextCounter = loggedIn.typedTextCounter + 1
                              }
                            , Ports.execCommand
                                { htmlId = Pages.Guild.channelTextInputId
                                , commands = [ Ports.InsertText MessageInput.tabText range ]
                                }
                            )
                        )
                        model

                MessageInput.IgnoredKeyPress ->
                    ( model, Command.none )

                MessageInput.IgnoreTouchStart ->
                    ( model, Command.none )

        GotEmojiData result ->
            case result of
                Ok emojiData ->
                    ( setEmojiData emojiData model, Command.none )

                Err error ->
                    let
                        _ =
                            Debug.log "emoji error" error
                    in
                    ( model, Command.none )

        EnableToFrontendLogging ->
            ( { model | toFrontendLogs = Just Array.empty }, Command.none )

        TextSelectionChanged ( maybeHtmlId, maybeRange ) ->
            selectionChanged maybeHtmlId maybeRange model

        DomFocusChanged ( maybeHtmlId, maybeRange ) ->
            textInputFocusChanged maybeHtmlId maybeRange model

        GotVoiceChatSignalFromJs result ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    case result of
                        Ok event ->
                            case event of
                                Call.FromJs_GotUserMediaDevices mediaDevices defaultDevices ->
                                    let
                                        voiceChat : Call.Model
                                        voiceChat =
                                            Call.gotUserMediaDevices mediaDevices defaultDevices loggedIn.voiceChat

                                        remoteCallData : Call.RemoteCallData
                                        remoteCallData =
                                            voiceChat.remoteCallData
                                    in
                                    case ( voiceChat.selectedVideoInputDevice, remoteCallData.videoInputEnabled ) of
                                        ( Nothing, True ) ->
                                            -- Otherwise everyone else sees a black video instead of a profile picture
                                            FrontendExtra.handleLocalChange
                                                model.time
                                                (Call.Local_SetRemoteCallData { remoteCallData | videoInputEnabled = False }
                                                    |> Local_VoiceChatChange
                                                    |> Just
                                                )
                                                { loggedIn
                                                    | voiceChat =
                                                        { voiceChat | remoteCallData = { remoteCallData | videoInputEnabled = False } }
                                                }
                                                (Call.toJs (Call.ToJs_SetVideoInputEnabled False))

                                        _ ->
                                            ( { loggedIn | voiceChat = voiceChat }, Command.none )

                                Call.FromJs_GotUserMediaDevicesError error ->
                                    let
                                        voiceChat =
                                            loggedIn.voiceChat
                                    in
                                    ( { loggedIn | voiceChat = { voiceChat | userMediaDevices = FailedToGetMediaDevices error } }
                                    , Command.none
                                    )

                                Call.FromJs_SpeakingChanged connectionId isSpeaking ->
                                    let
                                        voiceChat : Call.Model
                                        voiceChat =
                                            loggedIn.voiceChat
                                    in
                                    ( { loggedIn
                                        | voiceChat =
                                            case connectionId of
                                                Call.IsConnection connection2 ->
                                                    { voiceChat
                                                        | isSpeaking =
                                                            if isSpeaking then
                                                                SeqSet.insert connection2 voiceChat.isSpeaking

                                                            else
                                                                SeqSet.remove connection2 voiceChat.isSpeaking
                                                    }

                                                Call.IsLocal ->
                                                    { voiceChat | localIsSpeaking = isSpeaking }
                                      }
                                    , Command.none
                                    )

                                Call.FromJs_StartConnectionError string ->
                                    let
                                        voiceChat : Call.Model
                                        voiceChat =
                                            loggedIn.voiceChat
                                    in
                                    ( { loggedIn | voiceChat = { voiceChat | startConnectionError = Just string } }
                                    , Command.none
                                    )

                                Call.FromJs_ScreenShareStarted ->
                                    setScreenShareEnabled model.time True loggedIn

                                Call.FromJs_ScreenShareStopped ->
                                    setScreenShareEnabled model.time False loggedIn

                                Call.FromJs_RecordingUploadProgress uploaded total ->
                                    let
                                        voiceChat : Call.Model
                                        voiceChat =
                                            loggedIn.voiceChat
                                    in
                                    ( { loggedIn | voiceChat = { voiceChat | recordingUpload = Just { uploaded = uploaded, total = total } } }
                                    , Command.none
                                    )

                                Call.FromJs_RecordingUploadsStopped ->
                                    let
                                        voiceChat : Call.Model
                                        voiceChat =
                                            loggedIn.voiceChat
                                    in
                                    ( { loggedIn | voiceChat = { voiceChat | recordingUpload = Nothing } }
                                    , Command.none
                                    )

                                Call.FromJs_DebugData sections ->
                                    let
                                        voiceChat : Call.Model
                                        voiceChat =
                                            loggedIn.voiceChat
                                    in
                                    ( { loggedIn | voiceChat = { voiceChat | debugData = sections } }
                                    , Command.none
                                    )

                        Err error ->
                            let
                                _ =
                                    Debug.log "voice chat port didn't decode" error
                            in
                            ( loggedIn, Command.none )
                )
                model

        PressedToggleAttachedFileSpoiler guildOrDmId { removeSpoiler, fileId } ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn
                        | drafts =
                            SeqDict.updateIfExists
                                guildOrDmId
                                (\text ->
                                    let
                                        allUsers : SeqDict (Id UserId) FrontendUser
                                        allUsers =
                                            Local.model loggedIn.localState |> .localUser |> User.allUsers

                                        timezone : Time.Zone
                                        timezone =
                                            Local.model loggedIn.localState |> .localUser |> .timezone

                                        toggleSpoiler : SeqDict ( channelId, Maybe (Id ChannelMessageId) ) { name : String } -> String
                                        toggleSpoiler channels =
                                            (if removeSpoiler then
                                                RichText.fromNonemptyString timezone allUsers channels text
                                                    |> RichText.unspoilerAttachedFile fileId

                                             else
                                                RichText.fromNonemptyString timezone allUsers channels text
                                                    |> RichText.spoilerAttachedFile fileId
                                            )
                                                |> RichText.toString timezone False allUsers channels
                                    in
                                    (case Tuple.first guildOrDmId of
                                        GuildOrDmId guildOrDmId2 ->
                                            toggleSpoiler (LocalState.channelMentions guildOrDmId2 (Local.model loggedIn.localState))

                                        DiscordGuildOrDmId guildOrDmId2 ->
                                            toggleSpoiler (LocalState.discordChannelMentions guildOrDmId2 (Local.model loggedIn.localState))

                                        SlackGuildOrDmId guildOrDmId2 ->
                                            toggleSpoiler (LocalState.slackChannelMentions guildOrDmId2 (Local.model loggedIn.localState))
                                    )
                                        |> String.Nonempty.fromString
                                        |> Maybe.withDefault text
                                )
                                loggedIn.drafts
                      }
                    , Command.none
                    )
                )
                model

        EditMessage_PressedToggleAttachedFileSpoiler guildOrDmId { removeSpoiler, fileId } ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn
                        | editMessage =
                            SeqDict.updateIfExists
                                guildOrDmId
                                (\edit ->
                                    case String.Nonempty.fromString edit.text of
                                        Just nonempty ->
                                            let
                                                allUsers : SeqDict (Id UserId) FrontendUser
                                                allUsers =
                                                    Local.model loggedIn.localState |> .localUser |> User.allUsers

                                                timezone2 : Time.Zone
                                                timezone2 =
                                                    Local.model loggedIn.localState |> .localUser |> .timezone

                                                toggleSpoiler : SeqDict ( channelId, Maybe (Id ChannelMessageId) ) { name : String } -> String
                                                toggleSpoiler channels =
                                                    (if removeSpoiler then
                                                        RichText.fromNonemptyString timezone2 allUsers channels nonempty
                                                            |> RichText.unspoilerAttachedFile fileId

                                                     else
                                                        RichText.fromNonemptyString timezone2 allUsers channels nonempty
                                                            |> RichText.spoilerAttachedFile fileId
                                                    )
                                                        |> RichText.toString timezone2 False allUsers channels
                                            in
                                            { edit
                                                | text =
                                                    case Tuple.first guildOrDmId of
                                                        GuildOrDmId guildOrDmId2 ->
                                                            toggleSpoiler (LocalState.channelMentions guildOrDmId2 (Local.model loggedIn.localState))

                                                        DiscordGuildOrDmId guildOrDmId2 ->
                                                            toggleSpoiler (LocalState.discordChannelMentions guildOrDmId2 (Local.model loggedIn.localState))

                                                        SlackGuildOrDmId guildOrDmId2 ->
                                                            toggleSpoiler (LocalState.slackChannelMentions guildOrDmId2 (Local.model loggedIn.localState))
                                            }

                                        Nothing ->
                                            edit
                                )
                                loggedIn.editMessage
                      }
                    , Command.none
                    )
                )
                model

        VoiceChatMsg voiceChatMsg ->
            case voiceChatMsg of
                Call.SelectedAudioInputDevice deviceId ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            let
                                voiceChat : Call.Model
                                voiceChat =
                                    loggedIn.voiceChat

                                voiceChat2 =
                                    { voiceChat | selectedAudioInputDevice = Just deviceId }
                            in
                            ( { loggedIn | voiceChat = voiceChat2 }
                            , Command.batch
                                [ Call.toJs (Call.ToJs_SetInput True deviceId)
                                , Call.startLocalStream voiceChat2
                                ]
                            )
                        )
                        model

                Call.SelectedVideoInputDevice deviceId ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            let
                                voiceChat : Call.Model
                                voiceChat =
                                    loggedIn.voiceChat

                                voiceChat2 =
                                    { voiceChat | selectedVideoInputDevice = Just deviceId }
                            in
                            ( { loggedIn | voiceChat = voiceChat2 }
                            , Command.batch
                                [ Call.toJs (Call.ToJs_SetInput False deviceId)
                                , Call.startLocalStream voiceChat2
                                ]
                            )
                        )
                        model

                Call.PressedToggleMute ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            let
                                voiceChat : Call.Model
                                voiceChat =
                                    loggedIn.voiceChat

                                remoteCallData =
                                    voiceChat.remoteCallData

                                audioInputEnabled : Bool
                                audioInputEnabled =
                                    not remoteCallData.audioInputEnabled
                            in
                            FrontendExtra.handleLocalChange
                                model.time
                                (Call.Local_SetRemoteCallData { remoteCallData | audioInputEnabled = audioInputEnabled }
                                    |> Local_VoiceChatChange
                                    |> Just
                                )
                                { loggedIn
                                    | voiceChat =
                                        { voiceChat | remoteCallData = { remoteCallData | audioInputEnabled = audioInputEnabled } }
                                }
                                (Call.toJs (Call.ToJs_SetAudioInputEnabled audioInputEnabled))
                        )
                        model

                Call.PressedTogglePauseVideo ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            let
                                voiceChat : Call.Model
                                voiceChat =
                                    loggedIn.voiceChat

                                remoteCallData =
                                    voiceChat.remoteCallData

                                videoInputEnabled : Bool
                                videoInputEnabled =
                                    not remoteCallData.videoInputEnabled
                            in
                            FrontendExtra.handleLocalChange
                                model.time
                                (Call.Local_SetRemoteCallData { remoteCallData | videoInputEnabled = videoInputEnabled }
                                    |> Local_VoiceChatChange
                                    |> Just
                                )
                                { loggedIn
                                    | voiceChat =
                                        { voiceChat | remoteCallData = { remoteCallData | videoInputEnabled = videoInputEnabled } }
                                }
                                (Call.toJs (Call.ToJs_SetVideoInputEnabled videoInputEnabled))
                        )
                        model

                Call.PressedToggleScreenShare ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            if loggedIn.voiceChat.remoteCallData.screenShareEnabled then
                                setScreenShareEnabled model.time False loggedIn
                                    |> Tuple.mapSecond (\cmd -> Command.batch [ cmd, Call.toJs Call.ToJs_StopScreenShare ])

                            else
                                -- Nobody is told until JS says the browser's picker produced a stream,
                                -- since the user can still back out of it
                                ( loggedIn, Call.toJs Call.ToJs_StartScreenShare )
                        )
                        model

                Call.PressedJoinCall roomId ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            ( loggedIn
                            , Call.startCallCmd
                                roomId
                                (Local.model loggedIn.localState).localUser.session.userId
                                model.clientId
                                loggedIn.voiceChat
                            )
                        )
                        model

                Call.PressedLeaveCall ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            let
                                local : LocalState
                                local =
                                    Local.model loggedIn.localState
                            in
                            FrontendExtra.handleLocalChange
                                model.time
                                (Local_VoiceChatChange (Call.Local_Leave model.time) |> Just)
                                loggedIn
                                (Call.leaveVoiceChatCmds local.calls)
                        )
                        model

                Call.PressedRecord ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            FrontendExtra.handleLocalChange
                                model.time
                                (Local_VoiceChatChange Call.Local_RequestRecording |> Just)
                                loggedIn
                                Command.none
                        )
                        model

                Call.PressedCancelRecording ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            FrontendExtra.handleLocalChange
                                model.time
                                (Local_VoiceChatChange Call.Local_CancelRecording |> Just)
                                loggedIn
                                Command.none
                        )
                        model

                Call.PressedAnswerRecording allow ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            FrontendExtra.handleLocalChange
                                model.time
                                (Local_VoiceChatChange (Call.Local_AnswerRecording allow) |> Just)
                                loggedIn
                                Command.none
                        )
                        model

                Call.PressedCopyError text ->
                    copyText text model

                Call.ChangedVolume connectionId volume ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            let
                                voiceChat : Call.Model
                                voiceChat =
                                    loggedIn.voiceChat
                            in
                            ( { loggedIn
                                | voiceChat =
                                    { voiceChat
                                        | volume =
                                            SeqDict.insert connectionId.otherClientId volume voiceChat.volume
                                    }
                              }
                            , Call.toJs (Call.ToJs_SetVolume connectionId volume)
                            )
                        )
                        model

                Call.MouseEnterVideoNode connectionId ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            let
                                voiceChat : Call.Model
                                voiceChat =
                                    loggedIn.voiceChat
                            in
                            ( { loggedIn | voiceChat = { voiceChat | videoHover = Just connectionId } }
                            , Command.none
                            )
                        )
                        model

                Call.MouseExitVideoNode connectionId ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            let
                                voiceChat : Call.Model
                                voiceChat =
                                    loggedIn.voiceChat
                            in
                            ( { loggedIn
                                | voiceChat =
                                    { voiceChat
                                        | videoHover =
                                            if voiceChat.videoHover == Just connectionId then
                                                Nothing

                                            else
                                                voiceChat.videoHover
                                    }
                              }
                            , Command.none
                            )
                        )
                        model

                Call.PressedToggleDebugData ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            let
                                voiceChat : Call.Model
                                voiceChat =
                                    loggedIn.voiceChat

                                pollDebugData : Bool
                                pollDebugData =
                                    not voiceChat.pollDebugData
                            in
                            ( { loggedIn
                                | voiceChat = { voiceChat | pollDebugData = pollDebugData, debugData = [] }
                              }
                            , -- Without this the panel would sit empty until the first tick.
                              if pollDebugData then
                                Call.toJs Call.ToJs_DebugDataRequest

                              else
                                Command.none
                            )
                        )
                        model

                Call.PolledDebugData ->
                    ( model, Call.toJs Call.ToJs_DebugDataRequest )

                Call.PressedToggleDeviceSettings ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            let
                                voiceChat : Call.Model
                                voiceChat =
                                    loggedIn.voiceChat
                            in
                            ( { loggedIn
                                | voiceChat = { voiceChat | showDeviceSettings = not voiceChat.showDeviceSettings }
                              }
                            , Command.none
                            )
                        )
                        model

                Call.PressedVideoTile tile ->
                    if MyUi.isMobile model then
                        ( model, Command.none )

                    else
                        FrontendExtra.updateLoggedIn
                            (\loggedIn ->
                                let
                                    voiceChat : Call.Model
                                    voiceChat =
                                        loggedIn.voiceChat
                                in
                                ( { loggedIn
                                    | voiceChat =
                                        { voiceChat
                                            | focusedTile =
                                                if voiceChat.focusedTile == Just tile then
                                                    Nothing

                                                else
                                                    Just tile
                                        }
                                  }
                                , Command.none
                                )
                            )
                            model

                Call.DoubleClickedVideoNode ->
                    case model.loginStatus of
                        LoggedIn loggedIn ->
                            let
                                local : LocalState
                                local =
                                    Local.model loggedIn.localState
                            in
                            case Call.displayMode (MyUi.isMobile model) local.localUser.session.userId model.route local.calls of
                                Call.NoVideo ->
                                    ( model, Command.none )

                                Call.ShowLocalVideo _ ->
                                    ( model, Command.none )

                                Call.ShowLocalVideoAndCall _ ->
                                    ( model, Command.none )

                                Call.ShowLocalVideoAndCallThumbnail (Call.DmRoomId { otherUserId }) ->
                                    FrontendExtra.routePush
                                        model
                                        (DmRoute
                                            { channelId =
                                                DmChannelId.fromUserIds local.localUser.session.userId otherUserId
                                            , threadRoute = NoThreadWithFriends Nothing HideChannelSettings
                                            , tab = Just ChannelHeaderTab_VoiceChat
                                            , channelsVisible = ChannelsHiddenOnMobile
                                            , overlay = Nothing
                                            }
                                        )

                                Call.ShowLocalVideoAndCallThumbnail (Call.GuildRoomId { guildId, channelId }) ->
                                    FrontendExtra.routePush
                                        model
                                        (GuildRoute
                                            guildId
                                            (ChannelRoute
                                                channelId
                                                (NoThreadWithFriends Nothing HideChannelSettings)
                                                (Just ChannelHeaderTab_VoiceChat)
                                            )
                                            ChannelsHiddenOnMobile
                                            Nothing
                                        )

                        NotLoggedIn _ ->
                            ( model, Command.none )

        FileDragEnter timeStamp ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn
                        | fileDragOverCount =
                            case loggedIn.fileDragOverCount of
                                FileDragging dragStart count ->
                                    FileDragging dragStart (OneOrGreater.increment count)

                                NoFileDrag _ ->
                                    FileDragging (Duration.addTo model.startupData.timeOrigin timeStamp) OneOrGreater.one
                      }
                    , Command.none
                    )
                )
                model

        FileDragLeave ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn
                        | fileDragOverCount =
                            case loggedIn.fileDragOverCount of
                                FileDragging dragStart count ->
                                    case OneOrGreater.toInt count - 1 |> OneOrGreater.fromInt of
                                        Just count2 ->
                                            FileDragging dragStart count2

                                        Nothing ->
                                            NoFileDrag (Just model.time)

                                NoFileDrag _ ->
                                    loggedIn.fileDragOverCount
                      }
                    , Command.none
                    )
                )
                model

        FileDropped files ->
            let
                modelReset =
                    FrontendExtra.updateLoggedIn
                        (\loggedIn -> ( { loggedIn | fileDragOverCount = NoFileDrag (Just model.time) }, Command.none ))
                        model
                        |> Tuple.first
            in
            case ( List.Nonempty.fromList files, modelReset.loginStatus ) of
                ( Just nonemptyFiles, LoggedIn loggedIn ) ->
                    case
                        FrontendExtra.canDropFiles
                            (MyUi.isMobile model)
                            (Local.model loggedIn.localState |> .localUser |> .session |> .userId)
                            modelReset.route
                    of
                        Just func ->
                            func nonemptyFiles modelReset

                        Nothing ->
                            ( modelReset, Command.none )

                _ ->
                    ( modelReset, Command.none )

        PressedChannelHeaderTab tab ->
            let
                sameTab : ChannelHeaderTab -> Maybe ChannelHeaderTab -> Maybe ChannelHeaderTab
                sameTab tabA tabB =
                    case tabB of
                        Just tabB2 ->
                            if Route.sameChannelHeaderTab tabA tabB2 then
                                Nothing

                            else
                                Just tabA

                        Nothing ->
                            Just tabA
            in
            case model.route of
                DmRoute dmRoute ->
                    FrontendExtra.routePush model (DmRoute { dmRoute | tab = sameTab tab dmRoute.tab })

                HomePageRoute _ ->
                    ( model, Command.none )

                AdminRoute _ ->
                    ( model, Command.none )

                NewGuildRoute ->
                    ( model, Command.none )

                GuildRoute guildId channelRoute channelsVisible overlay ->
                    case channelRoute of
                        ChannelRoute channelId threadRoute currentTab ->
                            FrontendExtra.routePush
                                model
                                (GuildRoute
                                    guildId
                                    (ChannelRoute channelId threadRoute (sameTab tab currentTab))
                                    channelsVisible
                                    overlay
                                )

                        _ ->
                            ( model, Command.none )

                DiscordGuildRoute routeData ->
                    case routeData.channelRoute of
                        DiscordChannel_ChannelRoute channelId threadRoute currentTab ->
                            FrontendExtra.routePush
                                model
                                (DiscordGuildRoute
                                    { routeData
                                        | channelRoute =
                                            DiscordChannel_ChannelRoute
                                                channelId
                                                threadRoute
                                                (sameTab tab currentTab)
                                    }
                                )

                        _ ->
                            ( model, Command.none )

                DiscordDmRoute routeData ->
                    FrontendExtra.routePush
                        model
                        (DiscordDmRoute { routeData | tab = sameTab tab routeData.tab })

                AiChatRoute ->
                    ( model, Command.none )

                TextEditorRoute ->
                    ( model, Command.none )

                PrivacyRoute ->
                    ( model, Command.none )

                LinkDiscord _ ->
                    ( model, Command.none )

                PublicGoMatchRoute _ ->
                    ( model, Command.none )

                SlackWorkspaceRoute _ ->
                    ( model, Command.none )

                SlackDmRoute _ ->
                    ( model, Command.none )

        GoSpectatorMsg spectatorMsg ->
            case model.publicGoMatch of
                PublicGoMatch_Loaded data gameModel ->
                    ( { model
                        | publicGoMatch =
                            Go.updateSpectator spectatorMsg data.cache gameModel
                                |> PublicGoMatch_Loaded data
                      }
                    , Command.none
                    )

                PublicGoMatch_NotLoaded ->
                    ( model, Command.none )

                PublicGoMatch_Loading ->
                    ( model, Command.none )

                PublicGoMatch_Missing ->
                    ( model, Command.none )

        PressedUnregisterServiceWorkers ->
            ( model, Ports.unregisterServiceWorker )

        PressedLoadDebugData ->
            ( model, Ports.loadServiceWorkerData )

        GotServiceWorkerData serviceWorkerData ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn
                        | userOptions =
                            Maybe.map
                                (\userOptions ->
                                    { userOptions
                                        | debugData = Just { data = serviceWorkerData, loadedAt = model.time }
                                    }
                                )
                                loggedIn.userOptions
                      }
                    , Command.none
                    )
                )
                model

        DrawingMsg drawingMsg ->
            updateDrawing drawingMsg model

        PressedNewMessagesWarning ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    let
                        loggedIn2 : LoggedIn2
                        loggedIn2 =
                            { loggedIn
                                | newMessagesWhileNotScrolledToBottom = 0

                                -- The conversation scrolls away from the anchor the user picked
                                -- so there's nothing left to draw on
                                , drawingMode = Drawing.NoSelectedAnchor
                                , channelScrollPosition = ScrolledToBottom
                            }

                        ( loggedIn3, jumpCmd ) =
                            case Route.toGuildOrDmId (Local.model loggedIn2.localState).localUser.session.userId model.route of
                                Just ( guildOrDmId, threadRoute ) ->
                                    FrontendExtra.jumpToNewest model.time guildOrDmId threadRoute loggedIn2

                                Nothing ->
                                    ( loggedIn2, Command.none )
                    in
                    ( loggedIn3
                    , Command.batch
                        [ Scroll.toBottomOfChannel Pages.Guild.conversationContainerId SetScrollToBottom
                        , jumpCmd
                        ]
                    )
                )
                model

        LoadedPopSound result ->
            ( { model | popSound = result }, Command.none )

        PressedShowSearchOverlay ->
            case model.loginStatus of
                LoggedIn loggedIn ->
                    let
                        local : LocalState
                        local =
                            Local.model loggedIn.localState

                        -- Inside a guild or workspace the search starts out narrowed to it
                        query : String
                        query =
                            case model.route of
                                GuildRoute guildId _ _ _ ->
                                    case SeqDict.get guildId local.guilds of
                                        Just guild ->
                                            GuildName.toString guild.name ++ " "

                                        Nothing ->
                                            ""

                                DiscordGuildRoute data ->
                                    case SeqDict.get data.guildId local.discordGuilds of
                                        Just guild ->
                                            GuildName.toString guild.name ++ " "

                                        Nothing ->
                                            ""

                                SlackWorkspaceRoute data ->
                                    case SeqDict.get data.teamId local.slackWorkspaces of
                                        Just workspace ->
                                            workspace.name ++ " "

                                        Nothing ->
                                            ""

                                HomePageRoute _ ->
                                    ""

                                DmRoute _ ->
                                    ""

                                DiscordDmRoute _ ->
                                    ""

                                SlackDmRoute _ ->
                                    ""

                                AdminRoute _ ->
                                    ""

                                NewGuildRoute ->
                                    ""

                                AiChatRoute ->
                                    ""

                                TextEditorRoute ->
                                    ""

                                PrivacyRoute ->
                                    ""

                                LinkDiscord _ ->
                                    ""

                                PublicGoMatchRoute _ ->
                                    ""

                        route : Route
                        route =
                            Route.setOverlay (Just Route.SearchOverlay) model.route
                    in
                    if route == model.route then
                        ( model, Command.none )

                    else
                        FrontendExtra.routePush { model | loginStatus = LoggedIn { loggedIn | searchOverlayQuery = query } } route

                NotLoggedIn _ ->
                    ( model, Command.none )

        TypedSearchOverlay text ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn | searchOverlayQuery = text, searchOverlaySelection = 0 }
                    , Dom.setViewportOf SearchOverlay.resultsContainerId 0 0 |> Task.attempt (\_ -> FrontendNoOp)
                    )
                )
                model

        PressedSearchOverlayArrowKey delta ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    let
                        resultCount : Int
                        resultCount =
                            SearchOverlay.search loggedIn.searchOverlayQuery (Local.model loggedIn.localState) |> List.length

                        selection : Int
                        selection =
                            clamp 0 (resultCount - 1) (loggedIn.searchOverlaySelection + delta)

                        rowHeight : Float
                        rowHeight =
                            SearchOverlay.rowHeight (MyUi.isMobile model)

                        rowTop : Float
                        rowTop =
                            toFloat selection * rowHeight
                    in
                    ( { loggedIn | searchOverlaySelection = selection }
                    , Dom.getViewportOf SearchOverlay.resultsContainerId
                        |> Task.andThen
                            (\{ viewport } ->
                                if rowTop < viewport.y then
                                    Dom.setViewportOf SearchOverlay.resultsContainerId 0 rowTop

                                else if rowTop + rowHeight > viewport.y + viewport.height then
                                    Dom.setViewportOf SearchOverlay.resultsContainerId 0 (rowTop + rowHeight - viewport.height)

                                else
                                    Task.succeed ()
                            )
                        |> Task.attempt (\_ -> FrontendNoOp)
                    )
                )
                model

        PressedSearchOverlayEnter ->
            case model.loginStatus of
                LoggedIn loggedIn ->
                    case
                        SearchOverlay.search loggedIn.searchOverlayQuery (Local.model loggedIn.localState)
                            |> List.drop loggedIn.searchOverlaySelection
                            |> List.head
                    of
                        Just result ->
                            ( model, FrontendExtra.routeReplace model result.route )

                        Nothing ->
                            ( model, Command.none )

                NotLoggedIn _ ->
                    ( model, Command.none )

        PressedSearchOverlayResult route ->
            ( model, FrontendExtra.routeReplace model route )

        PressedMuteChannel guildId channelId isMuted ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_SetMuteChannel guildId channelId isMuted |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedMuteThread guildId channelId threadId isMuted ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_SetMuteThread guildId channelId threadId isMuted |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedMuteDiscordChannel discordUserId guildId channelId isMuted ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_SetMuteDiscordChannel discordUserId guildId channelId isMuted |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedMuteDiscordThread discordUserId guildId channelId threadId isMuted ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_SetMuteDiscordThread discordUserId guildId channelId threadId isMuted |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedMuteGuild guildId isMuted ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_SetMuteGuild guildId isMuted |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedMuteDiscordGuild discordUserId guildId isMuted ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_SetMuteDiscordGuild discordUserId guildId isMuted |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedMuteSlackWorkspace slackUserId teamId isMuted ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_SetMuteSlackWorkspace slackUserId teamId isMuted |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedMuteSlackChannel slackUserId teamId channelId isMuted ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_SetMuteSlackChannel slackUserId teamId channelId isMuted |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedMuteSlackThread slackUserId teamId channelId threadId isMuted ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_SetMuteSlackThread slackUserId teamId channelId threadId isMuted |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedMuteDiscordDm discordUserId channelId isMuted ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_SetMuteDiscordDm discordUserId channelId isMuted |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedMuteSlackDm slackUserId channelId isMuted ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_SetMuteSlackDm slackUserId channelId isMuted |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedMuteSlackDmThread slackUserId channelId threadId isMuted ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_SetMuteSlackDmThread slackUserId channelId threadId isMuted |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedMarkChannelAsRead guildOrDmId threadRoute ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    FrontendExtra.handleLocalChange
                        model.time
                        (Local_SetLastViewed guildOrDmId threadRoute |> Just)
                        loggedIn
                        Command.none
                )
                model

        PressedMarkAllChannelsAsRead unreads ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    List.foldl
                        (\( guildOrDmId, threadRoute ) ( loggedIn2, cmds ) ->
                            FrontendExtra.handleLocalChange
                                model.time
                                (Local_SetLastViewed guildOrDmId threadRoute |> Just)
                                loggedIn2
                                cmds
                        )
                        ( loggedIn, Command.none )
                        unreads
                )
                model

        UnreadOverviewChannelMsg guildOrDmId messageId messageViewMsg ->
            case messageViewMsg of
                MessageView.MessageView_PressedSpoiler spoilerIndex ->
                    handleRevealSpoilers guildOrDmId (NoThreadWithMessage messageId) spoilerIndex model

                MessageView.MessageView_PressedNonWhitelistLink url ->
                    handlePressedNonWhitelistLink url model

                MessageView.MessageView_PressedImage { fileUrl, imageSize } ->
                    ( { model | imageViewer = Just (ImageViewer.init { url = fileUrl, imageSize = imageSize }) }
                    , Command.none
                    )

                MessageView.MessageView_MouseEnteredMessage ->
                    handleMouseEnteredMessage guildOrDmId (NoThreadWithMessage messageId) model

                MessageView.MessageView_MouseExitedMessage ->
                    handleMouseExitedMessage guildOrDmId (NoThreadWithMessage messageId) model

                MessageView.MessageView_TouchStart _ _ _ _ _ _ ->
                    ( model, Command.none )

                MessageView.MessageView_AltPressedMessage _ _ _ _ _ ->
                    ( model, Command.none )

                MessageView.MessageView_PressedReactionEmoji_Remove emoji ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            FrontendExtra.handleLocalChange
                                model.time
                                (Local_RemoveReactionEmoji guildOrDmId (NoThreadWithMessage messageId) emoji |> Just)
                                loggedIn
                                Command.none
                        )
                        model

                MessageView.MessageView_PressedReactionEmoji_Add emoji ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            FrontendExtra.handleLocalChange
                                model.time
                                (Local_AddReactionEmoji guildOrDmId (NoThreadWithMessage messageId) emoji |> Just)
                                loggedIn
                                Command.none
                        )
                        model

                MessageView.MessageView_PressedReplyLink ->
                    ( model, Command.none )

                MessageView.MessageViewMsg_PressedShowReactionEmojiSelector ->
                    showReactionEmojiSelector guildOrDmId (NoThreadWithMessage messageId) model

                MessageView.MessageViewMsg_PressedEditMessage ->
                    ( model, Command.none )

                MessageView.MessageViewMsg_PressedReply ->
                    ( model, Command.none )

                MessageView.MessageViewMsg_PressedShowFullMenu _ _ ->
                    ( model, Command.none )

                MessageView.MessageView_PressedViewThreadLink ->
                    ( model, Command.none )

                MessageView.MessageView_NoOp ->
                    ( model, Command.none )

                MessageView.MessageViewMsg_PressedReactionEmoji emoji ->
                    FrontendExtra.updateLoggedIn (toggleReactionEmoji emoji guildOrDmId (NoThreadWithMessage messageId) model) model

                MessageView.MessageViewMsg_PressedCallStartedCard ->
                    case guildOrDmId of
                        GuildOrDmId (GuildOrDmId_Guild { guildId, channelId }) ->
                            GuildRoute
                                guildId
                                (ChannelRoute
                                    channelId
                                    (NoThreadWithFriends Nothing HideChannelSettings)
                                    (Just ChannelHeaderTab_VoiceChat)
                                )
                                ChannelsHiddenOnMobile
                                Nothing
                                |> FrontendExtra.routePush model

                        GuildOrDmId (GuildOrDmId_Dm { otherUserId }) ->
                            case model.loginStatus of
                                LoggedIn loggedIn ->
                                    DmRoute
                                        { channelId =
                                            DmChannelId.fromUserIds
                                                (Local.model loggedIn.localState).localUser.session.userId
                                                otherUserId
                                        , threadRoute = NoThreadWithFriends Nothing HideChannelSettings
                                        , tab = Just ChannelHeaderTab_VoiceChat
                                        , channelsVisible = ChannelsHiddenOnMobile
                                        , overlay = Nothing
                                        }
                                        |> FrontendExtra.routePush model

                                NotLoggedIn _ ->
                                    ( model, Command.none )

                        DiscordGuildOrDmId _ ->
                            ( model, Command.none )

                        SlackGuildOrDmId _ ->
                            ( model, Command.none )

                MessageView.MessageViewMsg_PressedGameStartedCard ->
                    case guildOrDmId of
                        GuildOrDmId (GuildOrDmId_Guild { guildId, channelId }) ->
                            GuildRoute
                                guildId
                                (ChannelRoute
                                    channelId
                                    (NoThreadWithFriends Nothing HideChannelSettings)
                                    (Just (ChannelHeaderTab_Games (Just messageId) Nothing))
                                )
                                ChannelsHiddenOnMobile
                                Nothing
                                |> FrontendExtra.routePush model

                        GuildOrDmId (GuildOrDmId_Dm { otherUserId }) ->
                            case model.loginStatus of
                                LoggedIn loggedIn ->
                                    DmRoute
                                        { channelId =
                                            DmChannelId.fromUserIds
                                                (Local.model loggedIn.localState).localUser.session.userId
                                                otherUserId
                                        , threadRoute = NoThreadWithFriends Nothing HideChannelSettings
                                        , tab = Just (ChannelHeaderTab_Games (Just messageId) Nothing)
                                        , channelsVisible = ChannelsHiddenOnMobile
                                        , overlay = Nothing
                                        }
                                        |> FrontendExtra.routePush model

                                NotLoggedIn _ ->
                                    ( model, Command.none )

                        DiscordGuildOrDmId _ ->
                            ( model, Command.none )

                        SlackGuildOrDmId _ ->
                            ( model, Command.none )

                MessageView.MessageView_PressedUserIconAnchor _ _ ->
                    ( model, Command.none )

                MessageView.MessageView_PressedTimestamp _ _ ->
                    ( model, Command.none )

                MessageView.MessageView_PressedDateDivider _ _ _ ->
                    ( model, Command.none )

                MessageView.MessageView_PressedCardAnchor _ _ ->
                    ( model, Command.none )

                MessageView.MessageView_PressedUserIconButton otherUserId ->
                    handlePressedUserIconButton otherUserId model

                MessageView.MessageView_PressedDiscordUserIconButton otherUserId ->
                    handlePressedDiscordUserIconButton otherUserId model

                MessageView.MessageView_PressedChannelMention channelId threadRoute2 ->
                    handlePressedChannelMention guildOrDmId channelId threadRoute2 model

                MessageView.MessageView_PressedDiscordChannelMention channelId threadRoute2 ->
                    handlePressedDiscordChannelMention guildOrDmId channelId threadRoute2 model

                MessageView.MessageView_PressedCopyCode text ->
                    copyText text model

                MessageView.MessageView_PressedPeerToPeerFile uploader peerToPeerFile ->
                    handlePressedPeerToPeerFile guildOrDmId (NoThreadWithMessage messageId) uploader peerToPeerFile model

        UnreadOverviewThreadMsg guildOrDmId threadId messageId messageViewMsg ->
            case messageViewMsg of
                MessageView.MessageView_PressedSpoiler spoilerIndex ->
                    handleRevealSpoilers guildOrDmId (ViewThreadWithMessage threadId messageId) spoilerIndex model

                MessageView.MessageView_PressedNonWhitelistLink url ->
                    handlePressedNonWhitelistLink url model

                MessageView.MessageView_PressedImage { fileUrl, imageSize } ->
                    ( { model | imageViewer = Just (ImageViewer.init { url = fileUrl, imageSize = imageSize }) }
                    , Command.none
                    )

                MessageView.MessageView_MouseEnteredMessage ->
                    handleMouseEnteredMessage guildOrDmId (ViewThreadWithMessage threadId messageId) model

                MessageView.MessageView_MouseExitedMessage ->
                    handleMouseExitedMessage guildOrDmId (ViewThreadWithMessage threadId messageId) model

                MessageView.MessageView_TouchStart _ _ _ _ _ _ ->
                    ( model, Command.none )

                MessageView.MessageView_AltPressedMessage _ _ _ _ _ ->
                    ( model, Command.none )

                MessageView.MessageView_PressedReactionEmoji_Remove emoji ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            FrontendExtra.handleLocalChange
                                model.time
                                (Local_RemoveReactionEmoji guildOrDmId (ViewThreadWithMessage threadId messageId) emoji |> Just)
                                loggedIn
                                Command.none
                        )
                        model

                MessageView.MessageView_PressedReactionEmoji_Add emoji ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            FrontendExtra.handleLocalChange
                                model.time
                                (Local_AddReactionEmoji guildOrDmId (ViewThreadWithMessage threadId messageId) emoji |> Just)
                                loggedIn
                                Command.none
                        )
                        model

                MessageView.MessageView_PressedReplyLink ->
                    ( model, Command.none )

                MessageView.MessageViewMsg_PressedShowReactionEmojiSelector ->
                    showReactionEmojiSelector guildOrDmId (ViewThreadWithMessage threadId messageId) model

                MessageView.MessageViewMsg_PressedEditMessage ->
                    ( model, Command.none )

                MessageView.MessageViewMsg_PressedReply ->
                    ( model, Command.none )

                MessageView.MessageViewMsg_PressedShowFullMenu _ _ ->
                    ( model, Command.none )

                MessageView.MessageView_PressedViewThreadLink ->
                    ( model, Command.none )

                MessageView.MessageView_NoOp ->
                    ( model, Command.none )

                MessageView.MessageViewMsg_PressedReactionEmoji emoji ->
                    FrontendExtra.updateLoggedIn (toggleReactionEmoji emoji guildOrDmId (ViewThreadWithMessage threadId messageId) model) model

                MessageView.MessageViewMsg_PressedCallStartedCard ->
                    -- Calls are not supported inside threads
                    ( model, Command.none )

                MessageView.MessageViewMsg_PressedGameStartedCard ->
                    -- Games are not supported inside threads
                    ( model, Command.none )

                MessageView.MessageView_PressedUserIconAnchor _ _ ->
                    -- Anchors are only picked while drawing on a channel and the unread overview
                    -- isn't one
                    ( model, Command.none )

                MessageView.MessageView_PressedTimestamp _ _ ->
                    ( model, Command.none )

                MessageView.MessageView_PressedDateDivider _ _ _ ->
                    ( model, Command.none )

                MessageView.MessageView_PressedCardAnchor _ _ ->
                    ( model, Command.none )

                MessageView.MessageView_PressedUserIconButton otherUserId ->
                    handlePressedUserIconButton otherUserId model

                MessageView.MessageView_PressedDiscordUserIconButton otherUserId ->
                    handlePressedDiscordUserIconButton otherUserId model

                MessageView.MessageView_PressedChannelMention channelId threadRoute2 ->
                    handlePressedChannelMention guildOrDmId channelId threadRoute2 model

                MessageView.MessageView_PressedDiscordChannelMention channelId threadRoute2 ->
                    handlePressedDiscordChannelMention guildOrDmId channelId threadRoute2 model

                MessageView.MessageView_PressedCopyCode text ->
                    copyText text model

                MessageView.MessageView_PressedPeerToPeerFile uploader peerToPeerFile ->
                    handlePressedPeerToPeerFile guildOrDmId (ViewThreadWithMessage threadId messageId) uploader peerToPeerFile model

        ValidatedE2eePrivateKey text keysValid ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn
                        | userOptions =
                            Maybe.map
                                (\userOptions ->
                                    { userOptions | e2eeKeysValid = keysValid, privateKeyText = text }
                                )
                                loggedIn.userOptions
                      }
                    , Command.none
                    )
                )
                model

        TypedSlackCookie text ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn
                        | userOptions =
                            Maybe.map (\userOptions -> { userOptions | slackCookie = text }) loggedIn.userOptions
                      }
                    , Command.none
                    )
                )
                model

        TypedSlackTeamsJson text ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn
                        | userOptions =
                            Maybe.map
                                (\userOptions -> { userOptions | slackTeamsJson = text, removedSlackTeams = SeqSet.empty })
                                loggedIn.userOptions
                      }
                    , Command.none
                    )
                )
                model

        PressedRemoveSlackTeam teamId ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn
                        | userOptions =
                            Maybe.map
                                (\userOptions -> { userOptions | removedSlackTeams = SeqSet.insert teamId userOptions.removedSlackTeams })
                                loggedIn.userOptions
                      }
                    , Command.none
                    )
                )
                model

        PressedSubmitSlackData ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    case loggedIn.userOptions of
                        Just userOptions ->
                            case Slack.validateSlackData userOptions of
                                Ok slackData ->
                                    ( loggedIn, Lamdera.sendToBackend (LinkSlackRequest slackData) )

                                Err _ ->
                                    ( { loggedIn | userOptions = Just { userOptions | pressedSubmitSlackData = True } }
                                    , Command.none
                                    )

                        Nothing ->
                            ( loggedIn, Command.none )
                )
                model


handleMouseEnteredMessage : AnyGuildOrDmId -> ThreadRouteWithMessage -> LoadedFrontend -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
handleMouseEnteredMessage guildOrDmId threadRoute model =
    if MyUi.isMobile model then
        ( model, Command.none )

    else
        FrontendExtra.updateLoggedIn
            (\loggedIn ->
                ( case loggedIn.messageHover of
                    MessageMenu _ ->
                        loggedIn

                    _ ->
                        { loggedIn | messageHover = MessageHover guildOrDmId threadRoute }
                , Command.none
                )
            )
            model


handleMouseExitedMessage : AnyGuildOrDmId -> ThreadRouteWithMessage -> LoadedFrontend -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
handleMouseExitedMessage guildOrDmId threadRoute model =
    FrontendExtra.updateLoggedIn
        (\loggedIn ->
            ( { loggedIn
                | messageHover =
                    if MessageHover guildOrDmId threadRoute == loggedIn.messageHover then
                        NoMessageHover

                    else
                        loggedIn.messageHover
              }
            , Command.none
            )
        )
        model


handlePressedUserIconButton : Id UserId -> LoadedFrontend -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
handlePressedUserIconButton otherUserId model =
    case model.loginStatus of
        LoggedIn loggedIn ->
            FrontendExtra.routePush
                model
                (DmRoute
                    { channelId =
                        DmChannelId.fromUserIds
                            (Local.model loggedIn.localState).localUser.session.userId
                            otherUserId
                    , threadRoute = NoThreadWithFriends Nothing HideChannelSettings
                    , tab = Nothing
                    , channelsVisible = ChannelsHiddenOnMobile
                    , overlay = Nothing
                    }
                )

        NotLoggedIn _ ->
            ( model, Command.none )


handlePressedChannelMention : AnyGuildOrDmId -> Id ChannelId -> ThreadRoute -> LoadedFrontend -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
handlePressedChannelMention guildOrDmId channelId threadRoute model =
    case guildOrDmId of
        GuildOrDmId (GuildOrDmId_Guild { guildId }) ->
            FrontendExtra.routePush
                model
                (GuildRoute
                    guildId
                    (ChannelRoute channelId (Route.threadRouteWithFriends threadRoute) Nothing)
                    ChannelsHiddenOnMobile
                    Nothing
                )

        _ ->
            ( model, Command.none )


handlePressedDiscordChannelMention :
    AnyGuildOrDmId
    -> Discord.Id Discord.ChannelId
    -> ThreadRoute
    -> LoadedFrontend
    -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
handlePressedDiscordChannelMention guildOrDmId channelId threadRoute model =
    case guildOrDmId of
        DiscordGuildOrDmId (DiscordGuildOrDmId_Guild { guildId, currentUserId }) ->
            FrontendExtra.routePush
                model
                (DiscordGuildRoute
                    { currentDiscordUserId = currentUserId
                    , guildId = guildId
                    , channelRoute = DiscordChannel_ChannelRoute channelId (Route.threadRouteWithFriends threadRoute) Nothing
                    , channelsVisible = ChannelsHiddenOnMobile
                    , overlay = Nothing
                    }
                )

        _ ->
            ( model, Command.none )


handlePressedDiscordUserIconButton : Discord.Id Discord.UserId -> LoadedFrontend -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
handlePressedDiscordUserIconButton otherUserId model =
    case model.loginStatus of
        LoggedIn loggedIn ->
            case LocalState.discordDmChannelWithUser otherUserId (Local.model loggedIn.localState) of
                Just ( currentDiscordUserId, channelId ) ->
                    FrontendExtra.routePush
                        model
                        (DiscordDmRoute
                            { currentDiscordUserId = currentDiscordUserId
                            , channelId = channelId
                            , viewingMessage = Nothing
                            , showMembersTab = HideChannelSettings
                            , tab = Nothing
                            , channelsVisible = ChannelsHiddenOnMobile
                            , overlay = Nothing
                            }
                        )

                Nothing ->
                    ( model, Command.none )

        NotLoggedIn _ ->
            ( model, Command.none )


handlePressedNonWhitelistLink : Url -> LoadedFrontend -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
handlePressedNonWhitelistLink url model =
    FrontendExtra.updateLoggedIn
        (\loggedIn ->
            ( { loggedIn | externalLinkWarning = Just url }
            , Command.none
            )
        )
        model


handleRevealSpoilers : AnyGuildOrDmId -> ThreadRouteWithMessage -> Int -> LoadedFrontend -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
handleRevealSpoilers guildOrDmId threadRoute spoilerIndex model =
    FrontendExtra.updateLoggedIn
        (\loggedIn ->
            ( { loggedIn
                | revealedSpoilers =
                    SeqDict.update
                        guildOrDmId
                        (\maybe ->
                            let
                                { messages, threadMessages } =
                                    case maybe of
                                        Just a ->
                                            a

                                        Nothing ->
                                            { messages = SeqDict.empty
                                            , threadMessages = SeqDict.empty
                                            }
                            in
                            (case threadRoute of
                                ViewThreadWithMessage threadMessageIndex messageId ->
                                    { messages = messages
                                    , threadMessages =
                                        SeqDict.update
                                            threadMessageIndex
                                            (\maybe2 ->
                                                SeqDictHelper.addToSet
                                                    messageId
                                                    spoilerIndex
                                                    (Maybe.withDefault SeqDict.empty maybe2)
                                                    |> Just
                                            )
                                            threadMessages
                                    }

                                NoThreadWithMessage messageId ->
                                    { messages = SeqDictHelper.addToSet messageId spoilerIndex messages
                                    , threadMessages = threadMessages
                                    }
                            )
                                |> Just
                        )
                        loggedIn.revealedSpoilers
              }
            , Command.none
            )
        )
        model


{-| Anchor elements (profile images and timestamps) can always be clicked but
they only select a drawing anchor while the drawing tab is open.
-}
selectDrawingAnchor :
    AnyGuildOrDmId
    -> Drawing.AnchorType
    -> Point2d CssPixels ScreenCoordinate
    -> ( Float, Float )
    -> Float
    -> LoadedFrontend
    -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
selectDrawingAnchor guildOrDmId anchorType elementPosition anchorHalfSize pointScale model =
    FrontendExtra.updateLoggedIn
        (\loggedIn ->
            ( { loggedIn
                | drawingMode =
                    Drawing.initialAnchorSelection guildOrDmId anchorType elementPosition anchorHalfSize pointScale
                        |> Drawing.SelectedAnchor
              }
            , Command.none
            )
        )
        model


{-| Convert a pointer position (in viewport css pixels) into a point relative to
the selected anchor's top left corner, in the anchor's coordinate space. When
zoomed in the conversation is magnified around the center of the anchor, so the
pointer position is mapped back through that same transform.
-}
anchorRelativePoint : Drawing.SelectedAnchorData -> Float -> Float -> ( SafeFloat, SafeFloat )
anchorRelativePoint selected x y =
    let
        anchorPosition : { x : Float, y : Float }
        anchorPosition =
            Point2d.unwrap selected.position

        ( offsetX, offsetY ) =
            Drawing.zoomPointOffset selected
    in
    ( (offsetX + (x - anchorPosition.x - offsetX) / selected.zoom) * selected.pointScale |> SafeFloat.fromFloat |> Result.withDefault SafeFloat.zero
    , (offsetY + (y - anchorPosition.y - offsetY) / selected.zoom) * selected.pointScale |> SafeFloat.fromFloat |> Result.withDefault SafeFloat.zero
    )


updateDrawing : Drawing.Msg -> LoadedFrontend -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
updateDrawing drawingMsg model =
    FrontendExtra.updateLoggedIn
        (\loggedIn ->
            case loggedIn.drawingMode of
                Drawing.SelectedAnchor selected ->
                    case drawingMsg of
                        Drawing.PointerDown x y ->
                            case selected.stroke of
                                Nothing ->
                                    FrontendExtra.handleLocalChange
                                        model.time
                                        (Local_Drawing
                                            selected.guildOrDmId
                                            selected.anchorType
                                            (Drawing.StartStroke
                                                (anchorRelativePoint selected x y)
                                            )
                                            |> Just
                                        )
                                        { loggedIn
                                            | drawingMode =
                                                Drawing.SelectedAnchor { selected | stroke = Just { unsent = [] } }
                                        }
                                        Command.none

                                Just _ ->
                                    ( loggedIn, Command.none )

                        Drawing.PointerMoved x y ->
                            case selected.stroke of
                                Just stroke ->
                                    let
                                        unsent : List ( SafeFloat, SafeFloat )
                                        unsent =
                                            anchorRelativePoint selected x y :: stroke.unsent

                                        setStroke : Maybe Drawing.ActiveStroke -> LoggedIn2
                                        setStroke newStroke =
                                            { loggedIn
                                                | drawingMode =
                                                    Drawing.SelectedAnchor { selected | stroke = newStroke }
                                            }
                                    in
                                    -- Points are sent in small batches to avoid sending a
                                    -- message to the backend for every pointermove event.
                                    if List.length unsent >= 4 then
                                        FrontendExtra.handleLocalChange
                                            model.time
                                            (case List.Nonempty.fromList (List.reverse unsent) of
                                                Just points ->
                                                    Local_Drawing
                                                        selected.guildOrDmId
                                                        selected.anchorType
                                                        (Drawing.ContinueStroke points)
                                                        |> Just

                                                Nothing ->
                                                    Nothing
                                            )
                                            (setStroke (Just { unsent = [] }))
                                            Command.none

                                    else
                                        ( setStroke (Just { unsent = unsent }), Command.none )

                                Nothing ->
                                    ( loggedIn, Command.none )

                        Drawing.PointerUp ->
                            case selected.stroke of
                                Just stroke ->
                                    FrontendExtra.handleLocalChange
                                        model.time
                                        (List.reverse stroke.unsent
                                            |> Drawing.EndStroke
                                            |> Local_Drawing selected.guildOrDmId selected.anchorType
                                            |> Just
                                        )
                                        { loggedIn
                                            | drawingMode =
                                                Drawing.SelectedAnchor { selected | stroke = Nothing }
                                        }
                                        Command.none

                                Nothing ->
                                    ( loggedIn, Command.none )

                        Drawing.PressedUndo ->
                            FrontendExtra.drawingUndo selected loggedIn model

                        Drawing.PressedRedo ->
                            FrontendExtra.drawingRedo selected loggedIn model

                        Drawing.PressedZoom ->
                            if selected.zoom == 1 then
                                ( { loggedIn
                                    | drawingMode =
                                        Drawing.SelectedAnchor
                                            { selected | zoom = Drawing.zoomLevel, zoomContainer = Nothing }
                                  }
                                  -- Measure the conversation container so the magnified view can be
                                  -- pinned on the right spot of the anchor.
                                , Dom.getElement Pages.Guild.conversationContainerId
                                    |> Task.attempt
                                        (\result ->
                                            (case result of
                                                Ok { element } ->
                                                    Just { x = element.x, y = element.y, width = element.width, height = element.height }

                                                Err _ ->
                                                    Nothing
                                            )
                                                |> Drawing.GotZoomContainer
                                                |> DrawingMsg
                                        )
                                )

                            else
                                ( { loggedIn
                                    | drawingMode =
                                        Drawing.SelectedAnchor { selected | zoom = 1, zoomContainer = Nothing }
                                  }
                                , Command.none
                                )

                        Drawing.GotZoomContainer maybeContainer ->
                            ( { loggedIn
                                | drawingMode = Drawing.SelectedAnchor { selected | zoomContainer = maybeContainer }
                              }
                            , Command.none
                            )

                        Drawing.PressedDone ->
                            ( { loggedIn | drawingMode = Drawing.NoSelectedAnchor }, Command.none )

                Drawing.NoSelectedAnchor ->
                    ( loggedIn, Command.none )
        )
        model


setScreenShareEnabled : Time.Posix -> Bool -> LoggedIn2 -> ( LoggedIn2, Command FrontendOnly ToBackend msg )
setScreenShareEnabled time screenShareEnabled loggedIn =
    let
        voiceChat : Call.Model
        voiceChat =
            loggedIn.voiceChat

        remoteCallData : Call.RemoteCallData
        remoteCallData =
            voiceChat.remoteCallData
    in
    if remoteCallData.screenShareEnabled == screenShareEnabled then
        ( loggedIn, Command.none )

    else
        FrontendExtra.handleLocalChange
            time
            (Call.Local_SetRemoteCallData { remoteCallData | screenShareEnabled = screenShareEnabled }
                |> Local_VoiceChatChange
                |> Just
            )
            { loggedIn
                | voiceChat =
                    { voiceChat | remoteCallData = { remoteCallData | screenShareEnabled = screenShareEnabled } }
            }
            Command.none


handlePressedPeerToPeerFile :
    AnyGuildOrDmId
    -> ThreadRouteWithMessage
    -> Id UserId
    -> PeerToPeerFile
    -> LoadedFrontend
    -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
handlePressedPeerToPeerFile anyGuildOrDmId threadRoute uploader peerToPeerFile model =
    case anyGuildOrDmId of
        GuildOrDmId guildOrDmId ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    let
                        localUser : User.LocalUser
                        localUser =
                            (Local.model loggedIn.localState).localUser

                        request : ( LoggedIn2, Command FrontendOnly ToBackend FrontendMsg_ )
                        request =
                            ( FrontendExtra.mapPeerToPeer
                                (\peerToPeer ->
                                    { peerToPeer
                                        | downloads =
                                            SeqDict.insert
                                                ( uploader, peerToPeerFile.peerToPeerId )
                                                PeerToPeer.Requested
                                                peerToPeer.downloads
                                    }
                                )
                                loggedIn
                            , PeerToPeerDownloadRequest guildOrDmId threadRoute uploader peerToPeerFile.peerToPeerId
                                |> Lamdera.sendToBackend
                            )
                    in
                    case
                        PeerToPeer.fileState
                            localUser.session.userId
                            uploader
                            peerToPeerFile.peerToPeerId
                            localUser.peerToPeer
                    of
                        FileStatus.PeerToPeerAvailable ->
                            request

                        FileStatus.PeerToPeerUploaderOffline ->
                            request

                        FileStatus.PeerToPeerRequested ->
                            ( loggedIn, Command.none )

                        FileStatus.PeerToPeerSharedFromHere ->
                            ( loggedIn, Command.none )

                        FileStatus.PeerToPeerNotSharedFromHere ->
                            ( loggedIn
                            , Effect.File.Select.file
                                []
                                (SelectedPeerToPeerFileToShareAgain guildOrDmId peerToPeerFile)
                            )

                        FileStatus.PeerToPeerPickedDifferentFile ->
                            ( loggedIn
                            , Effect.File.Select.file
                                []
                                (SelectedPeerToPeerFileToShareAgain guildOrDmId peerToPeerFile)
                            )
                )
                model

        DiscordGuildOrDmId _ ->
            ( model, Command.none )

        SlackGuildOrDmId _ ->
            ( model, Command.none )


copyText : String -> LoadedFrontend -> ( LoadedFrontend, Command FrontendOnly toMsg msg )
copyText text model =
    ( { model | lastCopied = Just { copiedAt = model.time, copied = CopiedText text } }
    , Ports.copyToClipboard text
    )


checkCallDisplayModeChange : LoadedFrontend -> LoadedFrontend -> Command FrontendOnly toMsg msg
checkCallDisplayModeChange modelOld modelNew =
    case ( modelOld.loginStatus, modelNew.loginStatus ) of
        ( LoggedIn loggedInOld, LoggedIn loggedInNew ) ->
            let
                localOld =
                    Local.model loggedInOld.localState

                localNew =
                    Local.model loggedInNew.localState
            in
            Call.displayModeChangeCmd
                (Call.displayMode (MyUi.isMobile modelOld) localOld.localUser.session.userId modelOld.route localOld.calls)
                (Call.displayMode (MyUi.isMobile modelNew) localNew.localUser.session.userId modelNew.route localNew.calls)
                loggedInNew.voiceChat

        ( NotLoggedIn _, LoggedIn loggedInNew ) ->
            let
                localNew =
                    Local.model loggedInNew.localState
            in
            Call.displayModeChangeCmd
                Call.NoVideo
                (Call.displayMode (MyUi.isMobile modelNew) localNew.localUser.session.userId modelNew.route localNew.calls)
                loggedInNew.voiceChat

        ( LoggedIn loggedInOld, NotLoggedIn _ ) ->
            let
                localOld =
                    Local.model loggedInOld.localState
            in
            Call.displayModeChangeCmd
                (Call.displayMode (MyUi.isMobile modelOld) localOld.localUser.session.userId modelOld.route localOld.calls)
                Call.NoVideo
                loggedInOld.voiceChat

        _ ->
            Command.none


checkCallRecordingChange : LoadedFrontend -> LoadedFrontend -> Command FrontendOnly toMsg msg
checkCallRecordingChange modelOld modelNew =
    case ( modelOld.loginStatus, modelNew.loginStatus ) of
        ( LoggedIn loggedInOld, LoggedIn loggedInNew ) ->
            let
                localOld =
                    Local.model loggedInOld.localState

                localNew =
                    Local.model loggedInNew.localState
            in
            Call.recordingChangeCmd
                (PersonName.toString localNew.localUser.user.name)
                (Call.recordingId localOld.localUser.session.userId localOld.calls)
                (Call.recordingId localNew.localUser.session.userId localNew.calls)

        ( NotLoggedIn _, LoggedIn loggedInNew ) ->
            let
                localNew =
                    Local.model loggedInNew.localState
            in
            Call.recordingChangeCmd
                (PersonName.toString localNew.localUser.user.name)
                Nothing
                (Call.recordingId localNew.localUser.session.userId localNew.calls)

        ( LoggedIn loggedInOld, NotLoggedIn _ ) ->
            let
                localOld =
                    Local.model loggedInOld.localState
            in
            Call.recordingChangeCmd
                (PersonName.toString localOld.localUser.user.name)
                (Call.recordingId localOld.localUser.session.userId localOld.calls)
                Nothing

        ( NotLoggedIn _, NotLoggedIn _ ) ->
            Command.none


{-| The preview's video nodes are new and blank each time it's shown, so the images are sent again.
-}
checkCallPreviewShown : LoadedFrontend -> LoadedFrontend -> Command FrontendOnly toMsg msg
checkCallPreviewShown modelOld modelNew =
    if not (callPreviewShown modelOld) && callPreviewShown modelNew then
        Pages.Home.callPreviewImages

    else
        Command.none


callPreviewShown : LoadedFrontend -> Bool
callPreviewShown model =
    case ( model.route, model.loginStatus ) of
        ( HomePageRoute _, NotLoggedIn { loginForm } ) ->
            loginForm == Nothing

        _ ->
            False


removePartialStickers : Maybe TextInputFocus -> HtmlId -> String -> Command FrontendOnly toMsg msg
removePartialStickers textInputFocus htmlId text =
    case
        List.filterMap
            (\( range, maybeStickerId ) ->
                case maybeStickerId of
                    Just _ ->
                        Nothing

                    Nothing ->
                        Just range
            )
            (RichText.stringToStickersAndCustomEmojis text)
    of
        [] ->
            Command.none

        list ->
            let
                text2 : String
                text2 =
                    List.foldl (\range text3 -> String.Extra.replaceSlice "" range.start range.end text3) text list
            in
            Ports.execCommand
                { htmlId = htmlId
                , commands =
                    [ Ports.Undo, Ports.InsertText text2 { start = 0, end = 999999 } ]
                        ++ (case textInputFocus of
                                Just textInputFocus2 ->
                                    if textInputFocus2.htmlId == htmlId then
                                        let
                                            selection2 =
                                                List.foldl
                                                    (\range selection ->
                                                        if range.end < selection.start then
                                                            -- Not entirely sure why the -1 is needed.
                                                            -- Maybe it's due to the current selection being out of date then the text changes by one character (since the user has pressed backspace)
                                                            { start = selection.start - Range.rangeSize range - 1
                                                            , end = selection.end - Range.rangeSize range - 1
                                                            }

                                                        else if range.start < selection.start then
                                                            { start = selection.start - (range.start - selection.start) - 1
                                                            , end = selection.end - (range.start - selection.start) - 1
                                                            }

                                                        else
                                                            selection
                                                    )
                                                    textInputFocus2.selection
                                                    list
                                        in
                                        [ Ports.SelectRange selection2 textInputFocus2.direction ]

                                    else
                                        []

                                Nothing ->
                                    []
                           )
                }


loadOlderMessages : AnyGuildOrDmId -> ThreadRoute -> LocalState -> Maybe LocalChange
loadOlderMessages guildOrDmId threadRoute local =
    let
        messagesLeft : VisibleMessages messageId -> LocalChange -> Maybe LocalChange
        messagesLeft visibleMessages localChange =
            if Id.toInt visibleMessages.oldest > 0 then
                Just localChange

            else
                Nothing
    in
    case FrontendExtra.conversationWindow guildOrDmId threadRoute local of
        Just (FrontendExtra.ChannelWindow guildOrDmId2 visibleMessages _) ->
            Local_LoadChannelMessages guildOrDmId2 (PageBefore visibleMessages.oldest) EmptyPlaceholder
                |> messagesLeft visibleMessages

        Just (FrontendExtra.ThreadWindow guildOrDmId2 threadId visibleMessages _) ->
            Local_LoadThreadMessages guildOrDmId2 threadId (PageBefore visibleMessages.oldest) EmptyPlaceholder
                |> messagesLeft visibleMessages

        Just (FrontendExtra.DiscordChannelWindow guildOrDmId2 visibleMessages _) ->
            Local_Discord_LoadChannelMessages guildOrDmId2 (PageBefore visibleMessages.oldest) EmptyPlaceholder
                |> messagesLeft visibleMessages

        Just (FrontendExtra.DiscordThreadWindow guildOrDmId2 threadId visibleMessages _) ->
            Local_Discord_LoadThreadMessages guildOrDmId2 threadId (PageBefore visibleMessages.oldest) EmptyPlaceholder
                |> messagesLeft visibleMessages

        Just (FrontendExtra.SlackChannelWindow guildOrDmId2 visibleMessages _) ->
            Local_Slack_LoadChannelMessages guildOrDmId2 (PageBefore visibleMessages.oldest) EmptyPlaceholder
                |> messagesLeft visibleMessages

        Just (FrontendExtra.SlackThreadWindow guildOrDmId2 threadId visibleMessages _) ->
            Local_Slack_LoadThreadMessages guildOrDmId2 threadId (PageBefore visibleMessages.oldest) EmptyPlaceholder
                |> messagesLeft visibleMessages

        Nothing ->
            Nothing


{-| Loads the page after the newest visible message, when older messages are being looked at.
-}
loadNewerMessages : AnyGuildOrDmId -> ThreadRoute -> LocalState -> Maybe LocalChange
loadNewerMessages guildOrDmId threadRoute local =
    let
        messagesLeft : VisibleMessages messageId -> Int -> LocalChange -> Maybe LocalChange
        messagesLeft visibleMessages messageCount localChange =
            if VisibleMessages.reachesEnd messageCount visibleMessages || visibleMessages.loadingMessages then
                Nothing

            else
                Just localChange

        firstNewMessage : VisibleMessages messageId -> PageRequest messageId
        firstNewMessage visibleMessages =
            Id.toInt visibleMessages.oldest + visibleMessages.count |> Id.fromInt |> PageFrom
    in
    case FrontendExtra.conversationWindow guildOrDmId threadRoute local of
        Just (FrontendExtra.ChannelWindow guildOrDmId2 visibleMessages messageCount) ->
            Local_LoadChannelMessages guildOrDmId2 (firstNewMessage visibleMessages) EmptyPlaceholder
                |> messagesLeft visibleMessages messageCount

        Just (FrontendExtra.ThreadWindow guildOrDmId2 threadId visibleMessages messageCount) ->
            Local_LoadThreadMessages guildOrDmId2 threadId (firstNewMessage visibleMessages) EmptyPlaceholder
                |> messagesLeft visibleMessages messageCount

        Just (FrontendExtra.DiscordChannelWindow guildOrDmId2 visibleMessages messageCount) ->
            Local_Discord_LoadChannelMessages guildOrDmId2 (firstNewMessage visibleMessages) EmptyPlaceholder
                |> messagesLeft visibleMessages messageCount

        Just (FrontendExtra.DiscordThreadWindow guildOrDmId2 threadId visibleMessages messageCount) ->
            Local_Discord_LoadThreadMessages guildOrDmId2 threadId (firstNewMessage visibleMessages) EmptyPlaceholder
                |> messagesLeft visibleMessages messageCount

        Just (FrontendExtra.SlackChannelWindow guildOrDmId2 visibleMessages messageCount) ->
            Local_Slack_LoadChannelMessages guildOrDmId2 (firstNewMessage visibleMessages) EmptyPlaceholder
                |> messagesLeft visibleMessages messageCount

        Just (FrontendExtra.SlackThreadWindow guildOrDmId2 threadId visibleMessages messageCount) ->
            Local_Slack_LoadThreadMessages guildOrDmId2 threadId (firstNewMessage visibleMessages) EmptyPlaceholder
                |> messagesLeft visibleMessages messageCount

        Nothing ->
            Nothing


pageUpOrDownScroll : Bool -> LoadedFrontend -> ( LoadedFrontend, Command FrontendOnly toMsg FrontendMsg_ )
pageUpOrDownScroll isUp model =
    ( model
    , Command.batch
        [ Scroll.smoothScrollBy
            Pages.Guild.conversationContainerId
            ((if isUp then
                -0.9

              else
                0.9
             )
                * (toFloat (Coord.yRaw model.windowSize) - MyUi.channelHeaderHeight)
            )
        , Dom.getViewportOf Pages.Guild.conversationContainerId
            |> Task.attempt PageUpGotViewport
        ]
    )


messageHasReaction : EmojiOrCustomEmoji -> AnyGuildOrDmId -> ThreadRouteWithMessage -> LocalState -> Bool
messageHasReaction emoji guildOrDmId threadRoute local =
    case guildOrDmId of
        GuildOrDmId guildOrDmId3 ->
            case LocalState.messageReactions guildOrDmId3 threadRoute local |> SeqDict.get emoji of
                Just reactions ->
                    NonemptySet.member local.localUser.session.userId reactions

                Nothing ->
                    False

        DiscordGuildOrDmId (DiscordGuildOrDmId_Guild { currentUserId, guildId, channelId }) ->
            case LocalState.getDiscordGuildAndChannel guildId channelId local of
                Just ( _, channel ) ->
                    case
                        LocalState.messageReactionsHelper channel threadRoute
                            |> SeqDict.get emoji
                    of
                        Just reactions ->
                            NonemptySet.member currentUserId reactions

                        Nothing ->
                            False

                Nothing ->
                    False

        DiscordGuildOrDmId (DiscordGuildOrDmId_Dm data) ->
            case SeqDict.get data.channelId local.discordDmChannels of
                Just channel ->
                    case threadRoute of
                        NoThreadWithMessage messageId ->
                            case
                                LocalState.messageReactionsNoThread messageId channel
                                    |> SeqDict.get emoji
                            of
                                Just reactions ->
                                    NonemptySet.member data.currentUserId reactions

                                Nothing ->
                                    False

                        ViewThreadWithMessage _ _ ->
                            False

                Nothing ->
                    False

        SlackGuildOrDmId (SlackGuildOrDmId_Workspace { currentUserId, teamId, channelId }) ->
            case SeqDict.get teamId local.slackWorkspaces |> Maybe.andThen (\workspace -> SeqDict.get channelId workspace.channels) of
                Just channel ->
                    case LocalState.messageReactionsHelper channel threadRoute |> SeqDict.get emoji of
                        Just reactions ->
                            NonemptySet.member currentUserId reactions

                        Nothing ->
                            False

                Nothing ->
                    False

        SlackGuildOrDmId (SlackGuildOrDmId_Dm { currentUserId, channelId }) ->
            case SeqDict.get channelId local.slackDmChannels of
                Just channel ->
                    case LocalState.messageReactionsHelper channel threadRoute |> SeqDict.get emoji of
                        Just reactions ->
                            NonemptySet.member currentUserId reactions

                        Nothing ->
                            False

                Nothing ->
                    False


scrollEmojiIntoView : Int -> Command FrontendOnly ToBackend FrontendMsg_
scrollEmojiIntoView index =
    Task.map3
        (\button container viewport -> ( button, container, viewport ))
        (Dom.getElement (Emoji.emojiButtonId index))
        (Dom.getElement Emoji.scrollContainerId)
        (Dom.getViewportOf Emoji.scrollContainerId)
        |> Task.andThen
            (\( button, container, { viewport } ) ->
                let
                    buttonTop : Float
                    buttonTop =
                        button.element.y - container.element.y + viewport.y

                    buttonBottom : Float
                    buttonBottom =
                        buttonTop + button.element.height
                in
                if buttonTop < viewport.y then
                    Dom.setViewportOf Emoji.scrollContainerId viewport.x buttonTop

                else if buttonBottom > viewport.y + viewport.height then
                    Dom.setViewportOf Emoji.scrollContainerId viewport.x (buttonBottom - viewport.height)

                else
                    Task.succeed ()
            )
        |> Task.attempt (\_ -> FrontendNoOp)


toggleReactionEmoji :
    EmojiOrCustomEmoji
    -> AnyGuildOrDmId
    -> ThreadRouteWithMessage
    -> LoadedFrontend
    -> LoggedIn2
    -> ( LoggedIn2, Command FrontendOnly ToBackend FrontendMsg_ )
toggleReactionEmoji emoji guildOrDmId threadRoute model loggedIn =
    let
        local : LocalState
        local =
            Local.model loggedIn.localState

        hasReaction =
            messageHasReaction emoji guildOrDmId threadRoute local
    in
    FrontendExtra.handleLocalChange
        model.time
        ((if hasReaction then
            Local_RemoveReactionEmoji

          else
            Local_AddReactionEmoji
         )
            guildOrDmId
            threadRoute
            emoji
            |> Just
        )
        loggedIn
        (if hasReaction then
            Command.none

         else
            Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn.channelScrollPosition
        )


pressedOpenEmojiSelector : HtmlId -> (Maybe Range -> EmojiSelector) -> LoadedFrontend -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
pressedOpenEmojiSelector textInputId emojiSelector model =
    FrontendExtra.updateLoggedIn
        (\loggedIn ->
            let
                emojiSelectorModel =
                    loggedIn.emojiSelector
            in
            ( { loggedIn
                | showEmojiSelector =
                    case loggedIn.showEmojiSelector of
                        EmojiSelectorHidden ->
                            case loggedIn.previousTextInputFocus of
                                Just textInputFocus ->
                                    if textInputFocus.htmlId == textInputId then
                                        emojiSelector (Just textInputFocus.selection)

                                    else
                                        emojiSelector Nothing

                                Nothing ->
                                    emojiSelector Nothing

                        _ ->
                            EmojiSelectorHidden
                , emojiSelector = { emojiSelectorModel | searchText = "", category = Emoji.selectorInit.category }
              }
            , if MyUi.isMobile model then
                Command.none

              else
                Dom.focus Emoji.searchInputId |> Task.attempt (\_ -> SetFocus)
            )
        )
        model


insertEmojiOrSticker :
    HtmlId
    -> Maybe Range
    -> EmojiOrSticker
    -> LoadedFrontend
    -> LoggedIn2
    -> ( LoggedIn2, Command FrontendOnly toMsg msg )
insertEmojiOrSticker inputId maybeSelection emojiOrSticker model loggedIn =
    let
        text : String
        text =
            case emojiOrSticker of
                EmojiOrSticker_UnicodeEmoji emoji ->
                    case model.emojiData of
                        Just emojiData ->
                            Emoji.emojiWithSkinTone
                                (Local.model loggedIn.localState).localUser.user.emojiConfig.skinTone
                                emoji
                                emojiData
                                ++ " "

                        Nothing ->
                            ""

                EmojiOrSticker_Sticker stickerId ->
                    Sticker.idToString stickerId

                EmojiOrSticker_CustomEmoji customEmojiId ->
                    CustomEmoji.idToString customEmojiId
    in
    ( { loggedIn | showEmojiSelector = EmojiSelectorHidden }
    , case maybeSelection of
        Just range ->
            Ports.execCommand { htmlId = inputId, commands = [ Ports.InsertText text range ] }

        Nothing ->
            Ports.execCommand
                { htmlId = inputId
                , commands = [ Ports.InsertText text { start = 99999, end = 99999 } ]
                }
    )


selectionChanged :
    Maybe HtmlId
    -> Maybe ( Range, SelectionDirection )
    -> LoadedFrontend
    -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
selectionChanged maybeHtmlId maybeRange model =
    case ( maybeHtmlId, maybeRange ) of
        ( Just htmlId, Just ( range, direction ) ) ->
            case model.loginStatus of
                LoggedIn loggedIn ->
                    let
                        local =
                            Local.model loggedIn.localState

                        showDropdown : Bool
                        showDropdown =
                            ((htmlId == Pages.Guild.channelTextInputId) || (htmlId == MessageMenu.editMessageTextInputId))
                                && (case Route.toGuildOrDmId local.localUser.session.userId model.route of
                                        Just ( guildOrDmId, threadRoute ) ->
                                            case FrontendExtra.pingUserNameSoFar htmlId range guildOrDmId threadRoute loggedIn of
                                                Just (NameSoFar nameSoFar) ->
                                                    case guildOrDmId of
                                                        GuildOrDmId guildOrDmId2 ->
                                                            MessageDropdown.userDropdownList
                                                                (MyUi.isMobile model)
                                                                nameSoFar
                                                                guildOrDmId2
                                                                local
                                                                |> List.isEmpty
                                                                |> not

                                                        DiscordGuildOrDmId guildOrDmId2 ->
                                                            MessageDropdown.discordUserDropdownList
                                                                (MyUi.isMobile model)
                                                                nameSoFar
                                                                guildOrDmId2
                                                                local
                                                                |> List.isEmpty
                                                                |> not

                                                        SlackGuildOrDmId guildOrDmId2 ->
                                                            MessageDropdown.slackUserDropdownList
                                                                (MyUi.isMobile model)
                                                                nameSoFar
                                                                guildOrDmId2
                                                                local
                                                                |> List.isEmpty
                                                                |> not

                                                Just (EmojiSoFar emojiSoFar) ->
                                                    case model.emojiData of
                                                        Just emojiData2 ->
                                                            let
                                                                ( availableCustomEmojis, availableStickers ) =
                                                                    MessageMenu.availableCustomEmojisAndStickers
                                                                        guildOrDmId
                                                                        local
                                                            in
                                                            MessageDropdown.emojiDropdownList
                                                                (MyUi.isMobile model)
                                                                emojiSoFar
                                                                availableCustomEmojis
                                                                availableStickers
                                                                local.localUser
                                                                emojiData2
                                                                |> List.isEmpty
                                                                |> not

                                                        Nothing ->
                                                            False

                                                Just (ChannelSoFar channelSoFar) ->
                                                    MessageDropdown.channelDropdownList
                                                        (MyUi.isMobile model)
                                                        channelSoFar
                                                        guildOrDmId
                                                        local
                                                        |> List.isEmpty
                                                        |> not

                                                Just (TimestampSoFar _ _) ->
                                                    True

                                                Nothing ->
                                                    False

                                        Nothing ->
                                            False
                                   )
                    in
                    ( { model
                        | loginStatus =
                            { loggedIn
                                | textInputFocus =
                                    case loggedIn.textInputFocus of
                                        Just textInputFocus ->
                                            if htmlId == textInputFocus.htmlId then
                                                { textInputFocus
                                                    | selection = range
                                                    , dropdown =
                                                        if showDropdown then
                                                            textInputFocus.dropdown

                                                        else
                                                            Nothing
                                                }
                                                    |> Just

                                            else
                                                Just
                                                    { htmlId = htmlId
                                                    , selection = range
                                                    , direction = direction
                                                    , dropdown = Nothing
                                                    }

                                        Nothing ->
                                            Just
                                                { htmlId = htmlId
                                                , selection = range
                                                , direction = direction
                                                , dropdown = Nothing
                                                }
                                , previousTextInputFocus = loggedIn.textInputFocus
                                , drawingMode = Drawing.NoSelectedAnchor
                            }
                                |> LoggedIn
                      }
                    , Command.batch
                        [ if showDropdown then
                            Dom.getElement htmlId
                                |> Task.map
                                    (\{ element } ->
                                        { dropdownIndex = 0
                                        , inputElement =
                                            { element | y = element.y - toFloat model.startupData.safeAreaInsetTop }
                                        }
                                    )
                                |> Task.attempt (GotPingUserPosition htmlId)

                          else
                            Command.none
                        , case Route.toGuildOrDmId local.localUser.session.userId model.route of
                            Just guildOrDmId ->
                                if htmlId == Pages.Guild.channelTextInputId then
                                    case SeqDict.get guildOrDmId loggedIn.drafts of
                                        Just draft ->
                                            case
                                                adjustSelection
                                                    (Maybe.map .selection loggedIn.textInputFocus)
                                                    range
                                                    (String.Nonempty.toString draft)
                                            of
                                                Just range2 ->
                                                    Ports.execCommand { htmlId = htmlId, commands = [ Ports.SelectRange range2 direction ] }

                                                Nothing ->
                                                    Command.none

                                        Nothing ->
                                            Command.none

                                else if htmlId == MessageMenu.editMessageTextInputId then
                                    case SeqDict.get guildOrDmId loggedIn.editMessage of
                                        Just edit ->
                                            case adjustSelection (Maybe.map .selection loggedIn.textInputFocus) range edit.text of
                                                Just range2 ->
                                                    Ports.execCommand { htmlId = htmlId, commands = [ Ports.SelectRange range2 direction ] }

                                                Nothing ->
                                                    Command.none

                                        Nothing ->
                                            Command.none

                                else
                                    Command.none

                            Nothing ->
                                Command.none
                        ]
                    )

                NotLoggedIn notLoggedIn ->
                    ( { model
                        | loginStatus =
                            NotLoggedIn { notLoggedIn | textInputFocus = Just { htmlId = htmlId, selection = range, direction = direction } }
                      }
                    , Command.none
                    )

        _ ->
            ( model, Command.none )


adjustSelection : Maybe Range -> Range -> String -> Maybe Range
adjustSelection selectionOld selection text =
    let
        selectionOld2 : Range
        selectionOld2 =
            Maybe.withDefault { start = 0, end = 0 } selectionOld
    in
    List.Extra.findMap
        (\( stickerRange, maybeStickerId ) ->
            case maybeStickerId of
                Just _ ->
                    if selection.start == selection.end then
                        if Range.inside selection.start stickerRange then
                            if selection.start < selectionOld2.start then
                                Just { start = stickerRange.start, end = stickerRange.start }

                            else
                                Just { start = stickerRange.end, end = stickerRange.end }

                        else
                            Nothing

                    else if Range.inside selection.start stickerRange then
                        Just { start = stickerRange.start, end = selection.end }
                        {- The commented out code fixes an issue where you can't reduce the text selection using shift+arrows.
                           Unfortunately this fix makes it so selecting text via mouse or touch becomes unstable.
                           Since reducing text selection with shift+arrows is a narrow use case, that's the bug we're leaving in.
                           Both can be handled by tracking if the user is currently using the keyboard vs mouse/touch but that's a low priority feature.
                        -}
                        --if selection.start < selectionOld2.start then
                        --    Just { start = stickerRange.start, end = selection.end }
                        --
                        --else
                        --    Just { start = stickerRange.end, end = selection.end }

                    else if Range.inside selection.end stickerRange then
                        Just { start = selection.start, end = stickerRange.end }
                        --if selection.end < selectionOld2.end then
                        --    Just { start = selection.start, end = stickerRange.start }
                        --
                        --else
                        --    Just { start = selection.start, end = stickerRange.end }

                    else
                        Nothing

                Nothing ->
                    Nothing
        )
        (RichText.stringToStickersAndCustomEmojis text)


textInputFocusChanged : Maybe HtmlId -> Maybe ( Range, SelectionDirection ) -> LoadedFrontend -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
textInputFocusChanged maybeHtmlId maybeSelection model =
    case model.loginStatus of
        LoggedIn loggedIn ->
            ( { model
                | loginStatus =
                    LoggedIn
                        { loggedIn
                            | textInputFocus =
                                case maybeHtmlId of
                                    Just htmlId ->
                                        case maybeSelection of
                                            Just ( range, direction ) ->
                                                { htmlId = htmlId, selection = range, direction = direction, dropdown = Nothing }
                                                    |> Just

                                            Nothing ->
                                                Nothing

                                    Nothing ->
                                        Nothing
                            , previousTextInputFocus = loggedIn.textInputFocus
                        }
              }
            , Command.batch
                [ case maybeHtmlId of
                    Just htmlId ->
                        Command.batch
                            [ if UserAgent.isDesktop model.startupData.userAgent.device || Maybe.map .htmlId loggedIn.textInputFocus == Just htmlId then
                                Command.none

                              else
                                Ports.fixCursorPosition htmlId
                            , if htmlId == UserOptions.discordBookmarkletId then
                                Ports.textInputSelectAll htmlId

                              else
                                Command.none
                            ]

                    Nothing ->
                        Command.none
                , Scroll.toBottomOfChannelIfAtBottom
                    Pages.Guild.conversationContainerId
                    SetScrollToBottom
                    loggedIn.channelScrollPosition
                ]
            )

        NotLoggedIn notLoggedIn ->
            ( { model
                | loginStatus =
                    NotLoggedIn
                        { notLoggedIn
                            | textInputFocus =
                                case maybeHtmlId of
                                    Just htmlId ->
                                        case maybeSelection of
                                            Just ( range, direction ) ->
                                                { htmlId = htmlId, selection = range, direction = direction }
                                                    |> Just

                                            Nothing ->
                                                Nothing

                                    Nothing ->
                                        Nothing
                        }
              }
            , Command.none
            )


setShowMembers : ShowChannelSettings -> LoadedFrontend -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
setShowMembers showMembers model =
    case model.route of
        GuildRoute guildId (ChannelRoute channelId threadRoute tab) channelsVisible overlay ->
            case threadRoute of
                NoThreadWithFriends a _ ->
                    FrontendExtra.routePush
                        model
                        (GuildRoute
                            guildId
                            (ChannelRoute channelId (NoThreadWithFriends a showMembers) tab)
                            channelsVisible
                            overlay
                        )

                ViewThreadWithFriends threadId a _ ->
                    FrontendExtra.routePush
                        model
                        (GuildRoute
                            guildId
                            (ChannelRoute channelId (ViewThreadWithFriends threadId a showMembers) tab)
                            channelsVisible
                            overlay
                        )

        GuildRoute _ _ _ _ ->
            ( model, Command.none )

        DmRoute dmRoute ->
            case dmRoute.threadRoute of
                NoThreadWithFriends a _ ->
                    FrontendExtra.routePush model (DmRoute { dmRoute | threadRoute = NoThreadWithFriends a showMembers })

                ViewThreadWithFriends threadId a _ ->
                    FrontendExtra.routePush
                        model
                        (DmRoute { dmRoute | threadRoute = ViewThreadWithFriends threadId a showMembers })

        DiscordGuildRoute guildRoute ->
            case guildRoute.channelRoute of
                DiscordChannel_ChannelRoute channelId threadRoute tab ->
                    (case threadRoute of
                        NoThreadWithFriends a _ ->
                            { guildRoute
                                | channelRoute =
                                    DiscordChannel_ChannelRoute channelId (NoThreadWithFriends a showMembers) tab
                            }

                        ViewThreadWithFriends threadId a _ ->
                            { guildRoute
                                | channelRoute =
                                    DiscordChannel_ChannelRoute channelId (ViewThreadWithFriends threadId a showMembers) tab
                            }
                    )
                        |> DiscordGuildRoute
                        |> FrontendExtra.routePush model

                _ ->
                    ( model, Command.none )

        DiscordDmRoute dmRoute ->
            FrontendExtra.routePush model (DiscordDmRoute { dmRoute | showMembersTab = showMembers })

        HomePageRoute _ ->
            ( model, Command.none )

        AdminRoute _ ->
            ( model, Command.none )

        NewGuildRoute ->
            ( model, Command.none )

        AiChatRoute ->
            ( model, Command.none )

        TextEditorRoute ->
            ( model, Command.none )

        PrivacyRoute ->
            ( model, Command.none )

        LinkDiscord _ ->
            ( model, Command.none )

        PublicGoMatchRoute _ ->
            ( model, Command.none )

        SlackWorkspaceRoute _ ->
            FrontendExtra.routePush model (Route.setShowMembers showMembers model.route)

        SlackDmRoute dmRoute ->
            FrontendExtra.routePush model (SlackDmRoute { dmRoute | showMembersTab = showMembers })


viewImageInfo :
    ( AnyGuildOrDmId, ThreadRoute )
    -> Id FileId
    -> LoadedFrontend
    -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
viewImageInfo guildOrDmId fileId model =
    FrontendExtra.updateLoggedIn
        (\loggedIn ->
            ( { loggedIn
                | showFileToUploadInfo =
                    case SeqDict.get guildOrDmId loggedIn.filesToUpload of
                        Just nonemptyDict ->
                            case NonemptyDict.get fileId nonemptyDict of
                                Just (FileStatus.FileUploaded fileData) ->
                                    case fileData.metadata of
                                        Just metadata ->
                                            { fileName = fileData.fileName
                                            , fileSize = fileData.fileSize
                                            , metadata = metadata
                                            , contentType = fileData.contentType
                                            , fileHash = fileData.fileHash
                                            , isEncrypted = fileData.isEncrypted
                                            }
                                                |> Just

                                        Nothing ->
                                            Nothing

                                _ ->
                                    Nothing

                        Nothing ->
                            Nothing
              }
            , Command.none
            )
        )
        model


messageBefore : Id messageId -> Id messageId
messageBefore messageId =
    Id.toInt messageId - 1 |> Id.fromInt


handleEditable :
    Editable.Msg value
    -> (UserOptionsModel -> Editable.Model -> UserOptionsModel)
    -> (value -> LoggedIn2 -> ( LoggedIn2, Command FrontendOnly ToBackend FrontendMsg_ ))
    -> LoadedFrontend
    -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
handleEditable editableMsg setter acceptEdit model =
    FrontendExtra.updateLoggedIn
        (\loggedIn ->
            case loggedIn.userOptions of
                Just userOptions ->
                    case editableMsg of
                        Editable.Edit editable ->
                            ( { loggedIn | userOptions = setter userOptions editable |> Just }
                            , Command.none
                            )

                        Editable.PressedAcceptEdit value ->
                            acceptEdit value { loggedIn | userOptions = setter userOptions Editable.init |> Just }

                Nothing ->
                    ( loggedIn, Command.none )
        )
        model


{-| Which thread the message being written is going into, along with whatever it is replying to.
-}
sendMessageThreadRoute : ( AnyGuildOrDmId, ThreadRoute ) -> ThreadRoute -> LoggedIn2 -> Message.ThreadRouteWithRepliedTo
sendMessageThreadRoute guildOrDmIdWithThread threadRoute loggedIn =
    case threadRoute of
        ViewThread threadId ->
            Message.ViewThreadWithRepliedTo
                threadId
                (repliedToMessage guildOrDmIdWithThread loggedIn |> Maybe.map Id.changeType)

        NoThread ->
            SeqDict.get guildOrDmIdWithThread loggedIn.replyTo
                |> Maybe.withDefault Message.NoReply
                |> Message.NoThreadWithRepliedTo


{-| The message being replied to, for the places that can only reply to another message.
-}
repliedToMessage : ( AnyGuildOrDmId, ThreadRoute ) -> LoggedIn2 -> Maybe (Id ChannelMessageId)
repliedToMessage guildOrDmIdWithThread loggedIn =
    SeqDict.get guildOrDmIdWithThread loggedIn.replyTo |> Maybe.andThen Message.replyToMaybe


pressedReply : AnyGuildOrDmId -> ThreadRouteWithMessage -> LoggedIn2 -> LoadedFrontend -> ( LoggedIn2, Command FrontendOnly ToBackend FrontendMsg_ )
pressedReply guildOrDmId threadRoute loggedIn model =
    ( MessageMenu.close
        model
        { loggedIn
            | replyTo =
                SeqDict.insert
                    ( guildOrDmId, Id.threadRouteWithoutMessage threadRoute )
                    (Message.RepliedToMessage (Id.threadRouteToMessageId threadRoute))
                    loggedIn.replyTo
        }
    , Command.batch
        [ FrontendExtra.setFocus model Pages.Guild.channelTextInputId
        , Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn.channelScrollPosition
        ]
    )


pressedEditMessage : AnyGuildOrDmId -> ThreadRouteWithMessage -> LoadedFrontend -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
pressedEditMessage guildOrDmId threadRoute model =
    FrontendExtra.updateLoggedIn
        (\loggedIn ->
            let
                local : LocalState
                local =
                    Local.model loggedIn.localState

                maybeContentAndFiles : Maybe ( String, SeqDict (Id FileId) Attachment )
                maybeContentAndFiles =
                    case guildOrDmId of
                        GuildOrDmId guildOrDmId2 ->
                            case LocalState.guildOrDmIdToMessage guildOrDmId2 threadRoute local of
                                Just ( message, _ ) ->
                                    ( RichText.toString
                                        local.localUser.timezone
                                        False
                                        (User.allUsers local.localUser)
                                        (LocalState.channelMentions guildOrDmId2 local)
                                        message.content.content
                                    , message.content.attachedFiles
                                    )
                                        |> Just

                                Nothing ->
                                    Nothing

                        DiscordGuildOrDmId guildOrDmId2 ->
                            case LocalState.discordGuildOrDmIdToMessage guildOrDmId2 threadRoute local of
                                Just ( message, _ ) ->
                                    ( RichText.toString
                                        local.localUser.timezone
                                        False
                                        (LinkedAndOtherDiscordUsers.allDiscordUsers local.localUser.discordUsers)
                                        (LocalState.discordChannelMentions guildOrDmId2 local)
                                        message.content.content
                                    , message.content.attachedFiles
                                    )
                                        |> Just

                                Nothing ->
                                    Nothing

                        SlackGuildOrDmId guildOrDmId2 ->
                            case LocalState.slackGuildOrDmIdToMessage guildOrDmId2 threadRoute local of
                                Just message ->
                                    ( RichText.toString
                                        local.localUser.timezone
                                        False
                                        local.localUser.slackUsers
                                        (LocalState.slackChannelMentions guildOrDmId2 local)
                                        message.content.content
                                    , message.content.attachedFiles
                                    )
                                        |> Just

                                Nothing ->
                                    Nothing
            in
            ( case maybeContentAndFiles of
                Just ( content, attachedFiles ) ->
                    let
                        loggedIn2 =
                            { loggedIn
                                | editMessage =
                                    SeqDict.insert
                                        ( guildOrDmId, Id.threadRouteWithoutMessage threadRoute )
                                        { messageIndex = Id.threadRouteToMessageId threadRoute
                                        , text = content
                                        , attachedFiles = SeqDict.map (\_ a -> FileStatus.attachmentToFileStatus a) attachedFiles
                                        }
                                        loggedIn.editMessage
                            }
                    in
                    { loggedIn2
                        | messageHover =
                            if MyUi.isMobile model then
                                case loggedIn2.messageHover of
                                    NoMessageHover ->
                                        loggedIn2.messageHover

                                    MessageHover _ _ ->
                                        loggedIn2.messageHover

                                    ReactionPopup _ _ _ ->
                                        loggedIn2.messageHover

                                    MessageMenu extraOptions ->
                                        { extraOptions
                                            | mobileMode =
                                                { offset = Types.messageMenuMobileOffset extraOptions.mobileMode
                                                , targetOffset = MessageMenu.mobileMenuMaxHeight extraOptions local model
                                                }
                                                    |> MessageMenuOpening
                                        }
                                            |> MessageMenu

                            else
                                NoMessageHover
                    }

                Nothing ->
                    loggedIn
            , Command.batch
                [ FrontendExtra.setFocus model MessageMenu.editMessageTextInputId
                , Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn.channelScrollPosition
                ]
            )
        )
        model


{-| An emoji picked out of the selector for one of the answers or notes on a sheep game's
results screen.
-}
addSheepGameReaction :
    GuildOrDmId
    -> Id ChannelMessageId
    -> SheepGame.ReactionTarget
    -> EmojiOrCustomEmoji
    -> LoadedFrontend
    -> LoggedIn2
    -> ( LoggedIn2, Command FrontendOnly ToBackend FrontendMsg_ )
addSheepGameReaction guildOrDmId matchId target emoji model loggedIn =
    FrontendExtra.handleLocalChange
        model.time
        (SheepGame.Action
            { userId = (Local.model loggedIn.localState).localUser.session.userId
            , time = model.time
            , change = SheepGame.AddedReaction target emoji
            }
            |> Game.LocalChange_SheepGame matchId
            |> Local_Game guildOrDmId
            |> Just
        )
        { loggedIn | showEmojiSelector = EmojiSelectorHidden }
        Command.none


addWordSpellingGameReaction :
    GuildOrDmId
    -> Id ChannelMessageId
    -> WordSpellingGame.ReactionTarget
    -> EmojiOrCustomEmoji
    -> LoadedFrontend
    -> LoggedIn2
    -> ( LoggedIn2, Command FrontendOnly ToBackend FrontendMsg_ )
addWordSpellingGameReaction guildOrDmId matchId target emoji model loggedIn =
    FrontendExtra.handleLocalChange
        model.time
        (WordSpellingGame.Action
            { userId = (Local.model loggedIn.localState).localUser.session.userId
            , time = model.time
            , change = WordSpellingGame.AddedReaction target emoji
            }
            |> Game.LocalChange_WordSpellingGame matchId
            |> Local_Game guildOrDmId
            |> Just
        )
        { loggedIn | showEmojiSelector = EmojiSelectorHidden }
        Command.none


toggleSearchOverlay : LoadedFrontend -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
toggleSearchOverlay model =
    case model.loginStatus of
        LoggedIn loggedIn ->
            if Route.toOverlay model.route == Just Route.SearchOverlay then
                FrontendExtra.routePush
                    model
                    (Route.setOverlay Nothing model.route)

            else
                let
                    route : Route
                    route =
                        Route.setOverlay (Just Route.SearchOverlay) model.route
                in
                if route == model.route then
                    ( model, Command.none )

                else
                    FrontendExtra.routePush { model | loginStatus = LoggedIn { loggedIn | searchOverlayQuery = "" } } route

        NotLoggedIn _ ->
            ( model, Command.none )


showReactionEmojiSelector : AnyGuildOrDmId -> ThreadRouteWithMessage -> LoadedFrontend -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
showReactionEmojiSelector guildOrDmId messageIndex model =
    FrontendExtra.updateLoggedIn
        (\loggedIn ->
            let
                emojiSelectorModel =
                    loggedIn.emojiSelector
            in
            ( { loggedIn
                | showEmojiSelector =
                    case loggedIn.showEmojiSelector of
                        EmojiSelectorHidden ->
                            EmojiSelectorForReaction guildOrDmId messageIndex

                        EmojiSelectorForReaction _ _ ->
                            EmojiSelectorHidden

                        EmojiSelectorForMessage _ ->
                            EmojiSelectorHidden

                        EmojiSelectorForEditMessage _ _ ->
                            EmojiSelectorHidden

                        EmojiSelectorForSheepGameReaction _ _ _ ->
                            EmojiSelectorHidden

                        EmojiSelectorForWordSpellingGameReaction _ _ _ ->
                            EmojiSelectorHidden

                        EmojiSelectorForSheepGameInput _ _ _ ->
                            EmojiSelectorHidden
                , emojiSelector = { emojiSelectorModel | searchText = "", category = Emoji.selectorInit.category }
              }
                |> MessageMenu.close model
            , if MyUi.isMobile model then
                Command.none

              else
                Dom.focus Emoji.searchInputId |> Task.attempt (\_ -> SetFocus)
            )
        )
        model


touchStart :
    Maybe ( AnyGuildOrDmId, ThreadRouteWithMessage, Bool )
    -> Maybe String
    -> Maybe String
    -> Maybe Int
    -> Time.Posix
    -> NonemptyDict Int Touch
    -> LoadedFrontend
    -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
touchStart maybeGuildOrDmIdAndMessageIndex maybeImageUrl maybeLinkUrl maybeReactionIndex time touches model =
    let
        model2 : LoadedFrontend
        model2 =
            hideReactionPopup model
    in
    case model2.drag of
        NoDrag ->
            if isTouchingTextInput touches then
                ( model2, Command.none )

            else
                ( { model2 | drag = DragStart time touches, dragPrevious = model2.drag }
                , Command.batch
                    [ case NonemptyDict.toList touches of
                        [ _ ] ->
                            case maybeGuildOrDmIdAndMessageIndex of
                                Just ( guildOrMessageId, messageIndex, isThreadStarter ) ->
                                    Process.sleep (Duration.seconds 0.5)
                                        |> Task.perform
                                            (\() -> CheckMessageAltPress time guildOrMessageId messageIndex isThreadStarter maybeImageUrl maybeLinkUrl maybeReactionIndex)

                                Nothing ->
                                    Command.none

                        _ ->
                            Command.none
                    , -- This is so the virtual keyboard gets hidden when we start dragging the channel sidebar
                      case ( model2.loginStatus, MyUi.isMobile model2 ) of
                        ( LoggedIn loggedIn, True ) ->
                            case loggedIn.textInputFocus of
                                Just textInputFocus ->
                                    Dom.blur textInputFocus.htmlId |> Task.attempt (\_ -> RemoveFocus)

                                Nothing ->
                                    Command.none

                        _ ->
                            Command.none
                    ]
                )

        DragStart _ _ ->
            ( model2, Command.none )

        Dragging _ ->
            ( model2, Command.none )


{-| A long pressed reaction's popup stays up after the finger lifts, so that it can be read,
until the next touch anywhere.
-}
hideReactionPopup : LoadedFrontend -> LoadedFrontend
hideReactionPopup model =
    case model.loginStatus of
        LoggedIn loggedIn ->
            case loggedIn.messageHover of
                ReactionPopup _ _ _ ->
                    { model | loginStatus = LoggedIn { loggedIn | messageHover = NoMessageHover } }

                NoMessageHover ->
                    model

                MessageHover _ _ ->
                    model

                MessageMenu _ ->
                    model

        NotLoggedIn _ ->
            model


{-| Lifting the finger off a long pressed reaction can count as pressing it, which would
toggle the reaction when all that was wanted was to see who reacted.
-}
isReleasingReactionLongPress : AnyGuildOrDmId -> ThreadRouteWithMessage -> LoggedIn2 -> Bool
isReleasingReactionLongPress guildOrDmId threadRoute loggedIn =
    case loggedIn.messageHover of
        ReactionPopup guildOrDmIdA threadRouteA _ ->
            guildOrDmId == guildOrDmIdA && threadRoute == threadRouteA

        NoMessageHover ->
            False

        MessageHover _ _ ->
            False

        MessageMenu _ ->
            False


handleAltPressedMessage : AnyGuildOrDmId -> ThreadRouteWithMessage -> Bool -> Maybe String -> Maybe String -> Coord CssPixels -> LoggedIn2 -> LocalState -> LoadedFrontend -> LoggedIn2
handleAltPressedMessage guildOrDmId threadRoute isThreadStarter maybeImageUrl maybeLinkUrl clickedAt loggedIn local model =
    { loggedIn
        | messageHover =
            MessageMenu
                { guildOrDmId = guildOrDmId
                , threadRoute = threadRoute
                , isThreadStarter = isThreadStarter
                , position = clickedAt
                , imageUrl = maybeImageUrl
                , linkUrl = maybeLinkUrl
                , mobileMode =
                    MessageMenuOpening
                        { offset = Quantity.zero
                        , targetOffset =
                            MessageMenu.mobileMenuOpeningOffset
                                guildOrDmId
                                threadRoute
                                isThreadStarter
                                maybeImageUrl
                                maybeLinkUrl
                                local
                                model
                        }
                }
    }


handleTouchEnd : Time.Posix -> LoadedFrontend -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
handleTouchEnd time model =
    FrontendExtra.updateLoggedIn
        (\loggedIn ->
            let
                loggedIn2 : LoggedIn2
                loggedIn2 =
                    case loggedIn.sidebarMode of
                        ChannelSidebarDragging a ->
                            { loggedIn | sidebarMode = ChannelSidebarNotDragging { offset = a.offset } }

                        ChannelSidebarNotDragging _ ->
                            loggedIn

                ( loggedIn3, cmds ) =
                    finalizeWordSpellingDrag
                        time
                        model
                        (case loggedIn2.messageHover of
                            MessageMenu extraOptions ->
                                case extraOptions.mobileMode of
                                    MessageMenuDragging dragging ->
                                        let
                                            delta : Duration
                                            delta =
                                                Duration.from dragging.time time

                                            menuDelta : Quantity Float (Rate CssPixels Seconds)
                                            menuDelta =
                                                dragging.offset
                                                    |> Quantity.minus dragging.previousOffset
                                                    |> Quantity.per delta

                                            speedThreshold : Quantity Float (Rate CssPixels Seconds)
                                            speedThreshold =
                                                Quantity.rate (CssPixels.cssPixels -100) Duration.second

                                            menuHeight : Quantity Float CssPixels
                                            menuHeight =
                                                MessageMenu.mobileMenuMaxHeight
                                                    extraOptions
                                                    (Local.model loggedIn2.localState)
                                                    model

                                            halfwayPoint : Quantity Float CssPixels
                                            halfwayPoint =
                                                menuHeight |> Quantity.divideBy 2
                                        in
                                        if
                                            (dragging.offset |> Quantity.lessThan halfwayPoint)
                                                || (menuDelta |> Quantity.lessThan speedThreshold)
                                        then
                                            MessageMenu.close model loggedIn2

                                        else
                                            { loggedIn2
                                                | messageHover =
                                                    MessageMenu
                                                        { extraOptions
                                                            | mobileMode =
                                                                MessageMenuFixed
                                                                    (Quantity.min menuHeight dragging.offset)
                                                        }
                                            }

                                    _ ->
                                        loggedIn2

                            NoMessageHover ->
                                loggedIn2

                            MessageHover _ _ ->
                                loggedIn2

                            ReactionPopup _ _ _ ->
                                loggedIn2
                        )
            in
            ( loggedIn3
            , Command.batch
                [ Process.sleep (Duration.milliseconds 30) |> Task.perform (\() -> OneFrameAfterDragEnd)
                , cmds
                ]
            )
        )
        { model | drag = NoDrag, dragPrevious = model.drag }
        |> (\( newModel, cmd ) ->
                case releasedSidebarDrag time model of
                    Just route ->
                        if route == newModel.route then
                            ( newModel, cmd )

                        else
                            FrontendExtra.routePush newModel route
                                |> Tuple.mapSecond (\routeCmd -> Command.batch [ cmd, routeCmd ])

                    Nothing ->
                        ( newModel, cmd )
           )


{-| Which of the two screens a swipe lands on once it's let go of. A fast enough flick
decides it on its own, otherwise whichever side of half way it was left on does. Nothing
when the swipe wasn't the sidebar.
-}
releasedSidebarDrag : Time.Posix -> LoadedFrontend -> Maybe Route
releasedSidebarDrag time model =
    case model.loginStatus of
        LoggedIn loggedIn ->
            case loggedIn.sidebarMode of
                ChannelSidebarDragging a ->
                    let
                        range : { min : Float, max : Float }
                        range =
                            channelSidebarDragRange model.route

                        sidebarDelta : Quantity Float (Rate CssPixels Seconds)
                        sidebarDelta =
                            a.offset
                                - a.previousOffset
                                |> (*) (toFloat (Coord.xRaw model.windowSize))
                                |> CssPixels.cssPixels
                                |> Quantity.per (Duration.from a.time time)

                        landsOnTheNearSide : Bool
                        landsOnTheNearSide =
                            (sidebarDelta |> Quantity.lessThan (Quantity.unsafe -100))
                                || ((a.offset < range.min + 0.5)
                                        && (sidebarDelta |> Quantity.lessThan (Quantity.unsafe 100))
                                   )
                    in
                    (case Route.toShowMembersTab model.route of
                        ( ShowChannelSettings, _ ) ->
                            if landsOnTheNearSide then
                                model.route

                            else
                                Route.setShowMembers HideChannelSettings model.route

                        ( HideChannelSettings, _ ) ->
                            Route.setChannelsVisible
                                (if landsOnTheNearSide then
                                    ChannelsHiddenOnMobile

                                 else
                                    ChannelsVisibleOnMobile
                                )
                                model.route
                    )
                        |> Just

                ChannelSidebarNotDragging _ ->
                    Nothing

        NotLoggedIn _ ->
            Nothing


finalizeWordSpellingDrag : Time.Posix -> LoadedFrontend -> LoggedIn2 -> ( LoggedIn2, Command FrontendOnly ToBackend FrontendMsg_ )
finalizeWordSpellingDrag time model loggedIn =
    case model.drag of
        Dragging dragging ->
            case dragging.target of
                Drag_Game ->
                    case FrontendExtra.currentGame (Local.model loggedIn.localState) model of
                        Just { guildOrDmId, matchId, match } ->
                            case SeqDict.get guildOrDmId loggedIn.games of
                                Just game ->
                                    let
                                        ( game2, outMsg ) =
                                            Game.dragEnd
                                                time
                                                model.windowSize
                                                (Local.model loggedIn.localState).localUser.session.userId
                                                (Touch.removeSafeAreaTopInset
                                                    model.startupData.safeAreaInsetTop
                                                    dragging.touches
                                                )
                                                matchId
                                                match
                                                game
                                    in
                                    FrontendExtra.handleLocalChange
                                        model.time
                                        (Maybe.map (Local_Game guildOrDmId) outMsg)
                                        { loggedIn | games = SeqDict.insert guildOrDmId game2 loggedIn.games }
                                        Command.none

                                Nothing ->
                                    ( loggedIn, Command.none )

                        Nothing ->
                            ( loggedIn, Command.none )

                _ ->
                    ( loggedIn, Command.none )

        _ ->
            ( loggedIn, Command.none )


dragTarget : NonemptyDict Int Touch -> LoadedFrontend -> Maybe DragTarget
dragTarget startTouches model =
    case model.loginStatus of
        LoggedIn loggedIn ->
            case loggedIn.drawingMode of
                -- A finger drawing a stroke would otherwise drag the channel sidebar
                -- along with it
                Drawing.SelectedAnchor _ ->
                    Nothing

                Drawing.NoSelectedAnchor ->
                    dragTargetHelper startTouches loggedIn model

        NotLoggedIn _ ->
            Nothing


dragTargetHelper : NonemptyDict Int Touch -> LoggedIn2 -> LoadedFrontend -> Maybe DragTarget
dragTargetHelper startTouches loggedIn model =
    let
        isMobile =
            MyUi.isMobile model

        local : LocalState
        local =
            Local.model loggedIn.localState

        centroid : Coord CssPixels
        centroid =
            Touch.touchCentroid startTouches

        insideBoard : Bool
        insideBoard =
            case FrontendExtra.currentGame local model of
                Just { guildOrDmId, match, matchId } ->
                    -- The board is laid out below the safe-area inset, so undo it before the
                    -- hit-test (the call thumbnail above is positioned including the inset, so
                    -- its check keeps the raw centroid).
                    Game.insideBoard
                        model.windowSize
                        (Touch.touchCentroid (Touch.removeSafeAreaTopInset model.startupData.safeAreaInsetTop startTouches))
                        guildOrDmId
                        matchId
                        match
                        loggedIn.games

                Nothing ->
                    False
    in
    case Call.displayMode (MyUi.isMobile model) local.localUser.session.userId model.route local.calls of
        Call.ShowLocalVideoAndCallThumbnail _ ->
            if Call.insideThumbnail centroid model loggedIn.voiceChat then
                Just Drag_CallThumbnail

            else if insideBoard then
                Just Drag_Game

            else if isMobile then
                Just Drag_Channel

            else
                Nothing

        _ ->
            if insideBoard then
                Just Drag_Game

            else if isMobile then
                Just Drag_Channel

            else
                Nothing


dragChannelSidebar : { min : Float, max : Float } -> Time.Posix -> Float -> ChannelSidebarMode -> ChannelSidebarMode
dragChannelSidebar range time delta sidebar =
    case sidebar of
        ChannelSidebarNotDragging { offset } ->
            ChannelSidebarDragging
                { offset = clamp range.min range.max (offset + delta)
                , previousOffset = offset
                , time = time
                }

        ChannelSidebarDragging record ->
            ChannelSidebarDragging
                { record | offset = clamp range.min range.max (record.offset + delta), time = time }


{-| Touching a text input mustn't start a drag, since dragging hides the virtual keyboard
and the touch was meant for the input. Every text input counts, not just the ones the
conversation view draws: the private key box is one, and hiding the keyboard out from under
it is what stopped a key from being pasted in on iOS.
-}
isTouchingTextInput : NonemptyDict Int Touch -> Bool
isTouchingTextInput touches =
    NonemptyDict.any (\_ touch -> touch.targetIsTextInput) touches


{-| Back out of whichever of the three mobile screens the reader is on: the member column
gives way to the conversation view, and the conversation view to the guild's channel list.
Where it's heading lives in the route, so this is a route change and the offset slides its
way there on its own.
-}
startClosingChannelSidebar : LoadedFrontend -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
startClosingChannelSidebar model =
    case Route.toShowMembersTab model.route of
        ( ShowChannelSettings, _ ) ->
            setShowMembers HideChannelSettings model

        ( HideChannelSettings, _ ) ->
            FrontendExtra.routePush model (Route.setChannelsVisible ChannelsVisibleOnMobile model.route)


channelSidebarDragRange : Route -> { min : Float, max : Float }
channelSidebarDragRange route =
    case Route.toShowMembersTab route of
        ( ShowChannelSettings, _ ) ->
            { min = 0, max = 1 }

        ( HideChannelSettings, _ ) ->
            { min = 1, max = 2 }


sidebarSpeed : Quantity Float (Rate Unitless Seconds)
sidebarSpeed =
    Quantity.float 7 |> Quantity.per Duration.second


updateFromBackend :
    AudioData
    -> ToFrontend
    -> FrontendModel_
    -> ( FrontendModel_, Command FrontendOnly ToBackend FrontendMsg_, AudioCmd FrontendMsg_ )
updateFromBackend _ msg model =
    case model of
        Loading loading ->
            case msg of
                CheckLoginResponse loginType result ->
                    case result of
                        Ok loginData ->
                            tryInitLoadedFrontend
                                { loading | loginStatus = LoadSuccess loginData, loginType = loginType }

                        Err _ ->
                            tryInitLoadedFrontend
                                { loading | loginStatus = LoadError, loginType = loginType }

                YouConnected clientId ->
                    tryInitLoadedFrontend { loading | clientId = Just clientId }

                GetPublicGoMatchResponse result ->
                    tryInitLoadedFrontend
                        { loading
                            | publicGoMatch =
                                case result of
                                    Ok ok ->
                                        PublicGoMatch_Loaded
                                            { setup = ok.setup
                                            , actions = ok.actions
                                            , cache = Go.foldActions ok.setup ok.actions
                                            , creatorUser = ok.creatorUser
                                            , joinedUser = ok.joinedUser
                                            }
                                            Go.initGame

                                    Err () ->
                                        PublicGoMatch_Missing
                        }

                _ ->
                    ( model, Command.none, Audio.cmdNone )

        Loaded loaded ->
            let
                ( loadedNew, cmds ) =
                    updateLoadedFromBackend
                        msg
                        (case loaded.toFrontendLogs of
                            Just logs ->
                                { loaded | toFrontendLogs = Array.push msg logs |> Just }

                            Nothing ->
                                loaded
                        )
            in
            ( Loaded loadedNew
            , Command.batch [ cmds, checkCallPreviewShown loaded loadedNew, checkCallRecordingChange loaded loadedNew ]
            , Audio.cmdNone
            )


updateLoadedFromBackend : ToFrontend -> LoadedFrontend -> ( LoadedFrontend, Command FrontendOnly ToBackend FrontendMsg_ )
updateLoadedFromBackend msg model =
    case msg of
        CheckLoginResponse loginType _ ->
            ( { model | loginType = loginType }, Command.none )

        LoginWithTokenResponse result ->
            case model.loginStatus of
                NotLoggedIn notLoggedIn ->
                    case result of
                        LoginSuccess loginData ->
                            let
                                ( loggedIn, cmdA ) =
                                    FrontendExtra.loadedInitHelper model.startupData model.emojiData loginData model

                                ( model2, cmdB ) =
                                    FrontendExtra.routeRequest
                                        (Just model.route)
                                        model.route
                                        { model | loginStatus = LoggedIn loggedIn }
                            in
                            ( model2
                            , Command.batch
                                [ cmdA
                                , cmdB
                                , case ( model2.route, notLoggedIn.useInviteAfterLoggedIn ) of
                                    ( GuildRoute guildId _ _ _, Just inviteLinkId ) ->
                                        JoinGuildByInviteRequest guildId inviteLinkId
                                            |> Lamdera.sendToBackend

                                    _ ->
                                        Command.none
                                ]
                            )

                        LoginTokenInvalid loginCode ->
                            ( { model
                                | loginStatus =
                                    NotLoggedIn
                                        { notLoggedIn
                                            | loginForm =
                                                case notLoggedIn.loginForm of
                                                    Just loginForm ->
                                                        LoginForm.invalidCode loginCode loginForm |> Just

                                                    Nothing ->
                                                        Nothing
                                        }
                              }
                            , Command.none
                            )

                        NeedsTwoFactorToken ->
                            ( { model
                                | loginStatus =
                                    NotLoggedIn
                                        { notLoggedIn
                                            | loginForm =
                                                case notLoggedIn.loginForm of
                                                    Just loginForm ->
                                                        LoginForm.needsTwoFactor loginForm |> Just

                                                    Nothing ->
                                                        Nothing
                                        }
                              }
                            , Command.none
                            )

                        NeedsAccountSetup ->
                            ( { model
                                | loginStatus =
                                    NotLoggedIn
                                        { notLoggedIn | loginForm = Just LoginForm.needsUserData }
                              }
                            , Command.none
                            )

                        RecoveryPasswordInvalid ->
                            ( { model
                                | loginStatus =
                                    NotLoggedIn
                                        { notLoggedIn
                                            | recoveryLogin =
                                                RecoveryLogin.incorrectPassword notLoggedIn.recoveryLogin
                                        }
                              }
                            , Command.none
                            )

                        UserIsDeleted ->
                            ( { model
                                | loginStatus =
                                    NotLoggedIn
                                        { notLoggedIn | loginForm = Maybe.map LoginForm.userIsDeleted notLoggedIn.loginForm }
                              }
                            , Command.none
                            )

                LoggedIn _ ->
                    ( model, Command.none )

        LoggedOutSession ->
            FrontendExtra.logout model

        AdminToFrontend adminToFrontend ->
            case model.loginStatus of
                LoggedIn loggedIn ->
                    let
                        ( newAdmin, cmd ) =
                            Pages.Admin.updateFromBackend adminToFrontend loggedIn.admin
                    in
                    ( { model | loginStatus = LoggedIn { loggedIn | admin = newAdmin } }
                    , Command.map AdminToBackend AdminPageMsg cmd
                    )

                NotLoggedIn _ ->
                    ( model, Command.none )

        GetLoginTokenRateLimited ->
            case model.loginStatus of
                LoggedIn _ ->
                    ( model, Command.none )

                NotLoggedIn notLoggedIn ->
                    ( { model
                        | loginStatus =
                            NotLoggedIn
                                { notLoggedIn
                                    | loginForm =
                                        case notLoggedIn.loginForm of
                                            Just loginForm ->
                                                LoginForm.rateLimited loginForm |> Just

                                            Nothing ->
                                                Nothing
                                }
                      }
                    , Command.none
                    )

        SignupsDisabledResponse ->
            case model.loginStatus of
                LoggedIn _ ->
                    ( model, Command.none )

                NotLoggedIn notLoggedIn ->
                    ( { model
                        | loginStatus =
                            NotLoggedIn
                                { notLoggedIn
                                    | loginForm =
                                        case notLoggedIn.loginForm of
                                            Just loginForm ->
                                                LoginForm.signupsDisabled loginForm |> Just

                                            Nothing ->
                                                Nothing
                                }
                      }
                    , Command.none
                    )

        LocalChangeResponse changeId localChange ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    afterChangeConfirmed model.time
                        localChange
                        (let
                            userId : Id UserId
                            userId =
                                (Local.model loggedIn.localState).localUser.session.userId

                            change : LocalMsg
                            change =
                                LocalChange userId localChange

                            localState : Local LocalMsg LocalState
                            localState =
                                Local.updateFromBackend FrontendExtra.changeUpdate (Just changeId) change loggedIn.localState

                            local : LocalState
                            local =
                                Local.model localState

                            loadedEncryptedMessages : Maybe LoadedEncryptedMessages
                            loadedEncryptedMessages =
                                encryptedMessagesJustLoaded localChange

                            oldMessagesToEncrypt : List ( Id EncryptManyRequestId, OldMessagesToEncrypt )
                            oldMessagesToEncrypt =
                                messagesNeedingEncryption
                                    loggedIn.encryptionRequests.nextEncryptManyRequestId
                                    localChange

                            oldMessagesToDecrypt : Maybe OldMessagesToDecrypt
                            oldMessagesToDecrypt =
                                messagesNeedingDecryption localChange
                         in
                         ( { loggedIn
                            | localState = localState
                            , encryptionRequests =
                                rememberEncryptManyRequests
                                    oldMessagesToEncrypt
                                    (case ( loadedEncryptedMessages, oldMessagesToDecrypt ) of
                                        ( Just loaded, _ ) ->
                                            rememberDecryptManyRequest
                                                { messageHashes = List.map Encryption.hash loaded.messages
                                                , shiftScrollFrom = loaded.shiftScrollFrom
                                                }
                                                loggedIn.encryptionRequests

                                        ( Nothing, Just conversation ) ->
                                            rememberDecryptOldMessagesRequest
                                                conversation
                                                loggedIn.encryptionRequests

                                        ( Nothing, Nothing ) ->
                                            loggedIn.encryptionRequests
                                    )
                            , pendingHybridSecrets =
                                case localChange of
                                    Local_SetE2eeMlKem id _ ->
                                        SeqDict.remove id.otherUserId loggedIn.pendingHybridSecrets

                                    _ ->
                                        loggedIn.pendingHybridSecrets
                            , games =
                                case localChange of
                                    -- The match has arrived, so there's finally something for the
                                    -- view state that goes with it to be built from.
                                    Local_Game guildOrDmId (Game.LoadMatch matchId (FilledInByBackend _)) ->
                                        Game.routeRequest
                                            model.time
                                            local.localUser
                                            guildOrDmId
                                            matchId
                                            (FrontendExtra.channelGames guildOrDmId local)
                                            loggedIn.games

                                    _ ->
                                        loggedIn.games
                           }
                         , Command.batch
                            [ List.map encryptConversation oldMessagesToEncrypt |> Command.batch
                            , case localChange of
                                Local_SetE2eeMlKem id exchange ->
                                    case SeqDict.get id.otherUserId loggedIn.pendingHybridSecrets of
                                        Just pending ->
                                            if pending.exchange == exchange then
                                                Encryption.storeSharedSecret id.otherUserId Encryption.X25519AndMlKem pending.secret

                                            else
                                                Command.none

                                        Nothing ->
                                            Command.none

                                _ ->
                                    Command.none
                            , case loadedEncryptedMessages of
                                Just loaded ->
                                    Encryption.decryptManyMessages
                                        loggedIn.encryptionRequests.nextDecryptManyRequestId
                                        loaded.id
                                        loaded.messages

                                Nothing ->
                                    Command.none
                            , case oldMessagesToDecrypt of
                                Just conversation ->
                                    decryptConversation
                                        loggedIn.encryptionRequests.nextDecryptManyRequestId
                                        conversation

                                Nothing ->
                                    Command.none
                            , case localChange of
                                Local_Game guildOrDmId game ->
                                    case game of
                                        Game.CreatePublicLink _ _ ->
                                            Command.none

                                        Game.LoadMatch matchId (FilledInByBackend _) ->
                                            case FrontendExtra.currentGamesTab local model.route of
                                                Just gamesTab ->
                                                    if gamesTab.guildOrDmId == guildOrDmId && gamesTab.maybeMatchId == Just matchId then
                                                        Scroll.toBottomOfChannelIfAtBottom
                                                            WordSpellingGame.pastWordsContainerId
                                                            SetScrollToBottom
                                                            ScrolledToBottom

                                                    else
                                                        Command.none

                                                Nothing ->
                                                    Command.none

                                        Game.LoadMatch _ EmptyPlaceholder ->
                                            Command.none

                                        Game.LocalChange_Go _ _ ->
                                            Command.none

                                        Game.LocalChange_WordSpellingGame _ _ ->
                                            Command.none

                                        Game.LocalChange_SheepGame _ _ ->
                                            Command.none

                                Local_VoiceChatChange callChange ->
                                    case callChange of
                                        Call.Local_Leave _ ->
                                            Command.none

                                        Call.Local_SetRemoteCallData _ ->
                                            Command.none

                                        Call.Local_RequestRecording ->
                                            Command.none

                                        Call.Local_AnswerRecording _ ->
                                            Command.none

                                        Call.Local_CancelRecording ->
                                            Command.none

                                Local_TextEditor TextEditor.Local_Undo ->
                                    case SeqDict.get local.localUser.session.userId local.textEditor.cursorPosition of
                                        Just range ->
                                            Ports.setCursorPosition TextEditor.inputId range

                                        Nothing ->
                                            Command.none

                                Local_NewGuild _ _ (FilledInByBackend guildId) ->
                                    case SeqDict.get guildId local.guilds of
                                        Just guild ->
                                            FrontendExtra.routeReplace
                                                model
                                                (GuildRoute
                                                    guildId
                                                    (ChannelRoute
                                                        (LocalState.announcementChannel guild)
                                                        (NoThreadWithFriends Nothing HideChannelSettings)
                                                        Nothing
                                                    )
                                                    ChannelsHiddenOnMobile
                                                    Nothing
                                                )

                                        Nothing ->
                                            Command.none

                                Local_CurrentlyViewing _ viewing ->
                                    case viewing of
                                        ViewChannel data _ ->
                                            case Route.toGuildOrDmId userId model.route of
                                                Just ( GuildOrDmId (GuildOrDmId_Guild { guildId, channelId }), NoThread ) ->
                                                    if data.id.guildId == guildId && data.id.channelId == channelId then
                                                        Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn.channelScrollPosition

                                                    else
                                                        Command.none

                                                _ ->
                                                    Command.none

                                        ViewDm data _ ->
                                            case Route.toGuildOrDmId userId model.route of
                                                Just ( GuildOrDmId (GuildOrDmId_Dm { otherUserId }), NoThread ) ->
                                                    if data.id.otherUserId == otherUserId then
                                                        Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn.channelScrollPosition

                                                    else
                                                        Command.none

                                                _ ->
                                                    Command.none

                                        ViewChannelThread data _ ->
                                            case Route.toGuildOrDmId userId model.route of
                                                Just ( GuildOrDmId (GuildOrDmId_Guild { guildId, channelId }), ViewThread threadIdRoute ) ->
                                                    if data.id.guildId == guildId && data.id.channelId == channelId && data.id.threadId == threadIdRoute then
                                                        Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn.channelScrollPosition

                                                    else
                                                        Command.none

                                                _ ->
                                                    Command.none

                                        ViewDmThread data _ ->
                                            case Route.toGuildOrDmId userId model.route of
                                                Just ( GuildOrDmId (GuildOrDmId_Dm { otherUserId }), ViewThread threadIdRoute ) ->
                                                    if data.id.otherUserId == otherUserId && data.id.threadId == threadIdRoute then
                                                        Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn.channelScrollPosition

                                                    else
                                                        Command.none

                                                _ ->
                                                    Command.none

                                        StopViewingChannel ->
                                            Command.none

                                        ViewDiscordChannel data _ ->
                                            case Route.toGuildOrDmId userId model.route of
                                                Just ( DiscordGuildOrDmId (DiscordGuildOrDmId_Guild { currentUserId, guildId, channelId }), NoThread ) ->
                                                    if data.id.currentUserId == currentUserId && data.id.guildId == guildId && data.id.channelId == channelId then
                                                        Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn.channelScrollPosition

                                                    else
                                                        Command.none

                                                _ ->
                                                    Command.none

                                        ViewDiscordChannelThread data _ ->
                                            case Route.toGuildOrDmId userId model.route of
                                                Just ( DiscordGuildOrDmId (DiscordGuildOrDmId_Guild { currentUserId, guildId, channelId }), ViewThread threadIdRoute ) ->
                                                    if data.id.currentUserId == currentUserId && data.id.guildId == guildId && data.id.channelId == channelId && data.id.threadId == threadIdRoute then
                                                        Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn.channelScrollPosition

                                                    else
                                                        Command.none

                                                _ ->
                                                    Command.none

                                        ViewDiscordDm data _ ->
                                            case Route.toGuildOrDmId userId model.route of
                                                Just ( DiscordGuildOrDmId (DiscordGuildOrDmId_Dm dmRoute), NoThread ) ->
                                                    if data.id.channelId == dmRoute.channelId then
                                                        Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn.channelScrollPosition

                                                    else
                                                        Command.none

                                                _ ->
                                                    Command.none

                                        ViewSlackChannel data _ ->
                                            case Route.toGuildOrDmId userId model.route of
                                                Just ( SlackGuildOrDmId (SlackGuildOrDmId_Workspace routeId), NoThread ) ->
                                                    if data.id == routeId then
                                                        Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn.channelScrollPosition

                                                    else
                                                        Command.none

                                                _ ->
                                                    Command.none

                                        ViewSlackDm data _ ->
                                            case Route.toGuildOrDmId userId model.route of
                                                Just ( SlackGuildOrDmId (SlackGuildOrDmId_Dm routeId), NoThread ) ->
                                                    if data.id == routeId then
                                                        Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn.channelScrollPosition

                                                    else
                                                        Command.none

                                                _ ->
                                                    Command.none

                                        ViewSlackChannelThread data _ ->
                                            case Route.toGuildOrDmId userId model.route of
                                                Just ( SlackGuildOrDmId (SlackGuildOrDmId_Workspace routeId), ViewThread threadIdRoute ) ->
                                                    if data.id == routeId && data.threadId == threadIdRoute then
                                                        Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn.channelScrollPosition

                                                    else
                                                        Command.none

                                                _ ->
                                                    Command.none

                                        ViewSlackDmThread data _ ->
                                            case Route.toGuildOrDmId userId model.route of
                                                Just ( SlackGuildOrDmId (SlackGuildOrDmId_Dm routeId), ViewThread threadIdRoute ) ->
                                                    if data.id == routeId && data.threadId == threadIdRoute then
                                                        Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn.channelScrollPosition

                                                    else
                                                        Command.none

                                                _ ->
                                                    Command.none

                                        ViewOverview _ ->
                                            Command.none

                                Local_LoadChannelMessages _ pageRequest (FilledInByBackend messagesLoaded) ->
                                    if SeqDict.isEmpty messagesLoaded.messages then
                                        Command.none

                                    else
                                        pageLoadedScroll Pages.Guild.channelMessageHtmlId pageRequest loggedIn.channelScrollPosition

                                Local_LoadThreadMessages _ _ pageRequest (FilledInByBackend messagesLoaded) ->
                                    if SeqDict.isEmpty messagesLoaded then
                                        Command.none

                                    else
                                        pageLoadedScroll Pages.Guild.threadMessageHtmlId pageRequest loggedIn.channelScrollPosition

                                Local_Discord_LoadChannelMessages _ pageRequest (FilledInByBackend messagesLoaded) ->
                                    if SeqDict.isEmpty messagesLoaded then
                                        Command.none

                                    else
                                        pageLoadedScroll Pages.Guild.channelMessageHtmlId pageRequest loggedIn.channelScrollPosition

                                Local_Discord_LoadThreadMessages _ _ pageRequest (FilledInByBackend messagesLoaded) ->
                                    if SeqDict.isEmpty messagesLoaded then
                                        Command.none

                                    else
                                        pageLoadedScroll Pages.Guild.threadMessageHtmlId pageRequest loggedIn.channelScrollPosition

                                Local_Slack_LoadChannelMessages _ pageRequest (FilledInByBackend messagesLoaded) ->
                                    if SeqDict.isEmpty messagesLoaded then
                                        Command.none

                                    else
                                        pageLoadedScroll Pages.Guild.channelMessageHtmlId pageRequest loggedIn.channelScrollPosition

                                Local_Slack_LoadThreadMessages _ _ pageRequest (FilledInByBackend messagesLoaded) ->
                                    if SeqDict.isEmpty messagesLoaded then
                                        Command.none

                                    else
                                        pageLoadedScroll Pages.Guild.threadMessageHtmlId pageRequest loggedIn.channelScrollPosition

                                _ ->
                                    Command.none
                            , GuildColumn.unreadNotificationCount local |> Ports.setAppBadge
                            ]
                         )
                        )
                )
                model

        ChangeBroadcast change ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    let
                        localState : Local LocalMsg LocalState
                        localState =
                            Local.updateFromBackend FrontendExtra.changeUpdate Nothing change loggedIn.localState

                        local : LocalState
                        local =
                            Local.model localState

                        loggedIn2 : LoggedIn2
                        loggedIn2 =
                            { loggedIn | localState = localState }

                        ( loggedIn4, cmd ) =
                            case change of
                                ServerChange serverChange ->
                                    case serverChange of
                                        Server_TextEditor _ ->
                                            ( loggedIn2
                                            , case SeqDict.get local.localUser.session.userId local.textEditor.cursorPosition of
                                                Just range ->
                                                    Ports.setCursorPosition TextEditor.inputId range

                                                Nothing ->
                                                    Command.none
                                            )

                                        Server_YouJoinedGuildByInvite (Ok { guildId, guild }) ->
                                            ( loggedIn2
                                            , case model.route of
                                                GuildRoute inviteGuildId _ _ _ ->
                                                    if inviteGuildId == guildId then
                                                        FrontendExtra.routeReplace
                                                            model
                                                            (GuildRoute
                                                                guildId
                                                                (ChannelRoute
                                                                    (LocalState.announcementChannel guild)
                                                                    (NoThreadWithFriends Nothing HideChannelSettings)
                                                                    Nothing
                                                                )
                                                                ChannelsHiddenOnMobile
                                                                Nothing
                                                            )

                                                    else
                                                        Command.none

                                                _ ->
                                                    Command.none
                                            )

                                        Server_SendMessage data ->
                                            FrontendExtra.handleServerSendMessage data.senderId data.guildOrDmId data.content data.threadRoute local loggedIn2 model

                                        Server_SendEncryptedMessage data ->
                                            let
                                                ( loggedIn3, decryptRepliedToCmd ) =
                                                    decryptRepliedTo data.id data.repliedToData local loggedIn2
                                            in
                                            ( FrontendExtra.mapEncryptionRequests
                                                (\requests ->
                                                    { requests
                                                        | nextDecryptionRequestId =
                                                            Id.increment requests.nextDecryptionRequestId
                                                        , pendingDecryptedMessages =
                                                            SeqDict.insert
                                                                requests.nextDecryptionRequestId
                                                                { hash = Encryption.hash data.content
                                                                , id = data.id
                                                                , senderId = data.senderId
                                                                , threadRoute = data.threadRoute
                                                                }
                                                                requests.pendingDecryptedMessages
                                                    }
                                                )
                                                loggedIn3
                                            , Command.batch
                                                [ Encryption.decryptMessage
                                                    loggedIn3.encryptionRequests.nextDecryptionRequestId
                                                    data.id
                                                    data.content
                                                , decryptRepliedToCmd
                                                ]
                                            )

                                        Server_SendEncryptedEditMessage _ _ id _ _ content ->
                                            -- The message is already where it belongs, so all that
                                            -- is wanted back is what the new ciphertext says. That
                                            -- is what a batch decryption does, and one message is a
                                            -- batch of one.
                                            ( FrontendExtra.mapEncryptionRequests
                                                (\requests ->
                                                    { requests
                                                        | nextDecryptManyRequestId =
                                                            Id.increment requests.nextDecryptManyRequestId
                                                        , pendingDecryptedManyMessages =
                                                            SeqDict.insert
                                                                requests.nextDecryptManyRequestId
                                                                { messageHashes = [ Encryption.hash content ]
                                                                , shiftScrollFrom = Nothing
                                                                }
                                                                requests.pendingDecryptedManyMessages
                                                    }
                                                )
                                                loggedIn2
                                            , Encryption.decryptManyMessages
                                                loggedIn2.encryptionRequests.nextDecryptManyRequestId
                                                id
                                                [ content ]
                                            )

                                        Server_Discord_SendMessage _ guildOrDmId _ content maybeRepliedTo _ _ ->
                                            let
                                                scrollsToBottom : Bool
                                                scrollsToBottom =
                                                    -- The drawing tab holds the scroll position, otherwise the
                                                    -- new message would throw off the stroke the user is drawing
                                                    (Route.toChannelHeaderTab model.route /= Just ChannelHeaderTab_Draw)
                                                        && (loggedIn2.channelScrollPosition == ScrolledToBottom)

                                                isViewingConversation : Bool
                                                isViewingConversation =
                                                    Route.toGuildOrDmId local.localUser.session.userId model.route
                                                        == Just
                                                            ( DiscordGuildOrDmId guildOrDmId
                                                            , Id.threadRouteWithoutMaybeMessage maybeRepliedTo
                                                            )

                                                helper senderId channel =
                                                    Command.batch
                                                        [ FrontendExtra.playNotificationSoundForDiscordMessage
                                                            senderId
                                                            guildOrDmId
                                                            maybeRepliedTo
                                                            channel
                                                            local
                                                            content
                                                            model
                                                        , if scrollsToBottom then
                                                            if MyUi.isMobile model then
                                                                Scroll.toBottomOfChannelSmooth Pages.Guild.conversationContainerId SetScrollToBottom

                                                            else
                                                                Scroll.toBottomOfChannel Pages.Guild.conversationContainerId SetScrollToBottom

                                                          else if isViewingConversation then
                                                            FrontendExtra.holdScrollOnNewMessage
                                                                (DiscordGuildOrDmId guildOrDmId)
                                                                (Id.threadRouteWithoutMaybeMessage maybeRepliedTo)
                                                                local

                                                          else
                                                            Command.none
                                                        ]
                                            in
                                            ( if isViewingConversation && not scrollsToBottom then
                                                { loggedIn2
                                                    | newMessagesWhileNotScrolledToBottom =
                                                        loggedIn2.newMessagesWhileNotScrolledToBottom + 1
                                                    , channelScrollPosition =
                                                        case loggedIn2.channelScrollPosition of
                                                            ScrolledToBottom ->
                                                                ScrolledToMiddle

                                                            ScrolledCloseToBottom ->
                                                                loggedIn2.channelScrollPosition

                                                            ScrolledToTop ->
                                                                loggedIn2.channelScrollPosition

                                                            ScrolledToMiddle ->
                                                                loggedIn2.channelScrollPosition
                                                }

                                              else
                                                loggedIn2
                                            , case guildOrDmId of
                                                DiscordGuildOrDmId_Guild { currentUserId, guildId, channelId } ->
                                                    case LocalState.getDiscordGuildAndChannel guildId channelId local of
                                                        Just ( _, channel ) ->
                                                            helper currentUserId channel

                                                        Nothing ->
                                                            Command.none

                                                DiscordGuildOrDmId_Dm data ->
                                                    case SeqDict.get data.channelId local.discordDmChannels of
                                                        Just channel ->
                                                            helper
                                                                data.currentUserId
                                                                { messages = channel.messages, threads = SeqDict.empty }

                                                        Nothing ->
                                                            Command.none
                                            )

                                        Server_Slack_SendMessage _ guildOrDmId threadRoute content _ _ ->
                                            let
                                                scrollsToBottom : Bool
                                                scrollsToBottom =
                                                    loggedIn2.channelScrollPosition == ScrolledToBottom

                                                viewedConversation : Maybe SlackGuildOrDmId
                                                viewedConversation =
                                                    case Route.toGuildOrDmId local.localUser.session.userId model.route of
                                                        Just ( SlackGuildOrDmId routeId, routeThreadRoute ) ->
                                                            if FrontendExtra.isSameSlackConversation routeId guildOrDmId && routeThreadRoute == threadRoute then
                                                                Just routeId

                                                            else
                                                                Nothing

                                                        _ ->
                                                            Nothing
                                            in
                                            case viewedConversation of
                                                Just routeId ->
                                                    if scrollsToBottom then
                                                        ( loggedIn2
                                                        , Command.batch
                                                            [ FrontendExtra.playNotificationSoundForSlackMessage guildOrDmId threadRoute local content model
                                                            , if MyUi.isMobile model then
                                                                Scroll.toBottomOfChannelSmooth Pages.Guild.conversationContainerId SetScrollToBottom

                                                              else
                                                                Scroll.toBottomOfChannel Pages.Guild.conversationContainerId SetScrollToBottom
                                                            ]
                                                        )

                                                    else
                                                        ( { loggedIn2
                                                            | newMessagesWhileNotScrolledToBottom =
                                                                loggedIn2.newMessagesWhileNotScrolledToBottom + 1
                                                            , channelScrollPosition =
                                                                case loggedIn2.channelScrollPosition of
                                                                    ScrolledToBottom ->
                                                                        ScrolledToMiddle

                                                                    ScrolledCloseToBottom ->
                                                                        loggedIn2.channelScrollPosition

                                                                    ScrolledToTop ->
                                                                        loggedIn2.channelScrollPosition

                                                                    ScrolledToMiddle ->
                                                                        loggedIn2.channelScrollPosition
                                                          }
                                                        , Command.batch
                                                            [ FrontendExtra.playNotificationSoundForSlackMessage guildOrDmId threadRoute local content model
                                                            , FrontendExtra.holdScrollOnNewMessage (SlackGuildOrDmId routeId) threadRoute local
                                                            ]
                                                        )

                                                Nothing ->
                                                    ( loggedIn2
                                                    , FrontendExtra.playNotificationSoundForSlackMessage guildOrDmId threadRoute local content model
                                                    )

                                        Server_GotDmMessageEmbed userId threadRoute _ ->
                                            let
                                                id : ( AnyGuildOrDmId, ThreadRoute )
                                                id =
                                                    ( GuildOrDmId (GuildOrDmId_Dm { otherUserId = userId })
                                                    , Id.threadRouteWithoutMessage threadRoute
                                                    )
                                            in
                                            ( loggedIn2
                                            , if Route.toGuildOrDmId local.localUser.session.userId model.route == Just id then
                                                Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn2.channelScrollPosition

                                              else
                                                Command.none
                                            )

                                        Server_GotGuildMessageEmbed guildId channelId threadRoute _ ->
                                            let
                                                id : ( AnyGuildOrDmId, ThreadRoute )
                                                id =
                                                    ( GuildOrDmId (GuildOrDmId_Guild { guildId = guildId, channelId = channelId })
                                                    , Id.threadRouteWithoutMessage threadRoute
                                                    )
                                            in
                                            ( loggedIn2
                                            , if Route.toGuildOrDmId local.localUser.session.userId model.route == Just id then
                                                Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn2.channelScrollPosition

                                              else
                                                Command.none
                                            )

                                        Server_GotDiscordDmMessageEmbed channelId _ _ ->
                                            ( loggedIn2
                                            , case Route.toGuildOrDmId local.localUser.session.userId model.route of
                                                Just ( DiscordGuildOrDmId (DiscordGuildOrDmId_Dm data), _ ) ->
                                                    if channelId == data.channelId then
                                                        Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn2.channelScrollPosition

                                                    else
                                                        Command.none

                                                _ ->
                                                    Command.none
                                            )

                                        Server_GotDiscordGuildMessageEmbed guildIdA channelIdA threadRouteA _ ->
                                            ( loggedIn2
                                            , case Route.toGuildOrDmId local.localUser.session.userId model.route of
                                                Just ( DiscordGuildOrDmId (DiscordGuildOrDmId_Guild { guildId, channelId }), threadRouteB ) ->
                                                    if
                                                        (guildIdA == guildId)
                                                            && (channelIdA == channelId)
                                                            && (Id.threadRouteWithoutMessage threadRouteA == threadRouteB)
                                                    then
                                                        Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn2.channelScrollPosition

                                                    else
                                                        Command.none

                                                _ ->
                                                    Command.none
                                            )

                                        Server_AddReactionEmoji _ _ _ _ ->
                                            ( loggedIn2, Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn2.channelScrollPosition )

                                        Server_DiscordAddReactionGuildEmoji _ _ _ _ _ ->
                                            ( loggedIn2, Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn2.channelScrollPosition )

                                        Server_DiscordAddReactionDmEmoji _ _ _ _ ->
                                            ( loggedIn2, Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn2.channelScrollPosition )

                                        Server_VoiceChatChange voiceChatChange ->
                                            ( loggedIn2
                                            , Call.serverChangeCmd
                                                voiceChatChange
                                                local.localUser.session.userId
                                                local.calls
                                                loggedIn2.voiceChat
                                            )

                                        Server_Game _ guildOrDmId gameChange ->
                                            let
                                                ( updatedGameModel, maybeScrollTo ) =
                                                    Game.gameChangeFromServer
                                                        model.time
                                                        local.localUser
                                                        gameChange
                                                        (SeqDict.get guildOrDmId loggedIn2.games)
                                            in
                                            ( { loggedIn2
                                                | games = SeqDict.update guildOrDmId (\_ -> updatedGameModel) loggedIn2.games
                                              }
                                            , Command.batch
                                                [ -- A question the host has just put on screen is scrolled onto for
                                                  -- anyone who was already at the bottom of the tab
                                                  case maybeScrollTo of
                                                    Just scrollTo ->
                                                        scrollElementToTop scrollTo

                                                    Nothing ->
                                                        Command.none
                                                , -- Another player's move adds a Past moves entry; if we're
                                                  -- watching that match, keep the list pinned to the bottom when
                                                  -- it already was (mirrors the conversation view).
                                                  case gameChange of
                                                    Game.LocalChange_WordSpellingGame matchId (WordSpellingGame.Action _) ->
                                                        case FrontendExtra.currentGamesTab local model.route of
                                                            Just gamesTab ->
                                                                if gamesTab.guildOrDmId == guildOrDmId && gamesTab.maybeMatchId == Just matchId then
                                                                    Scroll.toBottomOfChannelIfAtBottom
                                                                        WordSpellingGame.pastWordsContainerId
                                                                        SetScrollToBottom
                                                                        (case updatedGameModel of
                                                                            Just gameModel3 ->
                                                                                Game.wordSpellingScrollPosition matchId gameModel3

                                                                            Nothing ->
                                                                                ScrolledToBottom
                                                                        )

                                                                else
                                                                    Command.none

                                                            Nothing ->
                                                                Command.none

                                                    _ ->
                                                        Command.none
                                                ]
                                            )

                                        _ ->
                                            ( loggedIn2, Command.none )

                                _ ->
                                    ( loggedIn2, Command.none )
                    in
                    ( loggedIn4
                    , Command.batch
                        [ cmd
                        , GuildColumn.unreadNotificationCount local |> Ports.setAppBadge
                        ]
                    )
                )
                model

        TwoFactorAuthenticationToFrontend toFrontend2 ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn
                        | twoFactor = TwoFactorAuthentication.updateFromBackend toFrontend2 loggedIn.twoFactor
                      }
                    , Command.none
                    )
                )
                model

        MessagesToUpgradeResponse id messages ->
            FrontendExtra.updateLoggedIn (startUpgradingMessages id messages) model

        AiChatToFrontend aiChatToFrontend ->
            let
                ( newAiChatModel, cmd ) =
                    AiChat.updateFromBackend aiChatToFrontend model.aiChatModel
            in
            ( { model | aiChatModel = newAiChatModel }, Command.map AiChatToBackend AiChatMsg cmd )

        YouConnected clientId ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn | isReloading = True }
                    , Lamdera.sendToBackend (ReloadDataRequest (routeToInitialDataRequest model.route))
                    )
                )
                { model | clientId = clientId }

        PeerToPeerDownloadResponse uploader peerToPeerId maybeUrl ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    case maybeUrl of
                        Just url ->
                            ( FrontendExtra.mapPeerToPeer
                                (\peerToPeer ->
                                    { peerToPeer | downloads = SeqDict.remove ( uploader, peerToPeerId ) peerToPeer.downloads }
                                )
                                loggedIn
                            , Effect.File.Download.url url
                            )

                        Nothing ->
                            ( FrontendExtra.mapPeerToPeer
                                (\peerToPeer ->
                                    { peerToPeer
                                        | downloads =
                                            SeqDict.insert
                                                ( uploader, peerToPeerId )
                                                PeerToPeer.UploaderOffline
                                                peerToPeer.downloads
                                    }
                                )
                                loggedIn
                            , Command.none
                            )
                )
                model

        PeerToPeerSendFileRequest peerToPeerId url ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    let
                        peerToPeer : PeerToPeer.Model
                        peerToPeer =
                            (Local.model loggedIn.localState).localUser.peerToPeer

                        sending : Int
                        sending =
                            SeqDict.get peerToPeerId peerToPeer.sending |> Maybe.withDefault 0
                    in
                    case SeqDict.get peerToPeerId peerToPeer.shared of
                        Just shared ->
                            if sending < PeerToPeer.maxSendsAtOnce then
                                ( FrontendExtra.mapPeerToPeer
                                    (\peerToPeer2 ->
                                        { peerToPeer2 | sending = SeqDict.insert peerToPeerId (sending + 1) peerToPeer2.sending }
                                    )
                                    loggedIn
                                , PeerToPeer.sendFile (SentPeerToPeerFile peerToPeerId) url shared.file
                                )

                            else
                                ( loggedIn, Command.none )

                        Nothing ->
                            ( loggedIn, Command.none )
                )
                model

        ReloadDataResponse reloadData ->
            case reloadData of
                Ok loginData ->
                    FrontendExtra.updateLoggedIn
                        (\loggedIn ->
                            let
                                local : LocalState
                                local =
                                    Local.model loggedIn.localState

                                localState : Local LocalMsg LocalState
                                localState =
                                    FrontendExtra.loginDataToLocalState
                                        model.startupData
                                        local.localUser.decryptedMessages
                                        local.localUser.peerToPeer
                                        (FrontendExtra.encryptedBacklog loggedIn.e2eeKeysOnThisDevice loginData.dmChannels)
                                        model.emojiData
                                        loginData
                                        |> Local.init
                            in
                            ( { loggedIn | localState = localState, isReloading = False }
                            , Command.batch
                                [ GuildColumn.unreadNotificationCount (Local.model localState) |> Ports.setAppBadge

                                -- The files were shared with the connection that just closed.
                                , SeqDict.toList local.localUser.peerToPeer.shared
                                    |> List.map
                                        (\( peerToPeerId, shared ) ->
                                            SharePeerToPeerFileRequest peerToPeerId shared.sharedFile
                                                |> Lamdera.sendToBackend
                                        )
                                    |> Command.batch
                                , case local.calls.currentRoom of
                                    -- The backend dropped us from the call when the old connection closed,
                                    -- while the call itself carried on, so it's rejoined under the new connection.
                                    Just roomId ->
                                        Call.startCallCmd roomId local.localUser.session.userId model.clientId loggedIn.voiceChat

                                    Nothing ->
                                        Command.none
                                ]
                            )
                        )
                        model

                Err () ->
                    FrontendExtra.logout model

        LinkDiscordResponse result ->
            case model.loginStatus of
                LoggedIn loggedIn ->
                    case ( model.route, loggedIn.userOptions ) of
                        ( LinkDiscord _, Nothing ) ->
                            case result of
                                Ok () ->
                                    FrontendExtra.openUserOptionsAndExpandContainer UserOption_Discord model

                                Err LinkDiscordLimitReached ->
                                    ( { model | loginStatus = LoggedIn loggedIn }
                                    , FrontendExtra.routeReplace model (LinkDiscord (Err LinkDiscordLimitReachedError))
                                    )

                                Err (LinkDiscordHttpError _) ->
                                    ( { model | loginStatus = LoggedIn loggedIn }
                                    , FrontendExtra.routeReplace model (LinkDiscord (Err LinkDiscordServerError))
                                    )

                        _ ->
                            ( model, Command.none )

                NotLoggedIn _ ->
                    ( model, Command.none )

        LinkSlackResponse result ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( { loggedIn
                        | userOptions =
                            Maybe.map (\userOptions -> { userOptions | linkSlackResult = Just result }) loggedIn.userOptions
                      }
                    , Command.none
                    )
                )
                model

        ProfilePictureEditorToFrontend imageEditorToFrontend ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    case imageEditorToFrontend of
                        ImageEditor.ChangeUserAvatarResponse ->
                            ( { loggedIn | profilePictureEditor = ImageEditor.init }, Command.none )

                        ImageEditor.ChangeGuildIconResponse _ ->
                            ( { loggedIn | guildIconEditor = Nothing }, Command.none )
                )
                model

        GetPublicGoMatchResponse result ->
            ( { model
                | publicGoMatch =
                    case result of
                        Ok ok ->
                            PublicGoMatch_Loaded
                                { setup = ok.setup
                                , actions = ok.actions
                                , cache = Go.foldActions ok.setup ok.actions
                                , creatorUser = ok.creatorUser
                                , joinedUser = ok.joinedUser
                                }
                                Go.initGame

                        Err () ->
                            PublicGoMatch_Missing
              }
            , Command.none
            )

        ExportChannelResponse { fileName, json } ->
            ( model, Effect.File.Download.string fileName "application/json" json )

        ImportChannelResponse guildId result ->
            FrontendExtra.updateLoggedIn
                (\loggedIn ->
                    ( Pages.Guild.setImportChannelStatus
                        guildId
                        (case result of
                            Ok { encryptedMessages } ->
                                ImportedChannel { encryptedMessages = encryptedMessages }

                            Err error ->
                                ImportChannelFailed error
                        )
                        (Local.model loggedIn.localState)
                        loggedIn
                    , Command.none
                    )
                )
                model


view : AudioData -> FrontendModel_ -> Browser.Document FrontendMsg_
view _ model =
    { title = "at-chat"
    , body =
        [ case model of
            Loading loading ->
                (case loading.loginStatus of
                    LoadingData ->
                        [ Html.div [ Html.Attributes.id "loading" ] []
                        , MyUi.css
                        ]

                    LoadSuccess _ ->
                        case loading.time of
                            Just _ ->
                                -- Make sure all of these error messages are slightly different so we know which branch was reached
                                [ Html.text "Something isn't working."
                                ]

                            Nothing ->
                                [ Html.text "Something went wrong"
                                ]

                    LoadError ->
                        [ Html.text "Something went wrong when loading the page."
                        ]
                )
                    |> Html.span []

            Loaded loaded ->
                let
                    isMobile =
                        MyUi.isMobile loaded

                    requiresLogin : (LoggedIn2 -> LocalState -> Element FrontendMsg_) -> Html FrontendMsg_
                    requiresLogin page =
                        case loaded.loginStatus of
                            LoggedIn loggedIn ->
                                let
                                    local =
                                        Local.model loggedIn.localState
                                in
                                FrontendExtra.layout
                                    loaded
                                    [ case ( Route.toOverlay loaded.route, loggedIn.userOptions ) of
                                        ( Just Route.UserOptionsOverlay, Just userOptions ) ->
                                            UserOptions.view
                                                loaded.windowSize
                                                loggedIn.textInputFocus
                                                loaded.time
                                                local
                                                loggedIn
                                                loaded
                                                userOptions
                                                |> Ui.inFront

                                        _ ->
                                            Ui.noAttr
                                    , if Route.toOverlay loaded.route == Just Route.SearchOverlay then
                                        SearchOverlay.view
                                            isMobile
                                            loggedIn.searchOverlayQuery
                                            loggedIn.searchOverlaySelection
                                            (SearchOverlay.search loggedIn.searchOverlayQuery local)
                                            |> Ui.inFront

                                      else
                                        Ui.noAttr
                                    , case ( local.localUser.user.deleteAccountAt, Route.toOverlay loaded.route ) of
                                        ( Just _, Just Route.UserOptionsOverlay ) ->
                                            Ui.noAttr

                                        ( Just deleteAt, _ ) ->
                                            if loggedIn.accountDeletionBannerClosed then
                                                Ui.noAttr

                                            else
                                                FrontendExtra.accountDeletionBanner
                                                    local.localUser.safeAreaInsetTop
                                                    loaded.time
                                                    deleteAt
                                                    |> Ui.inFront

                                        ( Nothing, _ ) ->
                                            Ui.noAttr
                                    , case loggedIn.externalLinkWarning of
                                        Just url ->
                                            FrontendExtra.externalLinkWarning
                                                local.localUser.user.domainWhitelist
                                                isMobile
                                                url
                                                |> Ui.inFront

                                        Nothing ->
                                            Ui.noAttr
                                    , case loggedIn.showNewPrivateKey of
                                        Just privateKey ->
                                            FrontendExtra.newPrivateKeyWarning
                                                isMobile
                                                loaded
                                                local.localUser.user.email
                                                privateKey
                                                |> Ui.inFront

                                        Nothing ->
                                            Ui.noAttr
                                    , if loggedIn.isReloading then
                                        Ui.el
                                            [ Ui.background MyUi.background1
                                            , Ui.padding 8
                                            , Ui.width Ui.shrink
                                            , Ui.border 1
                                            , Ui.borderColor MyUi.border1
                                            , Ui.alignBottom
                                            , Ui.centerX
                                            ]
                                            (Ui.text "Reloading...")
                                            |> Ui.inFront

                                      else
                                        Ui.noAttr
                                    , -- elm-ui draws later inFront elements underneath earlier ones, and this
                                      -- has to be above the video tiles
                                      Call.recordingNoticeView local.localUser loaded.time local.calls
                                        |> Ui.map VoiceChatMsg
                                        |> Ui.inFront
                                    , Call.recordingUploadView local.localUser loggedIn.voiceChat |> Ui.inFront
                                    , Call.videoNodes
                                        local.localUser
                                        loaded
                                        loggedIn
                                        local.calls
                                        |> Html.map VoiceChatMsg
                                        |> Ui.html
                                        |> Ui.inFront
                                    ]
                                    (page loggedIn local)

                            NotLoggedIn notLoggedIn ->
                                LoginForm.view
                                    notLoggedIn.textInputFocus
                                    (Maybe.withDefault LoginForm.init notLoggedIn.loginForm)
                                    loaded.windowSize
                                    loaded.startupData.safeAreaInsetTop
                                    loaded.startupData.pwaStatus
                                    loaded.startupData.userAgent.browser
                                    |> Ui.map LoginFormMsg
                                    |> FrontendExtra.layout loaded
                                        [ Ui.background MyUi.background3
                                        , Ui.inFront (Pages.Home.header isMobile loaded.startupData.safeAreaInsetTop loaded.route loaded.loginStatus)
                                        ]
                in
                case loaded.route of
                    HomePageRoute _ ->
                        case loaded.loginStatus of
                            LoggedIn _ ->
                                requiresLogin
                                    (\loggedIn local ->
                                        Pages.Guild.homePageLoggedInView NoDmChannelSelected loaded loggedIn local
                                    )

                            NotLoggedIn notLoggedIn ->
                                FrontendExtra.layout
                                    loaded
                                    [ Ui.background MyUi.background3 ]
                                    (Ui.el
                                        [ Ui.inFront (Pages.Home.header isMobile loaded.startupData.safeAreaInsetTop loaded.route loaded.loginStatus)
                                        , Ui.height Ui.fill
                                        ]
                                        (case notLoggedIn.loginForm of
                                            Just loginForm2 ->
                                                LoginForm.view
                                                    notLoggedIn.textInputFocus
                                                    loginForm2
                                                    loaded.windowSize
                                                    loaded.startupData.safeAreaInsetTop
                                                    loaded.startupData.pwaStatus
                                                    loaded.startupData.userAgent.browser
                                                    |> Ui.map LoginFormMsg

                                            Nothing ->
                                                Ui.Lazy.lazy Pages.Home.view loaded
                                        )
                                    )

                    AdminRoute _ ->
                        case ( loaded.loginStatus, loaded.loginType ) of
                            -- The backend can't email a login code to anyone when it has no
                            -- Postmark API key, so offer the recovery password instead. It's only
                            -- shown here to keep it off the normal login page.
                            ( NotLoggedIn notLoggedIn, LoginWithRecoveryPassword ) ->
                                RecoveryLogin.view notLoggedIn.recoveryLogin
                                    |> Ui.map RecoveryLoginMsg
                                    |> FrontendExtra.layout loaded
                                        [ Ui.background MyUi.background3
                                        , Ui.inFront (Pages.Home.header isMobile loaded.startupData.safeAreaInsetTop loaded.route loaded.loginStatus)
                                        ]

                            _ ->
                                requiresLogin
                                    (\loggedIn local ->
                                        case local.adminData of
                                            IsAdmin adminData ->
                                                Pages.Admin.view
                                                    (MyUi.isMobile loaded)
                                                    loaded.versionNumber
                                                    loaded.time
                                                    local
                                                    adminData
                                                    loggedIn.admin
                                                    |> Ui.map AdminPageMsg

                                            IsAdminButDataNotLoaded ->
                                                Ui.text "Loading admin page..."

                                            _ ->
                                                errorPage loaded "Admin access required to view this page"
                                    )

                    NewGuildRoute ->
                        requiresLogin
                            (\loggedIn _ ->
                                Maybe.withDefault Pages.Guild.newGuildFormInit loggedIn.newGuildForm
                                    |> Pages.Guild.newGuildFormView loaded.startupData.safeAreaInsetTop
                            )

                    AiChatRoute ->
                        requiresLogin
                            (\_ local ->
                                case local.adminData of
                                    IsNotAdmin ->
                                        errorPage loaded "Admin access required to view this page"

                                    _ ->
                                        AiChat.view loaded.windowSize loaded.startupData.safeAreaInsetTop loaded.startupData.safeAreaInsetBottom loaded.aiChatModel
                                            |> Ui.map AiChatMsg
                                            |> Ui.el
                                                [ Ui.height Ui.fill
                                                , if
                                                    (loaded.aiChatModel.chatHistory == "")
                                                        && (loaded.aiChatModel.message == "")
                                                        && MyUi.isMobile loaded
                                                        && (loaded.startupData.pwaStatus == BrowserView)
                                                  then
                                                    Ui.inFront
                                                        (Ui.el
                                                            [ Ui.centerX
                                                            , Ui.centerY
                                                            , Ui.widthMax 380
                                                            , Ui.padding 16
                                                            ]
                                                            (LoginForm.mobileWarning
                                                                loaded.windowSize
                                                                loaded.startupData.userAgent.browser
                                                            )
                                                        )

                                                  else
                                                    Ui.noAttr
                                                ]
                            )

                    GuildRoute guildId maybeChannelId _ _ ->
                        requiresLogin (Pages.Guild.guildView loaded guildId maybeChannelId)

                    DiscordGuildRoute data ->
                        requiresLogin (Pages.Guild.discordGuildView loaded data)

                    DmRoute dmRoute ->
                        requiresLogin
                            (Pages.Guild.homePageLoggedInView (SelectedDmChannel dmRoute) loaded)

                    TextEditorRoute ->
                        requiresLogin
                            (\_ local ->
                                TextEditor.view
                                    loaded.startupData.safeAreaInsetTop
                                    loaded.startupData.safeAreaInsetBottom
                                    local.localUser.session.userId
                                    local.textEditor
                                    |> Ui.map TextEditorMsg
                            )

                    PrivacyRoute ->
                        case loaded.loginStatus of
                            NotLoggedIn { loginForm, textInputFocus } ->
                                case loginForm of
                                    Just loginForm2 ->
                                        LoginForm.view
                                            textInputFocus
                                            loginForm2
                                            loaded.windowSize
                                            loaded.startupData.safeAreaInsetTop
                                            loaded.startupData.pwaStatus
                                            loaded.startupData.userAgent.browser
                                            |> Ui.map LoginFormMsg
                                            |> FrontendExtra.layout loaded
                                                [ Ui.background MyUi.background3
                                                , Ui.inFront (Pages.Home.header isMobile loaded.startupData.safeAreaInsetTop loaded.route loaded.loginStatus)
                                                ]

                                    Nothing ->
                                        privacyPage isMobile loaded

                            LoggedIn _ ->
                                privacyPage isMobile loaded

                    DiscordDmRoute routeData ->
                        requiresLogin
                            (Pages.Guild.homePageLoggedInView (SelectedDiscordDmChannel routeData) loaded)

                    SlackWorkspaceRoute routeData ->
                        requiresLogin (Pages.Guild.slackWorkspaceView loaded routeData)

                    SlackDmRoute routeData ->
                        requiresLogin
                            (Pages.Guild.homePageLoggedInView (SelectedSlackDmChannel routeData) loaded)

                    LinkDiscord result ->
                        FrontendExtra.layout
                            loaded
                            [ Ui.contentCenterX, Ui.contentCenterY ]
                            (case ( loaded.loginStatus, result ) of
                                ( NotLoggedIn notLoggedIn, Ok _ ) ->
                                    Ui.column
                                        [ Ui.spacing 32 ]
                                        [ Ui.el
                                            [ Ui.Font.size 20, Ui.Font.center, Ui.widthMax 400, Ui.centerX ]
                                            (Ui.text "You aren't logged in here. Please log in and then we can link your Discord account.")
                                        , LoginForm.view
                                            notLoggedIn.textInputFocus
                                            (Maybe.withDefault LoginForm.init notLoggedIn.loginForm)
                                            loaded.windowSize
                                            loaded.startupData.safeAreaInsetTop
                                            -- Don't show PWA warning on this login screen
                                            InstalledPwa
                                            loaded.startupData.userAgent.browser
                                            |> Ui.map LoginFormMsg
                                        ]

                                ( LoggedIn _, Ok _ ) ->
                                    Ui.text "Linking..."

                                ( _, Err error ) ->
                                    errorPage
                                        loaded
                                        (case error of
                                            LinkDiscordExpired ->
                                                discordLinkExpiredText

                                            LinkDiscordServerError ->
                                                discordLinkServerErrorText

                                            LinkDiscordInvalidData ->
                                                "Failed to link your Discord account due to some problem with the bookmarklet"

                                            LinkDiscordLimitReachedError ->
                                                discordLinkLimitReachedText
                                        )
                            )

                    PublicGoMatchRoute _ ->
                        FrontendExtra.layout
                            loaded
                            [ Ui.background MyUi.background3, Ui.contentCenterX, Ui.contentCenterY ]
                            (case loaded.publicGoMatch of
                                PublicGoMatch_Loaded data gameModel ->
                                    Go.spectatorView loaded.time loaded.windowSize data gameModel
                                        |> Ui.map GoSpectatorMsg
                                        |> Ui.el
                                            [ Ui.htmlAttribute (Html.Attributes.id "public_go_container")
                                            , Ui.centerX
                                            , Ui.centerY
                                            , Ui.width Ui.shrink
                                            ]

                                PublicGoMatch_Missing ->
                                    errorPage loaded goMatchNotFoundText

                                PublicGoMatch_Loading ->
                                    Ui.el
                                        [ Ui.centerX, Ui.centerY, Ui.htmlAttribute (Html.Attributes.id "public_go_loading") ]
                                        (Ui.text "Loading match...")

                                PublicGoMatch_NotLoaded ->
                                    errorPage loaded "Something went wrong when loading Go match"
                            )
        ]
    }


privacyPage : Bool -> LoadedFrontend -> Html FrontendMsg_
privacyPage isMobile loaded =
    FrontendExtra.layout
        loaded
        [ Ui.background MyUi.background3
        , Ui.inFront (Pages.Home.header isMobile loaded.startupData.safeAreaInsetTop loaded.route loaded.loginStatus)
        ]
        (Ui.el
            [ MyUi.notoSans
            , Ui.scrollable
            , Ui.heightMin 0
            , Ui.paddingWith { left = 0, right = 0, top = 64, bottom = 32 }
            ]
            (Pages.Privacy.view FrontendNoOp |> Ui.el [ Ui.centerX, Ui.widthMax 1000, Ui.paddingXY 16 32 ])
        )


errorPage : LoadedFrontend -> String -> Element FrontendMsg_
errorPage model text =
    Ui.el
        [ Ui.inFront (Pages.Home.header (MyUi.isMobile model) model.startupData.safeAreaInsetTop model.route model.loginStatus)
        , Ui.height Ui.fill
        ]
        (Ui.column
            [ Ui.centerY, Ui.spacing 16 ]
            [ Ui.el [ Ui.width Ui.shrink, Ui.centerX ] (Ui.text text)
            , Ui.el
                [ Ui.width Ui.shrink, Ui.centerX ]
                (MyUi.simpleButton
                    (Dom.id "frontend_goToHomepage")
                    (PressedLink (HomePageRoute Nothing))
                    (Ui.text "Go to homepage")
                )
            ]
        )


routeToInitialDataRequest : Route -> InitialLoadRequest
routeToInitialDataRequest route =
    case route of
        GuildRoute guildId (ChannelRoute channelId threadRoute tab) _ _ ->
            InitialLoadRequested_Guild
                guildId
                channelId
                (case threadRoute of
                    ViewThreadWithFriends threadMessageId _ _ ->
                        ViewThread threadMessageId

                    NoThreadWithFriends _ _ ->
                        NoThread
                )
                tab

        DmRoute { channelId, threadRoute, tab } ->
            InitialLoadRequested_Dm
                channelId
                (case threadRoute of
                    ViewThreadWithFriends threadMessageId _ _ ->
                        ViewThread threadMessageId

                    NoThreadWithFriends _ _ ->
                        NoThread
                )
                tab

        DiscordGuildRoute data ->
            case data.channelRoute of
                DiscordChannel_ChannelRoute channelId threadRoute _ ->
                    InitialLoadRequested_DiscordGuild
                        data.currentDiscordUserId
                        data.guildId
                        channelId
                        (case threadRoute of
                            ViewThreadWithFriends threadMessageId _ _ ->
                                ViewThread threadMessageId

                            NoThreadWithFriends _ _ ->
                                NoThread
                        )

                _ ->
                    InitialLoadRequested_None

        DiscordDmRoute data ->
            InitialLoadRequested_DiscordDm data.currentDiscordUserId data.channelId

        AdminRoute { highlightLog } ->
            InitialLoadRequested_Admin
                (case highlightLog of
                    Just highlightLog2 ->
                        Just (Pagination.itemToPageId highlightLog2).pageId

                    Nothing ->
                        Nothing
                )

        _ ->
            InitialLoadRequested_None


{-| Whatever is being scrolled to has only just been added, so it isn't in the page until the
next render. The sleep lets that happen before we go looking for it.
-}
scrollElementToTop : Game.ScrollTo -> Command FrontendOnly ToBackend FrontendMsg_
scrollElementToTop { container, target } =
    Scroll.smoothScrollToTopOf container target
        |> Task.attempt (\_ -> SetScrollToBottom)


handleGameOutMsgs :
    List Game.OutMsg
    -> LoadedFrontend
    -> ( LoadedFrontend, List (Command FrontendOnly ToBackend FrontendMsg_) )
handleGameOutMsgs outMsgs model =
    List.foldl
        (\outMsg ( model2, cmds ) ->
            case outMsg of
                Game.CopyText text ->
                    let
                        ( copyModel, copyCmd ) =
                            copyText text model2
                    in
                    ( copyModel, copyCmd :: cmds )

                Game.OutSelectMatch newSelected ->
                    let
                        ( pushModel, pushCmd ) =
                            FrontendExtra.routePush
                                model2
                                (Route.setChannelHeaderTab (Just (ChannelHeaderTab_Games newSelected Nothing)) model2.route)
                    in
                    ( pushModel, pushCmd :: cmds )

                Game.OutReplyToGame matchId repliedToGame ->
                    let
                        ( replyModel, replyCmd ) =
                            FrontendExtra.updateLoggedIn
                                (\loggedIn ->
                                    case Route.toGuildOrDmId (Local.model loggedIn.localState).localUser.session.userId model2.route of
                                        Just ( guildOrDmId, _ ) ->
                                            ( { loggedIn
                                                | replyTo =
                                                    SeqDict.insert
                                                        ( guildOrDmId, NoThread )
                                                        (Message.RepliedToGame matchId repliedToGame)
                                                        loggedIn.replyTo
                                              }
                                            , FrontendExtra.setFocus model2 Pages.Guild.channelTextInputId
                                            )

                                        Nothing ->
                                            ( loggedIn, Command.none )
                                )
                                model2
                    in
                    ( replyModel, replyCmd :: cmds )

                Game.OutLocalChange _ ->
                    ( model2, cmds )

                Game.ScrollToBottom htmlId ->
                    ( model2, Scroll.toBottomOfChannel htmlId SetScrollToBottom :: cmds )

                Game.SmoothScrollTo scrollTo ->
                    ( model2, scrollElementToTop scrollTo :: cmds )

                Game.SaveSheepGameQuestions _ ->
                    ( model2, cmds )

                Game.SaveSheepGameQuestionsAfterDelay guildOrDmId counter ->
                    ( model2
                    , (Process.sleep Game.sheepGameQuestionsSaveDelay
                        |> Task.perform (\() -> CheckedSheepGameQuestionsDebounce guildOrDmId counter)
                      )
                        :: cmds
                    )

                Game.SaveSheepGameInputAfterDelay guildOrDmId matchId input counter ->
                    ( model2
                    , (Process.sleep Game.sheepGameInputSaveDelay
                        |> Task.perform (\() -> CheckedSheepGameSaveDebounce guildOrDmId matchId input counter)
                      )
                        :: cmds
                    )

                Game.SelectSheepGameFilesToAttach input ->
                    ( model2
                    , Effect.File.Select.files
                        []
                        (\file files ->
                            List.Nonempty.Nonempty file files
                                |> Game.sheepGameFilesToAttach input
                                |> GameMsg
                        )
                        :: cmds
                    )

                Game.UploadSheepGameAttachedFiles input files ->
                    ( model2
                    , (List.Nonempty.toList files
                        |> List.map
                            (\( fileId, file ) ->
                                FileStatus.uploadGameFile
                                    (\result -> Game.sheepGameFileUploaded input fileId result |> GameMsg)
                                    (SheepGame.attachedFileTrackerId input fileId)
                                    file
                            )
                        |> Command.batch
                      )
                        :: cmds
                    )

                Game.CancelSheepGameAttachedFileUpload input fileId ->
                    ( model2
                    , Http.cancel (SheepGame.attachedFileTrackerId input fileId) :: cmds
                    )

                Game.ShowSheepGameAttachedFileInfo fileData ->
                    let
                        ( infoModel, infoCmd ) =
                            FrontendExtra.updateLoggedIn
                                (\loggedIn -> ( { loggedIn | showFileToUploadInfo = Just fileData }, Command.none ))
                                model2
                    in
                    ( infoModel, infoCmd :: cmds )

                Game.FetchWordDefinition word ->
                    ( model2
                    , Http.get
                        { url = WordSpellingGame.definitionApiUrl word
                        , expect =
                            Http.expectJson
                                (\result ->
                                    GameMsg (Game.WordSpellingGameMsg (WordSpellingGame.GotWordDefinition word result))
                                )
                                WordSpellingGame.decodeDefinition
                        }
                        :: cmds
                    )

                Game.OpenSheepGameReactionEmojiSelector guildOrDmId matchId target ->
                    let
                        ( selectorModel, selectorCmd ) =
                            FrontendExtra.updateLoggedIn
                                (\loggedIn ->
                                    let
                                        emojiSelectorModel : Emoji.Model
                                        emojiSelectorModel =
                                            loggedIn.emojiSelector
                                    in
                                    ( { loggedIn
                                        | showEmojiSelector =
                                            EmojiSelectorForSheepGameReaction guildOrDmId matchId target
                                        , emojiSelector =
                                            { emojiSelectorModel | searchText = "", category = Emoji.selectorInit.category }
                                      }
                                    , if MyUi.isMobile model2 then
                                        Command.none

                                      else
                                        Dom.focus Emoji.searchInputId |> Task.attempt (\_ -> SetFocus)
                                    )
                                )
                                model2
                    in
                    ( selectorModel, selectorCmd :: cmds )

                Game.OpenWordSpellingGameReactionEmojiSelector guildOrDmId matchId target ->
                    let
                        ( selectorModel, selectorCmd ) =
                            FrontendExtra.updateLoggedIn
                                (\loggedIn ->
                                    let
                                        emojiSelectorModel : Emoji.Model
                                        emojiSelectorModel =
                                            loggedIn.emojiSelector
                                    in
                                    ( { loggedIn
                                        | showEmojiSelector =
                                            EmojiSelectorForWordSpellingGameReaction guildOrDmId matchId target
                                        , emojiSelector =
                                            { emojiSelectorModel | searchText = "", category = Emoji.selectorInit.category }
                                      }
                                    , if MyUi.isMobile model2 then
                                        Command.none

                                      else
                                        Dom.focus Emoji.searchInputId |> Task.attempt (\_ -> SetFocus)
                                    )
                                )
                                model2
                    in
                    ( selectorModel, selectorCmd :: cmds )

                Game.ShowSheepGameImage { fileUrl, imageSize } ->
                    ( { model2 | imageViewer = Just (ImageViewer.init { url = fileUrl, imageSize = imageSize }) }
                    , cmds
                    )

                Game.OpenSheepGameEmojiSelector input ->
                    ( model2
                    , Task.attempt
                        (GotPositionForEmojiSelector_SheepGameInput input)
                        (Dom.getElement (SheepGame.inputContainerId input))
                        :: cmds
                    )

                Game.SetFocus htmlId ->
                    ( model2, FrontendExtra.setFocus model2 htmlId :: cmds )
        )
        ( model, [] )
        outMsgs


rememberDecryptManyRequest : PendingDecryptedManyMessages -> EncryptionRequests -> EncryptionRequests
rememberDecryptManyRequest pending requests =
    { requests
        | pendingDecryptedManyMessages =
            SeqDict.insert requests.nextDecryptManyRequestId pending requests.pendingDecryptedManyMessages
        , nextDecryptManyRequestId = Id.increment requests.nextDecryptManyRequestId
    }


rememberEncryptManyRequests :
    List ( Id EncryptManyRequestId, OldMessagesToEncrypt )
    -> EncryptionRequests
    -> EncryptionRequests
rememberEncryptManyRequests conversations requests =
    { requests
        | pendingEncryptedManyMessages =
            List.foldl
                (\( requestId, conversation ) dict -> SeqDict.insert requestId conversation dict)
                requests.pendingEncryptedManyMessages
                conversations
        , nextEncryptManyRequestId =
            Id.fromInt (Id.toInt requests.nextEncryptManyRequestId + List.length conversations)
    }


{-| The two share a counter, so an id belongs to at most one of them and forgetting it from
both is what happens either way.
-}
forgetEncryptRequest : Id Encryption.EncryptRequestId -> EncryptionRequests -> EncryptionRequests
forgetEncryptRequest requestId requests =
    { requests | pendingEncryptedEdits = SeqDict.remove requestId requests.pendingEncryptedEdits }


{-| Deleting an attachment cancels its upload, but there is nothing to cancel while the
browser still has the file, so the ciphertext for one that has since been deleted is
dropped rather than uploaded.
-}
stillAttached : LoggedIn2 -> PendingEncryptedFile -> Maybe PendingEncryptedFile
stillAttached loggedIn pending =
    case
        SeqDict.get pending.guildOrDmId loggedIn.filesToUpload
            |> Maybe.andThen (NonemptyDict.get pending.fileId)
    of
        Just _ ->
            Just pending

        Nothing ->
            Nothing


{-| The size recorded when the file was picked is the plaintext size, which the progress
bar would then never reach. The ciphertext is what actually gets sent, so its width is
what the bar counts up to.
-}
fileEncrypted :
    { key : Bytes, data : Bytes, thumbnail : Maybe Bytes, measured : Maybe FileStatus.MeasuredFile }
    -> FileStatus
    -> FileStatus
fileEncrypted encrypted fileStatus =
    case fileStatus of
        FileUploading fileName fileSize contentType _ ->
            FileUploading
                fileName
                { fileSize | size = Bytes.width encrypted.data }
                contentType
                (FileStatus.IsEncrypted
                    (FileStatus.aesPrivateKey encrypted.key)
                    (case encrypted.thumbnail of
                        Just _ ->
                            FileStatus.HasEncryptedThumbnail

                        Nothing ->
                            FileStatus.NoEncryptedThumbnail
                    )
                )

        FileUploaded _ ->
            fileStatus

        FilePeerToPeer _ ->
            fileStatus

        FileError _ _ _ _ _ ->
            fileStatus


forgetEncryptFileRequest : Id Encryption.EncryptFileRequestId -> EncryptionRequests -> EncryptionRequests
forgetEncryptFileRequest requestId requests =
    { requests | pendingEncryptedFiles = SeqDict.remove requestId requests.pendingEncryptedFiles }


{-| Ciphertexts for a whole conversation that is being encrypted after the fact, which is
the other thing that goes over as many messages at once.
-}
manyMessagesEncrypted :
    Id EncryptManyRequestId
    -> List (Encryption.EncryptedData (MessageContent (Id UserId) (Id ChannelId)))
    -> LoadedFrontend
    -> LoggedIn2
    -> ( LoggedIn2, Command FrontendOnly ToBackend FrontendMsg_ )
manyMessagesEncrypted requestId encrypted model loggedIn =
    case SeqDict.get requestId loggedIn.encryptionRequests.pendingEncryptedManyMessages of
        Just pending ->
            let
                pairs :
                    List
                        ( ( ThreadRouteWithMessage, MessageContent (Id UserId) (Id ChannelId) )
                        , Encryption.EncryptedData (MessageContent (Id UserId) (Id ChannelId))
                        )
                pairs =
                    List.map2
                        Tuple.pair
                        pending.messages
                        encrypted
            in
            FrontendExtra.handleLocalChange
                model.time
                (List.map
                    (\( ( threadRoute, content ), encryptedData ) ->
                        ( threadRoute
                        , FileStatus.storedFiles content.attachedFiles
                            |> SeqDict.values
                            |> List.map .fileHash
                            |> SeqSet.fromList
                        , encryptedData
                        )
                    )
                    pairs
                    |> Local_EncryptOldMessages pending.id
                    |> Just
                )
                (FrontendExtra.fileDecryptedMessages
                    (List.map
                        (\( ( _, contentAndEmbeds ), encryptedData ) ->
                            ( Encryption.hash encryptedData, Ok contentAndEmbeds )
                        )
                        pairs
                    )
                    (FrontendExtra.mapEncryptionRequests
                        (forgetEncryptManyRequest requestId)
                        loggedIn
                    )
                )
                (FrontendExtra.storeDecryptedFileKeys
                    (List.map
                        (\( ( _, contentAndEmbeds ), _ ) -> Ok contentAndEmbeds)
                        pairs
                    )
                )

        Nothing ->
            ( loggedIn, Command.none )


forgetEncryptManyRequest : Id EncryptManyRequestId -> EncryptionRequests -> EncryptionRequests
forgetEncryptManyRequest requestId requests =
    { requests
        | pendingEncryptedManyMessages = SeqDict.remove requestId requests.pendingEncryptedManyMessages
        , pendingEncryptedMessages = SeqDict.remove requestId requests.pendingEncryptedMessages
    }


type alias OldMessagesToEncrypt =
    { id : Viewing_DmId
    , messages : List ( ThreadRouteWithMessage, MessageContent (Id UserId) (Id ChannelId) )
    }


messagesNeedingEncryption :
    Id EncryptManyRequestId
    -> LocalChange
    -> List ( Id EncryptManyRequestId, OldMessagesToEncrypt )
messagesNeedingEncryption nextRequestId localChange =
    case localChange of
        Local_SetPublicKey _ (FilledInByBackend conversations) ->
            conversationsToEncrypt nextRequestId conversations

        Local_AcceptE2ee _ _ (FilledInByBackend conversations) ->
            conversationsToEncrypt nextRequestId conversations

        _ ->
            []


{-| A new message can arrive with the message it replied to, which then needs decrypting
for the reply preview to say anything.
-}
decryptRepliedTo :
    Viewing_DmId
    -> RepliedToData
    -> LocalState
    -> LoggedIn2
    -> ( LoggedIn2, Command FrontendOnly ToBackend FrontendMsg_ )
decryptRepliedTo id repliedToData local loggedIn =
    let
        maybeContent : Maybe (Encryption.EncryptedData (MessageContent (Id UserId) (Id ChannelId)))
        maybeContent =
            case repliedToData of
                NoReplyData ->
                    Nothing

                RepliedToMessage message ->
                    encryptedContent message

                RepliedToThreadMessage message ->
                    encryptedContent message

                RepliedToGame _ ->
                    Nothing
    in
    case maybeContent of
        Just content ->
            if SeqDict.member (Encryption.hash content) local.localUser.decryptedMessages then
                ( loggedIn, Command.none )

            else
                ( FrontendExtra.mapEncryptionRequests
                    (rememberDecryptManyRequest { messageHashes = [ Encryption.hash content ], shiftScrollFrom = Nothing })
                    loggedIn
                , Encryption.decryptManyMessages loggedIn.encryptionRequests.nextDecryptManyRequestId id [ content ]
                )

        Nothing ->
            ( loggedIn, Command.none )


encryptedContent : Message messageId userId channelId -> Maybe (Encryption.EncryptedData (MessageContent userId (Id ChannelId)))
encryptedContent message =
    case message of
        EncryptedUserTextMessage data ->
            Just data.content

        UserTextMessage _ ->
            Nothing

        UserJoinedMessage _ _ _ _ ->
            Nothing

        DeletedMessage _ ->
            Nothing

        CallStarted _ ->
            Nothing

        GameStarted _ ->
            Nothing


{-| A batch of messages decrypted so they can be read, which is every batch except the one
that turns encryption off.
-}
handleManyMessagesDecrypted :
    Id Encryption.DecryptManyRequestId
    -> List (Result () (MessageContent (Id UserId) (Id ChannelId)))
    -> LoggedIn2
    -> ( LoggedIn2, Command FrontendOnly ToBackend FrontendMsg_ )
handleManyMessagesDecrypted requestId results loggedIn =
    let
        decrypted : List ( BytesHash, Result () (MessageContent (Id UserId) (Id ChannelId)) )
        decrypted =
            case SeqDict.get requestId loggedIn.encryptionRequests.pendingDecryptedManyMessages of
                Just pending ->
                    List.map2 Tuple.pair pending.messageHashes results

                Nothing ->
                    []
    in
    ( FrontendExtra.fileDecryptedMessages
        decrypted
        (FrontendExtra.mapEncryptionRequests
            (\requests ->
                { requests
                    | pendingDecryptedManyMessages =
                        SeqDict.remove requestId requests.pendingDecryptedManyMessages
                }
            )
            loggedIn
        )
    , Command.batch
        [ case
            SeqDict.get requestId loggedIn.encryptionRequests.pendingDecryptedManyMessages
                |> Maybe.andThen .shiftScrollFrom
          of
            Just anchor ->
                Ports.shiftScrollByElementDelta Pages.Guild.conversationContainerId anchor

            Nothing ->
                -- Messages take up no space until they're decrypted, so the scroll to the bottom
                -- done when they arrived left the conversation at what is now the top of it
                Scroll.toBottomOfChannelIfAtBottom Pages.Guild.conversationContainerId SetScrollToBottom loggedIn.channelScrollPosition
        , FrontendExtra.storeDecryptedFileKeys (List.map Tuple.second decrypted)
        ]
    )


type alias OldMessagesToDecrypt =
    { id : Viewing_DmId
    , messages : List ( ThreadRouteWithMessage, Encryption.EncryptedData (MessageContent (Id UserId) (Id ChannelId)) )
    }


messagesNeedingDecryption : LocalChange -> Maybe OldMessagesToDecrypt
messagesNeedingDecryption localChange =
    case localChange of
        Local_DisableE2ee id (FilledInByBackend conversation) ->
            case
                List.map
                    (\( messageId, content ) -> ( NoThreadWithMessage messageId, content ))
                    (SeqDict.toList conversation.channel)
                    ++ List.concatMap
                        (\( threadId, thread ) ->
                            List.map
                                (\( messageId, content ) ->
                                    ( ViewThreadWithMessage threadId messageId, content )
                                )
                                (NonemptyDict.toList thread)
                        )
                        (SeqDict.toList conversation.threads)
            of
                [] ->
                    Nothing

                messages ->
                    Just { id = id, messages = messages }

        _ ->
            Nothing


decryptConversation :
    Id Encryption.DecryptManyRequestId
    -> OldMessagesToDecrypt
    -> Command FrontendOnly ToBackend FrontendMsg_
decryptConversation requestId conversation =
    Encryption.decryptManyMessages
        requestId
        conversation.id
        (List.map Tuple.second conversation.messages)


rememberDecryptOldMessagesRequest : OldMessagesToDecrypt -> EncryptionRequests -> EncryptionRequests
rememberDecryptOldMessagesRequest conversation requests =
    { requests
        | pendingDecryptedOldMessages =
            SeqDict.insert
                requests.nextDecryptManyRequestId
                { id = conversation.id, messages = List.map Tuple.first conversation.messages }
                requests.pendingDecryptedOldMessages
        , nextDecryptManyRequestId = Id.increment requests.nextDecryptManyRequestId
    }


forgetDecryptOldMessagesRequest : Id Encryption.DecryptManyRequestId -> EncryptionRequests -> EncryptionRequests
forgetDecryptOldMessagesRequest requestId requests =
    { requests | pendingDecryptedOldMessages = SeqDict.remove requestId requests.pendingDecryptedOldMessages }


conversationsToEncrypt :
    Id EncryptManyRequestId
    -> SeqDict Viewing_DmId ChannelDataToEncrypt
    -> List ( Id EncryptManyRequestId, OldMessagesToEncrypt )
conversationsToEncrypt nextRequestId conversations =
    List.indexedMap
        (\index ( id, conversation ) ->
            ( Id.fromInt (Id.toInt nextRequestId + index)
            , { id = id
              , messages =
                    List.map
                        (\( messageId, content ) -> ( NoThreadWithMessage messageId, content ))
                        (SeqDict.toList conversation.channel)
                        ++ List.concatMap
                            (\( threadId, thread ) ->
                                List.map
                                    (\( messageId, content ) ->
                                        ( ViewThreadWithMessage threadId messageId, content )
                                    )
                                    (SeqDict.toList thread)
                            )
                            (SeqDict.toList conversation.threads)
              }
            )
        )
        (SeqDict.toList conversations)


locallyLoadedMessagesToEncrypt : LocalState -> SeqDict Viewing_DmId ChannelDataToEncrypt
locallyLoadedMessagesToEncrypt local =
    SeqDict.foldl
        (\otherUserId dmChannel dict ->
            case dmChannel.e2ee of
                DmChannel.E2eeEnabled _ ->
                    let
                        conversation : ChannelDataToEncrypt
                        conversation =
                            { channel = plainTextLoaded dmChannel.messages
                            , threads =
                                SeqDict.foldl
                                    (\threadId thread threads ->
                                        let
                                            plainText : SeqDict (Id Id.ThreadMessageId) (MessageContent (Id UserId) (Id ChannelId))
                                            plainText =
                                                plainTextLoaded thread.messages
                                        in
                                        if SeqDict.isEmpty plainText then
                                            threads

                                        else
                                            SeqDict.insert threadId plainText threads
                                    )
                                    SeqDict.empty
                                    dmChannel.threads
                            }
                    in
                    if SeqDict.isEmpty conversation.channel && SeqDict.isEmpty conversation.threads then
                        dict

                    else
                        SeqDict.insert { otherUserId = otherUserId } conversation dict

                _ ->
                    dict
        )
        SeqDict.empty
        local.dmChannels


plainTextLoaded :
    MessageArray messageId (Id UserId) (Id ChannelId)
    -> SeqDict (Id messageId) (MessageContent (Id UserId) (Id ChannelId))
plainTextLoaded messages =
    MessageArray.toList messages
        |> List.filterMap
            (\( messageId, message ) ->
                case message of
                    Message.UserTextMessage data ->
                        Just ( messageId, data.content )

                    _ ->
                        Nothing
            )
        |> SeqDict.fromList


forgetUpgradeRequest : Id Encryption.UpgradeRequestId -> EncryptionRequests -> EncryptionRequests
forgetUpgradeRequest requestId requests =
    { requests | pendingUpgrades = SeqDict.remove requestId requests.pendingUpgrades }


{-| The server hands out a conversation's messages that are still on the X25519 only key a
batch at a time, and an empty batch means there's nothing left to move.
-}
startUpgradingMessages :
    Viewing_DmId
    -> List ( ThreadRouteWithMessage, Encryption.EncryptedData (MessageContent (Id UserId) (Id ChannelId)) )
    -> LoggedIn2
    -> ( LoggedIn2, Command FrontendOnly ToBackend FrontendMsg_ )
startUpgradingMessages id messages loggedIn =
    case messages of
        [] ->
            ( loggedIn, Command.none )

        _ ->
            ( FrontendExtra.mapEncryptionRequests
                (\requests ->
                    { requests
                        | nextUpgradeRequestId = Id.increment requests.nextUpgradeRequestId
                        , pendingUpgrades =
                            SeqDict.insert
                                requests.nextUpgradeRequestId
                                { id = id
                                , messages =
                                    List.map (\( threadRoute, content ) -> ( threadRoute, Encryption.hash content )) messages
                                }
                                requests.pendingUpgrades
                    }
                )
                loggedIn
            , Encryption.upgradeMessages
                loggedIn.encryptionRequests.nextUpgradeRequestId
                id
                (List.map Tuple.second messages)
            )


{-| Always with the X25519 only key, since that one is stored first and so is sure to be on
this device by now. The conversation's history is moved onto the hybrid key afterwards along
with everything else.
-}
encryptConversation :
    ( Id EncryptManyRequestId, OldMessagesToEncrypt )
    -> Command FrontendOnly ToBackend FrontendMsg_
encryptConversation ( requestId, conversation ) =
    Encryption.encryptManyMessages
        requestId
        conversation.id
        Encryption.X25519Only
        Message.contentAndEmbedsCodec
        (List.map Tuple.second conversation.messages)


{-| Keeps what the user is looking at in place after a page of messages arrives. Older messages
go in above it, and newer messages push the oldest ones out from above it. A page that jumped to
the newest messages scrolls to the bottom instead. Holding the old messages in place as well
left Firefox part way up the conversation.
-}
pageLoadedScroll : (Id messageId -> HtmlId) -> PageRequest messageId -> ScrollPosition -> Command FrontendOnly ToBackend FrontendMsg_
pageLoadedScroll toHtmlId pageRequest scrollPosition =
    case pageRequest of
        PageBefore previousOldestVisibleMessage ->
            Ports.shiftScrollByElementDelta Pages.Guild.conversationContainerId (toHtmlId previousOldestVisibleMessage)

        PageFrom firstNewMessage ->
            let
                holdInPlace : Command FrontendOnly ToBackend FrontendMsg_
                holdInPlace =
                    Ports.shiftScrollByElementDelta
                        Pages.Guild.conversationContainerId
                        (Id.toInt firstNewMessage - 1 |> Id.fromInt |> toHtmlId)
            in
            case scrollPosition of
                ScrolledToBottom ->
                    Scroll.toBottomOfChannel Pages.Guild.conversationContainerId SetScrollToBottom

                ScrolledCloseToBottom ->
                    holdInPlace

                ScrolledToTop ->
                    holdInPlace

                ScrolledToMiddle ->
                    holdInPlace


{-| Encrypted messages take up no space until they're decrypted. Older ones go in above what the
user is looking at so that has to be held in place, while newer ones go in below it.
-}
shiftScrollAfterDecrypting : (Id messageId -> HtmlId) -> PageRequest messageId -> Maybe HtmlId
shiftScrollAfterDecrypting toHtmlId pageRequest =
    case pageRequest of
        PageBefore previousOldestVisibleMessage ->
            Just (toHtmlId previousOldestVisibleMessage)

        PageFrom _ ->
            Nothing


type alias LoadedEncryptedMessages =
    { id : Viewing_DmId
    , messages : List (Encryption.EncryptedData (MessageContent (Id UserId) (Id ChannelId)))
    , shiftScrollFrom : Maybe HtmlId
    }


encryptedMessagesJustLoaded : LocalChange -> Maybe LoadedEncryptedMessages
encryptedMessagesJustLoaded localChange =
    case localChange of
        Local_LoadChannelMessages guildOrDmId pageRequest (FilledInByBackend messagesLoaded) ->
            encryptedMessagesLoadedInto
                guildOrDmId
                (shiftScrollAfterDecrypting Pages.Guild.channelMessageHtmlId pageRequest)
                (SeqDict.values messagesLoaded.messages)

        Local_LoadThreadMessages guildOrDmId _ pageRequest (FilledInByBackend messagesLoaded) ->
            encryptedMessagesLoadedInto
                guildOrDmId
                (shiftScrollAfterDecrypting Pages.Guild.threadMessageHtmlId pageRequest)
                (SeqDict.values messagesLoaded)

        Local_CurrentlyViewing _ (ViewDm data (FilledInByBackend messagesLoaded)) ->
            encryptedMessagesInConversation data.id Nothing (SeqDict.values messagesLoaded.messages)

        Local_CurrentlyViewing _ (ViewDmThread data (FilledInByBackend messagesLoaded)) ->
            encryptedMessagesInConversation
                { otherUserId = data.id.otherUserId }
                Nothing
                (SeqDict.values messagesLoaded)

        _ ->
            Nothing


encryptedMessagesLoadedInto :
    GuildOrDmId
    -> Maybe HtmlId
    -> List (Message messageId (Id UserId) (Id ChannelId))
    -> Maybe LoadedEncryptedMessages
encryptedMessagesLoadedInto guildOrDmId shiftScrollFrom messagesLoaded =
    case guildOrDmId of
        GuildOrDmId_Dm id ->
            encryptedMessagesInConversation id shiftScrollFrom messagesLoaded

        GuildOrDmId_Guild _ ->
            Nothing


encryptedMessagesInConversation :
    Viewing_DmId
    -> Maybe HtmlId
    -> List (Message messageId (Id UserId) (Id ChannelId))
    -> Maybe LoadedEncryptedMessages
encryptedMessagesInConversation id shiftScrollFrom messagesLoaded =
    case List.filterMap FrontendExtra.encryptedMessageData messagesLoaded of
        [] ->
            Nothing

        messages ->
            Just { id = id, messages = messages, shiftScrollFrom = shiftScrollFrom }


{-| What a private key that's just been typed in puts on this device: the X25519 only key
for every encrypted conversation that's missing one (`typedFor` always gets one, which is
the conversation the key was typed into), and the hybrid key for ones that have their
ML-KEM exchange. Conversations without an exchange get one made here if the other person
has an ML-KEM key, including the one about to be accepted, but its secret is only stored
once the server takes the exchange.

The error is for `typedFor` alone; other conversations that can't be keyed are skipped.

-}
keysFromPrivateKey :
    Time.Posix
    -> Id UserId
    -> E2eeKey.PrivateKey
    -> LoggedIn2
    -> Result String { commands : List (Command FrontendOnly ToBackend FrontendMsg_), newExchanges : SeqDict (Id UserId) PendingHybridSecret }
keysFromPrivateKey time typedFor privateKey loggedIn =
    let
        local : LocalState
        local =
            Local.model loggedIn.localState

        others : List ( Id UserId, DmChannel.E2eeStatus )
        others =
            SeqDict.toList local.dmChannels
                |> List.filterMap
                    (\( otherUserId, dmChannel ) ->
                        case dmChannel.e2ee of
                            DmChannel.E2eeEnabled data ->
                                if otherUserId == typedFor then
                                    Nothing

                                else
                                    case data.mlKem of
                                        Just _ ->
                                            if DmChannel.hasCurrentKey otherUserId loggedIn.e2eeKeysOnThisDevice data then
                                                Nothing

                                            else
                                                Just ( otherUserId, dmChannel.e2ee )

                                        Nothing ->
                                            Just ( otherUserId, dmChannel.e2ee )

                            DmChannel.E2eeRequestedBy _ ->
                                Nothing

                            DmChannel.E2eeDeclinedBy _ ->
                                Nothing

                            DmChannel.E2eeDisabled _ ->
                                Nothing
                    )

        typedForStatus : DmChannel.E2eeStatus
        typedForStatus =
            case SeqDict.get typedFor local.dmChannels of
                Just dmChannel ->
                    dmChannel.e2ee

                Nothing ->
                    DmChannel.E2eeDisabled Nothing
    in
    case conversationKeys time privateKey local typedFor typedForStatus of
        Ok typedForKeys ->
            List.foldl
                (\( otherUserId, e2ee ) acc ->
                    case conversationKeys time privateKey local otherUserId e2ee of
                        Ok keys ->
                            { commands = keys.commands ++ acc.commands
                            , newExchanges =
                                case keys.newExchange of
                                    Just pending ->
                                        SeqDict.insert otherUserId pending acc.newExchanges

                                    Nothing ->
                                        acc.newExchanges
                            }

                        Err _ ->
                            acc
                )
                { commands = typedForKeys.commands
                , newExchanges =
                    case typedForKeys.newExchange of
                        Just pending ->
                            SeqDict.singleton typedFor pending

                        Nothing ->
                            SeqDict.empty
                }
                others
                |> Ok

        Err error ->
            Err error


conversationKeys :
    Time.Posix
    -> E2eeKey.PrivateKey
    -> LocalState
    -> Id UserId
    -> DmChannel.E2eeStatus
    -> Result String { commands : List (Command FrontendOnly ToBackend FrontendMsg_), newExchange : Maybe PendingHybridSecret }
conversationKeys time privateKey local otherUserId e2ee =
    case User.getUser otherUserId local.localUser |> Maybe.andThen .publicKey of
        Nothing ->
            Err "The other person hasn't created a private key yet"

        Just theirPublicKey ->
            case X25519.sharedSecret (E2eeKey.x25519 privateKey) (E2eeKey.x25519PublicKey theirPublicKey) of
                Nothing ->
                    Err "The other person's public key is not usable"

                Just x25519Secret ->
                    let
                        x25519Only : Command FrontendOnly ToBackend FrontendMsg_
                        x25519Only =
                            Encryption.storeSharedSecret
                                otherUserId
                                Encryption.X25519Only
                                (X25519.sharedSecretToBytes x25519Secret)

                        newExchange : Maybe PendingHybridSecret
                        newExchange =
                            case E2eeKey.mlKemPublicKey theirPublicKey of
                                Just theirMlKemKey ->
                                    newMlKemExchange time local.localUser.session.userId otherUserId theirMlKemKey x25519Secret privateKey

                                Nothing ->
                                    Nothing
                    in
                    case e2ee of
                        DmChannel.E2eeEnabled data ->
                            case data.mlKem of
                                Just exchange ->
                                    case hybridSecret local.localUser.session.userId otherUserId theirPublicKey x25519Secret exchange privateKey of
                                        Just secret ->
                                            Ok
                                                { commands =
                                                    [ x25519Only
                                                    , Encryption.storeSharedSecret otherUserId Encryption.X25519AndMlKem secret
                                                    ]
                                                , newExchange = Nothing
                                                }

                                        Nothing ->
                                            Err "This conversation's post-quantum key doesn't match your private key"

                                Nothing ->
                                    Ok { commands = [ x25519Only ], newExchange = newExchange }

                        DmChannel.E2eeRequestedBy _ ->
                            Ok { commands = [ x25519Only ], newExchange = newExchange }

                        DmChannel.E2eeDeclinedBy _ ->
                            Ok { commands = [ x25519Only ], newExchange = Nothing }

                        DmChannel.E2eeDisabled _ ->
                            Ok { commands = [ x25519Only ], newExchange = Nothing }


newMlKemExchange :
    Time.Posix
    -> Id UserId
    -> Id UserId
    -> MlKem.EncapsulationKey
    -> X25519.SharedSecret
    -> E2eeKey.PrivateKey
    -> Maybe PendingHybridSecret
newMlKemExchange time userId otherUserId theirMlKemKey x25519Secret privateKey =
    case
        E2eeKey.encapsulate
            { encapsulatedBy = Id.toInt userId
            , encapsulatedFor = Id.toInt otherUserId
            , encapsulatedAt = Time.posixToMillis time
            }
            theirMlKemKey
            privateKey
    of
        Just ( mlKemSecret, ciphertext ) ->
            Just
                { exchange = { ciphertext = ciphertext, encapsulatedBy = userId, encapsulatedAt = time }
                , secret = E2eeKey.hybridDmSecret x25519Secret mlKemSecret ciphertext
                }

        Nothing ->
            Nothing


{-| The hybrid secret for a conversation that already has its ML-KEM exchange. Whoever
encapsulated works their half out again the same way they did the first time, and the
other side decapsulates.
-}
hybridSecret :
    Id UserId
    -> Id UserId
    -> E2eeKey.PublicKey
    -> X25519.SharedSecret
    -> DmChannel.MlKemExchange
    -> E2eeKey.PrivateKey
    -> Maybe Bytes
hybridSecret userId otherUserId theirPublicKey x25519Secret exchange privateKey =
    if exchange.encapsulatedBy == userId then
        case E2eeKey.mlKemPublicKey theirPublicKey of
            Just theirMlKemKey ->
                case
                    E2eeKey.encapsulate
                        { encapsulatedBy = Id.toInt userId
                        , encapsulatedFor = Id.toInt otherUserId
                        , encapsulatedAt = Time.posixToMillis exchange.encapsulatedAt
                        }
                        theirMlKemKey
                        privateKey
                of
                    Just ( mlKemSecret, ciphertext ) ->
                        if ciphertext == exchange.ciphertext then
                            Just (E2eeKey.hybridDmSecret x25519Secret mlKemSecret ciphertext)

                        else
                            Nothing

                    Nothing ->
                        Nothing

            Nothing ->
                Nothing

    else
        MlKem.decapsulate (E2eeKey.decapsulationKey privateKey) exchange.ciphertext
            |> (\mlKemSecret -> E2eeKey.hybridDmSecret x25519Secret mlKemSecret exchange.ciphertext)
            |> Just


{-| An ML-KEM exchange made when the private key was typed in goes to the server once the
server has the public key it was made with and the conversation has been accepted, since
before that it would be refused. Which order requests reach the server in isn't something
to rely on, so it waits for the answers rather than sending everything together.

Messages encrypted after the fact go on the X25519 only key (see `encryptConversation`), so
once the server has them they're moved onto the hybrid key if this device already has it.

-}
afterChangeConfirmed :
    Time.Posix
    -> LocalChange
    -> ( LoggedIn2, Command FrontendOnly ToBackend FrontendMsg_ )
    -> ( LoggedIn2, Command FrontendOnly ToBackend FrontendMsg_ )
afterChangeConfirmed time localChange ( loggedIn, cmd ) =
    case localChange of
        Local_SetPublicKey _ _ ->
            sendExchangesForEncryptedDms time loggedIn cmd

        Local_AcceptE2ee _ _ _ ->
            sendExchangesForEncryptedDms time loggedIn cmd

        Local_EncryptOldMessages id _ ->
            if
                List.member
                    id
                    (FrontendExtra.conversationsToUpgrade
                        loggedIn.e2eeKeysOnThisDevice
                        (Local.model loggedIn.localState).dmChannels
                    )
            then
                ( loggedIn, Command.batch [ cmd, Lamdera.sendToBackend (MessagesToUpgradeRequest id) ] )

            else
                ( loggedIn, cmd )

        _ ->
            ( loggedIn, cmd )


sendExchangesForEncryptedDms :
    Time.Posix
    -> LoggedIn2
    -> Command FrontendOnly ToBackend FrontendMsg_
    -> ( LoggedIn2, Command FrontendOnly ToBackend FrontendMsg_ )
sendExchangesForEncryptedDms time loggedIn cmd =
    let
        local : LocalState
        local =
            Local.model loggedIn.localState
    in
    List.foldl
        (\( otherUserId, pending ) ( loggedIn2, cmd2 ) ->
            case SeqDict.get otherUserId local.dmChannels of
                Just dmChannel ->
                    case dmChannel.e2ee of
                        DmChannel.E2eeEnabled data ->
                            case data.mlKem of
                                Just _ ->
                                    ( loggedIn2, cmd2 )

                                Nothing ->
                                    FrontendExtra.handleLocalChange
                                        time
                                        (Local_SetE2eeMlKem { otherUserId = otherUserId } pending.exchange |> Just)
                                        loggedIn2
                                        cmd2

                        DmChannel.E2eeRequestedBy _ ->
                            ( loggedIn2, cmd2 )

                        DmChannel.E2eeDeclinedBy _ ->
                            ( loggedIn2, cmd2 )

                        DmChannel.E2eeDisabled _ ->
                            ( loggedIn2, cmd2 )

                Nothing ->
                    ( loggedIn2, cmd2 )
        )
        ( loggedIn, cmd )
        (SeqDict.toList loggedIn.pendingHybridSecrets)


dmKeyVersion : Viewing_DmId -> LocalState -> Encryption.KeyVersion
dmKeyVersion id local =
    case SeqDict.get id.otherUserId local.dmChannels of
        Just dmChannel ->
            case dmChannel.e2ee of
                DmChannel.E2eeEnabled data ->
                    DmChannel.currentKeyVersion data

                DmChannel.E2eeRequestedBy _ ->
                    Encryption.X25519Only

                DmChannel.E2eeDeclinedBy _ ->
                    Encryption.X25519Only

                DmChannel.E2eeDisabled _ ->
                    Encryption.X25519Only

        Nothing ->
            Encryption.X25519Only


{-| The edit can't be sent until the browser has encrypted it, so the request is remembered
until the ciphertext comes back. Editing doesn't notify anyone, so unlike
`startEncryptingMessage` there is only the one thing to encrypt.
-}
startEncryptingEdit :
    Viewing_DmId
    -> ThreadRouteWithMessage
    -> MessageContent (Id UserId) (Id ChannelId)
    -> LoggedIn2
    -> ( LoggedIn2, Command FrontendOnly ToBackend FrontendMsg_ )
startEncryptingEdit id threadRoute contentAndEmbeds loggedIn =
    ( FrontendExtra.mapEncryptionRequests
        (\requests ->
            { requests
                | nextEncryptionRequestId = Id.increment requests.nextEncryptionRequestId
                , pendingEncryptedEdits =
                    SeqDict.insert
                        requests.nextEncryptionRequestId
                        { id = id, threadRoute = threadRoute, contentAndEmbeds = contentAndEmbeds }
                        requests.pendingEncryptedEdits
            }
        )
        { loggedIn | e2eeError = Nothing }
    , Encryption.encryptMessage
        loggedIn.encryptionRequests.nextEncryptionRequestId
        id
        (dmKeyVersion id (Local.model loggedIn.localState))
        Message.contentAndEmbedsCodec
        contentAndEmbeds
    )


{-| Puts a message that couldn't be encrypted back in the message input, unless something
new has been written there in the meantime.
-}
restoreUnsentMessage : PendingEncryptedMessage -> LoggedIn2 -> LoggedIn2
restoreUnsentMessage pending loggedIn =
    let
        guildOrDmId : ( AnyGuildOrDmId, ThreadRoute )
        guildOrDmId =
            ( GuildOrDmId (GuildOrDmId_Dm { otherUserId = pending.otherUserId })
            , Message.threadRouteWithoutRepliedTo pending.threadRoute
            )
    in
    if SeqDict.member guildOrDmId loggedIn.drafts || SeqDict.member guildOrDmId loggedIn.filesToUpload then
        loggedIn

    else
        { loggedIn
            | drafts = SeqDict.insert guildOrDmId pending.draft loggedIn.drafts
            , replyTo =
                case pending.replyTo of
                    Just replyTo ->
                        SeqDict.insert guildOrDmId replyTo loggedIn.replyTo

                    Nothing ->
                        loggedIn.replyTo
            , filesToUpload =
                case pending.filesToUpload of
                    Just filesToUpload ->
                        SeqDict.insert guildOrDmId filesToUpload loggedIn.filesToUpload

                    Nothing ->
                        loggedIn.filesToUpload
        }


startEncryptingMessage :
    Viewing_DmId
    -> ThreadRoute
    -> NonemptyString
    -> MessageContent (Id UserId) (Id ChannelId)
    -> LoggedIn2
    -> ( LoggedIn2, Command FrontendOnly ToBackend FrontendMsg_ )
startEncryptingMessage id threadRoute draft contentAndEmbeds loggedIn =
    let
        guildOrDmId : ( AnyGuildOrDmId, ThreadRoute )
        guildOrDmId =
            ( GuildOrDmId (GuildOrDmId_Dm id), threadRoute )

        localUser : User.LocalUser
        localUser =
            (Local.model loggedIn.localState).localUser
    in
    ( FrontendExtra.mapEncryptionRequests
        (\requests ->
            { requests
                | nextEncryptManyRequestId = Id.increment requests.nextEncryptManyRequestId
                , pendingEncryptedMessages =
                    SeqDict.insert
                        requests.nextEncryptManyRequestId
                        { otherUserId = id.otherUserId
                        , threadRoute =
                            sendMessageThreadRoute guildOrDmId threadRoute loggedIn
                        , contentAndEmbeds = contentAndEmbeds
                        , draft = draft
                        , replyTo = SeqDict.get guildOrDmId loggedIn.replyTo
                        , filesToUpload = SeqDict.get guildOrDmId loggedIn.filesToUpload
                        }
                        requests.pendingEncryptedMessages
            }
        )
        { loggedIn
            | e2eeError = Nothing
            , drafts = SeqDict.remove guildOrDmId loggedIn.drafts
            , replyTo = SeqDict.remove guildOrDmId loggedIn.replyTo
            , filesToUpload = SeqDict.remove guildOrDmId loggedIn.filesToUpload
        }
    , Encryption.encryptMessageAndNotification
        loggedIn.encryptionRequests.nextEncryptManyRequestId
        id
        (dmKeyVersion id (Local.model loggedIn.localState))
        Message.contentAndEmbedsCodec
        contentAndEmbeds
        -- The server can't write the recipient's push notification for a message it can't
        -- read, so the line it will show is written here, where the message and everyone's
        -- names both are, and encrypted along with it.
        (RichText.toString
            localUser.timezone
            True
            (User.allUsers localUser)
            SeqDict.empty
            contentAndEmbeds.content
            |> UserSession.truncatePushNotificationText
        )
    )
