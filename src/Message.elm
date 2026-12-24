module Message exposing
    ( CallRecording
    , CallRecordingFile
    , CallRecordingZip
    , CallStartedData
    , ChangeAttachments(..)
    , EncryptedUserTextMessageData
    , EncryptedUserTextMessageDataNoReply
    , GameStartedData
    , GameType(..)
    , Message(..)
    , MessageContent
    , MessageNoReply(..)
    , RepliedTo(..)
    , RepliedToGame(..)
    , ThreadRouteWithRepliedTo(..)
    , UserTextMessageData
    , UserTextMessageDataNoReply
    , UserTextMessageDrawings
    , addEmbed
    , addReactionEmoji
    , contentAndEmbedsCodec
    , createdAt
    , drawing
    , editAndEncryptUserTextMessage
    , editEncryptedUserTextMessage
    , editUserTextMessage
    , encryptedUserTextMessageFrontend
    , handleDrawingChange
    , isDeleted
    , loadEmbeds
    , maxReactionEmojis
    , maybeToReply
    , mentionsChannel
    , noDrawings
    , reactionEmojis
    , removeReactionEmoji
    , repliedToGameCodec
    , repliedToMatch
    , repliedToMessage
    , replyToMaybe
    , storedFileHashes
    , threadRouteRepliedToMatches
    , threadRouteWithoutRepliedTo
    , toDecrypted
    , toEncrypted
    , toThreadRouteWithMaybeMessage
    , userJoined
    , userTextMessageBackend
    , userTextMessageFrontend
    , userTextMessageNoEmbeds
    )

import Array exposing (Array)
import Drawing exposing (Drawing)
import Effect.Command as Command exposing (BackendOnly, Command)
import Effect.Http as Http
import Embed exposing (Embed(..), EmbedData, EmbedImageFormat(..))
import Emoji exposing (EmojiOrCustomEmoji)
import Encryption exposing (EncryptedData)
import FileStatus exposing (Attachment, FileHash, FileId)
import Id exposing (ChannelId, ChannelMessageId, Id, QuestionId, StickerId, ThreadMessageId, ThreadRoute(..), ThreadRouteWithMaybeMessage(..), UserId)
import List.Nonempty exposing (Nonempty)
import NonemptySet exposing (NonemptySet)
import Quantity exposing (Quantity)
import RichText exposing (RichText)
import SecretId exposing (SecretId, ServerSecret)
import SeqDict exposing (SeqDict)
import SeqDictHelper
import SeqSet exposing (SeqSet)
import Serialize
import Sticker exposing (StickerData)
import Time
import Url exposing (Url)


type Message messageId userId channelId
    = UserTextMessage (UserTextMessageData messageId userId channelId)
    | EncryptedUserTextMessage (EncryptedUserTextMessageData messageId userId)
    | UserJoinedMessage Time.Posix userId (SeqDict EmojiOrCustomEmoji (NonemptySet userId)) (Drawing userId)
    | DeletedMessage Time.Posix
    | CallStarted (CallStartedData userId)
    | GameStarted (GameStartedData userId)


type alias CallStartedData userId =
    { startedAt : Time.Posix
    , endedAt : Maybe Time.Posix
    , startedBy : userId
    , joinedBy : SeqSet userId
    , reactions : SeqDict EmojiOrCustomEmoji (NonemptySet userId)
    , timestampDrawings : Drawing userId
    , cardDrawings : Drawing userId
    , recordings : Maybe (CallRecording userId)
    }


{-| Kept on the call's message so there's a record of who agreed to be recorded after the
call is over. Everyone who joined while it was recording agreed by joining.
-}
type alias CallRecording userId =
    { startedAt : Time.Posix
    , participants : NonemptySet userId
    , files : List (CallRecordingFile userId)
    , finishedUploading : SeqSet userId
    , zip : Maybe CallRecordingZip
    }


{-| Every file that had finished uploading when it was made, stored with the other uploaded
files. It's made again each time someone finishes uploading their part of the recording.
-}
type alias CallRecordingZip =
    { fileHash : FileHash
    , size : Int
    , fileCount : Int
    }


{-| A file someone recorded on their own device. `uploaded` reaches `size` once all of it
is on the server.
-}
type alias CallRecordingFile userId =
    { recordedBy : userId
    , name : String
    , startedAt : Time.Posix
    , endedAt : Time.Posix
    , size : Int
    , uploaded : Int
    }


type alias GameStartedData userId =
    { startedAt : Time.Posix
    , startedBy : userId
    , reactions : SeqDict EmojiOrCustomEmoji (NonemptySet userId)
    , gameType : GameType
    , timestampDrawings : Drawing userId
    , cardDrawings : Drawing userId
    }


type GameType
    = GameType_Go
    | GameType_WordSpellingGame
    | GameType_SheepGame


maxEmbeds : number
maxEmbeds =
    10


userTextMessageNoEmbeds :
    Time.Posix
    -> userId
    -> Nonempty (RichText userId channelId)
    -> SeqDict EmojiOrCustomEmoji (NonemptySet userId)
    -> RepliedTo messageId
    -> SeqDict (Id FileId) Attachment
    -> UserTextMessageData messageId userId channelId
userTextMessageNoEmbeds createdAt2 createdBy content reactions repliedTo2 attachedFiles =
    { createdAt = createdAt2
    , createdBy = createdBy
    , content = { content = content, attachedFiles = attachedFiles, embeds = Array.empty }
    , reactions = reactions
    , editedAt = Nothing
    , repliedTo = repliedTo2
    , drawings = Nothing
    }


noDrawings : UserTextMessageDrawings userId
noDrawings =
    { timestampDrawings = Drawing.emptyDrawing
    , userIconDrawings = Drawing.emptyDrawing
    , imageAttachmentDrawings = SeqDict.empty
    , embedDrawings = SeqDict.empty
    }


userTextMessageBackend :
    SecretId ServerSecret
    -> Time.Posix
    -> userId
    -> Nonempty (RichText userId channelId)
    -> RepliedTo messageId
    -> SeqDict (Id FileId) Attachment
    -> SeqDict (Id StickerId) StickerData
    ->
        ( UserTextMessageData messageId userId channelId
        , Command BackendOnly toMsg ( Url, Result Http.Error EmbedData )
        , SeqDict (Id StickerId) StickerData
        )
userTextMessageBackend secretKey createdAt2 createdBy content repliedTo2 attachedFiles allStickers =
    let
        hyperlinks : List Url
        hyperlinks =
            RichText.hyperlinks content |> List.take maxEmbeds
    in
    ( { createdAt = createdAt2
      , createdBy = createdBy
      , content =
            { content = content
            , attachedFiles = attachedFiles
            , embeds = Array.initialize (List.length hyperlinks) (\_ -> EmbedLoading)
            }
      , reactions = SeqDict.empty
      , editedAt = Nothing
      , repliedTo = repliedTo2
      , drawings = Nothing
      }
    , SeqSet.fromList hyperlinks |> SeqSet.toList |> List.map (Embed.request secretKey) |> Command.batch
    , List.foldl
        (\stickerId dict ->
            SeqDict.update
                stickerId
                (\maybe ->
                    case maybe of
                        Just _ ->
                            maybe

                        Nothing ->
                            SeqDict.get stickerId allStickers
                )
                dict
        )
        SeqDict.empty
        (RichText.stickers content)
    )


{-| An encrypted message, as both people in the conversation hold it. There are no embeds
because working them out means reading the message, which nothing outside the two of them
can do.
-}
encryptedUserTextMessageFrontend :
    Time.Posix
    -> Id UserId
    -> SeqSet FileHash
    -> EncryptedData (MessageContent (Id UserId) (Id ChannelId))
    -> RepliedTo messageId
    -> Message messageId (Id UserId) channelId
encryptedUserTextMessageFrontend createdAt2 createdBy fileHashes contentAndEmbeds repliedTo2 =
    EncryptedUserTextMessage
        { content = contentAndEmbeds
        , fileHashes = fileHashes
        , createdAt = createdAt2
        , createdBy = createdBy
        , reactions = SeqDict.empty
        , editedAt = Nothing
        , repliedTo = repliedTo2
        , drawings = Nothing
        }


userTextMessageFrontend :
    Time.Posix
    -> userId
    -> Nonempty (RichText userId channelId)
    -> RepliedTo messageId
    -> SeqDict (Id FileId) Attachment
    -> Message messageId userId channelId
userTextMessageFrontend createdAt2 createdBy content repliedTo2 attachedFiles =
    let
        hyperlinks : List Url
        hyperlinks =
            RichText.hyperlinks content |> List.take maxEmbeds
    in
    { createdAt = createdAt2
    , createdBy = createdBy
    , content =
        { content = content
        , attachedFiles = attachedFiles
        , embeds = Array.initialize (List.length hyperlinks) (\_ -> EmbedLoading)
        }
    , reactions = SeqDict.empty
    , editedAt = Nothing
    , repliedTo = repliedTo2
    , drawings = Nothing
    }
        |> UserTextMessage


type ChangeAttachments
    = ChangeAttachments (SeqDict (Id FileId) Attachment)
    | DoNotChangeAttachments


{-| An encrypted message is edited by putting the new ciphertext in place of the old. There
is nothing to read out of what was there before, so unlike `editUserTextMessage` no embeds
carry over: the browser works those out again from the text it just encrypted.
-}
editEncryptedUserTextMessage :
    Time.Posix
    -> SeqSet FileHash
    -> EncryptedData (MessageContent userId (Id ChannelId))
    -> EncryptedUserTextMessageData messageId userId
    -> EncryptedUserTextMessageData messageId userId
editEncryptedUserTextMessage time fileHashes newContent data =
    { data | editedAt = Just time, content = newContent, fileHashes = fileHashes }


{-| An edit made from a session that has the private key, to a message that is sitting in
the conversation as plain text. That happens when the message was written from a session
without the key, which can only write in plain text, so the edit is also what turns the
message into an encrypted one.
-}
editAndEncryptUserTextMessage :
    Time.Posix
    -> SeqSet FileHash
    -> EncryptedData (MessageContent userId (Id ChannelId))
    -> UserTextMessageData messageId userId channelId
    -> EncryptedUserTextMessageData messageId userId
editAndEncryptUserTextMessage time fileHashes newContent data =
    { createdAt = data.createdAt
    , createdBy = data.createdBy
    , content = newContent
    , fileHashes = fileHashes
    , reactions = data.reactions
    , editedAt = Just time
    , repliedTo = data.repliedTo
    , drawings = data.drawings
    }


editUserTextMessage :
    Time.Posix
    -> Nonempty (RichText userId channelId)
    -> ChangeAttachments
    -> UserTextMessageData messageId userId channelId
    -> UserTextMessageData messageId userId channelId
editUserTextMessage time newContent attachedFiles data =
    let
        oldUrls : SeqDict Url EmbedData
        oldUrls =
            List.indexedMap
                (\index link ->
                    case Array.get index data.content.embeds of
                        Just (EmbedLoaded embed) ->
                            ( link, embed )

                        Just EmbedLoading ->
                            ( link, Embed.empty )

                        Nothing ->
                            ( link, Embed.empty )
                )
                (RichText.hyperlinks data.content.content)
                |> SeqDict.fromList
    in
    { data
        | editedAt = Just time
        , content =
            { content = newContent
            , attachedFiles =
                case attachedFiles of
                    ChangeAttachments attachedFiles2 ->
                        attachedFiles2

                    DoNotChangeAttachments ->
                        data.content.attachedFiles
            , embeds =
                RichText.hyperlinks newContent
                    |> List.map
                        (\url ->
                            SeqDict.get url oldUrls
                                |> Maybe.withDefault Embed.empty
                                |> EmbedLoaded
                        )
                    |> Array.fromList
            }
    }


{-| For a message made without embeds, like one from Slack. Each link's embed is loading until its
request comes back.
-}
loadEmbeds :
    SecretId ServerSecret
    -> UserTextMessageData messageId userId channelId
    -> ( UserTextMessageData messageId userId channelId, Command BackendOnly toMsg ( Url, Result Http.Error EmbedData ) )
loadEmbeds secretKey data =
    let
        content : MessageContent userId channelId
        content =
            data.content

        hyperlinks : List Url
        hyperlinks =
            RichText.hyperlinks content.content |> List.take maxEmbeds
    in
    ( { data | content = { content | embeds = Array.initialize (List.length hyperlinks) (\_ -> EmbedLoading) } }
    , SeqSet.fromList hyperlinks |> SeqSet.toList |> List.map (Embed.request secretKey) |> Command.batch
    )


addEmbed : ( Url, Result e EmbedData ) -> Message messageId userId channelId -> Message messageId userId channelId
addEmbed ( url, result ) message =
    case message of
        UserTextMessage message2 ->
            let
                contentAndEmbeds : MessageContent userId channelId
                contentAndEmbeds =
                    message2.content
            in
            UserTextMessage
                { message2
                    | content =
                        { contentAndEmbeds
                            | embeds =
                                RichText.hyperlinks contentAndEmbeds.content
                                    |> List.indexedMap Tuple.pair
                                    |> List.foldl
                                        (\( index, hyperlink ) array ->
                                            if hyperlink == url then
                                                Array.set
                                                    index
                                                    (case result of
                                                        Ok embed ->
                                                            EmbedLoaded embed

                                                        Err _ ->
                                                            EmbedLoaded Embed.empty
                                                    )
                                                    array

                                            else
                                                array
                                        )
                                        contentAndEmbeds.embeds
                        }
                }

        EncryptedUserTextMessage _ ->
            message

        UserJoinedMessage _ _ _ _ ->
            message

        DeletedMessage _ ->
            message

        CallStarted _ ->
            message

        GameStarted _ ->
            message


type alias UserTextMessageData messageId userId channelId =
    { createdAt : Time.Posix
    , createdBy : userId
    , content : MessageContent userId channelId
    , reactions : SeqDict EmojiOrCustomEmoji (NonemptySet userId)
    , editedAt : Maybe Time.Posix
    , repliedTo : RepliedTo messageId
    , drawings :
        {- This introduces redundancy since Nothing and Just with no drawings inside mean the same thing.
           Hopefully it also reduces how much memory this record uses for typical messages.
        -}
        Maybe (UserTextMessageDrawings userId)
    }


type RepliedTo messageId
    = NoReply
    | RepliedToMessage (Id messageId)
    | RepliedToGame (Id ChannelMessageId) RepliedToGame


{-| Something inside a game that a message can reply to. `Message` can't see the games
themselves, so it names their targets itself: a move in a word spelling game by the number the
Moves log shows next to it, and in a sheep game one player's answer to a question or the host's
notes on it.
-}
type RepliedToGame
    = RepliedTo_WordSpellingGameMove Int
    | RepliedTo_SheepGameAnswer (Id UserId) (Id QuestionId)
    | RepliedTo_SheepGameNotes (Id QuestionId)


type ThreadRouteWithRepliedTo
    = NoThreadWithRepliedTo (RepliedTo ChannelMessageId)
    | ViewThreadWithRepliedTo (Id ChannelMessageId) (Maybe (Id ThreadMessageId))


repliedToGameCodec : Serialize.Codec e RepliedToGame
repliedToGameCodec =
    Serialize.customType
        (\a b c value ->
            case value of
                RepliedTo_WordSpellingGameMove argA ->
                    a argA

                RepliedTo_SheepGameAnswer argA argB ->
                    b argA argB

                RepliedTo_SheepGameNotes argA ->
                    c argA
        )
        |> Serialize.variant1 RepliedTo_WordSpellingGameMove Serialize.unsignedInt16
        |> Serialize.variant2 RepliedTo_SheepGameAnswer Id.codec Id.codec
        |> Serialize.variant1 RepliedTo_SheepGameNotes Id.codec
        |> Serialize.finishCustomType


{-| Which thread a message is going into, with the reply dropped.
-}
threadRouteWithoutRepliedTo : ThreadRouteWithRepliedTo -> ThreadRoute
threadRouteWithoutRepliedTo threadRoute =
    case threadRoute of
        NoThreadWithRepliedTo _ ->
            NoThread

        ViewThreadWithRepliedTo threadId _ ->
            ViewThread threadId


{-| For the code that only cares about a reply to another message, such as working out who to
notify. A reply to a move in a game has no message behind it, so it comes out as no reply at all.
-}
toThreadRouteWithMaybeMessage : ThreadRouteWithRepliedTo -> ThreadRouteWithMaybeMessage
toThreadRouteWithMaybeMessage threadRoute =
    case threadRoute of
        NoThreadWithRepliedTo repliedTo2 ->
            NoThreadWithMaybeMessage (replyToMaybe repliedTo2)

        ViewThreadWithRepliedTo threadId maybeRepliedTo ->
            ViewThreadWithMaybeMessage threadId maybeRepliedTo


maybeToReply : Maybe (Id messageId) -> RepliedTo messageId
maybeToReply maybeRepliedTo =
    case maybeRepliedTo of
        Nothing ->
            NoReply

        Just messageId ->
            RepliedToMessage messageId


{-| The match a message replies to something inside of.
-}
repliedToMatch : Message messageId userId channelId -> Maybe (Id ChannelMessageId)
repliedToMatch message =
    case message of
        UserTextMessage data ->
            repliedToMatchHelper data.repliedTo

        EncryptedUserTextMessage data ->
            repliedToMatchHelper data.repliedTo

        UserJoinedMessage _ _ _ _ ->
            Nothing

        DeletedMessage _ ->
            Nothing

        CallStarted _ ->
            Nothing

        GameStarted _ ->
            Nothing


repliedToMessage : Message messageId userId channelId -> Maybe (Id messageId)
repliedToMessage message =
    case message of
        UserTextMessage data ->
            repliedToMessageHelper data.repliedTo

        EncryptedUserTextMessage data ->
            repliedToMessageHelper data.repliedTo

        UserJoinedMessage _ _ _ _ ->
            Nothing

        DeletedMessage _ ->
            Nothing

        CallStarted _ ->
            Nothing

        GameStarted _ ->
            Nothing


repliedToMessageHelper : RepliedTo messageId -> Maybe (Id messageId)
repliedToMessageHelper repliedTo =
    case repliedTo of
        RepliedToMessage messageId ->
            Just messageId

        RepliedToGame _ _ ->
            Nothing

        NoReply ->
            Nothing


repliedToMatchHelper : RepliedTo messageId -> Maybe (Id ChannelMessageId)
repliedToMatchHelper repliedTo =
    case repliedTo of
        RepliedToGame matchId _ ->
            Just matchId

        RepliedToMessage _ ->
            Nothing

        NoReply ->
            Nothing


threadRouteRepliedToMatches : ThreadRouteWithRepliedTo -> List (Id ChannelMessageId)
threadRouteRepliedToMatches threadRoute =
    case threadRoute of
        NoThreadWithRepliedTo (RepliedToGame matchId _) ->
            [ matchId ]

        NoThreadWithRepliedTo (RepliedToMessage _) ->
            []

        NoThreadWithRepliedTo NoReply ->
            []

        ViewThreadWithRepliedTo _ _ ->
            []


replyToMaybe : RepliedTo messageId -> Maybe (Id messageId)
replyToMaybe repliedTo2 =
    case repliedTo2 of
        RepliedToMessage messageId2 ->
            Just messageId2

        NoReply ->
            Nothing

        RepliedToGame _ _ ->
            Nothing


toDecrypted : MessageContent userId (Id ChannelId) -> Message messageId userId (Id ChannelId) -> Message messageId userId (Id ChannelId)
toDecrypted content message =
    case message of
        EncryptedUserTextMessage data ->
            UserTextMessage
                { content = content
                , createdAt = data.createdAt
                , createdBy = data.createdBy
                , reactions = data.reactions
                , editedAt = data.editedAt
                , repliedTo = data.repliedTo
                , drawings = data.drawings
                }

        UserTextMessage _ ->
            message

        UserJoinedMessage _ _ _ _ ->
            message

        DeletedMessage _ ->
            message

        CallStarted _ ->
            message

        GameStarted _ ->
            message


toEncrypted :
    SeqSet FileHash
    -> EncryptedData (MessageContent userId (Id ChannelId))
    -> Message messageId userId channelId
    -> Message messageId userId channelId
toEncrypted fileHashes encryptedData message =
    case message of
        UserTextMessage data ->
            EncryptedUserTextMessage
                { content = encryptedData
                , fileHashes = fileHashes
                , createdAt = data.createdAt
                , createdBy = data.createdBy
                , reactions = data.reactions
                , editedAt = data.editedAt
                , repliedTo = data.repliedTo
                , drawings = data.drawings
                }

        EncryptedUserTextMessage _ ->
            message

        UserJoinedMessage _ _ _ _ ->
            message

        DeletedMessage _ ->
            message

        CallStarted _ ->
            message

        GameStarted _ ->
            message


type alias MessageContent userId channelId =
    { content : Nonempty (RichText userId channelId), embeds : Array Embed, attachedFiles : SeqDict (Id FileId) Attachment }


type alias EncryptedUserTextMessageData messageId userId =
    { createdAt : Time.Posix
    , createdBy : userId
    , content : EncryptedData (MessageContent userId (Id ChannelId))
    , fileHashes : SeqSet FileHash
    , reactions : SeqDict EmojiOrCustomEmoji (NonemptySet userId)
    , editedAt : Maybe Time.Posix
    , repliedTo : RepliedTo messageId
    , drawings : Maybe (UserTextMessageDrawings userId)
    }


type alias UserTextMessageDrawings userId =
    { timestampDrawings : Drawing userId
    , userIconDrawings : Drawing userId
    , imageAttachmentDrawings : SeqDict (Id FileId) (Drawing userId)
    , -- Keyed by the index of the embed the drawing is attached to
      embedDrawings : SeqDict Int (Drawing userId)
    }


type MessageNoReply userId channelId
    = UserTextMessage_NoReply (UserTextMessageDataNoReply userId channelId)
    | EncryptedUserTextMessage_NoReply (EncryptedUserTextMessageDataNoReply userId)
    | UserJoinedMessage_NoReply Time.Posix userId (SeqDict EmojiOrCustomEmoji (NonemptySet userId))
    | DeletedMessage_NoReply Time.Posix
    | CallStarted_NoReply Time.Posix userId (SeqDict EmojiOrCustomEmoji (NonemptySet userId))
    | GoMatchStarted_NoReply Time.Posix (SeqDict EmojiOrCustomEmoji (NonemptySet userId))


type alias UserTextMessageDataNoReply userId channelId =
    { createdAt : Time.Posix
    , createdBy : userId
    , content : MessageContent userId channelId
    , reactions : SeqDict EmojiOrCustomEmoji (NonemptySet userId)
    , editedAt : Maybe Time.Posix
    }


type alias EncryptedUserTextMessageDataNoReply userId =
    { createdAt : Time.Posix
    , createdBy : userId
    , content : EncryptedData (MessageContent userId (Id ChannelId))
    , reactions : SeqDict EmojiOrCustomEmoji (NonemptySet userId)
    , editedAt : Maybe Time.Posix
    }


userJoined : Time.Posix -> userId -> Message messageId userId channelId
userJoined time userId =
    UserJoinedMessage time userId SeqDict.empty Drawing.emptyDrawing


handleDrawingChangeHelper :
    userId
    -> Drawing.LocalChange
    -> Drawing.MessageAnchor
    -> Maybe (UserTextMessageDrawings userId)
    -> Maybe (UserTextMessageDrawings userId)
handleDrawingChangeHelper changeBy change anchorType data =
    case anchorType of
        Drawing.UserIconAnchor ->
            let
                data2 =
                    Maybe.withDefault noDrawings data
            in
            Just { data2 | userIconDrawings = Drawing.handleLocalChange changeBy change data2.userIconDrawings }

        Drawing.TimestampAnchor ->
            let
                data2 =
                    Maybe.withDefault noDrawings data
            in
            Just { data2 | timestampDrawings = Drawing.handleLocalChange changeBy change data2.timestampDrawings }

        Drawing.ImageAttachmentAnchor fileId ->
            let
                data2 =
                    Maybe.withDefault noDrawings data
            in
            { data2
                | imageAttachmentDrawings =
                    SeqDict.update
                        fileId
                        (\maybe ->
                            Maybe.withDefault Drawing.emptyDrawing maybe
                                |> Drawing.handleLocalChange changeBy change
                                |> Just
                        )
                        data2.imageAttachmentDrawings
            }
                |> Just

        Drawing.EmbedImageAnchor embedIndex ->
            let
                data2 =
                    Maybe.withDefault noDrawings data
            in
            { data2
                | embedDrawings =
                    SeqDict.update
                        embedIndex
                        (\maybe ->
                            Maybe.withDefault Drawing.emptyDrawing maybe
                                |> Drawing.handleLocalChange changeBy change
                                |> Just
                        )
                        data2.embedDrawings
            }
                |> Just

        Drawing.CardAnchor ->
            data


handleDrawingChange : userId -> Drawing.MessageAnchor -> Drawing.LocalChange -> Message messageId userId channelId -> Message messageId userId channelId
handleDrawingChange changeBy anchorType change message =
    case message of
        UserTextMessage data ->
            { data | drawings = handleDrawingChangeHelper changeBy change anchorType data.drawings }
                |> UserTextMessage

        EncryptedUserTextMessage data ->
            { data | drawings = handleDrawingChangeHelper changeBy change anchorType data.drawings }
                |> EncryptedUserTextMessage

        UserJoinedMessage time userId reactions drawings ->
            UserJoinedMessage time userId reactions drawings

        DeletedMessage _ ->
            message

        CallStarted callStarted ->
            case anchorType of
                Drawing.TimestampAnchor ->
                    CallStarted
                        { callStarted
                            | timestampDrawings =
                                Drawing.handleLocalChange changeBy change callStarted.timestampDrawings
                        }

                Drawing.UserIconAnchor ->
                    message

                Drawing.ImageAttachmentAnchor _ ->
                    message

                Drawing.EmbedImageAnchor _ ->
                    message

                Drawing.CardAnchor ->
                    CallStarted
                        { callStarted
                            | cardDrawings =
                                Drawing.handleLocalChange changeBy change callStarted.cardDrawings
                        }

        GameStarted gameStarted ->
            case anchorType of
                Drawing.TimestampAnchor ->
                    GameStarted
                        { gameStarted
                            | timestampDrawings =
                                Drawing.handleLocalChange changeBy change gameStarted.timestampDrawings
                        }

                Drawing.UserIconAnchor ->
                    message

                Drawing.ImageAttachmentAnchor _ ->
                    message

                Drawing.EmbedImageAnchor _ ->
                    message

                Drawing.CardAnchor ->
                    GameStarted
                        { gameStarted
                            | cardDrawings =
                                Drawing.handleLocalChange changeBy change gameStarted.cardDrawings
                        }


userTextMessageDrawing : Drawing.MessageAnchor -> Maybe (UserTextMessageDrawings userId) -> Drawing userId
userTextMessageDrawing anchor data =
    let
        data2 =
            Maybe.withDefault noDrawings data
    in
    case anchor of
        Drawing.UserIconAnchor ->
            data2.userIconDrawings

        Drawing.TimestampAnchor ->
            data2.timestampDrawings

        Drawing.ImageAttachmentAnchor fileId ->
            SeqDict.get fileId data2.imageAttachmentDrawings |> Maybe.withDefault Drawing.emptyDrawing

        Drawing.EmbedImageAnchor embedIndex ->
            SeqDict.get embedIndex data2.embedDrawings |> Maybe.withDefault Drawing.emptyDrawing

        Drawing.CardAnchor ->
            Drawing.emptyDrawing


drawing : Drawing.MessageAnchor -> Message messageId userId channelId -> Drawing userId
drawing anchor message =
    case message of
        UserTextMessage data ->
            userTextMessageDrawing anchor data.drawings

        EncryptedUserTextMessage data ->
            userTextMessageDrawing anchor data.drawings

        UserJoinedMessage _ _ _ drawings ->
            drawings

        DeletedMessage _ ->
            Drawing.emptyDrawing

        CallStarted callStarted ->
            case anchor of
                Drawing.UserIconAnchor ->
                    Drawing.emptyDrawing

                Drawing.TimestampAnchor ->
                    callStarted.timestampDrawings

                Drawing.ImageAttachmentAnchor _ ->
                    Drawing.emptyDrawing

                Drawing.EmbedImageAnchor _ ->
                    Drawing.emptyDrawing

                Drawing.CardAnchor ->
                    callStarted.cardDrawings

        GameStarted gameStarted ->
            case anchor of
                Drawing.UserIconAnchor ->
                    Drawing.emptyDrawing

                Drawing.TimestampAnchor ->
                    gameStarted.timestampDrawings

                Drawing.ImageAttachmentAnchor _ ->
                    Drawing.emptyDrawing

                Drawing.EmbedImageAnchor _ ->
                    Drawing.emptyDrawing

                Drawing.CardAnchor ->
                    gameStarted.cardDrawings


createdAt : Message messageId userId channelId -> Time.Posix
createdAt message =
    case message of
        UserTextMessage data ->
            data.createdAt

        EncryptedUserTextMessage data ->
            data.createdAt

        UserJoinedMessage time _ _ _ ->
            time

        DeletedMessage time ->
            time

        CallStarted callStarted ->
            callStarted.startedAt

        GameStarted gameStarted ->
            gameStarted.startedAt


isDeleted : Message messageId userId channelId -> Bool
isDeleted message =
    case message of
        UserTextMessage _ ->
            False

        EncryptedUserTextMessage _ ->
            False

        UserJoinedMessage _ _ _ _ ->
            False

        DeletedMessage _ ->
            True

        CallStarted _ ->
            False

        GameStarted _ ->
            False


{-| Encrypted messages are only ever in DMs, which have no channels to mention.
-}
mentionsChannel : Message messageId userId channelId -> Bool
mentionsChannel message =
    case message of
        UserTextMessage data ->
            RichText.mentionsChannel data.content.content

        EncryptedUserTextMessage _ ->
            False

        UserJoinedMessage _ _ _ _ ->
            False

        DeletedMessage _ ->
            False

        CallStarted _ ->
            False

        GameStarted _ ->
            False


addReactionEmoji : userId -> EmojiOrCustomEmoji -> Message messageId userId channelId -> Message messageId userId channelId
addReactionEmoji userId emoji message =
    case message of
        UserTextMessage message2 ->
            UserTextMessage { message2 | reactions = addReactionEmojiHelper userId emoji message2.reactions }

        EncryptedUserTextMessage message2 ->
            EncryptedUserTextMessage { message2 | reactions = addReactionEmojiHelper userId emoji message2.reactions }

        UserJoinedMessage time userJoinedId reactions drawings ->
            UserJoinedMessage time userJoinedId (addReactionEmojiHelper userId emoji reactions) drawings

        DeletedMessage _ ->
            message

        CallStarted callStarted ->
            CallStarted { callStarted | reactions = addReactionEmojiHelper userId emoji callStarted.reactions }

        GameStarted gameStarted ->
            GameStarted { gameStarted | reactions = addReactionEmojiHelper userId emoji gameStarted.reactions }


addReactionEmojiHelper : userId -> EmojiOrCustomEmoji -> SeqDict EmojiOrCustomEmoji (NonemptySet userId) -> SeqDict EmojiOrCustomEmoji (NonemptySet userId)
addReactionEmojiHelper userId emoji reactions =
    if SeqDict.size reactions > maxReactionEmojis then
        reactions

    else
        SeqDictHelper.addToSet emoji userId reactions


maxReactionEmojis : number
maxReactionEmojis =
    100


removeReactionEmoji : userId -> EmojiOrCustomEmoji -> Message messageId userId channelId -> Message messageId userId channelId
removeReactionEmoji userId emoji message =
    case message of
        UserTextMessage message2 ->
            UserTextMessage { message2 | reactions = removeReactionEmojiHelper userId emoji message2.reactions }

        EncryptedUserTextMessage message2 ->
            EncryptedUserTextMessage { message2 | reactions = removeReactionEmojiHelper userId emoji message2.reactions }

        UserJoinedMessage time userJoinedId reactions drawings ->
            UserJoinedMessage time userJoinedId (removeReactionEmojiHelper userId emoji reactions) drawings

        DeletedMessage _ ->
            message

        CallStarted callStarted ->
            CallStarted { callStarted | reactions = removeReactionEmojiHelper userId emoji callStarted.reactions }

        GameStarted gameStarted ->
            GameStarted { gameStarted | reactions = removeReactionEmojiHelper userId emoji gameStarted.reactions }


removeReactionEmojiHelper :
    userId
    -> EmojiOrCustomEmoji
    -> SeqDict EmojiOrCustomEmoji (NonemptySet userId)
    -> SeqDict EmojiOrCustomEmoji (NonemptySet userId)
removeReactionEmojiHelper userId emoji reactions =
    SeqDict.update
        emoji
        (\maybeSet ->
            case maybeSet of
                Just nonempty ->
                    NonemptySet.toSeqSet nonempty
                        |> SeqSet.remove userId
                        |> NonemptySet.fromSeqSet

                Nothing ->
                    Nothing
        )
        reactions


reactionEmojis : Message messageId userId channelId -> SeqDict EmojiOrCustomEmoji (NonemptySet userId)
reactionEmojis message =
    case message of
        UserTextMessage data ->
            data.reactions

        EncryptedUserTextMessage data ->
            data.reactions

        UserJoinedMessage _ _ reactions _ ->
            reactions

        DeletedMessage _ ->
            SeqDict.empty

        CallStarted callStarted ->
            callStarted.reactions

        GameStarted gameStarted ->
            gameStarted.reactions


contentAndEmbedsCodec : Serialize.Codec String (MessageContent (Id UserId) (Id ChannelId))
contentAndEmbedsCodec =
    Serialize.record MessageContent
        |> Serialize.field .content (nonemptyCodec (RichText.codec Id.codec Id.codec))
        |> Serialize.field .embeds (Serialize.array embedCodec)
        |> Serialize.field .attachedFiles (seqDictCodec Id.codec FileStatus.attachmentSerializeCodec)
        |> Serialize.finishRecord


seqDictCodec : Serialize.Codec e k -> Serialize.Codec e a -> Serialize.Codec e (SeqDict k a)
seqDictCodec keyCodec valueCodec =
    Serialize.map
        SeqDict.fromList
        SeqDict.toList
        (Serialize.list (Serialize.tuple keyCodec valueCodec))


nonemptyCodec : Serialize.Codec e a -> Serialize.Codec e (Nonempty a)
nonemptyCodec a =
    Serialize.customType
        (\nonemptyEncoder value ->
            case value of
                List.Nonempty.Nonempty argA argB ->
                    nonemptyEncoder argA argB
        )
        |> Serialize.variant2 List.Nonempty.Nonempty a (Serialize.list a)
        |> Serialize.finishCustomType


embedCodec : Serialize.Codec e Embed
embedCodec =
    Serialize.customType
        (\embedLoadingEncoder embedLoadedEncoder value ->
            case value of
                Embed.EmbedLoading ->
                    embedLoadingEncoder

                Embed.EmbedLoaded argA ->
                    embedLoadedEncoder argA
        )
        |> Serialize.variant0 Embed.EmbedLoading
        |> Serialize.variant1 Embed.EmbedLoaded embedDataCodec
        |> Serialize.finishCustomType


embedDataCodec : Serialize.Codec e EmbedData
embedDataCodec =
    Serialize.record EmbedData
        |> Serialize.field .title (Serialize.maybe Serialize.string)
        |> Serialize.field .image (Serialize.maybe embedImageDataCodec)
        |> Serialize.field .description (Serialize.maybe Serialize.string)
        |> Serialize.field .createdAt (Serialize.maybe posixCodec)
        |> Serialize.finishRecord


embedImageDataCodec : Serialize.Codec e Embed.EmbedImageData
embedImageDataCodec =
    Serialize.record Embed.EmbedImageData
        |> Serialize.field .url Serialize.string
        |> Serialize.field .imageSize (Serialize.tuple quantityCodec quantityCodec)
        |> Serialize.field .format (Serialize.maybe embedImageFormatCodec)
        |> Serialize.finishRecord


quantityCodec : Serialize.Codec e (Quantity Int units)
quantityCodec =
    Serialize.map Quantity.unsafe Quantity.unwrap Serialize.unsignedInt32


embedImageFormatCodec : Serialize.Codec e EmbedImageFormat
embedImageFormatCodec =
    Serialize.enum Png [ Jpeg, Gif, WebP, Pnm, Tiff, Tga, Dds, Bmp, Ico, Hdr, OpenExr, Farbfeld, Avif, Qoi ]


posixCodec : Serialize.Codec e Time.Posix
posixCodec =
    Serialize.map Time.millisToPosix Time.posixToMillis Serialize.int


{-| The files a message holds on to, so that they aren't deleted as unused.
-}
storedFileHashes : Message messageId userId channelId -> List FileHash
storedFileHashes message =
    case message of
        UserTextMessage data ->
            FileStatus.storedFiles data.content.attachedFiles |> SeqDict.values |> List.map .fileHash

        EncryptedUserTextMessage data ->
            SeqSet.toList data.fileHashes

        UserJoinedMessage _ _ _ _ ->
            []

        DeletedMessage _ ->
            []

        CallStarted callStarted ->
            case callStarted.recordings of
                Just recording ->
                    case recording.zip of
                        Just zip ->
                            [ zip.fileHash ]

                        Nothing ->
                            []

                Nothing ->
                    []

        GameStarted _ ->
            []
