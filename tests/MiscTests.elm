module MiscTests exposing (tests)

import Array
import Backend
import BackendMsgLog exposing (BackendMsgLog(..))
import Bytes.Encode
import ChannelDescription
import ChannelName
import Coord
import CssPixels exposing (CssPixels)
import Dict
import Discord
import DiscordSync
import Duration
import Effect.Lamdera as Lamdera exposing (SessionId)
import Effect.Time as Time
import EmailAddress exposing (EmailAddress)
import Emoji exposing (EmojiOrCustomEmoji(..))
import Expect
import FileName
import FileStatus
import Fuzz
import GuildColumn
import GuildIcon
import GuildName
import Id exposing (ChannelId, CustomEmojiId, Id, UserId)
import IdArray
import List.Nonempty exposing (Nonempty(..))
import LocalState
import MembersAndOwner
import Message exposing (Message(..), RepliedTo(..))
import MessageArray
import OneOrGreater
import Pages.Guild exposing (HighlightMessage(..), IsHovered(..))
import PersonName
import RichText exposing (RichText(..))
import SafeJson
import SeqDict
import SeqSet
import String.Nonempty exposing (NonemptyString(..))
import Test exposing (Test)
import Thread
import Types exposing (BackendModel, BackendMsg(..))
import UInt64
import Unsafe
import User
import UserAgent
import UserSession
import VisibleMessages
import X25519


{-| In production every BackendMsg is wrapped in a GotTimeForBackendMsg so that it can be
timed, and a BackendMsgCompleted then records how long it took.
-}
backendMsgLogTests : Test
backendMsgLogTests =
    let
        model : BackendModel
        model =
            Backend.app_.init |> Tuple.first

        startTime : Time.Posix
        startTime =
            Time.millisToPosix 1000

        parseFailed : BackendMsg
        parseFailed =
            GotTimeForFailedToParseDiscordWebsocket Nothing "Invalid event name: NOPE" startTime
    in
    Test.describe
        "BackendMsg logging"
        [ Test.test "A wrapped message is handled like it would have been on its own" <|
            \_ ->
                Backend.app_.update (GotTimeForBackendMsg startTime parseFailed) model
                    |> Tuple.first
                    |> .logs
                    |> Array.length
                    |> Expect.equal 1
        , Test.test "A message that somehow got wrapped twice is dropped instead of looping" <|
            \_ ->
                Backend.app_.update
                    (GotTimeForBackendMsg startTime (GotTimeForBackendMsg startTime parseFailed))
                    model
                    |> Tuple.first
                    |> .logs
                    |> Array.length
                    |> Expect.equal 0
        , Test.test "Completing a message records which one it was and how long it took" <|
            \_ ->
                Backend.app_.update
                    (BackendMsgCompleted
                        BackendMsgLog_GatewayReconnectTick
                        { startTime = startTime, endTime = Time.millisToPosix 1025 }
                    )
                    model
                    |> Tuple.first
                    |> .backendMsgLogs
                    |> Array.toList
                    |> Expect.equal
                        [ { backendMsgLog = BackendMsgLog_GatewayReconnectTick
                          , startTime = startTime
                          , endTime = Time.millisToPosix 1025
                          }
                        ]
        ]


{-| A session is dropped after 30 days without being used, and a device that disconnected was
used up until it disconnected, however long ago it signed in.
-}
sessionExpiryTests : Test
sessionExpiryTests =
    let
        sessionId : SessionId
        sessionId =
            Lamdera.sessionIdFromString "session"

        day : Int -> Time.Posix
        day n =
            Duration.days (toFloat n) |> Duration.inMilliseconds |> round |> Time.millisToPosix

        sessionsAfterHourlyUpdate : Maybe Time.Posix -> List SessionId
        sessionsAfterHourlyUpdate lastClientDisconnect =
            let
                model : BackendModel
                model =
                    Backend.app_.init |> Tuple.first

                session : UserSession.UserSession
                session =
                    UserSession.init (day 0) sessionId (Id.fromInt 0) (UserAgent.parseUserAgent "")
            in
            Backend.app_.update
                (GotTimeForBackendMsg (day 31) (HourlyUpdate (day 31)))
                { model
                    | sessions =
                        SeqDict.insert
                            sessionId
                            { session | lastClientDisconnect = lastClientDisconnect }
                            model.sessions
                }
                |> Tuple.first
                |> .sessions
                |> SeqDict.keys
    in
    Test.describe
        "Session expiry"
        [ Test.test "A session signed in 31 days ago whose device disconnected 2 days ago stays signed in" <|
            \_ -> sessionsAfterHourlyUpdate (Just (day 29)) |> Expect.equal [ sessionId ]
        , Test.test "A session whose device disconnected 31 days ago is signed out" <|
            \_ -> sessionsAfterHourlyUpdate (Just (day 0)) |> Expect.equal []
        , Test.test "A session signed in 31 days ago that never connected is signed out" <|
            \_ -> sessionsAfterHourlyUpdate Nothing |> Expect.equal []
        ]


{-| The server reads more out of a file than the browser can, so what the browser measured
before uploading only stands in for a file the server couldn't read.
-}
uploadedFileMetadataTests : Test
uploadedFileMetadataTests =
    let
        measured : FileStatus.FileMetadata
        measured =
            FileStatus.measuredFileMetadata (FileStatus.MeasuredImage (Coord.xy 128 96))

        uploading : FileStatus.FileStatus
        uploading =
            FileStatus.FileUploading
                (FileName.fromString "photo.png")
                { sent = 0, size = 10 }
                (FileStatus.contentType "image/png")
                FileStatus.IsNotEncrypted

        uploaded : Maybe FileStatus.FileMetadata -> Maybe (Coord.Coord CssPixels) -> Maybe FileStatus.FileMetadata
        uploaded clientMetadata serverImageSize =
            case
                FileStatus.addFileHash
                    clientMetadata
                    (Ok
                        { fileHash = FileStatus.fileHash "abc123"
                        , videoMetadata = Nothing
                        , imageMetadata = Maybe.map imageMetadata serverImageSize
                        }
                    )
                    uploading
            of
                FileStatus.FileUploaded fileData ->
                    fileData.metadata

                _ ->
                    Nothing

        imageSizeOf : Maybe FileStatus.FileMetadata -> Maybe (Coord.Coord CssPixels)
        imageSizeOf metadata =
            case metadata of
                Just (FileStatus.FileMetadata_Image image) ->
                    Just image.imageSize

                _ ->
                    Nothing
    in
    Test.describe "What an uploaded file ends up saying about itself"
        [ Test.test "The server's answer wins when it could read the file" <|
            \_ ->
                uploaded (Just measured) (Just (Coord.xy 640 480))
                    |> imageSizeOf
                    |> Expect.equal (Just (Coord.xy 640 480))
        , Test.test "What the browser measured stands in when the server couldn't read it" <|
            \_ ->
                uploaded (Just measured) Nothing
                    |> imageSizeOf
                    |> Expect.equal (Just (Coord.xy 128 96))
        , Test.test "Neither one leaves the file saying nothing about itself" <|
            \_ ->
                uploaded Nothing Nothing
                    |> Expect.equal Nothing
        ]


imageMetadata : Coord.Coord CssPixels -> FileStatus.ImageMetadata
imageMetadata imageSize =
    { imageSize = imageSize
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


attachmentUrlTests : Test
attachmentUrlTests =
    let
        plainFile : FileStatus.FileData
        plainFile =
            { fileName = FileName.fromString "photo.png"
            , fileSize = 1234
            , metadata = Nothing
            , contentType = FileStatus.contentType "image/png"
            , fileHash = FileStatus.fileHash "abc123"
            , isEncrypted = FileStatus.IsNotEncrypted
            }

        encryptedFile : FileStatus.FileData
        encryptedFile =
            { plainFile | isEncrypted = encryptedWith FileStatus.NoEncryptedThumbnail }

        encryptedFileWithThumbnail : FileStatus.FileData
        encryptedFileWithThumbnail =
            { plainFile | isEncrypted = encryptedWith FileStatus.HasEncryptedThumbnail }

        -- Big enough that the server would have made a thumbnail for it.
        largeImage : Coord.Coord CssPixels
        largeImage =
            Coord.xy 4000 4000
    in
    Test.describe "Where an attached file is read back from"
        [ Test.test "An unencrypted file is fetched straight from the server" <|
            \_ ->
                FileStatus.fileDataUrl plainFile
                    |> String.endsWith "/file/2/abc123"
                    |> Expect.equal True
        , -- The kind of file is spelled out rather than numbered, because this address is
          -- only ever read by the service worker. What it asks the server for names no
          -- content type but application/octet-stream.
          Test.test "An encrypted file goes through the service worker instead" <|
            \_ ->
                FileStatus.fileDataUrl encryptedFile
                    |> String.endsWith "/file/e/image%2Fpng/abc123"
                    |> Expect.equal True
        , Test.test "An encrypted text file keeps the charset the server would have sent" <|
            \_ ->
                FileStatus.fileDataUrl { encryptedFile | contentType = FileStatus.contentType "text/plain" }
                    |> String.endsWith "/file/e/text%2Fplain%3B%20charset%3DUTF-8/abc123"
                    |> Expect.equal True
        , Test.test "A large unencrypted image is shown as the server's thumbnail" <|
            \_ ->
                FileStatus.fileDataThumbnailUrl largeImage plainFile
                    |> String.endsWith "/file/t/abc123"
                    |> Expect.equal True
        , -- The server can't decode ciphertext, so if the browser had no thumbnail to
          -- offer there is none to fall back on.
          Test.test "A large encrypted image the browser couldn't make a thumbnail of is shown whole" <|
            \_ ->
                FileStatus.fileDataThumbnailUrl largeImage encryptedFile
                    |> String.endsWith "/file/e/image%2Fpng/abc123"
                    |> Expect.equal True
        , -- The thumbnail sits under the file's own hash, so its address carries no
          -- content type and no second hash.
          Test.test "An encrypted image the browser made a thumbnail of is shown at it" <|
            \_ ->
                FileStatus.fileDataThumbnailUrl largeImage encryptedFileWithThumbnail
                    |> String.endsWith "/file/e/t/abc123"
                    |> Expect.equal True
        ]


encryptedWith : FileStatus.EncryptedThumbnail -> FileStatus.IsEncrypted
encryptedWith thumbnail =
    FileStatus.IsEncrypted
        (List.range 0 31
            |> List.map Bytes.Encode.unsignedInt8
            |> Bytes.Encode.sequence
            |> Bytes.Encode.encode
            |> FileStatus.aesPrivateKey
        )
        thumbnail


{-| The backend reads the text of a sent message again, so it has to know thread names too, and
when one thread's name starts with another's the longer one is meant.
-}
threadMentionOnBackendTest : Test
threadMentionOnBackendTest =
    Test.test "A #mention of a thread is read on the backend as that thread" <|
        \_ ->
            let
                channelId : Id ChannelId
                channelId =
                    Id.fromInt 0

                threadMessage : String -> Message messageId (Id UserId) (Id ChannelId)
                threadMessage text =
                    Message.userTextMessageNoEmbeds
                        (Time.millisToPosix 0)
                        (Id.fromInt 0)
                        (Nonempty (NormalText 't' text) [])
                        SeqDict.empty
                        NoReply
                        SeqDict.empty
                        |> UserTextMessage
            in
            RichText.fromNonemptyString
                Time.utc
                SeqDict.empty
                (LocalState.guildChannelNames
                    Time.utc
                    SeqDict.empty
                    (SeqDict.singleton
                        channelId
                        { name = ChannelName.fromStringLossy "general"
                        , messages = IdArray.fromList [ threadMessage "est", threadMessage "est testtest testtest" ]
                        , threads = SeqDict.fromList [ ( Id.fromInt 0, () ), ( Id.fromInt 1, () ) ]
                        }
                    )
                )
                (NonemptyString '#' "general/test testtest testtest")
                |> Expect.equal (Nonempty (ChannelMention channelId (Just (Id.fromInt 1))) [])


messageViewFuzzer :
    Fuzz.Fuzzer
        { isMobile : Bool
        , containerWidth : Int
        , isEditing : Bool
        , highlight : HighlightMessage
        , isHovered : IsHovered
        , time : Time.Posix
        }
messageViewFuzzer =
    Fuzz.map6
        (\isMobile containerWidth isEditing highlight isHovered time ->
            { isMobile = isMobile
            , containerWidth = containerWidth
            , isEditing = isEditing
            , highlight = highlight
            , isHovered = isHovered
            , time = time
            }
        )
        Fuzz.bool
        (Fuzz.intRange 0 65535)
        Fuzz.bool
        (Fuzz.oneOfValues [ NoHighlight, ReplyToHighlight, MentionHighlight, UrlHighlight ])
        (Fuzz.oneOf
            [ Fuzz.oneOfValues
                [ IsNotHovered
                , IsHovered
                , IsHoveredButNoMenu
                , IsHoveredReactionsOnly
                , IsHoveredWhileSelectingAnchor
                ]
            , Fuzz.map IsReactionLongPressed (Fuzz.intRange 0 Message.maxReactionEmojis)
            ]
        )
        -- Only whole minutes survive the round trip, which is all the timestamps in a
        -- message need. The packed Int has room for them until the year 2097.
        (Fuzz.intRange 0 (2 ^ 26 - 1)
            |> Fuzz.map (\minutes -> Time.millisToPosix (minutes * 60000))
        )


newMessageCountTests : Test
newMessageCountTests =
    Test.describe
        "Unread message counts"
        [ Test.test "Messages after the last viewed one are unread" <|
            \_ ->
                GuildColumn.newMessageCount (Just (Id.fromInt 0)) { messages = MessageArray.fromArray 3 (Id.fromInt 0) Array.empty }
                    |> Expect.equal 2
        , Test.test "A last viewed message past the newest one leaves nothing unread instead of a negative count" <|
            \_ ->
                GuildColumn.newMessageCount (Just (Id.fromInt 5)) { messages = MessageArray.fromArray 2 (Id.fromInt 0) Array.empty }
                    |> Expect.equal 0
        ]


discordChannelOrderTest : Test
discordChannelOrderTest =
    Test.test "Discord channels are ordered like Discord's channel list" <|
        \_ ->
            let
                discordId : Int -> Discord.Id idType
                discordId int =
                    Discord.idFromUInt64 (UInt64.fromInt int)

                channel : Int -> Int -> Maybe Int -> ( Discord.Id Discord.ChannelId, { position : Int, parentId : Maybe (Discord.Id Discord.ChannelId) } )
                channel id position parentId =
                    ( discordId id, { position = position, parentId = Maybe.map discordId parentId } )

                category : Int -> String -> Int -> ( Discord.Id Discord.ChannelId, LocalState.DiscordCategory )
                category id name position =
                    ( discordId id, { name = ChannelName.fromStringLossy name, position = position } )

                groups : LocalState.DiscordChannelGroups { position : Int, parentId : Maybe (Discord.Id Discord.ChannelId) }
                groups =
                    LocalState.discordChannelsInDiscordOrder
                        { channels =
                            SeqDict.fromList
                                [ channel 10 1 Nothing
                                , channel 11 0 Nothing
                                , channel 12 0 (Just 100)
                                , channel 13 0 (Just 101)
                                , channel 14 1 (Just 101)
                                , channel 15 0 (Just 101)
                                , channel 16 0 (Just 999)
                                ]
                        , categories =
                            SeqDict.fromList
                                [ category 100 "Second" 1
                                , category 101 "First" 0
                                , category 102 "Empty" 2
                                ]
                        }
            in
            { uncategorized = List.map Tuple.first groups.uncategorized
            , categories = List.map (\group -> ( group.categoryId, List.map Tuple.first group.channels )) groups.categories
            }
                |> Expect.equal
                    { uncategorized = [ discordId 11, discordId 16, discordId 10 ]
                    , categories =
                        [ ( discordId 101, [ discordId 13, discordId 15, discordId 14 ] )
                        , ( discordId 100, [ discordId 12 ] )
                        ]
                    }


discordMentionInDeletedThreadTest : Test
discordMentionInDeletedThreadTest =
    Test.test "A Discord mention in a forum post that has since been deleted doesn't notify" <|
        \_ ->
            let
                discordId : Int -> Discord.Id idType
                discordId int =
                    Discord.idFromUInt64 (UInt64.fromInt int)

                guildId : Discord.Id Discord.GuildId
                guildId =
                    discordId 1

                forumId : Discord.Id Discord.ChannelId
                forumId =
                    discordId 2

                currentUserId : Discord.Id Discord.UserId
                currentUserId =
                    discordId 3

                user : User.FrontendCurrentUser
                user =
                    User.init (Time.millisToPosix 0) (PersonName.fromStringLossy "User") (User.UserHasEmail discordMentionTestEmail) False
                        |> User.addDiscordDirectMention guildId forumId (Id.ViewThread (Id.fromInt 0))
                        |> User.addDiscordDirectMention guildId forumId (Id.ViewThread (Id.fromInt 1))
                        |> User.backendToFrontendCurrent discordMentionTestEmail

                guild : SeqDict.SeqDict (Id Id.ChannelMessageId) Thread.DiscordFrontendThread -> LocalState.DiscordFrontendGuild
                guild threads =
                    { name = GuildName.fromStringLossy "Rex"
                    , icon = Nothing
                    , channels =
                        SeqDict.singleton
                            forumId
                            { name = ChannelName.fromStringLossy "feedback"
                            , description = ChannelDescription.empty
                            , isForum = True
                            , messages = MessageArray.fromArray 2 (Id.fromInt 0) Array.empty
                            , visibleMessages = VisibleMessages.init False 2
                            , threads = threads
                            , dateDividerDrawings = SeqDict.empty
                            , permissionOverwrites = []
                            , position = 0
                            , parentId = Nothing
                            }
                    , categories = SeqDict.empty
                    , membersAndOwner = MembersAndOwner.init SeqDict.empty currentUserId
                    , stickers = SeqSet.empty
                    , customEmojis = SeqSet.empty
                    , roles = SeqDict.empty
                    , lastTypedAt = SeqDict.empty
                    }
            in
            [ guild (SeqDict.fromList [ ( Id.fromInt 0, Thread.frontendInit ), ( Id.fromInt 1, Thread.frontendInit ) ])
            , guild (SeqDict.singleton (Id.fromInt 1) Thread.frontendInit)
            ]
                |> List.map (GuildColumn.discordGuildHasNotifications currentUserId user guildId)
                |> Expect.equal
                    [ GuildIcon.NewMessageForUser (OneOrGreater.fromInt 2 |> Maybe.withDefault OneOrGreater.one)
                    , GuildIcon.NewMessageForUser OneOrGreater.one
                    ]


discordMentionTestEmail : EmailAddress
discordMentionTestEmail =
    Unsafe.emailAddress "a@a.com"


discordBadRequestTests : Test
discordBadRequestTests =
    let
        badRequest : String -> Result Discord.HttpError ()
        badRequest body =
            Discord.handleBadStatus
                { url = "https://discord.com/api/v9/channels/1/messages/2/reactions/rainbow_heart%3A3/@me"
                , statusCode = 400
                , statusText = "Bad Request"
                , headers = Dict.empty
                }
                body
    in
    Test.describe
        "Discord 400 responses"
        [ Test.test "An unknown emoji is told apart from other errors" <|
            \_ ->
                badRequest "{\"message\": \"Unknown Emoji\", \"code\": 10014}"
                    |> Expect.equal (Err (Discord.BadRequest400 Discord.UnknownEmoji10014))
        , Test.test "A 400 without an error code keeps its body" <|
            \_ ->
                badRequest "{\"avatar\": [\"You are changing your avatar too fast. Try again later.\"]}"
                    |> Expect.equal
                        (Err
                            (Discord.UnexpectedError
                                "Unexpected status code 400. Body: {\"avatar\": [\"You are changing your avatar too fast. Try again later.\"]}"
                            )
                        )
        ]


discordVoiceStateUpdateBatchTest : Test
discordVoiceStateUpdateBatchTest =
    Test.test "Each voice state in a VOICE_STATE_UPDATE_BATCH is handled like its own VOICE_STATE_UPDATE" <|
        \_ ->
            let
                voiceState : String -> String
                voiceState userId =
                    """{
                        "member": {
                            "user": {
                                "username": "someone",
                                "public_flags": 0,
                                "primary_guild": { "tag": null, "identity_guild_id": null, "identity_enabled": false, "badge": null },
                                "id": \"""" ++ userId ++ """",
                                "global_name": "someone",
                                "display_name_styles": null,
                                "display_name": "someone",
                                "discriminator": "0",
                                "collectibles": null,
                                "bot": false,
                                "avatar_decoration_data": null,
                                "avatar": null
                            },
                            "roles": [ "300" ],
                            "premium_since": null,
                            "pending": false,
                            "nick": null,
                            "mute": false,
                            "joined_at": "2026-11-20T02:05:29.824000+00:00",
                            "flags": 10,
                            "deaf": false,
                            "communication_disabled_until": null,
                            "banner": null,
                            "avatar": null
                        },
                        "user_id": \"""" ++ userId ++ """",
                        "suppress": false,
                        "session_id": "733f593f64a4156c8e489a0a3581bd69",
                        "self_video": false,
                        "self_mute": true,
                        "self_deaf": false,
                        "request_to_speak_timestamp": null,
                        "mute": false,
                        "guild_id": "100",
                        "discoverable": true,
                        "deaf": false,
                        "connected_at": 1795444409,
                        "channel_id": "200"
                    }"""

                model : Discord.Model ()
                model =
                    Discord.init 0
            in
            Discord.handleUserGateway
                { token = "", userAgent = "", xSuperProperties = SafeJson.JsonNull }
                Discord.noIntents
                ("""{ "t": "VOICE_STATE_UPDATE_BATCH", "s": 1401, "op": 0, "d": { "voice_states": [ """
                    ++ voiceState "400"
                    ++ ", "
                    ++ voiceState "401"
                    ++ " ] } }"
                )
                { model | websocketHandle = Just () }
                |> Tuple.second
                |> List.map
                    (\outMsg ->
                        case outMsg of
                            Discord.UserOutMsg_VoiceStateUpdate voiceStateUpdate ->
                                Just (Discord.idToString voiceStateUpdate.userId)

                            _ ->
                                Nothing
                    )
                |> Expect.equal [ Just "400", Just "401" ]


tests : Test
tests =
    Test.describe
        "Misc tests"
        [ redactPrivateKeysTests
        , newMessageCountTests
        , discordMentionInDeletedThreadTest
        , attachmentUrlTests
        , uploadedFileMetadataTests
        , backendMsgLogTests
        , sessionExpiryTests
        , threadMentionOnBackendTest
        , discordBadRequestTests
        , discordVoiceStateUpdateBatchTest
        , discordChannelOrderTest
        , Test.fuzz messageViewFuzzer "Round trip message view encoding" <|
            \input ->
                Pages.Guild.encodeMessageView input.isMobile input.isHovered input.containerWidth input.isEditing input.highlight input.time
                    |> Pages.Guild.decodeMessageView
                    |> Expect.equal input
        , Test.fuzz
            (Fuzz.map2
                (\input reactionIndex -> { input | isHovered = IsReactionLongPressed reactionIndex })
                messageViewFuzzer
                (Fuzz.intRange 123 10000)
            )
            "A long pressed reaction past the ones the message view encoding has room for isn't hovered"
          <|
            \input ->
                Pages.Guild.encodeMessageView input.isMobile input.isHovered input.containerWidth input.isEditing input.highlight input.time
                    |> Pages.Guild.decodeMessageView
                    |> Expect.equal { input | isHovered = IsNotHovered }
        , Test.fuzz
            (Fuzz.map2 Tuple.pair (Fuzz.intRange 0 (2 ^ 26 - 1)) (Fuzz.intRange 0 (2 ^ 26 - 1)))
            "Round trip message index encoding"
          <|
            \( messageIndex, replyMessageIndex ) ->
                Pages.Guild.encodeMessageIndex messageIndex (Id.fromInt replyMessageIndex)
                    |> Pages.Guild.decodeMessageIndex
                    |> Expect.equal { messageIndex = messageIndex, replyMessageIndex = replyMessageIndex }
        , Test.fuzz
            (Fuzz.map3
                (\input messageIndex replyMessageIndex -> ( input, messageIndex, replyMessageIndex ))
                messageViewFuzzer
                (Fuzz.intRange 0 (2 ^ 26 - 1))
                (Fuzz.intRange 0 (2 ^ 26 - 1))
            )
            "Round trip Discord reply view encoding"
          <|
            \( input, messageIndex, replyMessageIndex ) ->
                Pages.Guild.encodeDiscordMessageViewWithReply
                    (Pages.Guild.encodeMessageView input.isMobile input.isHovered input.containerWidth input.isEditing input.highlight input.time)
                    (Pages.Guild.encodeMessageIndex messageIndex (Id.fromInt replyMessageIndex))
                    |> Pages.Guild.decodeDiscordMessageViewWithReply
                    |> (\decoded ->
                            ( Pages.Guild.decodeMessageView decoded.data
                            , Pages.Guild.decodeMessageIndex decoded.messageIndexAndReplyMessageIndex
                            )
                       )
                    |> Expect.equal ( input, { messageIndex = messageIndex, replyMessageIndex = replyMessageIndex } )
        , Test.test "Discord thread name is left as is when it's short enough" <|
            \_ ->
                DiscordSync.threadName "Hello world!"
                    |> Expect.equal "Hello world!"
        , Test.test "Discord thread name is shortened to 100 characters" <|
            \_ ->
                DiscordSync.threadName (String.repeat 50 "ab")
                    |> String.length
                    |> Expect.equal 100
        , Test.test "Discord thread name doesn't end with a partial word's trailing space" <|
            \_ ->
                DiscordSync.threadName (String.repeat 33 "abc ")
                    |> Expect.equal (String.repeat 24 "abc " ++ "abc")
        , Test.test "Discord thread name collapses whitespace onto a single line" <|
            \_ ->
                DiscordSync.threadName "  Hello\n\nworld!  "
                    |> Expect.equal "Hello world!"
        , Test.test "Discord thread name falls back to a placeholder when the message has no text" <|
            \_ ->
                DiscordSync.threadName "   "
                    |> Expect.equal "Thread"
        , Test.test "Commonly used emojis keeps a custom emoji the conversation can use" <|
            \_ ->
                User.commonlyUsedEmojis
                    (SeqSet.singleton usableCustomEmoji)
                    (User.addRecentlyUsedEmojis
                        (List.repeat 3 (EmojiOrCustomEmoji_CustomEmoji usableCustomEmoji))
                        (User.backendToFrontendCurrent Backend.adminEmail Backend.adminUser)
                    )
                    |> List.map Tuple.first
                    |> Expect.equal
                        [ EmojiOrCustomEmoji_CustomEmoji usableCustomEmoji
                        , EmojiOrCustomEmoji_Emoji Emoji.heart
                        , EmojiOrCustomEmoji_Emoji Emoji.thumbsUp
                        , EmojiOrCustomEmoji_Emoji Emoji.smiley
                        ]
        , Test.test "Commonly used emojis drops a custom emoji the conversation can't use" <|
            \_ ->
                User.commonlyUsedEmojis
                    (SeqSet.singleton usableCustomEmoji)
                    (User.addRecentlyUsedEmojis
                        (List.repeat 5 (EmojiOrCustomEmoji_CustomEmoji unusableCustomEmoji))
                        (User.backendToFrontendCurrent Backend.adminEmail Backend.adminUser)
                    )
                    |> List.map Tuple.first
                    |> Expect.equal
                        [ EmojiOrCustomEmoji_Emoji Emoji.heart
                        , EmojiOrCustomEmoji_Emoji Emoji.thumbsUp
                        , EmojiOrCustomEmoji_Emoji Emoji.smiley
                        ]
        , Test.describe
            "Parse device from user agent"
            (List.map
                (\( userAgentString, expected ) ->
                    Test.test (UserAgent.deviceToString expected ++ ": " ++ userAgentString) <|
                        \_ ->
                            UserAgent.parseUserAgent userAgentString
                                |> .device
                                |> Expect.equal expected
                )
                [ ( "Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1"
                  , UserAgent.IPhone
                  )
                , ( "Mozilla/5.0 (iPad; CPU OS 12_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/12.1 Mobile/15E148 Safari/604.1"
                  , UserAgent.IPad
                  )
                , ( "Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36"
                  , UserAgent.AndroidPhone
                  )
                , ( "Mozilla/5.0 (Linux; Android 13; SM-X200) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36"
                  , UserAgent.AndroidTablet
                  )
                , ( "Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:124.0) Gecko/20100101 Firefox/124.0"
                  , UserAgent.Windows
                  )
                , ( "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Safari/605.1.15"
                  , UserAgent.MacOS
                  )
                , ( "Mozilla/5.0 (X11; CrOS x86_64 14541.0.0) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36"
                  , UserAgent.ChromeOS
                  )
                , ( "Mozilla/5.0 (X11; Linux x86_64; rv:124.0) Gecko/20100101 Firefox/124.0"
                  , UserAgent.Linux
                  )
                , ( "Mozilla/5.0 (Unknown; Mobile) SomeBrowser/1.0"
                  , UserAgent.Mobile
                  )
                , ( "Mozilla/5.0 (Unknown; Tablet) SomeBrowser/1.0"
                  , UserAgent.Tablet
                  )
                , ( "SomeBrowser/1.0"
                  , UserAgent.Desktop
                  )
                ]
            )
        ]


usableCustomEmoji : Id CustomEmojiId
usableCustomEmoji =
    Id.fromInt 1


unusableCustomEmoji : Id CustomEmojiId
unusableCustomEmoji =
    Id.fromInt 2


{-| A message that gives away the sender's own private key is caught on the way out.

The account used here is built from a fixed private key, so the public key it is checked
against is the one that really pairs with it rather than one written down by hand.

-}
redactPrivateKeysTests : Test
redactPrivateKeysTests =
    let
        privateKey : X25519.PrivateKey
        privateKey =
            case X25519.privateKeyFromListInt (List.repeat 8 305419896) of
                Just key ->
                    key

                Nothing ->
                    Debug.todo "Eight words is enough for a private key"

        privateKeyText : String
        privateKeyText =
            X25519.privateKeyToString privateKey

        account : { publicKey : Maybe X25519.PublicKey }
        account =
            { publicKey = Just (X25519.toPublicKey privateKey) }

        redact : { publicKey : Maybe X25519.PublicKey } -> String -> String
        redact user text =
            case String.Nonempty.fromString text of
                Just nonempty ->
                    User.redactPrivateKeys user nonempty |> String.Nonempty.toString

                Nothing ->
                    "the test wrote an empty message"

        warning : String
        warning =
            "*don't reveal your private key!*"
    in
    Test.describe "Redacting a private key from a message"
        [ Test.test "the key on its own is replaced"
            (\_ -> redact account privateKeyText |> Expect.equal warning)
        , Test.test "the rest of the message is left alone"
            (\_ ->
                redact account ("here it is " ++ privateKeyText ++ " don't tell anyone")
                    |> Expect.equal ("here it is " ++ warning ++ " don't tell anyone")
            )
        , Test.test "line breaks and runs of spaces survive"
            (\_ ->
                redact account ("one\n\ntwo   " ++ privateKeyText ++ "\nthree")
                    |> Expect.equal ("one\n\ntwo   " ++ warning ++ "\nthree")
            )
        , Test.test "every mention of it goes"
            (\_ ->
                redact account (privateKeyText ++ " and again " ++ privateKeyText)
                    |> Expect.equal (warning ++ " and again " ++ warning)
            )
        , Test.test "somebody else's private key is not this account's to worry about"
            (\_ ->
                let
                    otherKey : String
                    otherKey =
                        X25519.privateKeyFromListInt (List.repeat 8 987654321)
                            |> Maybe.map X25519.privateKeyToString
                            |> Maybe.withDefault "no key"
                in
                redact account otherKey |> Expect.equal otherKey
            )
        , Test.test "the public key is fine to share"
            (\_ ->
                let
                    publicKeyText : String
                    publicKeyText =
                        X25519.toPublicKey privateKey |> X25519.publicKeyToString
                in
                redact account publicKeyText |> Expect.equal publicKeyText
            )
        , Test.test "an ordinary message ending in = is left alone"
            (\_ -> redact account "the answer is x =" |> Expect.equal "the answer is x =")
        , Test.test "an account with no key pair has nothing to redact"
            (\_ ->
                redact { publicKey = Nothing } privateKeyText |> Expect.equal privateKeyText
            )
        ]
