module E2ETests exposing (main, setup)

import Array exposing (Array)
import Audio
import Backend
import Bytes exposing (Bytes)
import ChannelName
import Codec
import Coord
import Dict
import Discord
import DiscordMessageArray
import DiscordUserData exposing (DiscordUserData(..))
import Duration
import E2EDiscord
import E2EDrawing
import E2EEncryption
import E2EGo
import E2EHelper
import E2ELogin
import E2EMedia
import E2EMisc
import E2ESheepGame
import E2ESlack
import E2EVoiceChat
import E2EWordSpellingGame
import Effect.Browser.Dom as Dom
import Effect.Lamdera as Lamdera
import Effect.Test as T exposing (FileUpload(..), HttpRequest, HttpResponse(..), MultipleFilesUpload(..), RequestedBy(..))
import EmailAddress
import Emoji
import Env
import Expect
import FileStatus
import Frontend
import GuildName
import Html.Attributes
import Id exposing (ChannelId, GuildId, GuildOrDmId(..), Id, UserId)
import IdArray
import Json.Decode
import Json.Encode
import Local exposing (ChangeId(..))
import LocalState
import LoginForm
import MembersAndOwner
import Message
import MessageArray
import MessageMenu
import MuteSettings
import NonemptyDict
import Pages.Admin
import Pages.Guild
import Pages.Home
import PersonName
import RateLimit
import RichText
import Route
import SecretId
import SeqDict
import SetViewing exposing (SetViewing(..))
import String.Nonempty exposing (NonemptyString(..))
import Test.Html.Query
import Test.Html.Selector
import Time
import Types exposing (BackendModel, BackendMsg, FrontendModel, FrontendMsg, LocalChange(..), ToBackend(..), ToFrontend)
import User exposing (NotificationLevel(..))
import UserOptions
import UserSession
import VisibleMessages


setup : T.ViewerWith (List (T.EndToEndTest ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2))
setup =
    T.viewerWith tests
        |> T.addStringFile "/tests/data/discord-op0-ready.json"
        |> T.addStringFile "/tests/data/discord-op0-ready-supplemental.json"
        |> T.addStringFile "/tests/data/discord-sticker-packs.json"
        |> T.addBytesFile "/tests/data/at-user-icon.png"
        |> T.addStringFile "/public/cacheable/compact-emoji.json"


main : Program () (T.Model ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2) (T.Msg ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2)
main =
    T.startViewer setup


tests :
    String
    -> String
    -> String
    -> Bytes
    -> String
    -> List (T.EndToEndTest ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2)
tests discordOp0Ready discordOp0ReadySupplemental discordStickerPacks atUserIcon emojiJson =
    let
        handleNormalHttpRequests : { currentRequest : HttpRequest, data : T.Data FrontendModel E2EHelper.BackendModel2 } -> HttpResponse
        handleNormalHttpRequests =
            handleHttpRequestsWithUploadedImageSize (Just (Coord.xy 128 128))

        handleHttpRequestsWithUploadedImageSize uploadedImageSize ({ currentRequest } as httpRequests) =
            case String.split "/" currentRequest.url of
                [ "", "_i" ] ->
                    E2EHelper.httpBasic currentRequest.url 200 E2EHelper.infoEndpointResponse

                [ "", "cacheable", "compact-emoji.json" ] ->
                    E2EHelper.httpBasic currentRequest.url 200 emojiJson

                [ "http:", "", "localhost:8000", "cacheable", "NWL2023.txt" ] ->
                    E2EHelper.httpBasic currentRequest.url 200 "AA\nAT\nDATE\nDIRT\nNOSE\nLOAD\nROT\nROTE\nROTES\n"

                "https:" :: "" :: "api.datamuse.com" :: _ ->
                    -- The Word Spelling Game looks up dictionary definitions for played words. Return
                    -- a canned response (the real API answers with this shape) for any English word.
                    E2EHelper.httpBasic
                        currentRequest.url
                        200
                        """[{"word":"load","score":1234,"tags":["n","v"],"defs":["n\\tA burden; a weight to be carried. ","n\\tThe amount of work to be done by a person or machine. ","v\\tTo put a load on or in a means of conveyance. "]}]"""

                "https:" :: "" :: "rtc.live.cloudflare.com" :: "v1" :: "apps" :: _ :: rest ->
                    E2EHelper.mockCloudflareSfu rest httpRequests

                [ "https:", "", "api.cloudflare.com", "client", "v4", "graphql" ] ->
                    -- Realtime egress usage query. 1100 GB of SFU egress => (1100 - 1000) * $0.05 = $5.00
                    E2EHelper.httpBasic
                        currentRequest.url
                        200
                        """{"data":{"viewer":{"accounts":[{"sfu":[{"sum":{"egressBytes":1100000000000}}],"turn":[{"sum":{"egressBytes":0}}]}]}}}"""

                "http:" :: "" :: "localhost:3000" :: "file" :: rest ->
                    case rest of
                        "internal" :: rest2 ->
                            E2EHelper.handleInternalRequests discordStickerPacks currentRequest rest2

                        -- Encrypted uploads answer with the same shape, only with no
                        -- metadata, since the server is handed ciphertext.
                        [ "upload-encrypted" ] ->
                            E2EHelper.httpBasic
                                currentRequest.url
                                200
                                (Codec.encodeToString
                                    0
                                    FileStatus.uploadResponseCodec
                                    { fileHash = FileStatus.fileHash "123123123"
                                    , videoMetadata = Nothing
                                    , imageMetadata = Nothing
                                    }
                                )

                        -- The uploader's tab sending a peer to peer file on.
                        [ "p2p", _ ] ->
                            E2EHelper.httpBasic currentRequest.url 200 "Sent"

                        -- The backend reads a file back to forward it to Discord
                        [ _, "123123123" ] ->
                            E2EHelper.httpBasic currentRequest.url 200 "åäö"

                        [ "upload" ] ->
                            E2EHelper.httpBasic
                                currentRequest.url
                                200
                                (Codec.encodeToString
                                    0
                                    FileStatus.uploadResponseCodec
                                    { fileHash = FileStatus.fileHash "123123123"
                                    , videoMetadata = Nothing
                                    , imageMetadata =
                                        Maybe.map
                                            (\size ->
                                                { imageSize = size
                                                , orientation = Nothing
                                                , gpsLocation = Nothing
                                                , cameraOwner = Nothing
                                                , exposureTime = Nothing
                                                , fNumber = Nothing
                                                , focalLength = Nothing
                                                , isoSpeedRating = Nothing
                                                , make = Nothing
                                                , model = Nothing
                                                , software = Nothing
                                                , userComment = Nothing
                                                }
                                            )
                                            uploadedImageSize
                                    }
                                )

                        _ ->
                            UnhandledHttpRequest

                "https:" :: "" :: "discord-attachments-uploads-prd.storage.googleapis.com" :: _ ->
                    E2EHelper.httpBasic currentRequest.url 200 ""

                [ "https:", "", "api.postmarkapp.com", "email" ] ->
                    case currentRequest.body of
                        T.JsonBody json ->
                            case Json.Decode.decodeValue (Json.Decode.field "To" Json.Decode.string) json of
                                Ok email ->
                                    E2EHelper.httpBasic
                                        currentRequest.url
                                        200
                                        ("""{"To":\""""
                                            ++ email
                                            ++ """","SubmittedAt":"2023-09-30T14:26:56.6614723Z","MessageID":"edd386b7-63f1-471f-a4ba-2b216188fb6c","ErrorCode":0,"Message":"OK"}"""
                                        )

                                Err err ->
                                    let
                                        _ =
                                            Debug.log "Parse postmark request error" err
                                    in
                                    UnhandledHttpRequest

                        _ ->
                            UnhandledHttpRequest

                _ ->
                    if
                        String.startsWith "https://cdn.discordapp.com/avatars/" currentRequest.url
                            || String.startsWith "https://cdn.discordapp.com/icons/" currentRequest.url
                    then
                        BytesHttpResponse
                            { url = currentRequest.url
                            , statusCode = 200
                            , statusText = "OK"
                            , headers = Dict.empty
                            }
                            atUserIcon

                    else
                        UnhandledHttpRequest

        handleFileRequest : { data : T.Data frontendModel backendModel, mimeTypes : List String } -> FileUpload
        handleFileRequest _ =
            UnhandledFileUpload

        handleMultiFileUpload : { data : T.Data frontendModel backendModel, mimeTypes : List String } -> MultipleFilesUpload
        handleMultiFileUpload _ =
            UnhandledMultiFileUpload

        -- What the file picker hands the import channel button. Before a channel has been
        -- exported there is nothing to import, so the picker offers something that isn't a
        -- channel export, which is how both the file that can be read and the one that can't
        -- get tested.
        handleChannelImportFileUpload : { data : T.Data FrontendModel E2EHelper.BackendModel2, mimeTypes : List String } -> FileUpload
        handleChannelImportFileUpload { data } =
            case List.map .content data.downloads of
                [ T.StringFile json ] ->
                    UploadFile (T.uploadStringFile "channel.json" "application/json" json E2EHelper.startTime)

                _ ->
                    UploadFile
                        (T.uploadStringFile
                            "channel.json"
                            "application/json"
                            "not a channel export"
                            E2EHelper.startTime
                        )

        channelImportConfig : T.Config ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
        channelImportConfig =
            T.Config
                Frontend.app_
                E2EHelper.backendApp
                handleNormalHttpRequests
                E2EHelper.handlePortToJs
                handleChannelImportFileUpload
                handleMultiFileUpload
                E2EHelper.domain

        normalConfig : T.Config ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
        normalConfig =
            T.Config
                Frontend.app_
                E2EHelper.backendApp
                handleNormalHttpRequests
                E2EHelper.handlePortToJs
                handleFileRequest
                handleMultiFileUpload
                E2EHelper.domain

        -- Same as normalConfig except the upload response reports no image size,
        -- like the Rust server does for files it can't decode as an image.
        nonImageUploadConfig : T.Config ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
        nonImageUploadConfig =
            T.Config
                Frontend.app_
                E2EHelper.backendApp
                (handleHttpRequestsWithUploadedImageSize Nothing)
                E2EHelper.handlePortToJs
                handleFileRequest
                handleMultiFileUpload
                E2EHelper.domain

        imageUploadConfig : T.Config ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
        imageUploadConfig =
            T.Config
                Frontend.app_
                E2EHelper.backendApp
                handleNormalHttpRequests
                E2EHelper.handlePortToJs
                handleFileRequest
                (\_ ->
                    UploadMultipleFiles
                        (T.uploadBytesFile "test-image.png" "image/png" atUserIcon E2EHelper.startTime)
                        []
                )
                E2EHelper.domain

        -- Uploads an image the way an encrypted DM does: the server is handed
        -- ciphertext, so it reports no metadata and whatever the browser measured
        -- before encrypting is all there is.
        encryptedImageUploadConfig : T.Config ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
        encryptedImageUploadConfig =
            T.Config
                Frontend.app_
                E2EHelper.backendApp
                (handleHttpRequestsWithUploadedImageSize Nothing)
                E2EHelper.handlePortToJs
                handleFileRequest
                (\_ ->
                    UploadMultipleFiles
                        (T.uploadBytesFile "test-image.png" "image/png" atUserIcon E2EHelper.startTime)
                        []
                )
                E2EHelper.domain

        -- A file one byte over the upload limit, which gets shared peer to peer instead.
        largeFileUploadConfig : T.Config ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
        largeFileUploadConfig =
            T.Config
                Frontend.app_
                E2EHelper.backendApp
                handleNormalHttpRequests
                E2EHelper.handlePortToJs
                -- Picking the file again to share it after a reload. The first pick is the wrong file.
                (\{ data } ->
                    case data.fileUploads of
                        [] ->
                            UploadFile
                                (T.uploadStringFile
                                    "holiday photos.zip"
                                    "application/zip"
                                    (String.repeat (FileStatus.maxUploadSize + 2) "a")
                                    E2EHelper.startTime
                                )

                        _ :: _ ->
                            UploadFile
                                (T.uploadStringFile
                                    "holiday videos.zip"
                                    "application/zip"
                                    (String.repeat (FileStatus.maxUploadSize + 1) "a")
                                    E2EHelper.startTime
                                )
                )
                (\_ ->
                    UploadMultipleFiles
                        (T.uploadStringFile
                            "holiday videos.zip"
                            "application/zip"
                            (String.repeat (FileStatus.maxUploadSize + 1) "a")
                            E2EHelper.startTime
                        )
                        []
                )
                E2EHelper.domain

        -- Same as imageUploadConfig except the uploaded image is reported as
        -- being 800x100 pixels, wide enough to get scaled down to fit the screen
        wideImageUploadConfig : T.Config ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
        wideImageUploadConfig =
            T.Config
                Frontend.app_
                E2EHelper.backendApp
                (handleHttpRequestsWithUploadedImageSize (Just (Coord.xy 800 100)))
                E2EHelper.handlePortToJs
                handleFileRequest
                (\_ ->
                    UploadMultipleFiles
                        (T.uploadBytesFile "test-image.png" "image/png" atUserIcon E2EHelper.startTime)
                        []
                )
                E2EHelper.domain

        -- Uploads a video file. The upload response reports no image size, just
        -- like the Rust server does for files it can't decode as an image.
        videoUploadConfig : T.Config ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
        videoUploadConfig =
            T.Config
                Frontend.app_
                E2EHelper.backendApp
                (handleHttpRequestsWithUploadedImageSize Nothing)
                E2EHelper.handlePortToJs
                handleFileRequest
                (\_ ->
                    UploadMultipleFiles
                        (T.uploadBytesFile "test-video.mp4" "video/mp4" atUserIcon E2EHelper.startTime)
                        []
                )
                E2EHelper.domain

        -- Uploads an audio file. Like videoUploadConfig, the upload response
        -- reports no image size.
        audioUploadConfig : T.Config ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
        audioUploadConfig =
            T.Config
                Frontend.app_
                E2EHelper.backendApp
                (handleHttpRequestsWithUploadedImageSize Nothing)
                E2EHelper.handlePortToJs
                handleFileRequest
                (\_ ->
                    UploadMultipleFiles
                        (T.uploadBytesFile "test-audio.mp3" "audio/mpeg" atUserIcon E2EHelper.startTime)
                        []
                )
                E2EHelper.domain
    in
    [ attackerTriesToLeakSensitiveData normalConfig discordOp0Ready discordOp0ReadySupplemental
    , attackerTriesToReadPrivateDiscordChannel normalConfig discordOp0Ready discordOp0ReadySupplemental
    , E2EMedia.videoAttachmentTest videoUploadConfig
    , E2EMedia.audioAttachmentTest audioUploadConfig
    , E2EMisc.inviteUserAndDmChat normalConfig
    , E2EMisc.banMemberTest normalConfig
    , E2EMisc.colorPickerTest normalConfig
    , E2EMisc.escapeClosesUserOptionsTest normalConfig
    , E2EMisc.searchOverlayTest normalConfig
    , E2EMisc.deleteAccountTest normalConfig discordOp0Ready discordOp0ReadySupplemental
    , E2EMisc.exportChannelTest normalConfig
    , E2EMisc.importChannelTest channelImportConfig
    , E2EMisc.exportDmChannelTest normalConfig
    , E2EMisc.largePasteBecomesAttachment nonImageUploadConfig
    , E2EMisc.leaveGuildTest normalConfig
    , E2EMisc.guildOrderTest normalConfig
    , E2EMisc.profileImageOpensDm normalConfig
    , E2EMisc.reactionPopupNamesEmojiTest normalConfig
    , E2EMisc.deletedMessagesAreHiddenTest normalConfig
    , E2EMisc.reactionPopupOnLongPressTest normalConfig
    , E2EMisc.reloadingAConversationLeavesItUnreadTest normalConfig
    , E2EMisc.timeOfDaySuggestionTest normalConfig
    , E2EMisc.timeOffsetSuggestionTest normalConfig
    , E2EMisc.noTimestampSuggestionTest normalConfig
    , E2EMisc.mentionSuggestionTest normalConfig
    , E2EMisc.longMentionTest normalConfig
    , E2EMisc.emojiSuggestionTest normalConfig
    , E2EMisc.channelSuggestionTest normalConfig
    , E2EMisc.channelMentionInThreadPreviewTest normalConfig
    , E2EEncryption.tests normalConfig
    , E2EEncryption.fileUploadTest encryptedImageUploadConfig
    , E2EEncryption.customEmojiInEncryptedMessageTest normalConfig
    , E2EEncryption.largeFileTest largeFileUploadConfig
    , E2EMisc.codeBlockInputTest normalConfig
    , E2EMisc.codeBlockCopyButtonTest normalConfig
    , E2EMedia.imageViewerTests imageUploadConfig
    , E2EMedia.imageRowTest imageUploadConfig
    , E2EMedia.peerToPeerFileTest largeFileUploadConfig
    , E2EMisc.orphanedFilesTest imageUploadConfig
    , E2EMisc.hourlyOrphanedFilesTest imageUploadConfig
    , E2EHelper.startTest
        "Admin can open admin page"
        E2EHelper.startTime
        normalConfig
        [ T.connectFrontend
            100
            E2EHelper.sessionId0
            "/"
            E2EHelper.desktopWindow
            (\admin ->
                [ E2EHelper.handleLogin E2EHelper.firefoxDesktop E2EHelper.adminEmail admin
                , admin.click 100 (Dom.id "guild_showUserOptions")
                , admin.click 100 (Dom.id "userOptions_gotoAdmin")
                , admin.click 100 (Dom.id "admin_expandSectionButton_ToBackend and BackendMsg logs")
                , -- The backend only times its own messages in production, so there's nothing
                  -- to show here in a test.
                  admin.checkView
                    100
                    (Test.Html.Query.has [ Test.Html.Selector.text Pages.Admin.noUpdateLogsText ])
                , admin.click 100 (Dom.id "admin_goToHomepage")
                ]
            )
        ]
    , E2EMisc.adminConnectionsShowWhatIsViewedTest normalConfig
    , E2ESlack.linkSlackLoadsChannelsTest normalConfig
    , E2ESlack.linkSlackRemovePastedWorkspaceTest normalConfig
    , E2ESlack.viewAndWriteInSlackTest normalConfig
    , E2ESlack.slackWebsocketTest normalConfig
    , E2ESlack.slackWebsocketBackoffTest normalConfig
    , E2ESlack.unlinkSlackTest normalConfig
    , E2ESlack.slackUnreadAndNotificationsTest normalConfig
    , E2ESlack.slackMuteAndNotifyAllTest normalConfig
    , E2ESlack.slackUnreadOverviewTest normalConfig
    , E2ESlack.slackMentionDropdownTest normalConfig
    , E2ESlack.slackProfileAndWorkspaceChangesTest normalConfig
    , E2ESlack.slackNewConversationsTest normalConfig
    , E2ESlack.slackCatchUpAfterDropTest normalConfig
    , E2ESlack.slackExpiredLoginTest normalConfig
    , E2ESlack.slackLinkPreviewTest normalConfig
    , E2ESlack.slackSendFileTest imageUploadConfig
    , E2ESlack.slackReloadUserTest normalConfig
    , E2ESlack.slackCustomEmojiTest normalConfig
    , E2ESlack.slackLinkingToggleAndLimitTest normalConfig
    , E2ESlack.slackMentionOutsideChannelTest normalConfig
    , E2ESlack.slackThreadsTest normalConfig
    , E2ESlack.slackReactionsAndNewThreadTest normalConfig
    , E2ESlack.slackFilesTest normalConfig
    , E2ESlack.slackEditMessageTest normalConfig
    , E2ESlack.orphanedSlackWorkspacesTest normalConfig
    , E2EMisc.inactiveThreadsAreHiddenTest normalConfig
    , E2EMisc.onlyFiveThreadsAreShownTest normalConfig
    , E2EMisc.openLastViewedGuildOnStartupTest normalConfig
    , E2EMisc.notificationClickOpensConversationTest normalConfig
    , E2EMisc.notifyAdminsTest normalConfig
    , E2EMisc.dmThreadsTest normalConfig
    , E2EMisc.startingACallOrGameStaysReadTest normalConfig
    , E2EMisc.markMessageAsUnreadTest normalConfig
    , E2EMisc.staysReadWhileViewingTest normalConfig
    , E2EMisc.swipedAwayConversationStopsBeingViewedTest normalConfig
    , E2EMisc.androidBackButtonRetracesScreensTest normalConfig
    , E2EMisc.touchingTextInputDoesntStartDragTest normalConfig
    , E2EHelper.startTest
        "Admin can disable Discord account linking"
        E2EHelper.startTime
        normalConfig
        [ T.connectFrontend
            100
            E2EHelper.sessionId0
            "/"
            E2EHelper.desktopWindow
            (\admin ->
                [ E2EHelper.handleLogin E2EHelper.firefoxDesktop E2EHelper.adminEmail admin
                , admin.click 100 (Dom.id "guild_showUserOptions")
                , admin.click 100 (Dom.id "userOptions_gotoAdmin")
                , admin.click 100 (Dom.id "admin_expandSectionButton_Users")
                , admin.checkView
                    100
                    (Test.Html.Query.has [ Test.Html.Selector.text Pages.Admin.discordLinkingEnabledText ])
                , T.checkState
                    100
                    (\data ->
                        if (E2EHelper.unwrapBackend data.backend).discordLinkingEnabled then
                            Ok ()

                        else
                            Err "Discord account linking should be enabled by default"
                    )
                , admin.click 100 (Dom.id "discordLinkingEnabledId")
                , T.checkState
                    100
                    (\data ->
                        if (E2EHelper.unwrapBackend data.backend).discordLinkingEnabled then
                            Err "Discord account linking should have been disabled after toggling the checkbox"

                        else
                            Ok ()
                    )
                ]
            )

        -- With linking disabled, a user that logs in through the link page has
        -- their LinkDiscordRequest rejected by the backend.
        , T.connectFrontend
            100
            (Lamdera.sessionIdFromString "JoeSession")
            E2EHelper.linkDiscordUrl
            E2EHelper.desktopWindow
            (\user ->
                [ T.andThen
                    10
                    (\data -> [ user.portEvent 10 "load_startup_data_from_js" (E2EHelper.startupDataJson data.time E2EHelper.firefoxDesktop) ])
                , E2EHelper.handleLoginFromLoginPage E2EHelper.joeEmail user
                , user.input 100 (Dom.id "loginForm_name") "Joe"
                , user.click 100 (Dom.id "loginForm_submit")

                -- The backend rejects the LinkDiscordRequest, so the frontend
                -- lands back on the link-discord error page instead of linking.
                , user.checkView
                    1000
                    (Test.Html.Query.has [ Test.Html.Selector.text Frontend.discordLinkServerErrorText ])
                , T.checkState
                    100
                    (\data ->
                        if SeqDict.isEmpty (E2EHelper.unwrapBackend data.backend).discordUsers then
                            Ok ()

                        else
                            Err "No Discord account should be linked while linking is disabled"
                    )
                ]
            )
        ]
    , E2EHelper.startTest
        "Regenerate server secret button hits rust-server and applies response"
        E2EHelper.startTime
        normalConfig
        [ T.connectFrontend
            100
            E2EHelper.sessionId0
            "/"
            E2EHelper.desktopWindow
            (\admin ->
                [ E2EHelper.handleLogin E2EHelper.firefoxDesktop E2EHelper.adminEmail admin
                , admin.click 100 (Dom.id "guild_showUserOptions")
                , admin.click 100 (Dom.id "userOptions_gotoAdmin")
                , admin.click 100 (Dom.id "admin_expandSectionButton_API keys")
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text Pages.Admin.notRegeneratedText ])
                , admin.click 100 (Dom.id "admin_regenerateServerSecret")
                , T.checkState
                    100
                    (\data ->
                        case
                            List.filter
                                (\request ->
                                    (request.url == "http://localhost:3000/file/internal/regenerate-server-secret")
                                        && (request.method == "POST")
                                        && (request.requestedBy == RequestedByBackend)
                                        && List.member ( "x-secret-key", Env.secretKey ) request.headers
                                )
                                data.httpRequests
                        of
                            [ _ ] ->
                                Ok ()

                            [] ->
                                Err "Expected one POST to rust-server /file/internal/regenerate-server-secret"

                            _ ->
                                Err "Expected exactly one POST to rust-server /file/internal/regenerate-server-secret"
                    )
                , T.checkState
                    100
                    (\data ->
                        if SecretId.toString (E2EHelper.unwrapBackend data.backend).serverSecret == E2EHelper.regeneratedServerSecretValue then
                            Ok ()

                        else
                            Err
                                ("Backend server secret was not updated, got: "
                                    ++ SecretId.toString (E2EHelper.unwrapBackend data.backend).serverSecret
                                )
                    )
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text Pages.Admin.lastRegeneratedAtText ])
                , admin.checkView
                    100
                    (Test.Html.Query.hasNot
                        [ Test.Html.Selector.exactText Pages.Admin.notRegeneratedText
                        , Test.Html.Selector.exactText Pages.Admin.regeneratingText
                        ]
                    )
                ]
            )
        ]
    , E2EHelper.startTest
        "Create message with embeds and then edit that message"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                let
                    checkCards : Int -> Int -> T.Action ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
                    checkCards elmCampCardCount meetdownCardCount =
                        [ admin.checkView
                            100
                            (\html ->
                                Test.Html.Query.findAll [ Test.Html.Selector.exactText "Title for https://elm.camp/" ] html
                                    |> Test.Html.Query.count (Expect.equal elmCampCardCount)
                            )
                        , admin.checkView
                            100
                            (\html ->
                                Test.Html.Query.findAll [ Test.Html.Selector.exactText "Title for https://meetdown.app/" ] html
                                    |> Test.Html.Query.count (Expect.equal meetdownCardCount)
                            )
                        , admin.checkView
                            100
                            (Test.Html.Query.hasNot [ Test.Html.Selector.exactText "Title for https://some-other-website.app/" ])
                        , user.checkView
                            100
                            (\html ->
                                Test.Html.Query.findAll [ Test.Html.Selector.exactText "Title for https://elm.camp/" ] html
                                    |> Test.Html.Query.count (Expect.equal elmCampCardCount)
                            )
                        , user.checkView
                            100
                            (\html ->
                                Test.Html.Query.findAll [ Test.Html.Selector.exactText "Title for https://meetdown.app/" ] html
                                    |> Test.Html.Query.count (Expect.equal meetdownCardCount)
                            )
                        , user.checkView
                            100
                            (Test.Html.Query.hasNot [ Test.Html.Selector.exactText "Title for https://some-other-website.app/" ])
                        ]
                            |> T.collapsableGroup "Check cards"
                in
                [ E2EHelper.writeMessage admin 100 "Test https://elm.camp/ https://elm.camp/ https://meetdown.app/"
                , checkCards 2 1
                , T.collapsableGroup
                    "Edit message"
                    [ admin.custom
                        100
                        (Dom.id "guild_message_1")
                        "contextmenu"
                        (Json.Encode.object
                            [ ( "clientX", Json.Encode.float 50 )
                            , ( "clientY", Json.Encode.float 150 )
                            ]
                        )
                    , user.checkView
                        100
                        (Test.Html.Query.hasNot [ Test.Html.Selector.text "(editing...)" ])
                    , admin.click 2000 (Dom.id "messageMenu_editMessage")
                    , admin.input 200 (Dom.id "editMessageTextInput") "Edited https://elm.camp/ https://some-other-website.app/"
                    , user.checkView
                        100
                        (Test.Html.Query.has [ Test.Html.Selector.text "(editing...)" ])
                    , admin.keyDown 100 (Dom.id "editMessageTextInput") "Enter" []
                    ]
                , checkCards 1 0
                ]
            )
        ]
    , E2EMisc.richTextMessage False normalConfig
    , E2EMisc.richTextMessage True normalConfig
    , E2EDrawing.drawOnMessages imageUploadConfig
    , E2EDrawing.drawingScalesWithImages wideImageUploadConfig
    , E2EDrawing.drawWithTouch normalConfig
    , E2EDrawing.newMessagesWhileDrawing normalConfig
    , E2EHelper.startTest
        "New message warning while scrolled up"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                [ -- Messages that arrive while the conversation is scrolled to the bottom
                  -- scroll it down again, so there's nothing to warn about
                  E2EHelper.writeMessage user 100 "Hello!"
                , admin.checkView
                    100
                    (Test.Html.Query.hasNot [ Test.Html.Selector.text "Click here to jump to the bottom" ])

                -- Once the user has scrolled up the conversation stays where it is and
                -- the messages they missed are counted instead
                , E2EHelper.scrollToMiddle admin
                , E2EHelper.writeMessage user 100 "Hello again!"
                , admin.checkView
                    100
                    (Test.Html.Query.has
                        [ Test.Html.Selector.text "1 new message. Click here to jump to the bottom." ]
                    )
                , E2EHelper.writeMessage user 100 "Anyone there?"
                , admin.checkView
                    100
                    (Test.Html.Query.has
                        [ Test.Html.Selector.text "2 new messages. Click here to jump to the bottom." ]
                    )
                , admin.snapshotView 100 { name = "New message warning while scrolled up" }

                -- Scrolling back to the bottom yourself means you've seen them
                , E2EHelper.scrollToBottom admin
                , admin.checkView
                    100
                    (Test.Html.Query.hasNot [ Test.Html.Selector.text "Click here to jump to the bottom" ])

                -- Pressing the warning also clears it
                , E2EHelper.scrollToMiddle admin
                , E2EHelper.writeMessage user 100 "One more"
                , admin.checkView
                    100
                    (Test.Html.Query.has
                        [ Test.Html.Selector.text "1 new message. Click here to jump to the bottom." ]
                    )
                , admin.click 100 Pages.Guild.newMessagesId
                , admin.checkView
                    100
                    (Test.Html.Query.hasNot [ Test.Html.Selector.text "Click here to jump to the bottom" ])
                ]
            )
        ]
    , E2EHelper.startTest
        "Opening another conversation starts at the bottom even if the last one was scrolled up"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                [ E2EHelper.scrollToMiddle admin
                , E2EHelper.openDm admin 100 "2"
                , E2EHelper.openDm user 100 "0"
                , E2EHelper.writeMessage user 100 "Hello!"
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.exactText "Hello!" ])
                , admin.checkView
                    100
                    (Test.Html.Query.hasNot [ Test.Html.Selector.text "Click here to jump to the bottom" ])
                ]
            )
        ]
    , E2EHelper.startTest
        "A new message while scrolled up shows how many messages are new"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                [ E2EHelper.writeMessage admin 100 "First"
                , E2EHelper.scrollToMiddle admin
                , E2EHelper.writeMessage user 100 "Second"
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text "1 new message. Click here to jump to the bottom." ])
                , E2EHelper.writeMessage user 100 "Third"
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text "2 new messages. Click here to jump to the bottom." ])
                , E2EHelper.scrollToBottom admin
                , admin.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.id (Dom.idToString Pages.Guild.newMessagesId) ])
                ]
            )
        ]
    , E2EHelper.startTest
        "Scrolling up and down a long channel keeps at most 90 messages loaded"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                let
                    message : Int -> String
                    message index =
                        "Message " ++ String.fromInt index

                    returnText : String
                    returnText =
                        "Click here to return to most recent messages"

                    has : List Int -> T.Action ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
                    has indices =
                        admin.checkView 100 (Test.Html.Query.has (List.map (message >> Test.Html.Selector.exactText) indices))

                    hasNot : List Int -> T.Action ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
                    hasNot indices =
                        List.map
                            (\index -> admin.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.exactText (message index) ]))
                            indices
                            |> T.group

                    -- Besides the visible messages, the newest message and anything the visible
                    -- messages reply to stay loaded, and there are no replies here
                    checkLoadedCount : T.Action ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
                    checkLoadedCount =
                        admin.checkModel
                            100
                            (\model ->
                                case Audio.userModel model of
                                    Types.Loaded loaded ->
                                        case loaded.loginStatus of
                                            Types.LoggedIn loggedIn ->
                                                case
                                                    (Local.model loggedIn.localState).guilds
                                                        |> SeqDict.values
                                                        |> List.concatMap (\guild -> SeqDict.values guild.channels)
                                                        |> List.map (\channel -> List.length (MessageArray.toList channel.messages))
                                                        |> List.maximum
                                                of
                                                    Just count ->
                                                        if count <= VisibleMessages.maxCount + 1 then
                                                            Ok ()

                                                        else
                                                            Err (String.fromInt count ++ " messages are loaded in a channel")

                                                    Nothing ->
                                                        Err "No channels"

                                            Types.NotLoggedIn _ ->
                                                Err "Not logged in"

                                    Types.Loading _ ->
                                        Err "Still loading"
                            )
                in
                [ -- Slow enough to stay under the rate limit
                  List.range 1 120 |> List.map (\index -> E2EHelper.writeMessage admin 1000 (message index)) |> T.group

                -- Sitting at the bottom while messages arrive pushes the oldest out
                , has [ 31, 120 ]
                , hasNot [ 30 ]
                , checkLoadedCount

                -- Scrolling up loads older messages and unloads the newest
                , admin.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.text returnText ])
                , E2EHelper.scrollToTop admin
                , has [ 1, 90 ]
                , hasNot [ 91, 120 ]
                , checkLoadedCount
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text returnText ])

                -- Scrolling down loads them back and unloads the oldest
                , E2EHelper.scrollToBottom admin
                , has [ 31, 120 ]
                , hasNot [ 30 ]
                , checkLoadedCount
                , admin.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.text returnText ])

                -- A message from someone else while scrolled up can't be shown, and pressing
                -- the warning goes back to the newest messages
                , E2EHelper.scrollToMiddle admin
                , E2EHelper.scrollToTop admin
                , has [ 1 ]
                , hasNot [ 120 ]
                , E2EHelper.writeMessage user 100 (message 121)
                , hasNot [ 121 ]
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text "1 new message. Click here to jump to the bottom." ])
                , admin.click 100 Pages.Guild.newMessagesId
                , has [ 92, 121 ]
                , hasNot [ 91 ]
                , checkLoadedCount
                , admin.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.id (Dom.idToString Pages.Guild.newMessagesId) ])

                -- Sending a message while scrolled up goes back to the newest messages too. That
                -- only had the newest page loaded, so it takes three pages to get 121 out of view.
                , List.repeat 3 (T.group [ E2EHelper.scrollToMiddle admin, E2EHelper.scrollToTop admin ]) |> T.group
                , has [ 2, 91 ]
                , hasNot [ 1, 92, 121 ]
                , E2EHelper.writeMessage admin 100 (message 122)
                , has [ 93, 122 ]
                , checkLoadedCount

                -- So does coming back to the channel after leaving it scrolled up
                , List.repeat 3 (T.group [ E2EHelper.scrollToMiddle admin, E2EHelper.scrollToTop admin ]) |> T.group
                , hasNot [ 122 ]
                , E2EHelper.openDm admin 100 "2"
                , admin.click 100 (Dom.id "guild_openGuild_1")

                -- The newest page carries on from where the conversation was left, so that's
                -- added on rather than replacing it
                , has [ 33, 122 ]
                , hasNot [ 32 ]
                , checkLoadedCount

                -- With nothing new, pressing it goes back to the newest messages too
                , E2EHelper.scrollToMiddle admin
                , E2EHelper.scrollToTop admin
                , hasNot [ 122 ]
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text returnText ])
                , admin.click 100 Pages.Guild.newMessagesId
                , has [ 33, 122 ]
                , hasNot [ 32 ]
                , admin.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.text returnText ])
                ]
            )
        ]
    , E2EHelper.startTest
        "Friend label shows typing indicator"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                [ E2EHelper.openDm admin 100 "2"
                , E2EHelper.writeMessage admin 100 "Hello from admin"
                , user.click 100 (Dom.id "guildIcon_showFriends")
                , user.checkView
                    100
                    (Test.Html.Query.hasNot
                        [ Test.Html.Selector.exactText Pages.Guild.typingText, Test.Html.Selector.exactText Pages.Guild.editingText ]
                    )

                -- Admin types in DM, user sees "Typing..." but admin does not
                , admin.input 100 (Dom.id "channel_textinput") "I am typing"
                , user.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.exactText Pages.Guild.typingText ])
                , admin.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.exactText Pages.Guild.typingText ])

                -- Admin sends the message, typing indicator disappears
                , admin.click 100 (Dom.id "guild_friendLabel_2")
                , admin.keyDown 100 (Dom.id "channel_textinput") "Enter" []
                , user.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.exactText Pages.Guild.typingText ])

                -- Admin edits a message, user sees "Editing..." but admin does not
                , admin.custom
                    100
                    (Dom.id "guild_message_0")
                    "contextmenu"
                    (Json.Encode.object
                        [ ( "clientX", Json.Encode.float 50 )
                        , ( "clientY", Json.Encode.float 150 )
                        ]
                    )
                , admin.click 2000 (Dom.id "messageMenu_editMessage")
                , admin.input 200 (Dom.id "editMessageTextInput") "Edited message"
                , user.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.exactText Pages.Guild.editingText ])
                , admin.click 100 (Dom.id "guildIcon_showFriends")
                , admin.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.exactText Pages.Guild.editingText ])

                -- Admin finishes editing, editing indicator disappears
                , admin.click 100 (Dom.id "guild_friendLabel_2")
                , admin.keyDown 100 (Dom.id "editMessageTextInput") "Enter" []
                , user.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.exactText Pages.Guild.editingText ])
                ]
            )
        ]
    , E2EHelper.startTest
        "Emoji selector arrow key navigation"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin _ ->
                let
                    checkHover :
                        (Maybe { index : Int, emoji : Emoji.EmojiOrSticker } -> Result String ())
                        -> T.Action ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
                    checkHover predicate =
                        admin.checkModel
                            100
                            (\model ->
                                case Audio.userModel model of
                                    Types.Loaded loaded ->
                                        case loaded.loginStatus of
                                            Types.LoggedIn loggedIn ->
                                                predicate loggedIn.emojiSelector.emojiHovered

                                            _ ->
                                                Err "Admin isn't logged in"

                                    Types.Loading _ ->
                                        Err "Admin frontend didn't finish loading"
                            )

                    expectHovered :
                        Maybe Emoji.EmojiOrSticker
                        -> Maybe { index : Int, emoji : Emoji.EmojiOrSticker }
                        -> Result String ()
                    expectHovered expected actual =
                        if Maybe.map .emoji actual == expected then
                            Ok ()

                        else
                            Err ("Expected emojiHovered to be " ++ Debug.toString expected ++ " but was " ++ Debug.toString actual)

                    expectSomeHovered : Maybe { index : Int, emoji : Emoji.EmojiOrSticker } -> Result String ()
                    expectSomeHovered actual =
                        case actual of
                            Just _ ->
                                Ok ()

                            Nothing ->
                                Err "Expected some emoji to be hovered but none was"
                in
                [ admin.click 100 (Dom.id "messageMenu_channelInput_openEmojiSelector")
                , checkHover (expectHovered Nothing)

                -- Left/right do nothing while no emoji is highlighted.
                , admin.keyDown 100 Emoji.searchInputId "ArrowRight" []
                , checkHover (expectHovered Nothing)
                , admin.keyDown 100 Emoji.searchInputId "ArrowLeft" []
                , checkHover (expectHovered Nothing)

                -- ArrowDown enters keyboard navigation and highlights the first emoji.
                , admin.keyDown 100 Emoji.searchInputId "ArrowDown" []
                , checkHover expectSomeHovered

                -- ArrowRight keeps navigation going while something is highlighted.
                , admin.keyDown 100 Emoji.searchInputId "ArrowRight" []
                , checkHover expectSomeHovered

                -- ArrowUp from the top row clears the highlight so the cursor
                -- is free again and no emoji is highlighted.
                , admin.keyDown 100 Emoji.searchInputId "ArrowUp" []
                , checkHover (expectHovered Nothing)

                -- ArrowDown then Enter selects and closes the selector.
                , admin.keyDown 100 Emoji.searchInputId "ArrowDown" []
                , checkHover expectSomeHovered
                , admin.keyDown 100 Emoji.searchInputId "Enter" []
                , admin.checkView
                    100
                    (Test.Html.Query.hasNot
                        [ Test.Html.Selector.id (Dom.idToString Emoji.searchInputId) ]
                    )
                , T.andThen
                    100
                    (\data ->
                        case List.filter (\request -> request.portName == "exec_command_to_js") data.portRequests of
                            [ _ ] ->
                                []

                            _ ->
                                [ admin.checkModel 100 (\_ -> Err "Expected emoji to be assigned to text input") ]
                    )
                ]
            )
        ]
    , E2EHelper.startTest
        "User receives email notifications when the setting is enabled"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                let
                    -- The guild created in the setup helper has id 1.
                    guildId : Id GuildId
                    guildId =
                        Id.fromInt 1
                in
                [ -- Get notified about every message in the guild and stop viewing
                  -- the channel, so that incoming messages generate notifications.
                  user.sendToBackend
                    100
                    (LocalModelChangeRequest (ChangeId 100) (Local_SetGuildNotificationLevel guildId NotifyOnEveryMessage))
                , user.sendToBackend
                    100
                    (LocalModelChangeRequest (ChangeId 101) (Local_CurrentlyViewing { markMessagesAsViewed = False } StopViewingChannel))

                -- Email notifications are off by default, so this message must not send an email.
                , admin.click 100 (Dom.id "channel_textinput")
                , admin.input 100 (Dom.id "channel_textinput") "Before enabling email"
                , admin.keyDown 100 (Dom.id "channel_textinput") "Enter" []
                , T.checkState
                    100
                    (\data ->
                        case List.filterMap (E2EHelper.isNotificationEmail E2EHelper.userEmail) data.httpRequests of
                            [] ->
                                Ok ()

                            _ :: _ ->
                                Err "No email should be sent while email notifications are disabled"
                    )

                -- Enable email notifications through the user options UI.
                , user.click 100 (Dom.id "guild_showUserOptions")
                , user.keyUp 100 (Dom.id "userOptions_emailNotifications") "ArrowDown" []
                , user.click 100 (Dom.id "userOptions_closeUserOptions")

                -- Closing the user options returns the user to the channel, so stop viewing again.
                , user.sendToBackend
                    100
                    (LocalModelChangeRequest (ChangeId 102) (Local_CurrentlyViewing { markMessagesAsViewed = False } StopViewingChannel))

                -- Now a new message should trigger an email notification to the user.
                , admin.click 100 (Dom.id "channel_textinput")
                , admin.input 100 (Dom.id "channel_textinput") "You have a *new* message"
                , admin.keyDown 100 (Dom.id "channel_textinput") "Enter" []
                , T.checkState
                    100
                    (\data ->
                        case List.filterMap (E2EHelper.isNotificationEmail E2EHelper.userEmail) data.httpRequests of
                            [ body ] ->
                                if String.contains "You have a *new* message" body then
                                    Ok ()

                                else
                                    Err "Notification email did not contain the message text"

                            [] ->
                                Err "Expected a notification email after enabling email notifications"

                            _ ->
                                Err "Too many notification emails"
                    )
                ]
            )
        ]
    , E2EHelper.startTest
        "Message length limit and counter"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                let
                    shortText : String
                    shortText =
                        String.repeat 100 "a"

                    atThreshold : String
                    atThreshold =
                        String.repeat 1100 "b"

                    atLimit : String
                    atLimit =
                        String.repeat 2000 "c"

                    -- Goes over the limit by appending fewer than 1000 chars to the previous
                    -- input, so it doesn't count as a large paste (which would get converted
                    -- into a file attachment instead of overflowing the message).
                    overLimit : String
                    overLimit =
                        atThreshold ++ String.repeat 901 "d"

                    overLimitEdit : String
                    overLimitEdit =
                        atLimit ++ "d"
                in
                [ E2EHelper.focusEvent admin 100 (Just (Dom.id "channel_textinput")) (Just { start = 0, end = 0 })
                , admin.click 100 (Dom.id "channel_textinput")

                -- Below the counter threshold: no counter is rendered.
                , admin.input 100 (Dom.id "channel_textinput") shortText
                , admin.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.text "/2000" ])

                -- Hitting the threshold shows the counter.
                , admin.input 100 (Dom.id "channel_textinput") atThreshold
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text "900/2000" ])

                -- Going over the limit still shows the counter, and Enter refuses to send.
                , admin.input 100 (Dom.id "channel_textinput") overLimit
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text "-1/2000" ])
                , admin.keyDown 100 (Dom.id "channel_textinput") "Enter" []
                , admin.click 100 (Dom.id "messageMenu_channelInput_sendMessage")
                , admin.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.id "guild_message_1" ])

                -- Exactly 2000 chars is allowed and Enter sends.
                , admin.input 100 (Dom.id "channel_textinput") atLimit
                , admin.keyDown 100 (Dom.id "channel_textinput") "Enter" []
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.id "guild_message_1" ])

                -- Editing the message over the limit is blocked too.
                , admin.custom
                    100
                    (Dom.id "guild_message_1")
                    "contextmenu"
                    (Json.Encode.object
                        [ ( "clientX", Json.Encode.float 50 )
                        , ( "clientY", Json.Encode.float 150 )
                        ]
                    )
                , admin.click 2000 (Dom.id "messageMenu_editMessage")
                , admin.input 200 (Dom.id "editMessageTextInput") overLimitEdit
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text "-1/2000" ])
                , admin.keyDown 100 (Dom.id "editMessageTextInput") "Enter" []

                -- Enter with over-limit text leaves the edit dialog open (counter still shown).
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text "-1/2000" ])

                -- A valid edit within the limit still works.
                , admin.input 200 (Dom.id "editMessageTextInput") "Short edit"
                , admin.keyDown 100 (Dom.id "editMessageTextInput") "Enter" []
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text "Short edit" ])
                , user.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text "Short edit" ])
                , user.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.id "guild_message_2" ])
                , user.sendToBackend
                    100
                    (LocalModelChangeRequest (ChangeId 1)
                        (Local_SendMessage
                            (Time.millisToPosix 0)
                            Time.utc
                            (GuildOrDmId_Guild { guildId = Id.fromInt 1, channelId = Id.fromInt 0 })
                            (NonemptyString 'm' (String.repeat RichText.maxLength "m"))
                            (Message.NoThreadWithRepliedTo Message.NoReply)
                            SeqDict.empty
                            []
                        )
                    )
                , user.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.id "guild_message_2" ])
                , admin.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.id "guild_message_2" ])
                ]
            )
        ]
    , E2EHelper.startTest
        "Message length limit and counter mobile"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.iphone14Window
            (\admin user ->
                let
                    shortText : String
                    shortText =
                        String.repeat 100 "a"

                    atThreshold : String
                    atThreshold =
                        String.repeat 1100 "b"

                    atLimit : String
                    atLimit =
                        String.repeat 2000 "c"

                    -- Goes over the limit by appending fewer than 1000 chars to the previous
                    -- input, so it doesn't count as a large paste (which would get converted
                    -- into a file attachment instead of overflowing the message).
                    overLimit : String
                    overLimit =
                        atThreshold ++ String.repeat 901 "d"

                    overLimitEdit : String
                    overLimitEdit =
                        atLimit ++ "d"
                in
                [ E2EHelper.focusEvent admin 100 (Just (Dom.id "channel_textinput")) (Just { start = 0, end = 0 })
                , admin.click 100 (Dom.id "channel_textinput")

                -- Below the counter threshold: no counter is rendered.
                , admin.input 100 (Dom.id "channel_textinput") shortText
                , admin.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.text "/2000" ])

                -- Hitting the threshold shows the counter.
                , admin.input 100 (Dom.id "channel_textinput") atThreshold
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text "900/2000" ])

                -- Going over the limit still shows the counter, and Enter refuses to send.
                , admin.input 100 (Dom.id "channel_textinput") overLimit
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text "-1/2000" ])
                , admin.click 100 (Dom.id "messageMenu_channelInput_sendMessage")
                , admin.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.id "guild_message_1" ])

                -- Exactly 2000 chars is allowed and Enter sends.
                , admin.input 100 (Dom.id "channel_textinput") atLimit
                , admin.click 100 (Dom.id "messageMenu_channelInput_sendMessage")
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.id "guild_message_1" ])

                -- Editing the message over the limit is blocked too.
                , admin.custom
                    100
                    (Dom.id "guild_message_1")
                    "contextmenu"
                    (Json.Encode.object
                        [ ( "clientX", Json.Encode.float 50 )
                        , ( "clientY", Json.Encode.float 150 )
                        ]
                    )
                , admin.click 2000 (Dom.id "messageMenu_editMessage")
                , admin.input 200 (Dom.id "editMessageTextInput") overLimitEdit
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text "-1/2000" ])
                , admin.click 100 (Dom.id "messageMenu_editMobile_sendMessage")

                -- Enter with over-limit text leaves the edit dialog open (counter still shown).
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text "-1/2000" ])

                -- A valid edit within the limit still works.
                , admin.input 200 (Dom.id "editMessageTextInput") "Short edit"
                , admin.click 100 (Dom.id "messageMenu_editMobile_sendMessage")
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text "Short edit" ])
                , user.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text "Short edit" ])
                , user.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.id "guild_message_2" ])
                ]
            )
        ]
    , T.testGroup "Discord" (E2EDiscord.discordTests normalConfig discordOp0Ready discordOp0ReadySupplemental)
    , E2EHelper.startTest
        "Connect multiple devices"
        E2EHelper.startTime
        normalConfig
        [ T.connectFrontend
            100
            E2EHelper.sessionId0
            "/"
            E2EHelper.desktopWindow
            (\adminA ->
                [ E2EHelper.handleLogin E2EHelper.firefoxDesktop E2EHelper.adminEmail adminA
                , adminA.click 100 (Dom.id "guild_showUserOptions")
                , adminA.click 100 (Dom.id "userOptions_connectedDevices")
                , E2EHelper.hasExactText adminA [ "Windows • Firefox", UserOptions.currentDeviceText ]
                , T.connectFrontend
                    100
                    E2EHelper.sessionId1
                    "/"
                    E2EHelper.desktopWindow
                    (\adminB ->
                        [ E2EHelper.handleLogin E2EHelper.safariIphone E2EHelper.adminEmail adminB
                        , E2EHelper.hasExactText adminA [ "iPhone • Safari", "Windows • Firefox", UserOptions.currentDeviceText ]
                        , adminB.click 100 (Dom.id "guild_showUserOptions")
                        , adminB.click 100 (Dom.id "userOptions_connectedDevices")
                        , T.connectFrontend
                            100
                            E2EHelper.sessionId2
                            "/"
                            E2EHelper.desktopWindow
                            (\adminC ->
                                [ E2EHelper.handleLogin E2EHelper.chromeDesktop E2EHelper.adminEmail adminC
                                , E2EHelper.hasExactText
                                    adminA
                                    [ "iPhone • Safari"
                                    , "Windows • Firefox"
                                    , "Current device"
                                    , "Windows • Chrome"
                                    ]
                                , adminC.click 100 (Dom.id "guild_showUserOptions")
                                , adminC.click 100 (Dom.id "userOptions_connectedDevices")
                                , E2EHelper.hasExactText
                                    adminC
                                    [ "iPhone • Safari"
                                    , "Windows • Firefox"
                                    , "Windows • Chrome"
                                    , "Current device"
                                    ]
                                ]
                            )

                        -- Closing that frontend leaves adminC's device with nothing connected,
                        -- so its row starts saying how long ago it was last in use. That is
                        -- when it dropped off a moment ago, not when it signed in.
                        , adminA.checkView
                            100
                            (Test.Html.Query.has [ Test.Html.Selector.text "Last active 1\u{00A0}minute" ])
                        , adminB.click 100 (Dom.id "options_logout")
                        , E2EHelper.hasNotExactText adminA [ "iPhone • Safari" ]
                        , E2EHelper.hasExactText adminA [ "Windows • Chrome", "Windows • Firefox", UserOptions.currentDeviceText ]
                        ]
                    )
                ]
            )
        ]
    , E2EHelper.startTest
        "Logout another session linked to you"
        E2EHelper.startTime
        normalConfig
        [ T.connectFrontend
            100
            E2EHelper.sessionId0
            "/"
            E2EHelper.desktopWindow
            (\adminA ->
                [ E2EHelper.handleLogin E2EHelper.firefoxDesktop E2EHelper.adminEmail adminA
                , adminA.click 100 (Dom.id "guild_showUserOptions")
                , adminA.click 100 (Dom.id "userOptions_connectedDevices")
                , T.connectFrontend
                    100
                    E2EHelper.sessionId1
                    "/"
                    E2EHelper.desktopWindow
                    (\adminB ->
                        [ E2EHelper.handleLogin E2EHelper.safariIphone E2EHelper.adminEmail adminB

                        -- adminA sees adminB's session in the connected devices list
                        , E2EHelper.hasExactText adminA [ "iPhone • Safari", "Windows • Firefox", UserOptions.currentDeviceText ]

                        -- adminB is logged in (it's viewing the app, not the login page)
                        , E2EHelper.hasNotText adminB [ Pages.Home.loginSignupText ]

                        -- adminA logs out adminB's session
                        , adminA.click 100 (E2EHelper.logoutOtherSessionButtonId E2EHelper.sessionId1)

                        -- adminB has been logged out and is shown the login page
                        , E2EHelper.hasText adminB [ Pages.Home.loginSignupText ]

                        -- adminB's session is removed from adminA's connected devices list, and adminA
                        -- itself stays logged in
                        , E2EHelper.hasNotExactText adminA [ "iPhone • Safari" ]
                        , E2EHelper.hasExactText adminA [ "Windows • Firefox", UserOptions.currentDeviceText ]
                        ]
                    )
                ]
            )
        ]
    , E2EHelper.startTest
        "spoilers"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                [ E2EHelper.writeMessage admin 100 "This message is ||very|| ||secret||"
                , admin.mouseEnter 100 (Dom.id "guild_message_1") ( 10, 10 ) []
                , admin.custom
                    100
                    (Dom.id "miniView_reply")
                    "click"
                    (Json.Encode.object
                        [ ( "clientX", Json.Encode.int 300 )
                        , ( "clientY", Json.Encode.int 300 )
                        ]
                    )
                , E2EHelper.writeMessage admin 100 "Another ||*super*|| *||secret||* message"
                , E2EHelper.clickSpoiler user (Dom.id "spoiler_1_0")
                , E2EHelper.clickSpoiler user (Dom.id "spoiler_1_1")
                , E2EHelper.clickSpoiler user (Dom.id "spoiler_2_1")
                , E2EHelper.clickSpoiler user (Dom.id "spoiler_2_0")
                , E2EHelper.createThread admin (Id.fromInt 2)
                , E2EHelper.clickSpoiler admin (Dom.id "spoiler_2_0")
                , E2EHelper.clickSpoiler admin (Dom.id "spoiler_2_1")
                , E2EHelper.writeMessage admin 100 "||*super*|| ||duper|| *||secret||* text"
                , user.click 100 (Dom.id "guild_threadStarterIndicator_2")
                , E2EHelper.clickSpoiler admin (Dom.id "threadSpoiler_0_0")
                , E2EHelper.clickSpoiler admin (Dom.id "threadSpoiler_0_2")
                ]
            )
        ]
    , E2EHelper.startTest
        "Mobile edit message"
        E2EHelper.startTime
        normalConfig
        [ T.connectFrontend
            100
            E2EHelper.sessionId2
            "/"
            E2EHelper.iphone14Window
            (\admin ->
                [ E2EHelper.handleLogin E2EHelper.safariIphone E2EHelper.adminEmail admin
                , admin.click 100 (Dom.id "guild_openGuild_0")
                , E2EHelper.writeMessageMobile admin "Test"
                , admin.custom
                    100
                    (Dom.id "guild_message_0")
                    "contextmenu"
                    (Json.Encode.object
                        [ ( "clientX", Json.Encode.float 50 )
                        , ( "clientY", Json.Encode.float 150 )
                        ]
                    )
                , admin.click 2000 (Dom.id "messageMenu_editMessage")
                , admin.input 1000 (Dom.id "editMessageTextInput") "Test Edited"
                , admin.input 200 (Dom.id "editMessageTextInput") "Test Edited\nLinebreak"
                , admin.click 1000 (Dom.id "messageMenu_editMobile_sendMessage")
                ]
            )
        ]
    , E2EHelper.startTest
        "Desktop edit message"
        E2EHelper.startTime
        normalConfig
        [ T.connectFrontend
            100
            E2EHelper.sessionId2
            "/"
            E2EHelper.desktopWindow
            (\admin ->
                [ E2EHelper.handleLogin E2EHelper.safariIphone E2EHelper.adminEmail admin
                , admin.click 100 (Dom.id "guild_openGuild_0")
                , E2EHelper.writeMessageMobile admin "Test"
                , admin.custom
                    100
                    (Dom.id "guild_message_0")
                    "contextmenu"
                    (Json.Encode.object
                        [ ( "clientX", Json.Encode.float 50 )
                        , ( "clientY", Json.Encode.float 150 )
                        ]
                    )
                , E2EHelper.hasExactText admin [ MessageMenu.editMessageText ]
                , admin.click 2000 (Dom.id "messageMenu_editMessage")
                , E2EHelper.hasNotExactText admin [ MessageMenu.editMessageText ]
                , admin.input 1000 (Dom.id "editMessageTextInput") "Test Edited"
                , admin.input 200 (Dom.id "editMessageTextInput") "Test Edited\nLinebreak"
                , E2EHelper.hasText admin [ "to cancel edit" ]
                , admin.keyDown 100 (Dom.id "editMessageTextInput") "Enter" []
                , E2EHelper.hasNotText admin [ "to cancel edit" ]
                ]
            )
        ]
    , E2EHelper.startTest
        "Edit guild message by pressing up arrow in channel input"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                -- More than five messages, interleaved between both users, and the most recent
                -- message overall is from the other user. Pressing up should still skip the other
                -- user's messages and edit the admin's own most recent message.
                [ E2EHelper.writeMessage admin 100 "Admin message one"
                , E2EHelper.writeMessage user 100 "User message one"
                , E2EHelper.writeMessage admin 100 "Admin message two"
                , E2EHelper.writeMessage user 100 "User message two"
                , E2EHelper.writeMessage admin 100 "Admin message three"
                , E2EHelper.writeMessage user 100 "User message three"
                , E2EHelper.editMostRecentMessageViaArrowUp admin "Admin message three" "Admin message three edited"

                -- Only the admin's most recent message was edited; earlier messages are untouched.
                , admin.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.exactText "Admin message three" ])
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.exactText "Admin message one" ])
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.exactText "Admin message two" ])

                -- The other user's messages, including the most recent one, are untouched.
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.exactText "User message three" ])

                -- The edit is also visible to the other user.
                , user.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.exactText "Admin message three edited" ])
                ]
            )
        ]
    , E2EHelper.startTest
        "Edit DM message by pressing up arrow in channel input"
        E2EHelper.startTime
        normalConfig
        [ T.connectFrontend
            100
            E2EHelper.sessionId0
            "/"
            E2EHelper.desktopWindow
            (\admin ->
                [ E2EHelper.handleLogin E2EHelper.firefoxDesktop E2EHelper.adminEmail admin
                , E2EHelper.inviteUser
                    admin
                    (\user ->
                        [ E2EHelper.openDm user 1000 "0"
                        , E2EHelper.writeMessage user 100 "Hello from user"
                        , admin.click 100 (Dom.id "guildsColumn_openDm_2")
                        , E2EHelper.writeMessage admin 100 "First DM"
                        , E2EHelper.writeMessage admin 100 "Second DM"
                        , E2EHelper.editMostRecentMessageViaArrowUp admin "Second DM" "Second DM edited"

                        -- Only the most recent message we wrote was edited.
                        , admin.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.exactText "Second DM" ])
                        , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.exactText "First DM" ])

                        -- The other side of the DM sees the edit too.
                        , user.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.exactText "Second DM edited" ])
                        ]
                    )
                ]
            )
        ]
    , E2EHelper.startTest
        "Edit thread message by pressing up arrow in channel input"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                -- More than five thread messages, interleaved, with the other user sending the
                -- most recent message.
                [ E2EHelper.writeMessage admin 100 "Thread starter"
                , E2EHelper.createThread admin (Id.fromInt 1)
                , E2EHelper.writeMessage admin 100 "Admin thread one"
                , user.click 100 (Dom.id "guild_threadStarterIndicator_1")
                , E2EHelper.writeMessage user 100 "User thread one"
                , E2EHelper.writeMessage admin 100 "Admin thread two"
                , E2EHelper.writeMessage user 100 "User thread two"
                , E2EHelper.writeMessage admin 100 "Admin thread three"
                , E2EHelper.writeMessage user 100 "User thread three"
                , E2EHelper.editMostRecentMessageViaArrowUp admin "Admin thread three" "Admin thread three edited"

                -- Only the admin's most recent thread message was edited; the earlier replies are untouched.
                , admin.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.exactText "Admin thread three" ])
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.exactText "Admin thread one" ])
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.exactText "User thread three" ])
                ]
            )
        ]
    , E2EHelper.startTest
        "Change notification level"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                [ user.click 100 (Dom.id "guild_inviteLinkCreatorRoute")
                , user.keyUp 100 (Dom.id "guild_notificationLevel") "ArrowDown" []
                , E2EHelper.writeMessage admin 100 "Test"
                , E2EHelper.checkNotification E2EHelper.adminName "Test"
                , E2EHelper.writeMessage admin 100 "Test 2"
                , user.click 100 (Dom.id "guild_openChannel_0")
                , E2EHelper.writeMessage user 100 "I shouldn't get notified"
                , E2EHelper.checkNoNotification "I shouldn't get notified"
                ]
            )
        ]

    --, E2EHelper.startTest
    --    "Remove direct mention when viewed on another session"
    --    E2EHelper.startTime
    --    normalConfig
    --    [ E2EHelper.connectTwoUsersAndJoinNewGuild
    --       E2EHelper.desktopWindow (\admin user ->
    --            [ user.click 100 (Dom.id "guildIcon_showFriends")
    --            , writeMessage admin 100 "@Stevie Steve"
    --            , writeMessage admin 100 "@Stevie Steve"
    --            , writeMessage admin 100 "@Stevie Steve"
    --            , hasExactText user [ "3" ]
    --            , T.connectFrontend
    --                100
    --                sessionId1
    --                (Route.encode (Route.HomePageRoute Nothing))
    --                E2EHelper.desktopWindow
    --                (\userReload ->
    --                    [ userReload.portEvent 10 "load_startup_data_from_js" (E2EHelper.startupDataJson E2EHelper.firefoxDesktop)
    --                    , userReload.click 100 (Dom.id "guild_openGuild_1")
    --                    , hasExactText user [ "3" ]
    --                    , userReload.click 100 (Dom.id "guildIcon_showFriends")
    --                    , hasNotExactText user [ "3" ]
    --                    ]
    --                )
    --            ]
    --        )
    --    ]
    , E2EHelper.startTest
        "Check notification icons appear"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                [ user.click 100 (Dom.id "guildIcon_showFriends")
                , admin.click 100 (Dom.id "guild_newChannel")
                , admin.input 100 (Dom.id "newChannelName") "Second-channel-goes-here"
                , admin.click 100 (Dom.id "guild_createChannel")
                , E2EHelper.writeMessage admin 100 "First message"
                , E2EHelper.writeMessage admin 100 "Next message"
                , E2EHelper.writeMessage admin 100 "Third message"
                , user.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.attribute (Html.Attributes.attribute "aria-label" "3") ])
                , user.click 100 (Dom.id "guild_openGuild_1")
                , user.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.attribute (Html.Attributes.attribute "aria-label" "3") ])
                , E2EHelper.writeMessage admin 100 "@Stevie Steve Hello!"
                , E2EHelper.writeMessage admin 100 "@Stevie Steve Hello again!"
                , user.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.attribute (Html.Attributes.attribute "aria-label" "2") ])
                , T.connectFrontend
                    100
                    E2EHelper.sessionId1
                    (Route.encode (Route.HomePageRoute Nothing))
                    E2EHelper.desktopWindow
                    (\userReload ->
                        [ T.andThen
                            10
                            (\data -> [ userReload.portEvent 10 "load_startup_data_from_js" (E2EHelper.startupDataJson data.time E2EHelper.firefoxDesktop) ])
                        , userReload.checkView
                            100
                            (Test.Html.Query.has [ Test.Html.Selector.attribute (Html.Attributes.attribute "aria-label" "2") ])
                        ]
                    )
                ]
            )
        ]
    , E2EHelper.startTest
        "Muting a channel or thread hides its notification dot"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                let
                    -- The channel gets one unread message and the thread inside it two, so
                    -- the two notification dots can be told apart by their count.
                    channelDot : Test.Html.Selector.Selector
                    channelDot =
                        Test.Html.Selector.attribute (Html.Attributes.attribute "aria-label" "1")

                    threadDot : Test.Html.Selector.Selector
                    threadDot =
                        Test.Html.Selector.attribute (Html.Attributes.attribute "aria-label" "2")
                in
                [ -- The admin writes in a channel and a thread the user isn't looking at.
                  user.click 100 (Dom.id "guildIcon_showFriends")
                , admin.click 100 (Dom.id "guild_newChannel")
                , admin.input 100 (Dom.id "newChannelName") "Noisy-channel"
                , admin.click 100 (Dom.id "guild_createChannel")
                , E2EHelper.writeMessage admin 100 "Message in the channel"
                , E2EHelper.createThread admin (Id.fromInt 0)
                , E2EHelper.writeMessage admin 100 "First message in the thread"
                , E2EHelper.writeMessage admin 100 "Second message in the thread"
                , user.click 100 (Dom.id "guild_openGuild_1")
                , user.checkView 100 (Test.Html.Query.has [ channelDot ])
                , user.checkView 100 (Test.Html.Query.has [ threadDot ])

                -- Muting the thread only takes the thread's dot away.
                , user.update
                    100
                    (Audio.userMsg
                        (Types.PressedMuteThread (Id.fromInt 1) (Id.fromInt 1) (Id.fromInt 0) MuteSettings.IsFullyMuted)
                    )
                , user.checkView 100 (Test.Html.Query.has [ channelDot ])
                , user.checkView 100 (Test.Html.Query.hasNot [ threadDot ])

                -- Muting the channel takes the channel's dot away too.
                , user.update
                    100
                    (Audio.userMsg (Types.PressedMuteChannel (Id.fromInt 1) (Id.fromInt 1) MuteSettings.IsFullyMuted))
                , user.checkView 100 (Test.Html.Query.hasNot [ channelDot ])

                -- Unmuting the channel brings its dot back, but the thread stays muted.
                , user.update
                    100
                    (Audio.userMsg (Types.PressedMuteChannel (Id.fromInt 1) (Id.fromInt 1) MuteSettings.IsNotMuted))
                , user.checkView 100 (Test.Html.Query.has [ channelDot ])
                , user.checkView 100 (Test.Html.Query.hasNot [ threadDot ])

                -- The guild icon counts the same messages, so out on the home page it shows
                -- the channel's one unread message and not the muted thread's two.
                , user.click 100 (Dom.id "guildIcon_showFriends")
                , user.checkView 100 (Test.Html.Query.has [ channelDot ])
                , user.checkView
                    100
                    (Test.Html.Query.hasNot
                        [ Test.Html.Selector.attribute (Html.Attributes.attribute "aria-label" "3") ]
                    )

                -- Muting the channel as well leaves the guild icon with nothing to show.
                , user.update
                    100
                    (Audio.userMsg (Types.PressedMuteChannel (Id.fromInt 1) (Id.fromInt 1) MuteSettings.IsFullyMuted))
                , user.checkView 100 (Test.Html.Query.hasNot [ channelDot ])
                ]
            )
        ]
    , E2EHelper.startTest
        "Partially muting a channel hides its white dot but not its red one"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                let
                    dot : String -> Test.Html.Selector.Selector
                    dot count =
                        Test.Html.Selector.attribute (Html.Attributes.attribute "aria-label" count)
                in
                [ user.click 100 (Dom.id "guildIcon_showFriends")
                , admin.click 100 (Dom.id "guild_newChannel")
                , admin.input 100 (Dom.id "newChannelName") "Noisy-channel"
                , admin.click 100 (Dom.id "guild_createChannel")
                , E2EHelper.writeMessage admin 100 "First message"
                , E2EHelper.writeMessage admin 100 "Second message"
                , user.click 100 (Dom.id "guild_openGuild_1")
                , user.checkView 100 (Test.Html.Query.has [ dot "2" ])
                , user.update
                    100
                    (Audio.userMsg (Types.PressedMuteChannel (Id.fromInt 1) (Id.fromInt 1) MuteSettings.IsPartiallyMuted))
                , user.checkView 100 (Test.Html.Query.hasNot [ dot "2" ])
                , E2EHelper.writeMessage admin 100 "@Stevie Steve Hello!"
                , user.checkView 100 (Test.Html.Query.has [ dot "1" ])
                , user.click 100 (Dom.id "guildIcon_showFriends")
                , user.checkView 100 (Test.Html.Query.has [ dot "1" ])
                , user.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text "Hello!" ])
                , user.update
                    100
                    (Audio.userMsg (Types.PressedMuteChannel (Id.fromInt 1) (Id.fromInt 1) MuteSettings.IsFullyMuted))
                , user.checkView 100 (Test.Html.Query.hasNot [ dot "1" ])
                , user.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.text "Hello!" ])
                ]
            )
        ]
    , E2EHelper.startTest
        "Muted channels are left out of the unread overview"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                [ -- The user watches the overview while the admin writes in two channels.
                  user.click 100 (Dom.id "guildIcon_showFriends")
                , E2EHelper.writeMessage admin 100 "Unread in general"
                , admin.click 100 (Dom.id "guild_newChannel")
                , admin.input 100 (Dom.id "newChannelName") "Noisy-channel"
                , admin.click 100 (Dom.id "guild_createChannel")
                , E2EHelper.writeMessage admin 100 "Unread in the noisy channel"
                , user.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text "Unread in general" ])
                , user.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text "Unread in the noisy channel" ])

                -- Muting the noisy channel drops it from the overview, and the other
                -- channel stays.
                , user.update
                    100
                    (Audio.userMsg (Types.PressedMuteChannel (Id.fromInt 1) (Id.fromInt 1) MuteSettings.IsFullyMuted))
                , user.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text "Unread in general" ])
                , user.checkView
                    100
                    (Test.Html.Query.hasNot [ Test.Html.Selector.text "Unread in the noisy channel" ])

                -- Muting the whole guild drops the rest of it too.
                , user.update
                    100
                    (Audio.userMsg (Types.PressedMuteGuild (Id.fromInt 1) MuteSettings.IsFullyMuted))
                , user.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.text "Unread in general" ])

                -- Unmuting the guild brings back everything but the muted channel.
                , user.update
                    100
                    (Audio.userMsg (Types.PressedMuteGuild (Id.fromInt 1) MuteSettings.IsNotMuted))
                , user.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text "Unread in general" ])
                , user.checkView
                    100
                    (Test.Html.Query.hasNot [ Test.Html.Selector.text "Unread in the noisy channel" ])
                ]
            )
        ]
    , E2EHelper.startTest
        "Muting a guild is remembered even when none of its channels were muted first"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\_ user ->
                [ -- Nothing in this guild has been muted before, so there's no mute settings
                  -- entry for it to change yet.
                  user.update
                    100
                    (Audio.userMsg (Types.PressedMuteGuild (Id.fromInt 1) MuteSettings.IsFullyMuted))
                , T.checkBackend
                    100
                    (\backend ->
                        case NonemptyDict.get (Id.fromInt 2) (E2EHelper.unwrapBackend backend).users of
                            Just user2 ->
                                if MuteSettings.isGuildSpecificallyMute user2.muteSettings (Id.fromInt 1) == MuteSettings.IsFullyMuted then
                                    Ok ()

                                else
                                    Err "Guild should be muted on the backend"

                            Nothing ->
                                Err "User not found"
                    )
                , user.checkModel
                    100
                    (\model ->
                        case Audio.userModel model of
                            Types.Loaded loaded ->
                                case loaded.loginStatus of
                                    Types.LoggedIn loggedIn ->
                                        if MuteSettings.isGuildSpecificallyMute (Local.model loggedIn.localState).localUser.user.muteSettings (Id.fromInt 1) == MuteSettings.IsFullyMuted then
                                            Ok ()

                                        else
                                            Err "Guild should be muted on the frontend"

                                    Types.NotLoggedIn _ ->
                                        Err "Not logged in"

                            Types.Loading _ ->
                                Err "Still loading"
                    )
                ]
            )
        ]
    , E2EHelper.startTest
        "Guild icon notification is shown"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                [ user.click 100 (Dom.id "guildIcon_showFriends")
                , E2EHelper.writeMessage admin 100 "See if notification appears next to guild icon"
                , E2EHelper.tallSnapshot user 100 { name = "Guild icon new message notification" }
                , T.connectFrontend
                    100
                    E2EHelper.sessionId1
                    (Route.encode (Route.HomePageRoute Nothing))
                    E2EHelper.desktopWindow
                    (\_ ->
                        [ E2EHelper.tallSnapshot user 100 { name = "Guild icon new message notification on reload" } ]
                    )
                , E2EHelper.writeMessage admin 100 "@Stevie Steve now you should see a red icon"
                , E2EHelper.tallSnapshot user 100 { name = "Guild icon new mention notification" }
                ]
            )
        ]
    , E2EHelper.startTest
        "Unread overview shows the unread messages of each unread channel"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                let
                    -- The overview shows all but the two oldest of these, so message 3 is
                    -- the oldest one shown and this is the newest.
                    newestUnreadMessage : String
                    newestUnreadMessage =
                        "Unread message " ++ String.fromInt (UserSession.unreadOverviewMessageLimit + 2)
                in
                [ -- Leave the channel so that the messages the admin writes stay unread.
                  user.click 100 (Dom.id "guildIcon_showFriends")

                -- Two more messages than the overview shows per channel. They are spaced
                -- out because the backend only allows 10 messages per 10 seconds.
                , List.range 1 (UserSession.unreadOverviewMessageLimit + 2)
                    |> List.map
                        (\index -> E2EHelper.writeMessage admin 1500 ("Unread message " ++ String.fromInt index))
                    |> T.group

                -- A session that logs in after the messages were sent hasn't scrolled
                -- through the channel, so it only has the messages the backend sends along
                -- with the overview. Reloading the user's first session would open the
                -- guild it last viewed instead of the overview.
                , T.connectFrontend
                    100
                    E2EHelper.sessionId2
                    "/"
                    E2EHelper.desktopWindow
                    (\userReload ->
                        [ E2EHelper.handleLogin E2EHelper.firefoxDesktop E2EHelper.userEmail userReload
                        , userReload.checkView
                            100
                            (Test.Html.Query.has [ Test.Html.Selector.text newestUnreadMessage ])
                        , userReload.checkView
                            100
                            (Test.Html.Query.has [ Test.Html.Selector.text "Unread message 3" ])

                        -- The two oldest unread messages are past the limit, so they are
                        -- only counted, not shown.
                        , userReload.checkView
                            100
                            (Test.Html.Query.hasNot [ Test.Html.Selector.text "Unread message 2" ])
                        , userReload.checkView
                            100
                            (Test.Html.Query.has [ Test.Html.Selector.exactText "2 older unread messages" ])

                        -- The container says which guild and channel the messages are from.
                        , userReload.checkView
                            100
                            (Test.Html.Query.has
                                [ Test.Html.Selector.exactText "My new guild!"
                                , Test.Html.Selector.exactText (ChannelName.toString LocalState.defaultChannelName)
                                ]
                            )
                        , E2EHelper.tallSnapshot userReload 100 { name = "Unread overview" }

                        -- Marking the channel as read empties the overview.
                        , userReload.click 100 (Dom.id "guild_unreadOverviewMarkAsRead_guild_1_0")
                        , userReload.checkView
                            100
                            (Test.Html.Query.hasNot [ Test.Html.Selector.text newestUnreadMessage ])

                        -- A new message puts the channel back in the overview, and its
                        -- header is a link to the channel it came from.
                        , E2EHelper.writeMessage admin 1500 "Unread again"
                        , admin.click 100 (Dom.id "guild_newChannel")
                        , admin.input 100 (Dom.id "newChannelName") "NewChannel"
                        , admin.click 100 (Dom.id "guild_createChannel")
                        , E2EHelper.writeMessage admin 100 "Unread in a different channel"
                        , userReload.checkView
                            100
                            (Test.Html.Query.has [ Test.Html.Selector.text "Unread again" ])

                        -- Messages that arrive while the overview is open are loaded as they
                        -- come in, so the newest channel gets the same limit as the ones the
                        -- backend sends, without disturbing the other channel.
                        , List.range 1 UserSession.unreadOverviewMessageLimit
                            |> List.map
                                (\index -> E2EHelper.writeMessage admin 100 ("Live message " ++ String.fromInt index))
                            |> T.group
                        , userReload.checkView
                            100
                            (Test.Html.Query.has
                                [ Test.Html.Selector.text
                                    ("Live message " ++ String.fromInt UserSession.unreadOverviewMessageLimit)
                                ]
                            )
                        , userReload.checkView
                            100
                            (Test.Html.Query.hasNot [ Test.Html.Selector.text "Unread in a different channel" ])
                        , userReload.checkView
                            100
                            (Test.Html.Query.has [ Test.Html.Selector.exactText (Pages.Guild.olderUnreadMessagesText 1) ])
                        , userReload.checkView
                            100
                            (Test.Html.Query.has [ Test.Html.Selector.text "Unread again" ])
                        , userReload.click 100 (Dom.id "guild_unreadOverviewOpenChannel_guild_1_0")
                        , userReload.checkView
                            100
                            (Test.Html.Query.has [ Test.Html.Selector.id "channel_textinput" ])
                        ]
                    )
                ]
            )
        ]
    , E2EHelper.startTest
        "Unread overview includes threads and can mark everything as read at once"
        -- Just before midnight, so that the last message lands on the next day and the
        -- overview has a day for its date dividers to pass into.
        (Duration.addTo E2EHelper.startTime (Duration.hours 23.96))
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                [ -- Leave the channel so that the messages the admin writes stay unread.
                  user.click 100 (Dom.id "guildIcon_showFriends")
                , E2EHelper.writeMessage admin 100 "Unread in the channel"
                , E2EHelper.createThread admin (Id.fromInt 1)
                , E2EHelper.writeMessage admin 100 "Unread in the thread"
                , E2EHelper.writeMessage
                    admin
                    (Duration.hours 0.05 |> Duration.inMilliseconds)
                    "Unread in the thread, a day later"

                -- A session that logs in after the messages were sent only has what the
                -- backend sends along with the overview, so this checks that thread
                -- messages are sent too. Reloading the user's first session would open the
                -- guild it last viewed instead of the overview.
                , T.connectFrontend
                    100
                    E2EHelper.sessionId2
                    "/"
                    E2EHelper.desktopWindow
                    (\userReload ->
                        [ E2EHelper.handleLogin E2EHelper.firefoxDesktop E2EHelper.userEmail userReload
                        , userReload.checkView
                            100
                            (Test.Html.Query.has [ Test.Html.Selector.text "Unread in the channel" ])
                        , userReload.checkView
                            100
                            (Test.Html.Query.has [ Test.Html.Selector.text "Unread in the thread" ])

                        -- The thread is listed separately from the channel it's in, under the
                        -- message it was started from.
                        , userReload.checkView
                            100
                            (\html ->
                                Test.Html.Query.find
                                    [ Test.Html.Selector.id "guild_unreadOverviewOpenChannel_guild_1_0_thread_1" ]
                                    html
                                    |> Test.Html.Query.has
                                        [ Test.Html.Selector.exactText "My new guild!"
                                        , Test.Html.Selector.exactText (ChannelName.toString LocalState.defaultChannelName)
                                        , Test.Html.Selector.exactText "Unread in the channel"
                                        ]
                            )

                        -- The day the oldest shown message was written on is above it, and
                        -- the thread passes into the next day so it has both dividers.
                        , userReload.checkView
                            100
                            (Test.Html.Query.has [ Test.Html.Selector.exactText "January 1, 1970" ])
                        , userReload.checkView
                            100
                            (Test.Html.Query.has [ Test.Html.Selector.exactText "January 2, 1970" ])
                        , E2EHelper.tallSnapshot userReload 100 { name = "Unread overview with a thread" }

                        -- Marking everything as read empties the overview.
                        , userReload.click 100 (Dom.id "guild_unreadOverviewMarkAllAsRead")
                        , userReload.checkView
                            100
                            (Test.Html.Query.hasNot [ Test.Html.Selector.text "Unread in the channel" ])
                        , userReload.checkView
                            100
                            (Test.Html.Query.hasNot [ Test.Html.Selector.text "Unread in the thread" ])
                        , userReload.checkView
                            100
                            (Test.Html.Query.has [ Test.Html.Selector.exactText Pages.Guild.noUnreadMessagesText ])
                        , E2EHelper.tallSnapshot userReload 100 { name = "Unread overview with nothing unread" }

                        -- The thread stays read once the page is loaded from scratch again.
                        , T.connectFrontend
                            100
                            E2EHelper.sessionId2
                            (Route.encode (Route.HomePageRoute Nothing))
                            E2EHelper.desktopWindow
                            (\userReload2 ->
                                [ T.andThen
                                    10
                                    (\data -> [ userReload2.portEvent 10 "load_startup_data_from_js" (E2EHelper.startupDataJson data.time E2EHelper.firefoxDesktop) ])
                                , userReload2.checkView
                                    100
                                    (Test.Html.Query.has [ Test.Html.Selector.exactText Pages.Guild.noUnreadMessagesText ])
                                ]
                            )
                        ]
                    )
                ]
            )
        ]
    , E2EHelper.startTest
        "A conversation waiting on its messages doesn't claim to be at its start"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\_ user ->
                [ -- More messages than fit in a page, so opening the channel loads the most
                  -- recent page and leaves older ones to be fetched by scrolling up. The
                  -- second message gets a thread hanging off it.
                  E2EHelper.writeMessage user 1000 "Message 1"
                , E2EHelper.writeMessage user 1000 "Message 2"
                , E2EHelper.createThread user (Id.fromInt 1)
                , E2EHelper.writeMessage user 1000 "A reply in the thread"
                , user.click 100 (Dom.id "guild_openChannel_0")
                , List.range 3 (VisibleMessages.pageSize + 11)
                    |> List.map (\index -> E2EHelper.writeMessage user 1000 ("Message " ++ String.fromInt index))
                    |> T.group

                -- A new session, since reloading the user's first session would open the
                -- guild it last viewed and load the messages before the latency is raised.
                , T.connectFrontend
                    100
                    E2EHelper.sessionId2
                    "/"
                    E2EHelper.desktopWindow
                    (\userReload ->
                        [ E2EHelper.handleLogin E2EHelper.firefoxDesktop E2EHelper.userEmail userReload

                        -- Everything below turns on what the view looks like midway through a
                        -- load, so the round trip is stretched out to leave room to look.
                        , userReload.setNetworkLatency 100 { toBackendLatency = 1000, toFrontendLatency = 1000 }
                        , userReload.click 100 (Dom.id "guild_openGuild_1")

                        -- The messages are still on their way, so the header saying the
                        -- channel starts here stays hidden. Showing it would tell the
                        -- reader there's nothing older while there still might be.
                        , userReload.checkView
                            500
                            (Test.Html.Query.hasNot
                                [ Test.Html.Selector.exactText "This is the start of #general" ]
                            )
                        , userReload.snapshotView 0 { name = "Messages haven't loaded yet" }
                        , userReload.checkView
                            0
                            (Test.Html.Query.hasNot [ Test.Html.Selector.exactText "Message 41" ])

                        -- Once the page arrives the recent messages turn up. The header stays
                        -- hidden because there really are older messages above them.
                        , userReload.checkView
                            3000
                            (Test.Html.Query.has [ Test.Html.Selector.exactText "Message 41" ])
                        , userReload.checkView
                            0
                            (Test.Html.Query.hasNot
                                [ Test.Html.Selector.exactText "This is the start of #general" ]
                            )

                        -- Scrolling up asks for the older messages. The header has to keep
                        -- quiet until they land, otherwise it claims the channel starts at
                        -- whatever is on screen while there's still a page on the way.
                        , E2EHelper.scrollToTop userReload
                        , userReload.checkView
                            500
                            (Test.Html.Query.hasNot
                                [ Test.Html.Selector.exactText "This is the start of #general" ]
                            )
                        , userReload.checkView
                            3000
                            (Test.Html.Query.has
                                [ Test.Html.Selector.exactText "This is the start of #general"
                                , Test.Html.Selector.exactText "Message 1"
                                ]
                            )

                        -- A thread is the same story, except the message the thread hangs off
                        -- is drawn alongside the header, so that has to wait too. Showing it
                        -- on its own would read as a thread nobody has replied to yet.
                        , userReload.click 100 (Dom.id "guild_viewThread_0_1")
                        , userReload.checkView
                            500
                            (Test.Html.Query.hasNot
                                [ Test.Html.Selector.exactText Pages.Guild.startOfThreadText ]
                            )

                        -- The thread starter is the channel message the thread hangs off, so
                        -- it is looked for by the id that message is drawn with rather than
                        -- by its text (the header names the thread after it either way).
                        , userReload.checkView
                            0
                            (Test.Html.Query.hasNot
                                [ Test.Html.Selector.id
                                    (Dom.idToString (Pages.Guild.channelMessageHtmlId (Id.fromInt 1)))
                                ]
                            )
                        , userReload.checkView
                            3000
                            (Test.Html.Query.has
                                [ Test.Html.Selector.exactText Pages.Guild.startOfThreadText
                                , Test.Html.Selector.exactText "A reply in the thread"
                                ]
                            )
                        , userReload.checkView
                            0
                            (Test.Html.Query.has
                                [ Test.Html.Selector.id
                                    (Dom.idToString (Pages.Guild.channelMessageHtmlId (Id.fromInt 1)))
                                ]
                            )
                        ]
                    )
                ]
            )
        ]
    , E2EHelper.startTest
        "A reply shows what it replied to even when that message is older than the loaded page"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\_ user ->
                let
                    replyTo : Int -> String -> T.Action ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
                    replyTo messageIndex text =
                        T.group
                            [ user.mouseEnter 100 (Dom.id ("guild_message_" ++ String.fromInt messageIndex)) ( 10, 10 ) []
                            , user.custom
                                100
                                (Dom.id "miniView_reply")
                                "click"
                                (Json.Encode.object
                                    [ ( "clientX", Json.Encode.int 300 )
                                    , ( "clientY", Json.Encode.int 300 )
                                    ]
                                )
                            , E2EHelper.writeMessage user 100 text
                            ]
                in
                -- Message 1 is replied to from the newest page and message 2 from the page
                -- before it. Neither is in a page that has a reply to it.
                [ E2EHelper.writeMessage user 1000 "The original message"
                , List.range 1 (VisibleMessages.pageSize + 4)
                    |> List.map (\index -> E2EHelper.writeMessage user 1000 ("Filler " ++ String.fromInt index))
                    |> T.group
                , replyTo 2 "Reply in the older page"
                , List.range 1 (VisibleMessages.pageSize - 2)
                    |> List.map (\index -> E2EHelper.writeMessage user 1000 ("Later filler " ++ String.fromInt index))
                    |> T.group
                , replyTo 1 "Reply in the newest page"
                , E2EHelper.writeMessage user 1000 "Last message"
                , T.connectFrontend
                    100
                    E2EHelper.sessionId2
                    "/"
                    E2EHelper.desktopWindow
                    (\userReload ->
                        let
                            replyPreviews : Int -> String -> T.Action ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
                            replyPreviews messageIndex text =
                                userReload.checkView
                                    100
                                    (Test.Html.Query.has
                                        [ Test.Html.Selector.id ("guild_replyLink_" ++ String.fromInt messageIndex)
                                        , Test.Html.Selector.containing [ Test.Html.Selector.text text ]
                                        ]
                                    )
                        in
                        [ E2EHelper.handleLogin E2EHelper.firefoxDesktop E2EHelper.userEmail userReload
                        , userReload.click 100 (Dom.id "guild_openGuild_1")
                        , E2EHelper.hasNotExactText userReload [ "Reply in the older page" ]
                        , E2EHelper.hasExactText userReload [ "Reply in the newest page" ]
                        , replyPreviews 1 "The original message"
                        , E2EHelper.scrollToTop userReload
                        , E2EHelper.hasNotExactText userReload [ "Filler 2" ]
                        , E2EHelper.hasExactText userReload [ "Reply in the older page" ]
                        , replyPreviews 2 "Filler 1"
                        ]
                    )
                ]
            )
        ]
    , E2EHelper.startTest
        "A new reply shows what it replied to even when that message isn't loaded"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\_ user ->
                [ E2EHelper.writeMessage user 1000 "The original message"
                , List.range 1 (VisibleMessages.pageSize + 4)
                    |> List.map (\index -> E2EHelper.writeMessage user 1000 ("Filler " ++ String.fromInt index))
                    |> T.group
                , T.connectFrontend
                    100
                    E2EHelper.sessionId2
                    "/"
                    E2EHelper.desktopWindow
                    (\userReload ->
                        [ E2EHelper.handleLogin E2EHelper.firefoxDesktop E2EHelper.userEmail userReload
                        , userReload.click 100 (Dom.id "guild_openGuild_1")
                        , E2EHelper.hasNotExactText userReload [ "The original message" ]
                        , user.mouseEnter 100 (Dom.id "guild_message_1") ( 10, 10 ) []
                        , user.custom
                            100
                            (Dom.id "miniView_reply")
                            "click"
                            (Json.Encode.object
                                [ ( "clientX", Json.Encode.int 300 )
                                , ( "clientY", Json.Encode.int 300 )
                                ]
                            )
                        , E2EHelper.writeMessage user 100 "A reply to the original"
                        , E2EHelper.hasExactText userReload [ "A reply to the original" ]
                        , userReload.checkView
                            100
                            (Test.Html.Query.has
                                [ Test.Html.Selector.id "guild_replyLink_1"
                                , Test.Html.Selector.containing [ Test.Html.Selector.text "The original message" ]
                                ]
                            )
                        ]
                    )
                ]
            )
        ]
    , E2EHelper.startTest
        "No messages missing even in long chat history"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\_ user ->
                [ List.range 0 (VisibleMessages.pageSize * 2)
                    |> List.map (\index -> E2EHelper.writeMessage user 1000 ("Message " ++ String.fromInt (index + 1)))
                    |> T.group
                , T.connectFrontend
                    100
                    E2EHelper.sessionId1
                    (Route.encode (Route.HomePageRoute Nothing))
                    E2EHelper.desktopWindow
                    (\userReload ->
                        [ T.andThen
                            10
                            (\data -> [ userReload.portEvent 10 "load_startup_data_from_js" (E2EHelper.startupDataJson data.time E2EHelper.firefoxDesktop) ])
                        , userReload.click 100 (Dom.id "guild_openGuild_1")
                        , E2EHelper.writeMessage userReload 100 "Another message"
                        , userReload.checkView
                            100
                            (Test.Html.Query.has [ Test.Html.Selector.exactText "Another message" ])
                        , E2EHelper.hasNotExactText userReload [ "This is the start of #general", "Message 31" ]
                        , E2EHelper.hasExactText userReload [ "Message 32", "Message 61" ]
                        , E2EHelper.noMissingMessages 100 userReload
                        , E2EHelper.scrollToTop userReload
                        , userReload.checkView
                            100
                            (Test.Html.Query.hasNot
                                [ Test.Html.Selector.exactText "This is the start of #general"
                                , Test.Html.Selector.exactText "Message 1"
                                ]
                            )
                        , userReload.checkView
                            0
                            (Test.Html.Query.has
                                [ Test.Html.Selector.exactText "Message 2"
                                , Test.Html.Selector.exactText "Message 61"
                                ]
                            )
                        , E2EHelper.noMissingMessages 100 userReload
                        , E2EHelper.scrollToMiddle userReload
                        , userReload.checkView
                            100
                            (Test.Html.Query.hasNot [ Test.Html.Selector.exactText "This is the start of #general" ])
                        , E2EHelper.scrollToTop userReload
                        , userReload.checkView
                            100
                            (Test.Html.Query.has [ Test.Html.Selector.exactText "This is the start of #general" ])
                        , T.backendUpdate
                            5000
                            (Types.UserDisconnected E2EHelper.sessionId1 userReload.clientId)
                        , T.backendUpdate
                            100
                            (Types.UserConnected E2EHelper.sessionId1 userReload.clientId)
                        , userReload.checkView
                            100
                            (Test.Html.Query.has [ Test.Html.Selector.exactText "Another message" ])
                        ]
                    )
                ]
            )
        ]
    , E2EHelper.startTest
        "Notifications"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                [ admin.input 100 (Dom.id "channel_textinput") "@Stevie Steve Hi!"
                , user.checkView
                    100
                    (Test.Html.Query.has
                        [ Test.Html.Selector.exactText (E2EHelper.adminName ++ " is typing...") ]
                    )
                , admin.keyDown 100 (Dom.id "channel_textinput") "Enter" []
                , user.checkView
                    100
                    (Test.Html.Query.hasNot
                        [ Test.Html.Selector.exactText (E2EHelper.adminName ++ " is typing...") ]
                    )
                , E2EHelper.checkNoNotification "@Stevie Steve Hi!"
                , E2EHelper.enableNotifications False admin
                , user.mouseEnter 100 (Dom.id "guild_message_1") ( 10, 10 ) []
                , user.custom
                    100
                    (Dom.id "miniView_reply")
                    "click"
                    (Json.Encode.object
                        [ ( "clientX", Json.Encode.int 300 )
                        , ( "clientY", Json.Encode.int 300 )
                        ]
                    )
                , user.input 100 (Dom.id "channel_textinput") "Hello admin!"
                , admin.checkView
                    100
                    (Test.Html.Query.has
                        [ Test.Html.Selector.exactText "Stevie Steve is typing..." ]
                    )
                , user.click 100 (Dom.id "messageMenu_channelInput_sendMessage")
                , admin.checkView
                    100
                    (Test.Html.Query.hasNot
                        [ Test.Html.Selector.exactText "Stevie Steve is typing..." ]
                    )
                , E2EHelper.checkNoNotification "Hello admin!"
                , E2EHelper.createThread admin (Id.fromInt 2)
                , admin.input 100 (Dom.id "channel_textinput") "Lets move this to a thread..."
                , user.checkView
                    100
                    (Test.Html.Query.hasNot
                        [ Test.Html.Selector.exactText (E2EHelper.adminName ++ " is typing...") ]
                    )
                , admin.keyDown 100 (Dom.id "channel_textinput") "Enter" []
                , E2EHelper.checkNotification E2EHelper.adminName "Lets move this to a thread..."
                , user.click 100 (Dom.id "guild_threadStarterIndicator_2")
                , E2EHelper.openDm admin 100 "2"
                , E2EHelper.writeMessage admin 100 "Here's a DM to you"
                , user.click 100 (Dom.id "guildsColumn_openDm_0")
                , E2EHelper.writeMessage user 100 "Here's a reply!"
                , E2EHelper.writeMessage user 100 "And another reply"

                --, user.update 100 (Audio.userMsg (Types.VisibilityChanged Hidden))
                , user.portEvent 100 "window_has_focus_from_js" (Json.Encode.bool True)
                , T.connectFrontend
                    100
                    E2EHelper.sessionId1
                    (Route.encode (Route.HomePageRoute Nothing))
                    E2EHelper.desktopWindow
                    (\userReload ->
                        [ T.andThen
                            10
                            (\data -> [ userReload.portEvent 10 "load_startup_data_from_js" (E2EHelper.startupDataJson data.time E2EHelper.firefoxDesktop) ])
                        , userReload.checkView
                            100
                            (Test.Html.Query.hasNot
                                [ Test.Html.Selector.id "guildsColumn_openDm_0" ]
                            )
                        , userReload.click 100 (Dom.id "guildIcon_showFriends")
                        , userReload.click 100 (Dom.id "guild_friendLabel_0")
                        , E2EHelper.noMissingMessages 20 userReload
                        , userReload.click 100 (Dom.id "guild_openGuild_1")
                        , E2EHelper.noMissingMessages 20 userReload
                        , userReload.click 100 (Dom.id "guild_openChannel_0")
                        , E2EHelper.noMissingMessages 20 userReload
                        ]
                    )
                ]
            )
        ]
    , E2EHelper.startTest
        "No DM push notification while viewing the channel"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                -- `user` has push notifications enabled and is currently viewing the guild channel (not the DM).
                [ E2EHelper.openDm admin 100 "2"

                -- Positive control: while the user isn't viewing the DM they should get a push notification.
                , E2EHelper.writeMessage admin 100 "DM while away"
                , E2EHelper.checkNotification E2EHelper.adminName "DM while away"

                -- Now the user opens (and is therefore viewing) the DM channel.
                , user.click 100 (Dom.id "guildsColumn_openDm_0")
                , E2EHelper.writeMessage admin 100 "DM while viewing"

                -- The user is looking at the channel the message arrived in, so no push notification should be sent.
                , E2EHelper.checkNoNotification "DM while viewing"
                ]
            )
        ]
    , E2EHelper.startTest
        "No guild push notification while viewing the channel"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                -- `user` has push notifications enabled and is currently viewing the guild channel.
                [ E2EHelper.writeMessage admin 100 "@Stevie Steve while viewing"

                -- The user is looking at the channel the message arrived in, so no push notification should be sent.
                , E2EHelper.checkNoNotification "@Stevie Steve while viewing"

                -- Navigate the user away from the channel.
                , user.click 100 (Dom.id "guildIcon_showFriends")

                -- Positive control: while the user isn't viewing the channel they should get a push notification.
                , E2EHelper.writeMessage admin 100 "@Stevie Steve while away"
                , E2EHelper.checkNotification E2EHelper.adminName "@Stevie Steve while away"
                ]
            )
        ]
    , E2EHelper.startTest
        "Push notification sent when a game is started"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                -- `user` has push notifications enabled. Both start out viewing the guild's first channel.
                [ -- Guild case: move the user off the channel, then admin starts a Word Spelling Game in
                  -- it. The user isn't viewing the channel, so the game start should push a notification.
                  user.click 100 (Dom.id "guildIcon_showFriends")
                , admin.click 100 (Dom.id "guild_openGamesTab")
                , admin.click 100 (Dom.id "game_select_Word Spelling Game")
                , admin.click 100 (Dom.id "wsg_advancedSection")
                , admin.input 100 (Dom.id "wsg_lettersInput") "AADEEIILMNNOORRSSTT"
                , admin.click 100 (Dom.id "wsg_start")
                , E2EHelper.checkNotification E2EHelper.adminName "Word Spelling Game started"

                -- DM case: admin opens the DM with the other user and starts a Go match there. The user
                -- isn't viewing the DM either, so starting the game should push a notification to them.
                , E2EHelper.openDm admin 100 "2"
                , admin.click 100 (Dom.id "guild_openGamesTab")
                , admin.click 100 (Dom.id "game_select_Go (Baduk)")
                , admin.click 100 (Dom.id "go_start")
                , E2EHelper.checkNotification E2EHelper.adminName "Go match started"
                ]
            )
        ]
    , E2EVoiceChat.voiceChatTest normalConfig
    , E2EHelper.startTest "Logins are rate limited"
        E2EHelper.startTime
        normalConfig
        [ T.connectFrontend
            100
            E2EHelper.sessionId0
            "/"
            E2EHelper.desktopWindow
            (\user ->
                let
                    openLoginAndSubmitEmail isFirst delay =
                        T.group
                            [ if isFirst then
                                T.group []

                              else
                                user.click delay (Dom.id "loginForm_cancelButton")
                            , user.click delay Pages.Home.loginButtonId
                            , user.input 100 LoginForm.emailInputId (EmailAddress.toString E2EHelper.adminEmail)
                            , user.click 100 LoginForm.submitEmailButtonId
                            ]

                    tooManyIncorrectAttempts : List Test.Html.Selector.Selector
                    tooManyIncorrectAttempts =
                        [ Test.Html.Selector.text "Too many incorrect attempts." ]
                in
                [ T.andThen
                    10
                    (\data -> [ user.portEvent 10 "load_startup_data_from_js" (E2EHelper.startupDataJson data.time E2EHelper.firefoxDesktop) ])
                , openLoginAndSubmitEmail True 100
                , List.range 0 9
                    |> List.map
                        (\index ->
                            [ user.checkView 100 (Test.Html.Query.hasNot tooManyIncorrectAttempts)
                            , user.input
                                100
                                LoginForm.loginCodeInputId
                                (String.padLeft LoginForm.loginCodeLength '0' (String.fromInt index))
                            ]
                                |> T.group
                        )
                    |> T.group
                , user.checkView 100 (Test.Html.Query.has tooManyIncorrectAttempts)
                , E2EHelper.tallSnapshot user 100 { name = "Too many incorrect attempts" }
                , T.andThen
                    100
                    (\data ->
                        case List.filterMap (E2EHelper.isLoginEmail E2EHelper.adminEmail) data.httpRequests of
                            loginCode :: _ ->
                                [ user.input 100 LoginForm.loginCodeInputId (String.fromInt loginCode) ]

                            _ ->
                                [ T.checkState 100 (\_ -> Err "Didn't find login email") ]
                    )
                , user.checkView 100 (Test.Html.Query.has tooManyIncorrectAttempts)
                , [ E2EHelper.hasNotText user [ "Too many login attempts have been made." ]
                  , openLoginAndSubmitEmail False 100
                  ]
                    |> T.group
                    |> List.repeat 6
                    |> T.group
                , E2EHelper.hasText user [ "Too many login attempts have been made." ]
                , E2EHelper.tallSnapshot user 100 { name = "Too many login attempts" }
                , -- Should be able to log in again after some time has passed
                  openLoginAndSubmitEmail False (5 * 60 * 1000)
                , T.andThen
                    100
                    (\data ->
                        case List.filterMap (E2EHelper.isLoginEmail E2EHelper.adminEmail) data.httpRequests of
                            loginCode :: _ ->
                                [ user.input 100 LoginForm.loginCodeInputId (String.fromInt loginCode) ]

                            _ ->
                                [ T.checkState 100 (\_ -> Err "Didn't find login email") ]
                    )
                , E2EHelper.hasExactText user [ PersonName.toString Backend.adminUser.name ]
                ]
            )
        , T.checkState
            (Duration.hours 4.01 |> Duration.inMilliseconds)
            (\data ->
                case List.filterMap (E2EHelper.isLogErrorEmail E2EHelper.adminEmail) data.httpRequests of
                    [ "LoginsRateLimited" ] ->
                        Ok ()

                    _ ->
                        Err "Expected to only see LoginsRateLimited as an error email"
            )
        ]
    , E2EHelper.startTest "Cancel login code then retry with new code"
        E2EHelper.startTime
        normalConfig
        [ T.connectFrontend
            100
            E2EHelper.sessionId0
            "/"
            E2EHelper.desktopWindow
            (\user ->
                [ T.andThen
                    10
                    (\data -> [ user.portEvent 10 "load_startup_data_from_js" (E2EHelper.startupDataJson data.time E2EHelper.firefoxDesktop) ])
                , user.click 100 Pages.Home.loginButtonId
                , user.input 100 LoginForm.emailInputId (EmailAddress.toString E2EHelper.adminEmail)
                , user.click 100 LoginForm.submitEmailButtonId

                -- We should now be on the login code screen. Press cancel instead of entering the code.
                , user.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.text LoginForm.checkYourEmailText ])
                , user.click 100 LoginForm.cancelButtonId
                , user.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.text LoginForm.checkYourEmailText ])

                -- Try again with the same email and use the new login code that gets sent.
                , user.click 100 Pages.Home.loginButtonId
                , user.input 100 LoginForm.emailInputId (EmailAddress.toString E2EHelper.adminEmail)
                , user.click 100 LoginForm.submitEmailButtonId
                , T.andThen
                    100
                    (\data ->
                        case List.filterMap (E2EHelper.isLoginEmail E2EHelper.adminEmail) data.httpRequests of
                            newLoginCode :: _ ->
                                [ user.input 100 LoginForm.loginCodeInputId (String.fromInt newLoginCode) ]

                            _ ->
                                [ T.checkState 100 (\_ -> Err "Didn't find login email") ]
                    )
                , E2EHelper.hasExactText user [ PersonName.toString Backend.adminUser.name ]
                ]
            )
        , E2EHelper.checkNoErrorLogs
        ]
    , T.testGroup
        "Login tests"
        (E2ELogin.loginTests False normalConfig ++ E2ELogin.loginTests True normalConfig)
    , E2EHelper.startTest
        "Add and remove reaction emojis"
        (Time.millisToPosix 1756739527046)
        normalConfig
        [ T.connectFrontend
            0
            (Lamdera.sessionIdFromString "24334c04b8f7b594cdeedebc2a8029b82943b0a6")
            "/"
            { width = 1887, height = 770 }
            (\tabA ->
                [ tabA.portEvent 8 "check_notification_permission_from_js" (Json.Encode.string "granted")
                , T.andThen
                    10
                    (\data ->
                        [ tabA.portEvent
                            2
                            "load_startup_data_from_js"
                            (E2EHelper.startupDataJson data.time "Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:124.0) Gecko/20100101 Firefox/124.0")
                        ]
                    )
                , tabA.portEvent 19 "load_user_settings_from_js" (Json.Encode.string "")
                , T.connectFrontend
                    17
                    (Lamdera.sessionIdFromString "24334c04b8f7b594cdeedebc2a8029b82943b0a6")
                    "/"
                    { width = 1887, height = 674 }
                    (\tabB ->
                        [ tabB.portEvent 11 "check_notification_permission_from_js" (Json.Encode.string "granted")
                        , tabB.portEvent 8 "load_user_settings_from_js" (Json.Encode.string "")
                        , E2EHelper.handleLogin "Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:124.0) Gecko/20100101 Firefox/124.0" E2EHelper.adminEmail tabB
                        , tabA.click 1747 (Dom.id "guild_openGuild_0")
                        , E2EHelper.writeMessage tabA 100 "Test"
                        , tabB.click 111 (Dom.id "guild_openGuild_0")
                        , E2EHelper.focusEvent tabB 25 (Just (Dom.id "channel_textinput")) (Just { start = 0, end = 0 })
                        , tabA.mouseEnter 991 (Dom.id "guild_message_0") ( 620, 54 ) []
                        , E2EHelper.focusEvent tabA 921 (Just (Dom.id "channel_textinput")) (Just { start = 0, end = 0 })
                        , E2EHelper.focusEvent tabA 4 Nothing Nothing
                        , E2EHelper.focusEvent tabB 17 Nothing Nothing
                        , tabA.click 28 (Dom.id "miniView_reply")
                        , E2EHelper.focusEvent tabA 8 (Just (Dom.id "channel_textinput")) (Just { start = 0, end = 0 })
                        , tabA.mouseLeave 375 (Dom.id "guild_message_0") ( 1286, 57 ) []
                        , tabA.click 457 (Dom.id "channel_textinput")
                        , tabA.input 781 (Dom.id "channel_textinput") "Test2"
                        , E2EHelper.focusEvent tabA 4 Nothing Nothing
                        , tabA.click 78 (Dom.id "messageMenu_channelInput_sendMessage")
                        , T.collapsableGroup
                            "Add emoji to guild channel message"
                            [ tabA.mouseEnter 1 (Dom.id "guild_message_0") ( 1036, 55 ) []
                            , tabA.click 1205 (Dom.id "miniView_showReactionEmojiSelector")
                            , tabA.mouseLeave 633 (Dom.id "guild_message_0") ( 690, -1 ) []
                            , tabA.click 991 (Dom.id "guild_emojiSelector_131")
                            , tabB.checkView 50 (Test.Html.Query.has [ Test.Html.Selector.exactText "😀" ])
                            , tabA.mouseEnter 348 (Dom.id "guild_message_0") ( 66, 13 ) []
                            , tabA.click 548 (Dom.id "guild_removeReactionEmoji_0")
                            , tabB.checkView 50 (Test.Html.Query.hasNot [ Test.Html.Selector.exactText "😀" ])
                            , tabA.click 100 (Dom.id "miniView_emojiReact_0")
                            , tabB.checkView 50 (Test.Html.Query.has [ Test.Html.Selector.exactText "😀" ])
                            , tabA.click 100 (Dom.id "miniView_emojiReact_0")
                            , tabB.checkView 50 (Test.Html.Query.hasNot [ Test.Html.Selector.exactText "😀" ])
                            , tabA.mouseLeave 410 (Dom.id "guild_message_0") ( 148, 63 ) []
                            ]
                        , E2EHelper.createThread tabA (Id.fromInt 0)
                        , tabA.mouseEnter 1 (Dom.id "guild_message_0") ( 1036, 55 ) []
                        , tabA.click 1205 (Dom.id "miniView_showReactionEmojiSelector")
                        , tabA.mouseLeave 633 (Dom.id "guild_message_0") ( 690, -1 ) []
                        , tabA.click 991 (Dom.id "guild_emojiSelector_132")
                        , tabB.checkView 50 (Test.Html.Query.has [ Test.Html.Selector.exactText "😀" ])
                        , tabA.mouseEnter 348 (Dom.id "guild_message_0") ( 66, 13 ) []
                        , tabA.click 548 (Dom.id "guild_removeReactionEmoji_0")
                        , tabB.checkView 50 (Test.Html.Query.hasNot [ Test.Html.Selector.exactText "😀" ])
                        , tabA.mouseLeave 410 (Dom.id "guild_message_0") ( 148, 63 ) []
                        , tabA.click 457 (Dom.id "channel_textinput")
                        , tabA.input 781 (Dom.id "channel_textinput") "Test3"
                        , E2EHelper.focusEvent tabA 2357 Nothing Nothing
                        , tabA.click 78 (Dom.id "messageMenu_channelInput_sendMessage")
                        , tabB.click 100 (Dom.id "guild_viewThread_0_0")
                        , tabA.mouseEnter 1 (Dom.id "thread_message_0") ( 1036, 55 ) []
                        , tabA.click 1205 (Dom.id "miniView_showReactionEmojiSelector")
                        , tabA.mouseLeave 633 (Dom.id "thread_message_0") ( 690, -1 ) []
                        , tabA.click 100 (Dom.id "emoji_category_People & Body")
                        , tabA.click 991 (Dom.id "guild_emojiSelector_1430")
                        , tabB.checkView 50 (Test.Html.Query.has [ Test.Html.Selector.exactText "👍" ])
                        , tabA.mouseEnter 348 (Dom.id "thread_message_0") ( 66, 13 ) []
                        , tabA.click 548 (Dom.id "guild_removeReactionEmoji_0")
                        , tabB.checkView 50 (Test.Html.Query.hasNot [ Test.Html.Selector.exactText "👍" ])
                        , tabA.click 100 (Dom.id "miniView_emojiReact_1")
                        , tabB.checkView 50 (Test.Html.Query.has [ Test.Html.Selector.exactText "👍" ])
                        , tabA.click 100 (Dom.id "miniView_emojiReact_1")
                        , tabB.checkView 50 (Test.Html.Query.hasNot [ Test.Html.Selector.exactText "👍" ])
                        , tabA.mouseLeave 410 (Dom.id "thread_message_0") ( 148, 63 ) []
                        ]
                    )
                ]
            )
        ]
    , E2EHelper.startTest
        "Opening non-existent guild shouldn't show \"Unable to reach the server.\" warning"
        (Time.millisToPosix 1757158297558)
        normalConfig
        [ T.connectFrontend
            0
            (Lamdera.sessionIdFromString "207950c04b8f7b594cdeedebc2a8029b82943b0a")
            "/g/1/c/0"
            { width = 1615, height = 820 }
            (\tabA ->
                [ tabA.portEvent 10 "check_notification_permission_from_js" (Json.Encode.string "granted")
                , tabA.portEvent 990 "load_user_settings_from_js" (Json.Encode.string "")
                , E2EHelper.handleLogin "Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:124.0) Gecko/20100101 Firefox/124.0" E2EHelper.adminEmail tabA
                , tabA.click 17660 (Dom.id "guild_openGuild_0")
                , E2EHelper.focusEvent tabA 17 (Just (Dom.id "channel_textinput")) (Just { start = 0, end = 0 })
                , E2EHelper.focusEvent tabA 3994 Nothing Nothing
                , tabA.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.text "Unable to reach the server." ])
                ]
            )
        ]
    , E2EHelper.startTest
        "Export and import backend round-trip"
        E2EHelper.startTime
        (T.Config
            Frontend.app_
            E2EHelper.backendApp
            handleNormalHttpRequests
            E2EHelper.handlePortToJs
            (\requestData ->
                case requestData.data.downloads of
                    [ backup ] ->
                        case backup.content of
                            T.BytesFile bytes ->
                                UploadFile
                                    (T.uploadBytesFile backup.filename backup.mimeType bytes E2EHelper.startTime)

                            T.StringFile _ ->
                                UnhandledFileUpload

                    _ ->
                        UnhandledFileUpload
            )
            handleMultiFileUpload
            E2EHelper.domain
        )
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                [ E2EHelper.writeMessage admin 100 "Hello export test!"
                , E2EHelper.openDm user 100 "0"
                , E2EHelper.writeMessage user 100 "Hello!"
                , E2EHelper.linkDiscordAndLogin
                    (Lamdera.sessionIdFromString "JoeSession")
                    "Joe"
                    E2EHelper.joeEmail
                    True
                    discordOp0Ready
                    discordOp0ReadySupplemental
                    (\_ -> [])
                , admin.click 100 (Dom.id "guild_showUserOptions")
                , admin.click 100 (Dom.id "userOptions_gotoAdmin")
                , admin.click 100 (Dom.id "admin_expandSectionButton_Export/Import")
                , T.andThen
                    100
                    (\beforeExportData ->
                        [ admin.click 100 (Dom.id "admin_exportBackendButton")
                        , admin.click 100 (Dom.id "admin_expandSectionButton_Guilds")
                        , admin.click 100 (Dom.id "admin_expandSectionButton_Users")
                        , admin.click 100 (Dom.id "admin_expandSectionButton_Discord guilds")
                        , admin.click 100 (Dom.id "admin_expandSectionButton_Discord DM channels")
                        , T.andThen
                            100
                            (\data ->
                                let
                                    deleteGuildActions =
                                        SeqDict.keys (E2EHelper.unwrapBackend data.backend).guilds
                                            |> List.map
                                                (\guildId ->
                                                    admin.click 100 (Dom.id ("Admin_deleteGuildButton_" ++ Id.toString guildId))
                                                )

                                    deleteUserActions =
                                        NonemptyDict.toList (E2EHelper.unwrapBackend data.backend).users
                                            |> List.filterMap
                                                (\( userId, backendUser ) ->
                                                    if backendUser.isAdmin then
                                                        Nothing

                                                    else
                                                        Just (admin.click 100 (Dom.id ("Admin_deleteUserButton_a_" ++ Id.toString userId ++ "_")))
                                                )
                                in
                                deleteGuildActions
                                    ++ deleteUserActions
                                    ++ [ admin.click 100 (Dom.id "admin_saveUserChangesButton")
                                       , admin.click 100 (Dom.id "Admin_deleteDiscordGuildButton_705745250815311942")
                                       , admin.click 100 (Dom.id "Admin_deleteDiscordDmChannelButton_185574444641550336")
                                       , admin.click 100 (Dom.id "Admin_deleteDiscordDmChannelButton_222087308516524036")
                                       , admin.click 100 (Dom.id "Admin_deleteDiscordDmChannelButton_1215077285749858324")
                                       ]
                                    |> T.collapsableGroup "Delete stuff"
                                    |> List.singleton
                            )
                        , admin.click 300 (Dom.id "admin_downloadLastBackupButton")
                        , admin.click 300 (Dom.id "admin_importBackendButton")
                        , admin.checkView
                            500
                            (Test.Html.Query.has [ Test.Html.Selector.text Pages.Admin.importedText ])
                        , T.checkState
                            100
                            (\afterImportData ->
                                if
                                    ((E2EHelper.unwrapBackend beforeExportData.backend).guilds == (E2EHelper.unwrapBackend afterImportData.backend).guilds)
                                        && ((E2EHelper.unwrapBackend beforeExportData.backend).dmChannels == (E2EHelper.unwrapBackend afterImportData.backend).dmChannels)
                                        && ((E2EHelper.unwrapBackend beforeExportData.backend).discordGuilds == (E2EHelper.unwrapBackend afterImportData.backend).discordGuilds)
                                        && ((E2EHelper.unwrapBackend beforeExportData.backend).discordDmChannels == (E2EHelper.unwrapBackend afterImportData.backend).discordDmChannels)
                                        && ((E2EHelper.unwrapBackend beforeExportData.backend).users == (E2EHelper.unwrapBackend afterImportData.backend).users)
                                        && (discordUsersWithoutConnections (E2EHelper.unwrapBackend beforeExportData.backend) == discordUsersWithoutConnections (E2EHelper.unwrapBackend afterImportData.backend))
                                then
                                    Ok ()

                                else
                                    Err "Expected at least one guild in backend after import"
                            )
                        ]
                    )
                ]
            )
        ]
    , sendMessageRateLimitTest normalConfig
    , sessionRateLimitTest normalConfig
    , E2EHelper.startTest
        "Scheduled backend export uploads bytes"
        E2EHelper.startTime
        (T.Config
            Frontend.app_
            E2EHelper.backendApp
            handleNormalHttpRequests
            E2EHelper.handlePortToJs
            (\requestData ->
                case backupRequests requestData.data of
                    [ backupA, backupB ] ->
                        let
                            oldestBackup =
                                if Time.posixToMillis backupA.sentAt < Time.posixToMillis backupB.sentAt then
                                    backupA

                                else
                                    backupB
                        in
                        case oldestBackup.body of
                            T.BytesBody mimeType bytes ->
                                UploadFile
                                    (T.uploadBytesFile "backup.bin" mimeType bytes E2EHelper.startTime)

                            _ ->
                                UnhandledFileUpload

                    _ ->
                        UnhandledFileUpload
            )
            handleMultiFileUpload
            E2EHelper.domain
        )
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                [ E2EHelper.writeMessage admin 100 "Hello export test!"
                , E2EHelper.openDm user 100 "0"
                , E2EHelper.writeMessage user 100 "Hello!"
                , E2EHelper.linkDiscordAndLogin
                    (Lamdera.sessionIdFromString "JoeSession")
                    "Joe"
                    E2EHelper.joeEmail
                    True
                    discordOp0Ready
                    discordOp0ReadySupplemental
                    (\_ -> [])
                , admin.click 100 (Dom.id "guild_showUserOptions")
                , admin.click 100 (Dom.id "userOptions_gotoAdmin")
                , admin.click 100 (Dom.id "admin_expandSectionButton_Export/Import")
                , T.andThen
                    100
                    (\beforeExportData ->
                        [ T.checkState
                            (Duration.hours 5 |> Duration.inMilliseconds)
                            (\data ->
                                case backupRequests data of
                                    [ _ ] ->
                                        Ok ()

                                    [] ->
                                        Err "Expected one upload HTTP request for scheduled export"

                                    _ ->
                                        Err "Expected exactly one upload HTTP request for scheduled export"
                            )
                        , admin.click 100 (Dom.id "admin_expandSectionButton_Guilds")
                        , admin.click 100 (Dom.id "admin_expandSectionButton_Users")
                        , admin.click 100 (Dom.id "admin_expandSectionButton_Discord guilds")
                        , admin.click 100 (Dom.id "admin_expandSectionButton_Discord DM channels")
                        , T.andThen
                            100
                            (\data ->
                                let
                                    deleteGuildActions =
                                        SeqDict.keys (E2EHelper.unwrapBackend data.backend).guilds
                                            |> List.map
                                                (\guildId ->
                                                    admin.click 100 (Dom.id ("Admin_deleteGuildButton_" ++ Id.toString guildId))
                                                )

                                    deleteUserActions =
                                        NonemptyDict.toList (E2EHelper.unwrapBackend data.backend).users
                                            |> List.filterMap
                                                (\( userId, backendUser ) ->
                                                    if backendUser.isAdmin then
                                                        Nothing

                                                    else
                                                        Just (admin.click 100 (Dom.id ("Admin_deleteUserButton_a_" ++ Id.toString userId ++ "_")))
                                                )
                                in
                                deleteGuildActions
                                    ++ deleteUserActions
                                    ++ [ admin.click 100 (Dom.id "admin_saveUserChangesButton")
                                       , admin.click 100 (Dom.id "Admin_deleteDiscordGuildButton_705745250815311942")
                                       , admin.click 100 (Dom.id "Admin_deleteDiscordDmChannelButton_185574444641550336")
                                       , admin.click 100 (Dom.id "Admin_deleteDiscordDmChannelButton_222087308516524036")
                                       , admin.click 100 (Dom.id "Admin_deleteDiscordDmChannelButton_1215077285749858324")
                                       ]
                                    |> T.collapsableGroup "Delete stuff"
                                    |> List.singleton
                            )
                        , T.checkState
                            (Duration.hours 4 |> Duration.inMilliseconds)
                            (\data ->
                                case backupRequests data of
                                    [ _, _ ] ->
                                        Ok ()

                                    [] ->
                                        Err "Expected two upload HTTP request for scheduled export"

                                    _ ->
                                        Err "Expected exactly one upload HTTP request for scheduled export"
                            )
                        , admin.click 300 (Dom.id "admin_importBackendButton")
                        , admin.checkView
                            500
                            (Test.Html.Query.has [ Test.Html.Selector.text Pages.Admin.importedText ])
                        , T.checkState
                            100
                            (\afterImportData ->
                                if
                                    ((E2EHelper.unwrapBackend beforeExportData.backend).guilds == (E2EHelper.unwrapBackend afterImportData.backend).guilds)
                                        && ((E2EHelper.unwrapBackend beforeExportData.backend).dmChannels == (E2EHelper.unwrapBackend afterImportData.backend).dmChannels)
                                        && ((E2EHelper.unwrapBackend beforeExportData.backend).discordGuilds == (E2EHelper.unwrapBackend afterImportData.backend).discordGuilds)
                                        && ((E2EHelper.unwrapBackend beforeExportData.backend).discordDmChannels == (E2EHelper.unwrapBackend afterImportData.backend).discordDmChannels)
                                        && ((E2EHelper.unwrapBackend beforeExportData.backend).users == (E2EHelper.unwrapBackend afterImportData.backend).users)
                                        && (discordUsersWithoutConnections (E2EHelper.unwrapBackend beforeExportData.backend) == discordUsersWithoutConnections (E2EHelper.unwrapBackend afterImportData.backend))
                                then
                                    Ok ()

                                else
                                    Err "Expected at least one guild in backend after import"
                            )
                        ]
                    )
                ]
            )
        ]
    , E2EHelper.startTest
        "Owner creates an empty channel and deletes it"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                [ admin.click 100 (Dom.id "guild_newChannel")
                , admin.input 100 (Dom.id "newChannelName") "to-delete"
                , admin.click 100 (Dom.id "guild_createChannel")
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.exactText "to-delete" ])
                , user.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.exactText "to-delete" ])
                , admin.click 100 (Dom.id "guild_showMembers")
                , admin.click 100 (Dom.id "guild_deleteChannel")
                , admin.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.exactText "to-delete" ])
                , user.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.exactText "to-delete" ])
                ]
            )
        ]
    , E2EHelper.startTest
        "Owner deletes an invite link and a later user cannot join through it"
        E2EHelper.startTime
        normalConfig
        [ T.connectFrontend
            100
            E2EHelper.sessionId0
            "/"
            E2EHelper.desktopWindow
            (\admin ->
                let
                    guildId : Id GuildId
                    guildId =
                        Id.fromInt 0

                    secondUserId : Id UserId
                    secondUserId =
                        Id.fromInt 2

                    thirdUserId : Id UserId
                    thirdUserId =
                        Id.fromInt 3
                in
                [ E2EHelper.handleLogin E2EHelper.firefoxDesktop E2EHelper.adminEmail admin
                , admin.click 100 (Dom.id "guild_openGuild_0")
                , admin.click 100 (Dom.id "guild_inviteLinkCreatorRoute")
                , admin.click 100 (Dom.id "guild_createInviteLink")
                , admin.click 100 (Dom.id "guild_inviteLinkCopy_copy")
                , T.andThen
                    100
                    (\data ->
                        case
                            List.filter
                                (\portRequest -> portRequest.clientId == admin.clientId && portRequest.portName == "copy_to_clipboard_to_js")
                                data.portRequests
                        of
                            [ portRequest ] ->
                                case Json.Decode.decodeValue Json.Decode.string portRequest.value of
                                    Ok copyText ->
                                        let
                                            urlPath : String
                                            urlPath =
                                                String.dropLeft (String.length Env.domain) copyText

                                            inviteIdStr : String
                                            inviteIdStr =
                                                String.split "/" urlPath
                                                    |> List.reverse
                                                    |> List.head
                                                    |> Maybe.withDefault ""
                                        in
                                        [ T.connectFrontend
                                            100
                                            E2EHelper.sessionId1
                                            urlPath
                                            E2EHelper.desktopWindow
                                            (\secondUser ->
                                                [ T.andThen
                                                    10
                                                    (\data2 -> [ secondUser.portEvent 10 "load_startup_data_from_js" (E2EHelper.startupDataJson data2.time E2EHelper.firefoxDesktop) ])
                                                , E2EHelper.handleLoginFromLoginPage E2EHelper.userEmail secondUser
                                                , secondUser.input 100 (Dom.id "loginForm_name") "Sven"
                                                , secondUser.click 100 (Dom.id "loginForm_submit")
                                                , T.checkBackend
                                                    100
                                                    (\backend ->
                                                        case SeqDict.get guildId (E2EHelper.unwrapBackend backend).guilds of
                                                            Just guild ->
                                                                case MembersAndOwner.isMember secondUserId guild.membersAndOwner of
                                                                    MembersAndOwner.IsMember ->
                                                                        Ok ()

                                                                    _ ->
                                                                        Err "Second user should have joined the guild via the invite"

                                                            Nothing ->
                                                                Err "Guild missing"
                                                    )
                                                , admin.click 100 (Dom.id ("guild_deleteInviteLink_" ++ inviteIdStr))
                                                , T.checkBackend
                                                    100
                                                    (\backend ->
                                                        case SeqDict.get guildId (E2EHelper.unwrapBackend backend).guilds of
                                                            Just guild ->
                                                                if SeqDict.isEmpty guild.invites then
                                                                    Ok ()

                                                                else
                                                                    Err "Invite link should have been removed after the owner clicked delete"

                                                            Nothing ->
                                                                Err "Guild missing"
                                                    )
                                                , T.connectFrontend
                                                    100
                                                    E2EHelper.sessionId2
                                                    urlPath
                                                    E2EHelper.desktopWindow
                                                    (\thirdUser ->
                                                        [ T.andThen
                                                            10
                                                            (\data2 -> [ thirdUser.portEvent 10 "load_startup_data_from_js" (E2EHelper.startupDataJson data2.time E2EHelper.firefoxDesktop) ])
                                                        , E2EHelper.handleLoginFromLoginPage E2EHelper.joeEmail thirdUser
                                                        , thirdUser.input 100 (Dom.id "loginForm_name") "Joe"
                                                        , thirdUser.click 100 (Dom.id "loginForm_submit")
                                                        , T.checkBackend
                                                            100
                                                            (\backend ->
                                                                case SeqDict.get guildId (E2EHelper.unwrapBackend backend).guilds of
                                                                    Just guild ->
                                                                        case MembersAndOwner.isMember thirdUserId guild.membersAndOwner of
                                                                            MembersAndOwner.IsNotMember ->
                                                                                Ok ()

                                                                            _ ->
                                                                                Err "Third user should not have joined the guild through the deleted invite"

                                                                    Nothing ->
                                                                        Err "Guild missing"
                                                            )
                                                        , E2EHelper.hasText thirdUser [ Pages.Guild.guildNotFoundText ]
                                                        ]
                                                    )
                                                ]
                                            )
                                        ]

                                    Err _ ->
                                        [ admin.checkModel 100 (\_ -> Err "Didn't decode clipboard port value") ]

                            _ ->
                                [ admin.checkModel 100 (\_ -> Err "Didn't copy invite link to clipboard") ]
                    )
                ]
            )
        ]
    , E2EHelper.startTest
        "Owner must confirm deletion of a non-empty channel by typing its name"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                [ admin.click 100 (Dom.id "guild_newChannel")
                , admin.input 100 (Dom.id "newChannelName") "with-message"
                , admin.click 100 (Dom.id "guild_createChannel")
                , E2EHelper.writeMessage admin 100 "I have content"
                , admin.click 100 (Dom.id "guild_showMembers")

                -- First click reveals the confirmation input but does not delete
                , admin.click 100 (Dom.id "guild_deleteChannel")
                , admin.checkView
                    100
                    (Test.Html.Query.has
                        [ Test.Html.Selector.exactText "Type \"with-message\" to confirm deletion" ]
                    )
                , admin.checkView
                    100
                    (Test.Html.Query.has [ Test.Html.Selector.exactText "with-message" ])
                , user.checkView
                    100
                    (Test.Html.Query.has [ Test.Html.Selector.exactText "with-message" ])

                -- Wrong text does not delete
                , admin.input 100 (Dom.id "deleteChannelConfirmation") "wrong-name"
                , admin.click 100 (Dom.id "guild_deleteChannel")
                , admin.checkView
                    100
                    (Test.Html.Query.has [ Test.Html.Selector.exactText "with-message" ])

                -- Correct text deletes the channel
                , admin.input 100 (Dom.id "deleteChannelConfirmation") "with-message"
                , admin.click 100 (Dom.id "guild_deleteChannel")
                , admin.checkView
                    100
                    (Test.Html.Query.hasNot [ Test.Html.Selector.exactText "with-message" ])
                , user.checkView
                    100
                    (Test.Html.Query.hasNot [ Test.Html.Selector.exactText "with-message" ])
                ]
            )
        ]
    , T.start
        "Owner deletes a guild and it is purged after 30 days"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                let
                    guildId : Id GuildId
                    guildId =
                        Id.fromInt 1
                in
                [ E2EHelper.writeMessage admin 100 "hello world"
                , admin.click 100 (Dom.id "guild_inviteLinkCreatorRoute")

                -- The owner renames the guild and both users see the new name
                , admin.input 100 (Dom.id "editGuildName") "Renamed guild!"
                , admin.snapshotView 100 { name = "Guild settings with pending guild rename" }
                , admin.click 100 (Dom.id "guild_submitEditGuild")
                , admin.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.exactText "Renamed guild!" ])
                , user.checkView 100 (Test.Html.Query.has [ Test.Html.Selector.exactText "Renamed guild!" ])
                , user.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.exactText "My new guild!" ])
                , admin.snapshotView 100 { name = "Guild settings after guild rename" }
                , T.checkBackend
                    100
                    (\backend ->
                        case SeqDict.get guildId (E2EHelper.unwrapBackend backend).guilds of
                            Just guild ->
                                if GuildName.toString guild.name == "Renamed guild!" then
                                    Ok ()

                                else
                                    Err ("Guild name should have been renamed, got: " ++ GuildName.toString guild.name)

                            Nothing ->
                                Err "Guild is missing from the backend"
                    )

                -- Deleting the guild requires confirming with the renamed guild name
                , admin.click 100 (Dom.id "guild_deleteGuild")
                , admin.checkView
                    100
                    (Test.Html.Query.has
                        [ Test.Html.Selector.exactText "Type \"Renamed guild!\" to confirm deletion" ]
                    )
                , admin.input 100 (Dom.id "deleteGuildConfirmation") "wrong-name"
                , admin.click 100 (Dom.id "guild_deleteGuild")
                , T.checkBackend
                    100
                    (\backend ->
                        if SeqDict.member guildId (E2EHelper.unwrapBackend backend).guilds then
                            Ok ()

                        else
                            Err "Wrong confirmation text should not delete the guild"
                    )
                , admin.input 100 (Dom.id "deleteGuildConfirmation") "Renamed guild!"
                , admin.click 100 (Dom.id "guild_deleteGuild")
                , admin.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.exactText "Renamed guild!" ])
                , user.checkView 100 (Test.Html.Query.hasNot [ Test.Html.Selector.exactText "Renamed guild!" ])
                , T.checkBackend
                    100
                    (\backend ->
                        case ( SeqDict.member guildId (E2EHelper.unwrapBackend backend).guilds, SeqDict.get guildId (E2EHelper.unwrapBackend backend).deletedGuilds ) of
                            ( False, Just _ ) ->
                                Ok ()

                            ( True, _ ) ->
                                Err "Guild should be removed from active guilds"

                            ( False, Nothing ) ->
                                Err "Guild should be present in deletedGuilds"
                    )
                , admin.click 100 (Dom.id "guild_createGuild")
                , admin.input 100 (Dom.id "newGuildName") "My second guild!"
                , admin.click 100 (Dom.id "guild_createGuildSubmit")
                , T.checkBackend
                    100
                    (\backend ->
                        let
                            newGuildId : Id GuildId
                            newGuildId =
                                Id.fromInt 2
                        in
                        case ( SeqDict.member guildId (E2EHelper.unwrapBackend backend).guilds, SeqDict.member newGuildId (E2EHelper.unwrapBackend backend).guilds ) of
                            ( False, True ) ->
                                Ok ()

                            ( True, _ ) ->
                                Err "Deleted guild ID should not be reused"

                            ( False, False ) ->
                                Err ("Expected newly created guild at id 2, got ids: " ++ String.join "," (List.map (Id.toInt >> String.fromInt) (SeqDict.keys (E2EHelper.unwrapBackend backend).guilds)))
                    )
                ]
            )
        , T.checkBackend
            (Duration.days 31 |> Duration.inMilliseconds)
            (\backend ->
                if SeqDict.isEmpty (E2EHelper.unwrapBackend backend).deletedGuilds then
                    Ok ()

                else
                    Err "deletedGuilds should be pruned after 30 days"
            )
        ]
    , T.start
        "Admin restores a deleted guild"
        E2EHelper.startTime
        normalConfig
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin _ ->
                let
                    guildId : Id GuildId
                    guildId =
                        Id.fromInt 1
                in
                [ E2EHelper.writeMessage admin 100 "hello world"
                , admin.click 100 (Dom.id "guild_inviteLinkCreatorRoute")
                , admin.click 100 (Dom.id "guild_deleteGuild")
                , admin.input 100 (Dom.id "deleteGuildConfirmation") "My new guild!"
                , admin.click 100 (Dom.id "guild_deleteGuild")
                , T.checkBackend
                    100
                    (\backend ->
                        case ( SeqDict.member guildId (E2EHelper.unwrapBackend backend).guilds, SeqDict.get guildId (E2EHelper.unwrapBackend backend).deletedGuilds ) of
                            ( False, Just _ ) ->
                                Ok ()

                            _ ->
                                Err "Guild should be in deletedGuilds after deletion"
                    )
                , admin.click 100 (Dom.id "guild_showUserOptions")
                , admin.click 100 (Dom.id "userOptions_gotoAdmin")
                , admin.click 100 (Dom.id "admin_expandSectionButton_Deleted guilds")
                , admin.checkView
                    100
                    (Test.Html.Query.has [ Test.Html.Selector.exactText "My new guild!" ])
                , admin.click 100 (Dom.id ("Admin_restoreGuildButton_" ++ Id.toString guildId))
                , T.checkBackend
                    100
                    (\backend ->
                        case ( SeqDict.member guildId (E2EHelper.unwrapBackend backend).guilds, SeqDict.member guildId (E2EHelper.unwrapBackend backend).deletedGuilds ) of
                            ( True, False ) ->
                                Ok ()

                            ( False, _ ) ->
                                Err "Guild should be restored to active guilds"

                            ( True, True ) ->
                                Err "Guild should be removed from deletedGuilds after restore"
                    )
                ]
            )
        ]
    , E2EGo.tests normalConfig
    , E2ESheepGame.tests normalConfig
    , E2ESheepGame.imageInQuestionOpensImageViewerTest imageUploadConfig
    , E2EWordSpellingGame.tests normalConfig
    ]


{-| Restoring a backup gives every linked Discord account a new gateway connection.
-}
discordUsersWithoutConnections : BackendModel -> SeqDict.SeqDict (Discord.Id Discord.UserId) DiscordUserData
discordUsersWithoutConnections model =
    SeqDict.map
        (\_ discordUser ->
            case discordUser of
                FullData data ->
                    FullData { data | connection = Discord.init 0 }

                BasicData _ ->
                    discordUser

                NeedsAuthAgain _ ->
                    discordUser
        )
        model.discordUsers


backupRequests : T.Data FrontendModel E2EHelper.BackendModel2 -> List HttpRequest
backupRequests data =
    List.filter
        (\request ->
            String.startsWith "http://localhost:3000/file/internal/upload-backup/backend-export-" request.url
                && (request.method == "POST")
                && (request.requestedBy == RequestedByBackend)
        )
        data.httpRequests


sessionRateLimitTest :
    T.Config ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
    -> T.EndToEndTest ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
sessionRateLimitTest config =
    E2EHelper.startTest
        "Session rate limiting"
        E2EHelper.startTime
        config
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                let
                    guildId : Id GuildId
                    guildId =
                        Id.fromInt 1

                    channelId : Id ChannelId
                    channelId =
                        Id.fromInt 0

                    sendMessage :
                        T.FrontendActions ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
                        -> Float
                        -> Int
                        -> T.Action ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
                    sendMessage client delayInMs changeIndex =
                        client.sendToBackend
                            delayInMs
                            (LocalModelChangeRequest (ChangeId changeIndex)
                                (Local_SendMessage
                                    (Time.millisToPosix 0)
                                    Time.utc
                                    (GuildOrDmId_Guild { guildId = guildId, channelId = channelId })
                                    (NonemptyString 'm' ("sg " ++ String.fromInt changeIndex))
                                    (Message.NoThreadWithRepliedTo Message.NoReply)
                                    SeqDict.empty
                                    []
                                )
                            )

                    getMessageCount : E2EHelper.BackendModel2 -> Int
                    getMessageCount backend =
                        case SeqDict.get guildId (E2EHelper.unwrapBackend backend).guilds of
                            Just guild ->
                                case SeqDict.get channelId guild.channels of
                                    Just channel ->
                                        IdArray.length channel.messages

                                    Nothing ->
                                        -1

                            Nothing ->
                                -1

                    checkMessageCount : String -> Int -> T.Action ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
                    checkMessageCount label expected =
                        T.checkBackend
                            100
                            (\backend ->
                                let
                                    actual : Int
                                    actual =
                                        getMessageCount backend
                                in
                                if actual == expected then
                                    Ok ()

                                else
                                    Err (label ++ ": Expected " ++ String.fromInt expected ++ " messages but got " ++ String.fromInt actual)
                            )
                in
                [ T.andThen
                    100
                    (\dataBefore ->
                        let
                            initialCount : Int
                            initialCount =
                                getMessageCount dataBefore.backend
                        in
                        [ List.range 0 RateLimit.sessionShortWindowMaxRequests
                            |> List.map
                                (\_ ->
                                    admin.sendToBackend
                                        0
                                        (GetPublicGoMatchRequest (SecretId.fromString "not-a-real-match"))
                                )
                            |> T.collapsableGroup "Use up the session's request budget"
                        , sendMessage admin 0 0
                        , checkMessageCount "While rate limited" initialCount
                        , T.collapsableGroup
                            "User2 can still send while admin's session is rate limited"
                            [ sendMessage user 0 1 ]
                        , checkMessageCount "User2 not rate limited" (initialCount + 1)
                        , sendMessage
                            admin
                            (Duration.inMilliseconds RateLimit.sessionShortWindowDuration + 1)
                            2
                        , checkMessageCount "After window reset" (initialCount + 2)
                        , T.checkBackend
                            100
                            (\backend ->
                                let
                                    actual : Int
                                    actual =
                                        SeqDict.size (E2EHelper.unwrapBackend backend).sessionRateLimits.shortWindowCounts
                                in
                                if actual == 1 then
                                    Ok ()

                                else
                                    Err ("Short window wasn't emptied. Expected 1 session but got " ++ String.fromInt actual)
                            )
                        ]
                    )
                ]
            )
        ]


sendMessageRateLimitTest :
    T.Config ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
    -> T.EndToEndTest ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
sendMessageRateLimitTest config =
    E2EHelper.startTest
        "SendMessage rate limiting"
        E2EHelper.startTime
        config
        [ E2EHelper.connectTwoUsersAndJoinNewGuild
            E2EHelper.desktopWindow
            (\admin user ->
                let
                    guildId : Id GuildId
                    guildId =
                        Id.fromInt 1

                    channelId : Id ChannelId
                    channelId =
                        Id.fromInt 0

                    sendMessage :
                        T.FrontendActions ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
                        -> Float
                        -> Int
                        -> T.Action ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
                    sendMessage client delayInMs changeIndex =
                        client.sendToBackend
                            delayInMs
                            (LocalModelChangeRequest (ChangeId changeIndex)
                                (Local_SendMessage
                                    (Time.millisToPosix 0)
                                    Time.utc
                                    (GuildOrDmId_Guild { guildId = guildId, channelId = channelId })
                                    (NonemptyString 'm' ("sg " ++ String.fromInt changeIndex))
                                    (Message.NoThreadWithRepliedTo Message.NoReply)
                                    SeqDict.empty
                                    []
                                )
                            )

                    getMessageCount : E2EHelper.BackendModel2 -> Int
                    getMessageCount backend =
                        case SeqDict.get guildId (E2EHelper.unwrapBackend backend).guilds of
                            Just guild ->
                                case SeqDict.get channelId guild.channels of
                                    Just channel ->
                                        IdArray.length channel.messages

                                    Nothing ->
                                        -1

                            Nothing ->
                                -1

                    checkMessageCount : String -> Int -> T.Action ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
                    checkMessageCount label expected =
                        T.checkBackend
                            100
                            (\backend ->
                                let
                                    actual =
                                        getMessageCount backend
                                in
                                if actual == expected then
                                    Ok ()

                                else
                                    Err (label ++ ": Expected " ++ String.fromInt expected ++ " messages but got " ++ String.fromInt actual)
                            )
                in
                [ T.andThen
                    100
                    (\dataBefore ->
                        let
                            initialCount =
                                getMessageCount dataBefore.backend
                        in
                        [ List.range 0 (RateLimit.shortWindowMaxMessages - 1)
                            |> List.map (sendMessage admin 0)
                            |> T.collapsableGroup "Send messages up to rate limit"
                        , List.range RateLimit.shortWindowMaxMessages (RateLimit.shortWindowMaxMessages + 4)
                            |> List.map (sendMessage admin 0)
                            |> T.collapsableGroup "Send messages exceeding rate limit"
                        , checkMessageCount "After rate limit" (initialCount + RateLimit.shortWindowMaxMessages)
                        , T.collapsableGroup
                            "User2 can still send while admin is rate limited"
                            [ sendMessage user 0 200 ]
                        , checkMessageCount "User2 not rate limited" (initialCount + RateLimit.shortWindowMaxMessages + 1)
                        , T.collapsableGroup
                            "After rate limit window, sending works again"
                            [ sendMessage admin (Duration.inMilliseconds RateLimit.shortWindowDuration + 1) 100 ]
                        , checkMessageCount "After window reset" (initialCount + RateLimit.shortWindowMaxMessages + 2)
                        , List.range 101 (RateLimit.longWindowMaxMessages + 101)
                            |> List.map (sendMessage admin 2000)
                            |> T.collapsableGroup "Send messages exceeding rate limit"
                        , checkMessageCount "After long rate limit" (initialCount + RateLimit.longWindowMaxMessages + 1)
                        , sendMessage admin (Duration.inMilliseconds RateLimit.longWindowDuration) 1000
                        , checkMessageCount "After long rate limit has expired" (initialCount + RateLimit.longWindowMaxMessages + 2)
                        , T.checkBackend
                            100
                            (\backend ->
                                let
                                    actual =
                                        SeqDict.foldl (\_ array count -> Array.length array + count) 0 (E2EHelper.unwrapBackend backend).sendMessageRateLimits
                                in
                                if actual == 2 then
                                    Ok ()

                                else
                                    Err ("Old rate limit logs aren't being filtered. Expected 2 but got " ++ String.fromInt actual)
                            )
                        ]
                    )
                ]
            )
        ]


{-| The admin and an attacker are both members of the same Discord guild, but
only the admin can access a private channel in it. The admin writes ordinary
messages to the private channel, then the attacker enumerates attack ToBackend
messages (targeting the private channel plus the generic attacker payloads) and
inspects every ToFrontend they receive, trying to read or modify the private
channel's data. The test verifies the attacker can do neither.
-}
attackerTriesToReadPrivateDiscordChannel :
    T.Config ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
    -> String
    -> String
    -> T.EndToEndTest ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
attackerTriesToReadPrivateDiscordChannel config discordOpReady discordOpSupplemental =
    let
        -- The distinctive text the admin puts in the private channel's messages. The
        -- needle is a mid-string substring so it still matches after the content is
        -- stored as a `NonemptyString Char String` (whose Debug.toString splits off
        -- the first character).
        secret : String
        secret =
            "SUPERSECRETPRIVATEDATA"

        secretNeedle : String
        secretNeedle =
            "SECRETPRIVATEDATA"

        privateChannel data =
            SeqDict.get E2EHelper.botTestGuild (E2EHelper.unwrapBackend data.backend).discordGuilds
                |> Maybe.andThen (\guild -> SeqDict.get E2EHelper.privateDiscordChannelId guild.channels)

        privateChannelMessageCount data =
            privateChannel data |> Maybe.map (\channel -> DiscordMessageArray.length channel.messages)
    in
    T.start
        "Attacker in a Discord guild tries to read a private channel"
        E2EHelper.startTime
        config
        [ E2EHelper.linkDiscordAndLogin
            E2EHelper.sessionId0
            E2EHelper.adminName
            E2EHelper.adminEmail
            False
            discordOpReady
            discordOpSupplemental
            (\_ ->
                [ -- The admin creates a private channel that only their Discord account can access.
                  E2EHelper.andThenWebsocket
                    120
                    (\connection _ ->
                        [ T.websocketSendString 100 connection E2EHelper.privateDiscordChannelCreateEvent ]
                    )
                , -- The attacker links a second Discord account that is a guild member but has no
                  -- access to the private channel.
                  E2EHelper.linkDiscordAndLoginSecondUser
                    E2EHelper.sessionIdAttacker
                    "Attacker"
                    E2EHelper.attackerEmail
                    discordOpReady
                    discordOpSupplemental
                    (\attacker ->
                        [ attacker.update 0 (Audio.userMsg Types.EnableToFrontendLogging)
                        , -- The admin writes ordinary messages to the private channel.
                          T.andThen
                            100
                            (\data ->
                                case E2EHelper.websocketByDiscordToken "legit-token" data of
                                    Just ( adminConnection, _ ) ->
                                        [ T.websocketSendString 100 adminConnection (E2EHelper.privateDiscordChannelMessageEvent 200 (secret ++ "1"))
                                        , T.websocketSendString 100 adminConnection (E2EHelper.privateDiscordChannelMessageEvent 201 (secret ++ "2"))
                                        ]

                                    Nothing ->
                                        [ T.checkState 0 (\_ -> Err "Couldn't find the admin's Discord websocket") ]
                            )
                        , -- Sanity check: the admin's messages landed in the private channel on the backend.
                          -- A generous delay lets both MESSAGE_CREATE events finish processing before the
                          -- `before` snapshot below, so a late-arriving message can't look like attacker
                          -- tampering.
                          T.checkState
                            1000
                            (\data ->
                                case privateChannelMessageCount data of
                                    Just count ->
                                        if count >= 1 then
                                            Ok ()

                                        else
                                            Err "The admin's messages never reached the private channel"

                                    Nothing ->
                                        Err "The private channel is missing from the backend"
                            )
                        , T.andThen
                            100
                            (\before ->
                                [ List.indexedMap
                                    (\index localChange ->
                                        attacker.sendToBackend 100 (LocalModelChangeRequest (ChangeId index) localChange)
                                    )
                                    E2EHelper.attackerPrivateDiscordChannelChanges
                                    |> T.collapsableGroup "private channel attacks"
                                , List.indexedMap
                                    (\index localChange ->
                                        attacker.sendToBackend 100 (LocalModelChangeRequest (ChangeId (1000 + index)) localChange)
                                    )
                                    E2EHelper.allAttackerLocalChanges
                                    |> T.collapsableGroup "generic local attacks"
                                , List.map (attacker.sendToBackend 100) E2EHelper.allAttackerToBackendChanges
                                    |> T.collapsableGroup "generic toBackend attacks"
                                , -- Neither modifying nor reading the private channel should have been
                                  -- possible. Report every vector that succeeded so the test surfaces both.
                                  T.checkState
                                    500
                                    (\after ->
                                        let
                                            modifyErrors : List String
                                            modifyErrors =
                                                if privateChannel before == privateChannel after then
                                                    []

                                                else
                                                    [ "The attacker was able to modify the private Discord channel" ]

                                            readErrors : List String
                                            readErrors =
                                                case SeqDict.get attacker.clientId after.frontends |> Maybe.map Audio.userModel of
                                                    Just (Types.Loaded loaded) ->
                                                        case loaded.toFrontendLogs of
                                                            Just toFrontendLogs ->
                                                                if Array.isEmpty (Array.filter (\toFrontend -> String.contains secretNeedle (Debug.toString toFrontend)) toFrontendLogs) then
                                                                    []

                                                                else
                                                                    [ "The attacker received the private channel's messages in a ToFrontend" ]

                                                            Nothing ->
                                                                [ "The attacker should have been logging ToFrontend" ]

                                                    _ ->
                                                        [ "The attacker's frontend didn't load" ]
                                        in
                                        case modifyErrors ++ readErrors of
                                            [] ->
                                                Ok ()

                                            errors ->
                                                Err (String.join "; " errors)
                                    )
                                ]
                            )
                        ]
                    )
                ]
            )
        ]


attackerTriesToLeakSensitiveData :
    T.Config ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
    -> String
    -> String
    -> T.EndToEndTest ToBackend FrontendMsg FrontendModel ToFrontend BackendMsg E2EHelper.BackendModel2
attackerTriesToLeakSensitiveData config discordOpReady discordOpSupplemental =
    T.start
        "Attacker tries to leak/modify sensitive data"
        E2EHelper.startTime
        config
        [ E2EHelper.linkDiscordAndLogin
            E2EHelper.sessionId0
            E2EHelper.adminName
            E2EHelper.adminEmail
            False
            discordOpReady
            discordOpSupplemental
            (\admin ->
                [ E2EHelper.inviteUser
                    admin
                    (\user ->
                        [ E2EHelper.writeMessage user 100 "sensitive guild message"
                        , admin.click 100 (Dom.id "guild_openChannel_0")
                        , E2EHelper.writeMessage admin 100 "sensitive guild message 2"
                        , E2EHelper.openDm user 1000 "0"
                        , E2EHelper.writeMessage user 100 "sensitive DM message"
                        , T.connectFrontend
                            100
                            E2EHelper.sessionIdAttacker
                            "/"
                            E2EHelper.desktopWindow
                            (\attacker ->
                                [ E2EHelper.handleLogin E2EHelper.chromeDesktop E2EHelper.attackerEmail attacker
                                , attacker.update 0 (Audio.userMsg Types.EnableToFrontendLogging)
                                , attacker.input 100 (Dom.id "loginForm_name") "Attacker"
                                , attacker.click 100 (Dom.id "loginForm_submit")
                                , T.andThen
                                    100
                                    (\before ->
                                        let
                                            attackerUserId : Id UserId
                                            attackerUserId =
                                                Id.fromInt 2

                                            guildId : Id GuildId
                                            guildId =
                                                Id.fromInt 0
                                        in
                                        [ List.indexedMap
                                            (\index localChange ->
                                                attacker.sendToBackend 100 (LocalModelChangeRequest (ChangeId index) localChange)
                                            )
                                            E2EHelper.allAttackerLocalChanges
                                            |> T.collapsableGroup "attacks"
                                        , List.map (attacker.sendToBackend 100) E2EHelper.allAttackerToBackendChanges
                                            |> T.collapsableGroup "attacks"
                                        , T.checkState
                                            500
                                            (\after ->
                                                let
                                                    errors : List String
                                                    errors =
                                                        (if SeqDict.get guildId (E2EHelper.unwrapBackend before.backend).guilds == SeqDict.get guildId (E2EHelper.unwrapBackend after.backend).guilds then
                                                            []

                                                         else
                                                            [ "Guild data was modified by attacker" ]
                                                        )
                                                            ++ (if Id.toInt (E2EHelper.unwrapBackend before.backend).nextGuildId <= Id.toInt (E2EHelper.unwrapBackend after.backend).nextGuildId then
                                                                    []

                                                                else
                                                                    [ "Next guild ID data was modified by attacker" ]
                                                               )
                                                            ++ (if SeqDict.get guildId (E2EHelper.unwrapBackend before.backend).deletedGuilds == SeqDict.get guildId (E2EHelper.unwrapBackend after.backend).deletedGuilds then
                                                                    []

                                                                else
                                                                    [ "Deleted guild data was modified by attacker" ]
                                                               )
                                                            ++ (if (E2EHelper.unwrapBackend before.backend).discordGuilds == (E2EHelper.unwrapBackend after.backend).discordGuilds then
                                                                    []

                                                                else
                                                                    [ "Discord guild data was modified by attacker" ]
                                                               )
                                                            ++ (if (E2EHelper.unwrapBackend before.backend).discordDmChannels == (E2EHelper.unwrapBackend after.backend).discordDmChannels then
                                                                    []

                                                                else
                                                                    [ "Discord DM data was modified by attacker" ]
                                                               )
                                                            ++ (if (E2EHelper.unwrapBackend before.backend).discordUsers == (E2EHelper.unwrapBackend after.backend).discordUsers then
                                                                    []

                                                                else
                                                                    [ "Discord user data was modified by attacker" ]
                                                               )
                                                            ++ (if (E2EHelper.unwrapBackend before.backend).pendingDiscordCreateMessages == (E2EHelper.unwrapBackend after.backend).pendingDiscordCreateMessages then
                                                                    []

                                                                else
                                                                    [ "Pending Discord guild messages modified by attacker" ]
                                                               )
                                                            ++ (if (E2EHelper.unwrapBackend before.backend).pendingDiscordCreateDmMessages == (E2EHelper.unwrapBackend after.backend).pendingDiscordCreateDmMessages then
                                                                    []

                                                                else
                                                                    [ "Pending Discord DM messages modified by attacker" ]
                                                               )
                                                            ++ (if (E2EHelper.unwrapBackend before.backend).dmChannels == (E2EHelper.unwrapBackend after.backend).dmChannels then
                                                                    []

                                                                else
                                                                    [ "DM channels were modified by attacker" ]
                                                               )
                                                            ++ (if NonemptyDict.remove attackerUserId (E2EHelper.unwrapBackend before.backend).users == NonemptyDict.remove attackerUserId (E2EHelper.unwrapBackend after.backend).users then
                                                                    []

                                                                else
                                                                    [ "Users were modified by attacker" ]
                                                               )
                                                            ++ (if (E2EHelper.unwrapBackend before.backend).privateVapidKey == (E2EHelper.unwrapBackend after.backend).privateVapidKey then
                                                                    []

                                                                else
                                                                    [ "Private VAPID key was modified by attacker" ]
                                                               )
                                                            ++ (if (E2EHelper.unwrapBackend before.backend).openRouterKey == (E2EHelper.unwrapBackend after.backend).openRouterKey then
                                                                    []

                                                                else
                                                                    [ "OpenRouter key was modified by attacker" ]
                                                               )
                                                            ++ (if (E2EHelper.unwrapBackend before.backend).notifyAdminsToken == (E2EHelper.unwrapBackend after.backend).notifyAdminsToken then
                                                                    []

                                                                else
                                                                    [ "Notify admins token was modified by attacker" ]
                                                               )
                                                            ++ (if (E2EHelper.unwrapBackend before.backend).emailNotificationsEnabled == (E2EHelper.unwrapBackend after.backend).emailNotificationsEnabled then
                                                                    []

                                                                else
                                                                    [ "Email notifications setting was modified by attacker" ]
                                                               )
                                                in
                                                case errors of
                                                    [] ->
                                                        Ok ()

                                                    _ ->
                                                        Err (String.join "; " errors)
                                            )
                                        , attacker.checkModel
                                            100
                                            (\model ->
                                                case Audio.userModel model of
                                                    Types.Loaded loaded ->
                                                        case loaded.toFrontendLogs of
                                                            Just toFrontendLogs ->
                                                                let
                                                                    invalidToFrontends : Array ToFrontend
                                                                    invalidToFrontends =
                                                                        Array.filter E2EHelper.attackerShouldNotGetThisToFrontend toFrontendLogs
                                                                in
                                                                if Array.isEmpty invalidToFrontends then
                                                                    Ok ()

                                                                else
                                                                    Array.toList invalidToFrontends
                                                                        |> List.map
                                                                            (\invalid ->
                                                                                Debug.toString invalid
                                                                            )
                                                                        |> String.join ", "
                                                                        |> (\a -> "The attacker received ToFrontend with potentially sensitive info: " ++ a)
                                                                        |> Err

                                                            Nothing ->
                                                                Err "Should have been logging toFrontend"

                                                    Types.Loading _ ->
                                                        Err "Attacker didn't load for some reason"
                                            )
                                        ]
                                    )
                                ]
                            )
                        ]
                    )
                ]
            )
        ]
