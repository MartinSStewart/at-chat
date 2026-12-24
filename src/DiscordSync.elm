module DiscordSync exposing
    ( addDiscordChannel
    , addDiscordUserData
    , addUploadResponsesToDiscordAttachments
    , attachmentsIncludingForwarded
    , attachmentsToFileData
    , channelParentId
    , channelPosition
    , closeEventCodeToInt
    , discordUserWebsocketMsg
    , gatewayReconnectTickInterval
    , getForumChannelReload
    , getManyMessages
    , getThreadsForMessages
    , getUserAvatars
    , handleCatchUpMessages
    , handleCreateMessage
    , handleEditMessage
    , handleForumPostRenamed
    , handleGuildBan
    , http
    , messageLinks
    , messagesAndLinks
    , reloadChannelMaxMessages
    , sendMessage
    , threadName
    , updateCategory
    , uploadAttachmentsForMessages
    , websocketClose
    , websocketCreateHandle
    )

import Array exposing (Array)
import Array.Extra
import BackendExtra
import Broadcast
import Bytes exposing (Bytes)
import ChannelDescription
import ChannelName exposing (ChannelName)
import CustomEmoji exposing (CustomEmojiData, CustomEmojiUrl(..))
import Discord exposing (OptionalData(..))
import DiscordAttachmentId exposing (DiscordAttachmentId)
import DiscordMessageArray exposing (DiscordMessageArray)
import DiscordMessageLinks exposing (DiscordMessageLinks)
import DiscordUserData exposing (DiscordFullUserData, DiscordUserData(..))
import DmChannel
import Duration
import Effect.Command as Command exposing (BackendOnly, Command)
import Effect.Http as Http
import Effect.Lamdera as Lamdera exposing (SessionId)
import Effect.Process as Process
import Effect.Task as Task exposing (Task)
import Effect.Time as Time
import Effect.Websocket as Websocket
import Emoji exposing (EmojiOrCustomEmoji(..))
import FileName
import FileStatus exposing (Attachment(..), FileData, FileHash, FileId, FileMetadata, IsEncrypted(..))
import GuildName
import Id exposing (ChannelMessageId, CustomEmojiId, DiscordGuildOrDmId(..), Id, StickerId, ThreadMessageId, ThreadRoute(..), ThreadRouteWithMaybeMessage(..), ThreadRouteWithMessage(..), UserId)
import Json.Decode
import Json.Encode
import List.Extra
import List.Nonempty exposing (Nonempty(..))
import LocalState exposing (ChannelStatus(..), DiscordBackendChannel, DiscordBackendGuild, DiscordCategory, DiscordMessageAlreadyExists(..), DiscordRole, DiscordThreadReload, WebsocketClosedEvent(..))
import Log
import MembersAndOwner exposing (IsMember(..), MembersAndOwner)
import Message exposing (ChangeAttachments(..), Message(..), RepliedTo(..))
import NonemptyDict exposing (NonemptyDict)
import OneToOne exposing (OneToOne)
import Pages.Admin
import PersonName
import Quantity
import RichText exposing (DiscordCustomEmojiIdAndName, RichText)
import SecretId exposing (SecretId, ServerSecret)
import SeqDict exposing (SeqDict)
import SeqSet exposing (SeqSet)
import Sticker exposing (StickerData, StickerUrl(..))
import String.Nonempty exposing (NonemptyString(..))
import Thread exposing (DiscordBackendThread)
import Types exposing (BackendModel, BackendMsg(..), DiscordAttachmentData, LocalChange(..), LocalMsg(..), MessageFromGuildOrDm(..), ServerChange(..), ToFrontend(..))
import UInt64
import User
import UserSession exposing (DiscordFrontendUser, UserSession)


addOrRemoveDiscordReaction :
    Bool
    ->
        { a
            | userId : Discord.Id Discord.UserId
            , channelId : Discord.Id Discord.ChannelId
            , messageId : Discord.Id Discord.MessageId
            , guildId : OptionalData (Discord.Id Discord.GuildId)
            , emoji : Discord.EmojiData
        }
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
addOrRemoveDiscordReaction isAdding reaction model =
    let
        customEmojiData :
            { tasks : List (Task BackendOnly x ( Id CustomEmojiId, Result Http.Error FileStatus.UploadResponse ))
            , customEmojis : SeqDict (Id CustomEmojiId) CustomEmojiData
            , discordCustomEmojis : OneToOne DiscordCustomEmojiIdAndName (Id CustomEmojiId)
            }
        customEmojiData =
            handleCustomEmojis
                model.serverSecret
                (emojiDataToEmojiIdAndName [ reaction.emoji ])
                { tasks = [], customEmojis = model.customEmojis, discordCustomEmojis = model.discordCustomEmojis }

        emoji : EmojiOrCustomEmoji
        emoji =
            emojiFromDiscord customEmojiData.discordCustomEmojis reaction.emoji

        loadCustomEmojiCmd : MessageFromGuildOrDm -> Command BackendOnly ToFrontend BackendMsg
        loadCustomEmojiCmd guildOrDmId =
            case customEmojiData.tasks of
                [] ->
                    Command.none

                tasks ->
                    Task.sequence tasks
                        |> Task.andThen
                            (\customEmojis2 ->
                                Task.map (GotDiscordMessageCustomEmojis guildOrDmId customEmojis2) Time.now
                            )
                        |> Task.perform identity
    in
    case reaction.guildId of
        Included guildId ->
            case SeqDict.get guildId model.discordGuilds of
                Just guild ->
                    case discordChannelIdToChannelId reaction.channelId reaction.messageId guild of
                        Just ( channelId, channel, threadRoute ) ->
                            ( { model
                                | discordGuilds =
                                    SeqDict.insert
                                        guildId
                                        { guild
                                            | channels =
                                                SeqDict.insert
                                                    channelId
                                                    (if isAdding then
                                                        LocalState.discordAddReactionEmoji emoji reaction.userId threadRoute channel

                                                     else
                                                        LocalState.discordRemoveReactionEmoji emoji reaction.userId threadRoute channel
                                                    )
                                                    guild.channels
                                            , membersAndOwner =
                                                MembersAndOwner.addMember
                                                    reaction.userId
                                                    { joinedAt = Nothing, roles = SeqSet.empty }
                                                    guild.membersAndOwner
                                                    |> Result.withDefault guild.membersAndOwner
                                        }
                                        model.discordGuilds
                                , customEmojis = customEmojiData.customEmojis
                                , discordCustomEmojis = customEmojiData.discordCustomEmojis
                              }
                            , Command.batch
                                [ Broadcast.toDiscordGuildChannel
                                    guildId
                                    reaction.channelId
                                    ((if isAdding then
                                        Server_DiscordAddReactionGuildEmoji
                                            reaction.userId
                                            guildId
                                            channelId
                                            threadRoute
                                            emoji

                                      else
                                        Server_DiscordRemoveReactionGuildEmoji
                                            reaction.userId
                                            guildId
                                            channelId
                                            threadRoute
                                            emoji
                                     )
                                        |> ServerChange
                                    )
                                    model
                                , loadCustomEmojiCmd (MessageFromGuildOrDm_Guild guildId)
                                ]
                            )

                        Nothing ->
                            ( model, Command.none )

                Nothing ->
                    ( model, Command.none )

        Missing ->
            let
                dmChannelId : Discord.Id Discord.PrivateChannelId
                dmChannelId =
                    Discord.idToUInt64 reaction.channelId |> Discord.idFromUInt64
            in
            case SeqDict.get dmChannelId model.discordDmChannels of
                Just channel ->
                    case DiscordMessageLinks.second reaction.messageId channel.linkedMessageIds of
                        Just messageId ->
                            ( { model
                                | discordDmChannels =
                                    SeqDict.updateIfExists
                                        dmChannelId
                                        (if isAdding then
                                            LocalState.discordAddReactionEmojiHelper emoji reaction.userId messageId

                                         else
                                            LocalState.discordRemoveReactionEmojiHelper emoji reaction.userId messageId
                                        )
                                        model.discordDmChannels
                                , customEmojis = customEmojiData.customEmojis
                                , discordCustomEmojis = customEmojiData.discordCustomEmojis
                              }
                            , Command.batch
                                [ Broadcast.toDiscordDmChannel
                                    dmChannelId
                                    ((if isAdding then
                                        Server_DiscordAddReactionDmEmoji reaction.userId dmChannelId messageId emoji

                                      else
                                        Server_DiscordRemoveReactionDmEmoji reaction.userId dmChannelId messageId emoji
                                     )
                                        |> ServerChange
                                    )
                                    model
                                , loadCustomEmojiCmd (MessageFromGuildOrDm_Dm dmChannelId)
                                ]
                            )

                        Nothing ->
                            ( model, Command.none )

                Nothing ->
                    ( model, Command.none )


handleDiscordRemoveAllReactions : Discord.ReactionRemoveAll -> BackendModel -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleDiscordRemoveAllReactions _ model =
    ( model, Command.none )


handleDiscordRemoveReactionForEmoji : Discord.ReactionRemoveEmoji -> BackendModel -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleDiscordRemoveReactionForEmoji _ model =
    ( model, Command.none )


handleDiscordDmEditMessage :
    Discord.UserMessageUpdate
    -> SeqDict (Id FileId) { fileData : FileData, isSpoilered : Bool }
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleDiscordDmEditMessage edit attachments model =
    let
        channelId =
            Discord.idToUInt64 edit.channelId |> Discord.idFromUInt64
    in
    case SeqDict.get channelId model.discordDmChannels of
        Just channel ->
            case DiscordMessageLinks.second edit.id channel.linkedMessageIds of
                Just messageIndex ->
                    let
                        richText : Nonempty (RichText (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId))
                        richText =
                            RichText.fromDiscord
                                edit.content
                                attachments
                                (List.length edit.attachments)
                                (Included edit.embeds)
                                edit.components
                                model.discordCustomEmojis
                                SeqDict.empty
                                (case edit.stickerItems of
                                    Missing ->
                                        []

                                    Included stickers ->
                                        List.filterMap
                                            (\sticker -> OneToOne.second sticker.id model.discordStickers)
                                            stickers
                                )
                                edit.messageSnapshots

                        attachments2 : ChangeAttachments
                        attachments2 =
                            ChangeAttachments (SeqDict.map (\_ attachment -> Stored attachment.fileData) attachments)
                    in
                    case
                        LocalState.discordEditMessageHelperNoThread
                            edit.timestamp
                            edit.author.id
                            richText
                            attachments2
                            messageIndex
                            channel
                    of
                        Ok channel2 ->
                            ( { model
                                | discordDmChannels =
                                    SeqDict.insert channelId channel2 model.discordDmChannels
                              }
                            , Broadcast.toDiscordDmChannel
                                channelId
                                (Server_DiscordSendEditDmMessage
                                    edit.timestamp
                                    { currentUserId = edit.author.id, channelId = channelId }
                                    messageIndex
                                    richText
                                    attachments2
                                    |> ServerChange
                                )
                                model
                            )

                        Err _ ->
                            ( model, Command.none )

                _ ->
                    ( model, Command.none )

        Nothing ->
            ( model, Command.none )


discordChannelIdToChannelId :
    Discord.Id Discord.ChannelId
    -> Discord.Id Discord.MessageId
    -> DiscordBackendGuild
    -> Maybe ( Discord.Id Discord.ChannelId, DiscordBackendChannel, ThreadRouteWithMessage )
discordChannelIdToChannelId channelId messageId guild =
    case SeqDict.get channelId guild.channels of
        Just channel ->
            case DiscordMessageLinks.second messageId channel.linkedMessageIds of
                Just messageId2 ->
                    Just ( channelId, channel, NoThreadWithMessage messageId2 )

                Nothing ->
                    Nothing

        Nothing ->
            List.Extra.findMap
                (\( channelId2, channel ) ->
                    case
                        List.Extra.findMap
                            (\( threadId, thread ) ->
                                case DiscordMessageLinks.second messageId thread.linkedMessageIds of
                                    Just messageIndex ->
                                        Just ( threadId, messageIndex )

                                    Nothing ->
                                        Nothing
                            )
                            (SeqDict.toList channel.threads)
                    of
                        Just ( threadId, messageIndex ) ->
                            Just ( channelId2, channel, ViewThreadWithMessage threadId messageIndex )

                        Nothing ->
                            Nothing
                )
                (SeqDict.toList guild.channels)


{-| The Discord user that wrote a message, in the form the frontend shows names in. It's
sent along with the message because the receiver might not have that user loaded yet. That
happens whenever the message comes from a guild they aren't looking at, which is most of
the time for messages that show up in the unread overview.
-}
messageSender : Discord.User -> BackendModel -> DiscordFrontendUser
messageSender author model =
    case SeqDict.get author.id model.discordUsers of
        Just discordUser ->
            User.discordUserDataToFrontendUser model.users discordUser

        Nothing ->
            { name = PersonName.fromStringLossy author.username, icon = Nothing, color = RichText.defaultColor }


discordChannelIdToChannelIdNoMessage :
    Discord.Id Discord.ChannelId
    -> DiscordBackendGuild
    -> Maybe ( Discord.Id Discord.ChannelId, DiscordBackendChannel, Maybe { threadId : Id ChannelMessageId, thread : DiscordBackendThread } )
discordChannelIdToChannelIdNoMessage channelId guild =
    case SeqDict.get channelId guild.channels of
        Just channel ->
            Just ( channelId, channel, Nothing )

        Nothing ->
            List.Extra.findMap
                (\( otherChannelId, channel ) ->
                    case
                        List.Extra.find
                            (\( threadId, _ ) ->
                                case DiscordMessageLinks.first threadId channel.linkedMessageIds of
                                    Just discordThreadId ->
                                        Discord.idFromUInt64 (Discord.idToUInt64 discordThreadId) == channelId

                                    Nothing ->
                                        False
                            )
                            (SeqDict.toList channel.threads)
                    of
                        Just ( threadId, thread ) ->
                            Just ( otherChannelId, channel, Just { threadId = threadId, thread = thread } )

                        Nothing ->
                            Nothing
                )
                (SeqDict.toList guild.channels)


handleDiscordGuildEditMessage :
    Discord.Id Discord.GuildId
    -> DiscordBackendGuild
    -> Discord.UserMessageUpdate
    -> SeqDict (Id FileId) { fileData : FileData, isSpoilered : Bool }
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleDiscordGuildEditMessage guildId guild edit attachments model =
    let
        richText : Nonempty (RichText (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId))
        richText =
            RichText.fromDiscord
                edit.content
                attachments
                (List.length edit.attachments)
                (Included edit.embeds)
                edit.components
                model.discordCustomEmojis
                guild.channels
                (case edit.stickerItems of
                    Missing ->
                        []

                    Included stickers ->
                        List.filterMap (\sticker -> OneToOne.second sticker.id model.discordStickers) stickers
                )
                edit.messageSnapshots

        attachments2 : ChangeAttachments
        attachments2 =
            ChangeAttachments (SeqDict.map (\_ attachment -> Stored attachment.fileData) attachments)
    in
    case SeqDict.get edit.channelId guild.channels of
        Just channel ->
            case DiscordMessageLinks.second edit.id channel.linkedMessageIds of
                Just messageIndex ->
                    case
                        LocalState.discordEditMessageHelper
                            edit.timestamp
                            edit.author.id
                            richText
                            attachments2
                            (NoThreadWithMessage messageIndex)
                            channel
                    of
                        Ok channel2 ->
                            ( { model
                                | discordGuilds =
                                    SeqDict.updateIfExists
                                        guildId
                                        (LocalState.updateChannel (\_ -> channel2) edit.channelId)
                                        model.discordGuilds
                              }
                            , Broadcast.toDiscordGuildChannel
                                guildId
                                edit.channelId
                                (Server_DiscordSendEditGuildMessage
                                    edit.timestamp
                                    edit.author.id
                                    guildId
                                    edit.channelId
                                    (NoThreadWithMessage messageIndex)
                                    richText
                                    attachments2
                                    |> ServerChange
                                )
                                model
                            )

                        Err _ ->
                            ( model, Command.none )

                _ ->
                    ( model, Command.none )

        Nothing ->
            let
                maybeThread : Maybe ( Discord.Id Discord.ChannelId, DiscordBackendChannel, ( Id ChannelMessageId, Id ThreadMessageId ) )
                maybeThread =
                    List.Extra.findMap
                        (\( channelId, channel ) ->
                            case
                                List.Extra.findMap
                                    (\( threadId, thread ) ->
                                        case DiscordMessageLinks.second edit.id thread.linkedMessageIds of
                                            Just messageIndex ->
                                                Just ( threadId, messageIndex )

                                            Nothing ->
                                                Nothing
                                    )
                                    (SeqDict.toList channel.threads)
                            of
                                Just ( threadId, messageIndex ) ->
                                    Just ( channelId, channel, ( threadId, messageIndex ) )

                                Nothing ->
                                    Nothing
                        )
                        (SeqDict.toList guild.channels)
            in
            case maybeThread of
                Just ( channelId, channel, ( threadId, messageIndex ) ) ->
                    case
                        LocalState.discordEditMessageHelper
                            edit.timestamp
                            edit.author.id
                            richText
                            attachments2
                            (ViewThreadWithMessage threadId messageIndex)
                            channel
                    of
                        Ok channel2 ->
                            ( { model
                                | discordGuilds =
                                    SeqDict.updateIfExists
                                        guildId
                                        (LocalState.updateChannel (\_ -> channel2) channelId)
                                        model.discordGuilds
                              }
                            , Broadcast.toDiscordGuildChannel
                                guildId
                                channelId
                                (Server_DiscordSendEditGuildMessage
                                    edit.timestamp
                                    edit.author.id
                                    guildId
                                    channelId
                                    (ViewThreadWithMessage threadId messageIndex)
                                    richText
                                    attachments2
                                    |> ServerChange
                                )
                                model
                            )

                        Err _ ->
                            ( model, Command.none )

                Nothing ->
                    ( model, Command.none )


handleDiscordDeleteGuildMessage :
    Discord.Id Discord.GuildId
    -> Discord.Id Discord.ChannelId
    -> Discord.Id Discord.MessageId
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleDiscordDeleteGuildMessage discordGuildId discordChannelId discordMessageId model =
    case SeqDict.get discordGuildId model.discordGuilds of
        Just guild ->
            let
                ( guild2, cmd ) =
                    case SeqDict.get discordChannelId guild.channels of
                        Just channel ->
                            case deleteMessageHelper discordMessageId channel of
                                Just ( messageId, channel2 ) ->
                                    ( { guild | channels = SeqDict.insert discordChannelId channel2 guild.channels }
                                    , Broadcast.toDiscordGuildChannel
                                        discordGuildId
                                        discordChannelId
                                        (Server_DiscordDeleteGuildMessage
                                            discordGuildId
                                            discordChannelId
                                            (NoThreadWithMessage messageId)
                                            |> ServerChange
                                        )
                                        model
                                    )

                                Nothing ->
                                    ( guild, Command.none )

                        Nothing ->
                            List.Extra.findMap
                                (\( channelId, channel ) ->
                                    case
                                        DiscordMessageLinks.second
                                            (Discord.idToUInt64 discordChannelId |> Discord.idFromUInt64)
                                            channel.linkedMessageIds
                                    of
                                        Just threadId ->
                                            case SeqDict.get threadId channel.threads of
                                                Just thread ->
                                                    case deleteMessageHelper discordMessageId thread of
                                                        Just ( messageId, thread2 ) ->
                                                            ( { guild
                                                                | channels =
                                                                    SeqDict.insert
                                                                        channelId
                                                                        { channel
                                                                            | threads =
                                                                                SeqDict.insert threadId thread2 channel.threads
                                                                        }
                                                                        guild.channels
                                                              }
                                                            , Broadcast.toDiscordGuildChannel
                                                                discordGuildId
                                                                channelId
                                                                (Server_DiscordDeleteGuildMessage
                                                                    discordGuildId
                                                                    channelId
                                                                    (ViewThreadWithMessage threadId messageId)
                                                                    |> ServerChange
                                                                )
                                                                model
                                                            )
                                                                |> Just

                                                        Nothing ->
                                                            Nothing

                                                Nothing ->
                                                    Nothing

                                        Nothing ->
                                            Nothing
                                )
                                (SeqDict.toList guild.channels)
                                |> Maybe.withDefault ( guild, Command.none )
            in
            ( { model | discordGuilds = SeqDict.insert discordGuildId guild2 model.discordGuilds }, cmd )

        Nothing ->
            ( model, Command.none )


{-| Discord deletes a banned user's recent messages without sending MESSAGE\_DELETE for them, so the
ban event is the only sign that they're gone.
-}
handleGuildBan : Discord.GuildBanAdd -> Time.Posix -> BackendModel -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleGuildBan guildBanAdd time model =
    case ( SeqDict.get guildBanAdd.guildId model.discordGuilds, guildBanAdd.deleteMessageSeconds ) of
        ( Just guild, Included deleteMessageSeconds ) ->
            let
                deleteFrom : Time.Posix
                deleteFrom =
                    Duration.subtractFrom time (Duration.seconds (toFloat deleteMessageSeconds))

                channelResults : List ( Discord.Id Discord.ChannelId, DiscordBackendChannel, List ThreadRouteWithMessage )
                channelResults =
                    List.map
                        (\( channelId, channel ) ->
                            let
                                ( messages, deletedInChannel ) =
                                    deleteMessagesSince guildBanAdd.userId deleteFrom channel.messages

                                threadResults : List ( Id ChannelMessageId, DiscordBackendThread, List (Id ThreadMessageId) )
                                threadResults =
                                    List.map
                                        (\( threadId, thread ) ->
                                            let
                                                ( threadMessages, deletedInThread ) =
                                                    deleteMessagesSince guildBanAdd.userId deleteFrom thread.messages
                                            in
                                            ( threadId, { thread | messages = threadMessages }, deletedInThread )
                                        )
                                        (SeqDict.toList channel.threads)
                            in
                            ( channelId
                            , { channel
                                | messages = messages
                                , threads =
                                    List.foldl
                                        (\( threadId, thread, _ ) threads -> SeqDict.insert threadId thread threads)
                                        channel.threads
                                        threadResults
                              }
                            , List.map NoThreadWithMessage deletedInChannel
                                ++ List.concatMap
                                    (\( threadId, _, deletedInThread ) ->
                                        List.map (ViewThreadWithMessage threadId) deletedInThread
                                    )
                                    threadResults
                            )
                        )
                        (SeqDict.toList guild.channels)
            in
            ( { model
                | discordGuilds =
                    SeqDict.insert
                        guildBanAdd.guildId
                        { guild
                            | channels =
                                List.foldl
                                    (\( channelId, channel, _ ) channels -> SeqDict.insert channelId channel channels)
                                    guild.channels
                                    channelResults
                        }
                        model.discordGuilds
              }
            , List.concatMap
                (\( channelId, _, deleted ) ->
                    List.map
                        (\threadRoute ->
                            Broadcast.toDiscordGuildChannel
                                guildBanAdd.guildId
                                channelId
                                (Server_DiscordDeleteGuildMessage guildBanAdd.guildId channelId threadRoute
                                    |> ServerChange
                                )
                                model
                        )
                        deleted
                )
                channelResults
                |> Command.batch
            )

        ( Just _, Missing ) ->
            ( model, Command.none )

        ( Nothing, _ ) ->
            ( model, Command.none )


{-| Only the chunks holding a message from `deleteFrom` onwards are decoded.
-}
deleteMessagesSince :
    Discord.Id Discord.UserId
    -> Time.Posix
    -> DiscordMessageArray messageId
    -> ( DiscordMessageArray messageId, List (Id messageId) )
deleteMessagesSince userId deleteFrom messages =
    let
        chunks : List ( Id messageId, DiscordMessageArray.Chunk messageId )
        chunks =
            DiscordMessageArray.chunks messages

        firstCandidate : Id messageId
        firstCandidate =
            case
                List.Extra.find
                    (\( _, chunk ) -> Time.posixToMillis chunk.newestCreatedAt >= Time.posixToMillis deleteFrom)
                    chunks
            of
                Just ( firstId, _ ) ->
                    firstId

                Nothing ->
                    Id.fromInt (List.length chunks * DiscordMessageArray.chunkSize)
    in
    List.foldl
        (\( messageId, message ) ( messages2, deleted ) ->
            case message of
                UserTextMessage data ->
                    if data.createdBy == userId && Time.posixToMillis data.createdAt >= Time.posixToMillis deleteFrom then
                        ( DiscordMessageArray.set messageId (DeletedMessage data.createdAt) messages2, messageId :: deleted )

                    else
                        ( messages2, deleted )

                EncryptedUserTextMessage _ ->
                    ( messages2, deleted )

                UserJoinedMessage _ _ _ _ ->
                    ( messages2, deleted )

                DeletedMessage _ ->
                    ( messages2, deleted )

                CallStarted _ ->
                    ( messages2, deleted )

                GameStarted _ ->
                    ( messages2, deleted )
        )
        ( messages, [] )
        (DiscordMessageArray.slice firstCandidate (DiscordMessageArray.nextId messages) messages)
        |> Tuple.mapSecond List.reverse


deleteMessageHelper :
    Discord.Id Discord.MessageId
    -> { b | linkedMessageIds : DiscordMessageLinks messageId, messages : DiscordMessageArray messageId }
    ->
        Maybe
            ( Id messageId
            , { b | linkedMessageIds : DiscordMessageLinks messageId, messages : DiscordMessageArray messageId }
            )
deleteMessageHelper discordMessageId channel =
    case DiscordMessageLinks.second discordMessageId channel.linkedMessageIds of
        Just messageId ->
            case DiscordMessageArray.get messageId channel.messages of
                Just (UserTextMessage message) ->
                    ( messageId
                    , { channel
                        | messages =
                            DiscordMessageArray.set
                                messageId
                                (DeletedMessage message.createdAt)
                                channel.messages
                      }
                    )
                        |> Just

                _ ->
                    Nothing

        Nothing ->
            Nothing


handleDiscordDeleteDmMessage :
    Discord.Id Discord.PrivateChannelId
    -> Discord.Id Discord.MessageId
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleDiscordDeleteDmMessage discordChannelId discordMessageId model =
    case SeqDict.get discordChannelId model.discordDmChannels of
        Just channel ->
            case deleteMessageHelper discordMessageId channel of
                Just ( messageId, channel2 ) ->
                    ( { model | discordDmChannels = SeqDict.insert discordChannelId channel2 model.discordDmChannels }
                    , Broadcast.toDiscordDmChannel
                        discordChannelId
                        (Server_DiscordDeleteDmMessage discordChannelId messageId |> ServerChange)
                        model
                    )

                Nothing ->
                    ( model, Command.none )

        Nothing ->
            ( model, Command.none )


addDiscordChannel : Discord.Channel -> Maybe DiscordBackendChannel
addDiscordChannel discordChannel =
    let
        isTextChannel : Bool
        isTextChannel =
            case discordChannel.type_ of
                Discord.GuildAnnouncement ->
                    True

                Discord.GuildText ->
                    True

                Discord.DirectMessage ->
                    True

                Discord.GuildVoice ->
                    False

                Discord.GroupDirectMessage ->
                    True

                Discord.GuildCategory ->
                    False

                Discord.AnnouncementThread ->
                    True

                Discord.PublicThread ->
                    True

                Discord.PrivateThread ->
                    True

                Discord.GuildStageVoice ->
                    False

                Discord.GuildDirectory ->
                    False

                Discord.GuildForum ->
                    True

                Discord.GuildMedia ->
                    False

                Discord.UnknownChannelType _ ->
                    False
    in
    if isTextChannel then
        { name =
            case discordChannel.name of
                Included (Just name) ->
                    ChannelName.fromStringLossy name

                _ ->
                    ChannelName.fromStringLossy "Missing"
        , description = LocalState.discordTopicToDescription discordChannel.topic ChannelDescription.empty
        , isForum = discordChannel.type_ == Discord.GuildForum
        , messages = DiscordMessageArray.empty
        , status = ChannelActive
        , linkedMessageIds = DiscordMessageLinks.empty
        , threads = SeqDict.empty
        , dateDividerDrawings = SeqDict.empty
        , permissionOverwrites =
            case discordChannel.permissionOverwrites of
                Missing ->
                    []

                Included permissions ->
                    permissions
        , position = channelPosition discordChannel 0
        , parentId = channelParentId discordChannel Nothing
        }
            |> Just

    else
        Nothing


{-| Discord leaves position out of some channel objects, so the one we have is kept then.
-}
channelPosition : Discord.Channel -> Int -> Int
channelPosition channel existingPosition =
    case channel.position of
        Included position ->
            position

        Missing ->
            existingPosition


channelParentId : Discord.Channel -> Maybe (Discord.Id Discord.ChannelId) -> Maybe (Discord.Id Discord.ChannelId)
channelParentId channel existingParentId =
    case channel.parentId of
        Included parentId ->
            parentId

        Missing ->
            existingParentId


{-| A category we don't have yet is left out when it comes as a placeholder (see
`Discord.channelIsObfuscated`), since it has no real name. One we already have only takes the
position from it, which is real.
-}
updateCategory :
    Discord.Channel
    -> SeqDict (Discord.Id Discord.ChannelId) DiscordCategory
    -> SeqDict (Discord.Id Discord.ChannelId) DiscordCategory
updateCategory channel categories =
    SeqDict.update
        channel.id
        (\maybeCategory ->
            case maybeCategory of
                Just category ->
                    if Discord.channelIsObfuscated channel then
                        Just { category | position = channelPosition channel category.position }

                    else
                        Just
                            { name =
                                case channel.name of
                                    Included (Just name) ->
                                        ChannelName.fromStringLossy name

                                    _ ->
                                        category.name
                            , position = channelPosition channel category.position
                            }

                Nothing ->
                    if Discord.channelIsObfuscated channel then
                        Nothing

                    else
                        case channel.name of
                            Included (Just name) ->
                                Just { name = ChannelName.fromStringLossy name, position = channelPosition channel 0 }

                            _ ->
                                Nothing
        )
        categories


messagesAndLinks :
    { a
        | messages : DiscordMessageArray messageId
        , linkedMessageIds : DiscordMessageLinks messageId
    }
    -> List Discord.Message
    -> OneToOne DiscordCustomEmojiIdAndName (Id CustomEmojiId)
    ->
        SeqDict
            (Discord.Id Discord.ChannelId)
            { b | linkedMessageIds : DiscordMessageLinks ChannelMessageId }
    -> OneToOne (Discord.Id Discord.StickerId) (Id StickerId)
    -> SeqDict DiscordAttachmentId DiscordAttachmentData
    ->
        ( DiscordMessageArray messageId
        , DiscordMessageLinks messageId
        )
messagesAndLinks existingChannelOrThread messages customEmojis channels discordStickers discordAttachments =
    let
        linkable : List Discord.Message
        linkable =
            linkableMessages messages

        linkedMessageIds : DiscordMessageLinks messageId
        linkedMessageIds =
            messageLinks messages
    in
    ( List.map
        (\message ->
            let
                attachments : SeqDict (Id FileId) { fileData : FileData, isSpoilered : Bool }
                attachments =
                    messageToFileData message discordAttachments
            in
            Message.userTextMessageNoEmbeds
                message.timestamp
                message.author.id
                (RichText.fromDiscord
                    message.content
                    attachments
                    (List.length message.attachments)
                    message.embeds
                    message.components
                    customEmojis
                    channels
                    (case message.stickerItems of
                        Missing ->
                            []

                        Included stickers ->
                            List.filterMap (\sticker -> OneToOne.second sticker.id discordStickers) stickers
                    )
                    message.messageSnapshots
                )
                (case DiscordMessageLinks.second message.id existingChannelOrThread.linkedMessageIds of
                    Just messageId ->
                        case DiscordMessageArray.get messageId existingChannelOrThread.messages of
                            Just existingMessage ->
                                Message.reactionEmojis existingMessage

                            Nothing ->
                                SeqDict.empty

                    Nothing ->
                        SeqDict.empty
                )
                (case message.referencedMessage of
                    Discord.Referenced referenced ->
                        case DiscordMessageLinks.second referenced.id linkedMessageIds of
                            Just messageId ->
                                RepliedToMessage messageId

                            Nothing ->
                                NoReply

                    Discord.ReferenceDeleted ->
                        NoReply

                    Discord.NoReference ->
                        NoReply
                )
                (SeqDict.map (\_ attachment -> Stored attachment.fileData) attachments)
                |> UserTextMessage
        )
        linkable
        |> DiscordMessageArray.fromList
    , linkedMessageIds
    )


{-| The messages that end up in a channel or thread. Some of what Discord posts only points at a
thread and has nothing to show.
-}
linkableMessages : List Discord.Message -> List Discord.Message
linkableMessages messages =
    let
        -- The ids of the messages a thread can hang off of. A thread created message isn't one
        -- of them, it stands in for a thread that has no message to hang off of.
        threadStarterIds : SeqSet (Discord.Id Discord.MessageId)
        threadStarterIds =
            List.filterMap
                (\message ->
                    case message.type_ of
                        Discord.ThreadCreated ->
                            Nothing

                        _ ->
                            Just message.id
                )
                messages
                |> SeqSet.fromList
    in
    List.filter
        (\message ->
            case message.type_ of
                Discord.ThreadStarterMessage ->
                    -- Discord posts this as the first message of a thread that was started
                    -- from a message. It never has any content, it only points back at the
                    -- message the thread was started from, which is the message the thread
                    -- hangs off of here, so there's nothing to show.
                    False

                Discord.ThreadCreated ->
                    -- If the thread this announces was started from a message we are also
                    -- loading then the thread hangs off that message and this message would
                    -- be a second copy of it.
                    SeqSet.member (messageLinkId message) threadStarterIds |> not

                _ ->
                    True
        )
        messages


{-| Which Discord message each message of a channel or thread is linked to.
-}
messageLinks : List Discord.Message -> DiscordMessageLinks messageId
messageLinks messages =
    List.indexedMap (\index message -> ( messageLinkId message, Id.fromInt index )) (linkableMessages messages)
        |> DiscordMessageLinks.fromList


{-| The Discord message id a message gets linked to. Threads hang off a message here, so a
thread created message (which Discord posts in the parent channel when a thread is created
without a message or from a message that is old) stands in for the thread it announces:
linking it to the thread instead of to itself means messages written in the thread end up
in it, and lets us notice when the thread was started from a message we already have, since
the thread reuses that message's id.
-}
messageLinkId : Discord.Message -> Discord.Id Discord.MessageId
messageLinkId message =
    case ( message.type_, message.messageReference ) of
        ( Discord.ThreadCreated, Included reference ) ->
            case reference.channelId of
                Included threadId ->
                    Discord.idToUInt64 threadId |> Discord.idFromUInt64

                Missing ->
                    message.id

        _ ->
            message.id


addUploadResponsesToDiscordAttachments :
    List (Result Http.Error ( DiscordAttachmentId, FileStatus.UploadResponse ))
    -> SeqDict DiscordAttachmentId DiscordAttachmentData
    -> SeqDict DiscordAttachmentId DiscordAttachmentData
addUploadResponsesToDiscordAttachments uploadResponses existingDiscordAttachments =
    List.foldl
        (\result dict2 ->
            case result of
                Ok ( attachmentUrl, uploadResponse ) ->
                    SeqDict.insert
                        attachmentUrl
                        { fileHash = uploadResponse.fileHash, metadata = FileStatus.uploadResponseMetadata uploadResponse }
                        dict2

                Err _ ->
                    dict2
        )
        existingDiscordAttachments
        uploadResponses


referencedMessageToMessageId :
    Discord.Message
    -> { a | linkedMessageIds : DiscordMessageLinks messageId }
    -> Maybe (Id messageId)
referencedMessageToMessageId message channel =
    case message.referencedMessage of
        Discord.Referenced referenced ->
            DiscordMessageLinks.second referenced.id channel.linkedMessageIds

        Discord.ReferenceDeleted ->
            Nothing

        Discord.NoReference ->
            Nothing


taskResult : Task restriction a value -> Task restriction x (Result a value)
taskResult task =
    Task.map Ok task |> Task.onError (\error -> Task.succeed (Err error))


nonemptyTaskSequence : Nonempty (Task restriction x a) -> Task restriction x (Nonempty a)
nonemptyTaskSequence nonempty =
    Task.map2 Nonempty (List.Nonempty.head nonempty) (Task.sequence (List.Nonempty.tail nonempty))


{-| A message Discord told us about, either live or while catching up after a READY.
-}
handleUserCreatedMessage :
    String
    -> Discord.Message
    -> BackendModel
    -> ( BackendModel, List (Command BackendOnly ToFrontend BackendMsg) )
handleUserCreatedMessage websocketJson message model2 =
    let
        attachments : SeqDict (Id FileId) { fileData : FileData, isSpoilered : Bool }
        attachments =
            messageToFileData message model2.discordAttachments

        ( model3, stickerCmds ) =
            case message.stickerItems of
                Included stickers ->
                    let
                        stickerData =
                            handleStickers
                                model2.serverSecret
                                (List.map
                                    (\sticker ->
                                        { id = sticker.id
                                        , -- Assume that these are all custom stickers since we very likely have loaded all of the built-in stickers
                                          stickerType = Discord.GuildSticker
                                        , formatType = sticker.formatType
                                        , name = sticker.name
                                        }
                                    )
                                    stickers
                                )
                                { tasks = []
                                , stickers = model2.stickers
                                , discordStickers = model2.discordStickers
                                }
                    in
                    ( { model2
                        | stickers = stickerData.stickers
                        , discordStickers = stickerData.discordStickers
                      }
                    , Task.sequence stickerData.tasks
                        |> Task.andThen
                            (\stickers2 ->
                                Task.map
                                    (GotDiscordMessageStickers
                                        (case message.guildId of
                                            Included guildId ->
                                                MessageFromGuildOrDm_Guild guildId

                                            Missing ->
                                                Discord.idToUInt64 message.channelId
                                                    |> Discord.idFromUInt64
                                                    |> MessageFromGuildOrDm_Dm
                                        )
                                        stickers2
                                    )
                                    Time.now
                            )
                        |> Task.perform identity
                    )

                Missing ->
                    ( model2, Command.none )

        ( model4, customEmojiCmds ) =
            let
                customEmojisInMessage : List DiscordCustomEmojiIdAndName
                customEmojisInMessage =
                    RichText.customEmojisFromDiscord message.content

                customEmojiData =
                    handleCustomEmojis
                        model3.serverSecret
                        (customEmojisInMessage
                            ++ (case message.reactions of
                                    Included reactions ->
                                        emojiDataToEmojiIdAndName (List.map .emoji reactions)

                                    Missing ->
                                        []
                               )
                        )
                        { tasks = []
                        , customEmojis = model3.customEmojis
                        , discordCustomEmojis = model3.discordCustomEmojis
                        }
            in
            ( { model3
                | customEmojis = customEmojiData.customEmojis
                , discordCustomEmojis = customEmojiData.discordCustomEmojis
              }
            , Task.sequence customEmojiData.tasks
                |> Task.andThen
                    (\customEmojis2 ->
                        Task.map
                            (GotDiscordMessageCustomEmojis
                                (case message.guildId of
                                    Included guildId ->
                                        MessageFromGuildOrDm_Guild guildId

                                    Missing ->
                                        Discord.idToUInt64 message.channelId
                                            |> Discord.idFromUInt64
                                            |> MessageFromGuildOrDm_Dm
                                )
                                customEmojis2
                            )
                            Time.now
                    )
                |> Task.perform identity
            )
    in
    case
        ( SeqDict.size attachments == List.length (attachmentsIncludingForwarded message)
        , List.Nonempty.fromList (attachmentsIncludingForwarded message)
        )
    of
        ( False, Just nonempty ) ->
            ( model4
            , [ stickerCmds
              , customEmojiCmds
              , Task.perform
                    (DiscordMessageCreate_AttachmentsUploaded message)
                    (nonemptyTaskSequence (List.Nonempty.map (loadMessageAttachment model4.serverSecret) nonempty))
              ]
            )

        _ ->
            let
                ( model5, cmd2 ) =
                    handleCreateMessage websocketJson message attachments model4
            in
            ( model5, [ stickerCmds, customEmojiCmds, cmd2 ] )


{-| A bot that takes a while to answer a slash command first posts an empty message while it's
"thinking". Its answer replaces that message's content later on with a MESSAGE\_UPDATE.
-}
isWaitingForBotReply : Discord.Message -> Bool
isWaitingForBotReply discordMessage =
    case discordMessage.flags of
        Included flags ->
            flags.loading

        Missing ->
            False


handleCreateMessage :
    String
    -> Discord.Message
    -> SeqDict (Id FileId) { fileData : FileData, isSpoilered : Bool }
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleCreateMessage websocketJson discordMessage attachments model =
    case discordMessage.guildId of
        Missing ->
            let
                dmChannelId : Discord.Id Discord.PrivateChannelId
                dmChannelId =
                    Discord.idToUInt64 discordMessage.channelId |> Discord.idFromUInt64
            in
            case SeqDict.get dmChannelId model.discordDmChannels of
                Just channel ->
                    if DiscordMessageLinks.memberFirst discordMessage.id channel.linkedMessageIds then
                        ( model, Command.none )

                    else
                        let
                            richText : Nonempty (RichText (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId))
                            richText =
                                RichText.fromDiscord
                                    discordMessage.content
                                    attachments
                                    (List.length discordMessage.attachments)
                                    discordMessage.embeds
                                    discordMessage.components
                                    model.discordCustomEmojis
                                    SeqDict.empty
                                    (case discordMessage.stickerItems of
                                        Missing ->
                                            []

                                        Included stickers ->
                                            List.filterMap
                                                (\sticker -> OneToOne.second sticker.id model.discordStickers)
                                                stickers
                                    )
                                    discordMessage.messageSnapshots

                            replyTo : Maybe (Id ChannelMessageId)
                            replyTo =
                                referencedMessageToMessageId discordMessage channel

                            attachments2 : SeqDict (Id FileId) Attachment
                            attachments2 =
                                SeqDict.map (\_ attachment -> Stored attachment.fileData) attachments

                            ( message, embedCmds, stickersToFrontend ) =
                                Message.userTextMessageBackend
                                    model.serverSecret
                                    discordMessage.timestamp
                                    discordMessage.author.id
                                    richText
                                    (Message.maybeToReply replyTo)
                                    attachments2
                                    model.stickers

                            guildOrDmId : DiscordGuildOrDmId
                            guildOrDmId =
                                DiscordGuildOrDmId_Dm { currentUserId = discordMessage.author.id, channelId = dmChannelId }
                        in
                        case
                            LocalState.createDiscordDmChannelMessageBackend
                                discordMessage.id
                                (Message.UserTextMessage message)
                                { channel | lastTypedAt = SeqDict.remove discordMessage.author.id channel.lastTypedAt }
                        of
                            Ok ( messageId, channel2 ) ->
                                let
                                    ( sessions, notification ) =
                                        Broadcast.discordDmNotification
                                            discordMessage.timestamp
                                            dmChannelId
                                            discordMessage.author.id
                                            discordMessage.author.username
                                            (case SeqDict.get discordMessage.author.id model.discordUsers of
                                                Just discordUser ->
                                                    DiscordUserData.icon discordUser

                                                Nothing ->
                                                    Nothing
                                            )
                                            (RichText.toStringWithGetter Time.utc DiscordUserData.username True model.discordUsers SeqDict.empty richText)
                                            message
                                            model

                                    ( model2, logCmd ) =
                                        if richText == RichText.emptyPlaceholder && not (isWaitingForBotReply discordMessage) then
                                            BackendExtra.addLog
                                                discordMessage.timestamp
                                                (Log.EmptyDiscordMessage websocketJson)
                                                model

                                        else
                                            ( model, Command.none )
                                in
                                ( { model2
                                    | discordDmChannels =
                                        SeqDict.insert dmChannelId channel2 model2.discordDmChannels
                                    , discordUsers =
                                        addDiscordUserData
                                            (Discord.userToPartialUser discordMessage.author)
                                            model2.discordUsers
                                    , users =
                                        List.foldl
                                            (\( userId, viewerGuildOrDmId ) users ->
                                                NonemptyDict.updateIfExists
                                                    userId
                                                    (LocalState.incrementLastViewedMessageBackend
                                                        viewerGuildOrDmId
                                                        (NoThreadWithMessage messageId)
                                                    )
                                                    users
                                            )
                                            model2.users
                                            (Broadcast.usersViewingDiscordDm dmChannelId model2)
                                    , sessions = sessions
                                  }
                                , Command.batch
                                    [ case
                                        SeqDict.get
                                            { currentUserId = discordMessage.author.id, channelId = dmChannelId }
                                            model2.pendingDiscordCreateDmMessages
                                      of
                                        Just ( clientId, changeId, timezone ) ->
                                            Command.batch
                                                [ LocalChangeResponse
                                                    changeId
                                                    (Local_Discord_SendMessage
                                                        discordMessage.timestamp
                                                        timezone
                                                        guildOrDmId
                                                        (RichText.toStringWithGetter
                                                            timezone
                                                            DiscordUserData.username
                                                            False
                                                            model2.discordUsers
                                                            SeqDict.empty
                                                            richText
                                                            |> String.Nonempty.fromString
                                                            |> Maybe.withDefault (NonemptyString ' ' "")
                                                        )
                                                        (NoThreadWithMaybeMessage replyTo)
                                                        attachments2
                                                    )
                                                    |> Lamdera.sendToFrontend clientId
                                                , Broadcast.toDiscordDmChannelExcludingOne
                                                    clientId
                                                    dmChannelId
                                                    (Server_Discord_SendMessage
                                                        discordMessage.timestamp
                                                        guildOrDmId
                                                        (messageSender discordMessage.author model2)
                                                        richText
                                                        (NoThreadWithMaybeMessage replyTo)
                                                        attachments2
                                                        stickersToFrontend
                                                        |> ServerChange
                                                    )
                                                    model2
                                                ]

                                        Nothing ->
                                            Command.batch
                                                [ Broadcast.toDiscordDmChannel
                                                    dmChannelId
                                                    (Server_Discord_SendMessage
                                                        discordMessage.timestamp
                                                        guildOrDmId
                                                        (messageSender discordMessage.author model2)
                                                        richText
                                                        (NoThreadWithMaybeMessage replyTo)
                                                        attachments2
                                                        stickersToFrontend
                                                        |> ServerChange
                                                    )
                                                    model2
                                                ]
                                    , Command.batch notification
                                    , Command.map identity (DiscordGotDmMessageEmbed dmChannelId messageId) embedCmds
                                    , logCmd
                                    ]
                                )

                            Err _ ->
                                ( model, Command.none )

                Nothing ->
                    ( model, Command.none )

        Included discordGuildId ->
            handleDiscordCreateGuildMessage
                websocketJson
                discordGuildId
                discordMessage.content
                discordMessage
                attachments
                model


discordGetGuildChannel :
    Discord.Message
    -> DiscordBackendGuild
    -> Maybe ( Discord.Id Discord.ChannelId, DiscordBackendChannel, ThreadRouteWithMaybeMessage )
discordGetGuildChannel message guild =
    case SeqDict.get message.channelId guild.channels of
        Just channel ->
            let
                replyTo : Maybe (Id ChannelMessageId)
                replyTo =
                    referencedMessageToMessageId message channel
            in
            Just ( message.channelId, channel, NoThreadWithMaybeMessage replyTo )

        Nothing ->
            List.Extra.findMap
                (\( channelId2, channel ) ->
                    case DiscordMessageLinks.second (Discord.idToUInt64 message.channelId |> Discord.idFromUInt64) channel.linkedMessageIds of
                        Just messageIndex ->
                            let
                                replyTo : Maybe (Id ThreadMessageId)
                                replyTo =
                                    case SeqDict.get messageIndex channel.threads of
                                        Just thread ->
                                            referencedMessageToMessageId message thread

                                        Nothing ->
                                            Nothing
                            in
                            ( channelId2
                            , channel
                            , ViewThreadWithMaybeMessage messageIndex replyTo
                            )
                                |> Just

                        _ ->
                            Nothing
                )
                (SeqDict.toList guild.channels)


handleDiscordCreateGuildMessage :
    String
    -> Discord.Id Discord.GuildId
    -> String
    -> Discord.Message
    -> SeqDict (Id FileId) { fileData : FileData, isSpoilered : Bool }
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleDiscordCreateGuildMessage websocketJson discordGuildId content discordMessage attachments model =
    case SeqDict.get discordGuildId model.discordGuilds of
        Just guild ->
            case discordGetGuildChannel discordMessage guild of
                Just ( channelId, channel, threadRoute ) ->
                    let
                        linkedMessageId : Discord.Id Discord.MessageId
                        linkedMessageId =
                            messageLinkId discordMessage

                        alreadyHaveMessage : Bool
                        alreadyHaveMessage =
                            case threadRoute of
                                -- The text of a forum post has the same id as the thread it's
                                -- written in, which is the id its title is linked under, so
                                -- looking in the channel would mistake it for a message we
                                -- already have
                                ViewThreadWithMaybeMessage threadId _ ->
                                    case SeqDict.get threadId channel.threads of
                                        Just thread ->
                                            DiscordMessageLinks.memberFirst linkedMessageId thread.linkedMessageIds

                                        Nothing ->
                                            False

                                NoThreadWithMaybeMessage _ ->
                                    DiscordMessageLinks.memberFirst linkedMessageId channel.linkedMessageIds
                    in
                    if alreadyHaveMessage then
                        ( model, Command.none )

                    else
                        case discordMessage.type_ of
                            Discord.ThreadStarterMessage ->
                                -- Discord posts this as the first message of a thread that was started
                                -- from a message. It never has any content, it only points back at the
                                -- message the thread was started from, which is the message the thread
                                -- hangs off of here, so there's nothing to show.
                                ( model, Command.none )

                            Discord.GuildMemberJoin ->
                                let
                                    message : Message messageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId)
                                    message =
                                        Message.userJoined discordMessage.timestamp discordMessage.author.id
                                in
                                case LocalState.createDiscordChannelMessageBackend linkedMessageId message channel of
                                    Ok ( _, channel4 ) ->
                                        let
                                            userAvatars : Command BackendOnly ToFrontend BackendMsg
                                            userAvatars =
                                                getUserAvatars model.serverSecret model.discordUsers [ discordMessage.author ]

                                            model2 : BackendModel
                                            model2 =
                                                { model
                                                    | discordGuilds =
                                                        SeqDict.insert
                                                            discordGuildId
                                                            { guild
                                                                | channels = SeqDict.insert channelId channel4 guild.channels
                                                                , membersAndOwner =
                                                                    MembersAndOwner.addMember
                                                                        discordMessage.author.id
                                                                        { joinedAt = Just discordMessage.timestamp
                                                                        , roles = SeqSet.empty
                                                                        }
                                                                        guild.membersAndOwner
                                                                        |> Result.withDefault guild.membersAndOwner
                                                            }
                                                            model.discordGuilds
                                                    , discordUsers =
                                                        addDiscordUserData
                                                            (Discord.userToPartialUser discordMessage.author)
                                                            model.discordUsers
                                                }

                                            ( sessions, notificationCmds ) =
                                                Broadcast.discordGuildMessageNotification
                                                    SeqSet.empty
                                                    discordMessage.timestamp
                                                    discordMessage.author.id
                                                    discordGuildId
                                                    channelId
                                                    NoThread
                                                    message
                                                    (MembersAndOwner.membersAndOwner guild.membersAndOwner)
                                                    model2
                                        in
                                        ( { model2 | sessions = sessions }
                                        , Command.batch
                                            [ Broadcast.toDiscordGuildChannel
                                                discordGuildId
                                                channelId
                                                (Server_DiscordGuildMemberJoined
                                                    discordMessage.timestamp
                                                    discordGuildId
                                                    discordMessage.channelId
                                                    discordMessage.author.id
                                                    (PersonName.fromStringLossy discordMessage.author.username)
                                                    (case SeqDict.get discordMessage.author.id model2.discordUsers of
                                                        Just discordUser ->
                                                            case discordUser of
                                                                FullData data ->
                                                                    case NonemptyDict.get data.linkedTo model2.users of
                                                                        Just user ->
                                                                            user.color

                                                                        Nothing ->
                                                                            RichText.defaultColor

                                                                BasicData _ ->
                                                                    RichText.defaultColor

                                                                NeedsAuthAgain data ->
                                                                    case NonemptyDict.get data.linkedTo model2.users of
                                                                        Just user ->
                                                                            user.color

                                                                        Nothing ->
                                                                            RichText.defaultColor

                                                        Nothing ->
                                                            RichText.defaultColor
                                                    )
                                                    |> ServerChange
                                                )
                                                model2
                                            , userAvatars
                                            , Command.batch notificationCmds
                                            ]
                                        )

                                    Err DiscordMessageAlreadyExists ->
                                        ( model, Command.none )

                            _ ->
                                let
                                    richText : Nonempty (RichText (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId))
                                    richText =
                                        RichText.fromDiscord
                                            content
                                            attachments
                                            (List.length discordMessage.attachments)
                                            discordMessage.embeds
                                            discordMessage.components
                                            model.discordCustomEmojis
                                            guild.channels
                                            (case discordMessage.stickerItems of
                                                Missing ->
                                                    []

                                                Included stickers ->
                                                    List.filterMap
                                                        (\sticker -> OneToOne.second sticker.id model.discordStickers)
                                                        stickers
                                            )
                                            discordMessage.messageSnapshots

                                    threadOrChannelId : Discord.Id Discord.ChannelId
                                    threadOrChannelId =
                                        case threadRoute of
                                            ViewThreadWithMaybeMessage threadId _ ->
                                                case DiscordMessageLinks.first threadId channel.linkedMessageIds of
                                                    Just messageId ->
                                                        Discord.idToUInt64 messageId |> Discord.idFromUInt64

                                                    Nothing ->
                                                        channelId

                                            NoThreadWithMaybeMessage _ ->
                                                channelId

                                    threadRouteNoReply : ThreadRoute
                                    threadRouteNoReply =
                                        case threadRoute of
                                            ViewThreadWithMaybeMessage threadId _ ->
                                                ViewThread threadId

                                            NoThreadWithMaybeMessage _ ->
                                                NoThread

                                    usersMentioned : SeqSet (Discord.Id Discord.UserId)
                                    usersMentioned =
                                        LocalState.discordUsersMentionedOrRepliedToBackend
                                            threadRoute
                                            richText
                                            (MembersAndOwner.membersAndOwner guild.membersAndOwner)
                                            channel

                                    guildOrDmId : DiscordGuildOrDmId
                                    guildOrDmId =
                                        DiscordGuildOrDmId_Guild { currentUserId = discordMessage.author.id, guildId = discordGuildId, channelId = channelId }

                                    channelResult : Result DiscordMessageAlreadyExists ( ( ( SeqDict SessionId UserSession, List (Command BackendOnly toMsg BackendMsg) ), DiscordBackendChannel ), Command BackendOnly ToFrontend BackendMsg, SeqDict (Id StickerId) StickerData )
                                    channelResult =
                                        case threadRoute of
                                            ViewThreadWithMaybeMessage threadId maybeReplyTo ->
                                                let
                                                    ( message2, embedCmds, stickers ) =
                                                        Message.userTextMessageBackend
                                                            model.serverSecret
                                                            discordMessage.timestamp
                                                            discordMessage.author.id
                                                            richText
                                                            (Message.maybeToReply maybeReplyTo)
                                                            (SeqDict.map (\_ attachment -> Stored attachment.fileData) attachments)
                                                            model.stickers
                                                in
                                                case LocalState.createDiscordThreadMessageBackend discordMessage.id threadId (Message.UserTextMessage message2) channel of
                                                    Ok ( messageId, channel3 ) ->
                                                        ( ( Broadcast.discordGuildMessageNotification
                                                                usersMentioned
                                                                discordMessage.timestamp
                                                                discordMessage.author.id
                                                                discordGuildId
                                                                channelId
                                                                threadRouteNoReply
                                                                (Message.UserTextMessage message2)
                                                                (MembersAndOwner.membersAndOwner guild.membersAndOwner)
                                                                model
                                                          , channel3
                                                          )
                                                        , Command.map
                                                            identity
                                                            (DiscordGotGuildMessageEmbed discordGuildId channelId (ViewThreadWithMessage threadId messageId))
                                                            embedCmds
                                                        , stickers
                                                        )
                                                            |> Ok

                                                    Err DiscordMessageAlreadyExists ->
                                                        Err DiscordMessageAlreadyExists

                                            NoThreadWithMaybeMessage maybeReplyTo ->
                                                let
                                                    ( message, embedCmds, stickers ) =
                                                        Message.userTextMessageBackend
                                                            model.serverSecret
                                                            discordMessage.timestamp
                                                            discordMessage.author.id
                                                            richText
                                                            (Message.maybeToReply maybeReplyTo)
                                                            (SeqDict.map (\_ attachment -> Stored attachment.fileData) attachments)
                                                            model.stickers
                                                in
                                                case LocalState.createDiscordChannelMessageBackend linkedMessageId (Message.UserTextMessage message) channel of
                                                    Ok ( messageId, channel3 ) ->
                                                        ( ( Broadcast.discordGuildMessageNotification
                                                                usersMentioned
                                                                discordMessage.timestamp
                                                                discordMessage.author.id
                                                                discordGuildId
                                                                channelId
                                                                threadRouteNoReply
                                                                (Message.UserTextMessage message)
                                                                (MembersAndOwner.membersAndOwner guild.membersAndOwner)
                                                                model
                                                          , channel3
                                                          )
                                                        , Command.map
                                                            identity
                                                            (DiscordGotGuildMessageEmbed discordGuildId channelId (NoThreadWithMessage messageId))
                                                            embedCmds
                                                        , stickers
                                                        )
                                                            |> Ok

                                                    Err DiscordMessageAlreadyExists ->
                                                        Err DiscordMessageAlreadyExists
                                in
                                case channelResult of
                                    Ok ( ( ( sessions, notificationCmds ), channel4 ), embedCmds, stickers ) ->
                                        let
                                            ( model2, logCmd ) =
                                                if richText == RichText.emptyPlaceholder && not (isWaitingForBotReply discordMessage) then
                                                    BackendExtra.addLog
                                                        discordMessage.timestamp
                                                        (Log.EmptyDiscordMessage websocketJson)
                                                        model

                                                else
                                                    ( model, Command.none )
                                        in
                                        ( { model2
                                            | discordGuilds =
                                                SeqDict.insert
                                                    discordGuildId
                                                    { guild
                                                        | channels = SeqDict.insert channelId channel4 guild.channels
                                                        , membersAndOwner =
                                                            MembersAndOwner.addMember
                                                                discordMessage.author.id
                                                                { joinedAt = Nothing, roles = SeqSet.empty }
                                                                guild.membersAndOwner
                                                                |> Result.withDefault guild.membersAndOwner
                                                        , lastTypedAt = SeqDict.remove discordMessage.author.id guild.lastTypedAt
                                                    }
                                                    model2.discordGuilds
                                            , discordUsers =
                                                addDiscordUserData
                                                    (Discord.userToPartialUser discordMessage.author)
                                                    model2.discordUsers
                                            , users =
                                                let
                                                    newMessage : ThreadRouteWithMessage
                                                    newMessage =
                                                        case threadRouteNoReply of
                                                            ViewThread threadId ->
                                                                SeqDict.get threadId channel4.threads
                                                                    |> Maybe.withDefault Thread.discordBackendInit
                                                                    |> DmChannel.discordLatestThreadMessageId
                                                                    |> ViewThreadWithMessage threadId

                                                            NoThread ->
                                                                DmChannel.discordLatestMessageId channel4 |> NoThreadWithMessage

                                                    viewers : List ( Id UserId, Id.AnyGuildOrDmId )
                                                    viewers =
                                                        Broadcast.usersViewingDiscordChannel
                                                            discordGuildId
                                                            channelId
                                                            threadRouteNoReply
                                                            model2
                                                in
                                                SeqSet.foldl
                                                    (\discordUserId2 users ->
                                                        case SeqDict.get discordUserId2 model2.discordUsers of
                                                            Just (FullData data) ->
                                                                if List.any (\( userId, _ ) -> userId == data.linkedTo) viewers then
                                                                    users

                                                                else
                                                                    NonemptyDict.updateIfExists
                                                                        data.linkedTo
                                                                        (User.addDiscordDirectMention discordGuildId channelId threadRouteNoReply)
                                                                        users

                                                            _ ->
                                                                users
                                                    )
                                                    (List.foldl
                                                        (\( userId, viewerGuildOrDmId ) users ->
                                                            NonemptyDict.updateIfExists
                                                                userId
                                                                (LocalState.incrementLastViewedMessageBackend
                                                                    viewerGuildOrDmId
                                                                    newMessage
                                                                )
                                                                users
                                                        )
                                                        model2.users
                                                        viewers
                                                    )
                                                    usersMentioned
                                            , pendingDiscordCreateMessages =
                                                SeqDict.remove ( discordMessage.author.id, threadOrChannelId ) model2.pendingDiscordCreateMessages
                                            , sessions = sessions
                                          }
                                        , Command.batch
                                            [ case SeqDict.get ( discordMessage.author.id, threadOrChannelId ) model2.pendingDiscordCreateMessages of
                                                Just ( clientId, changeId, timezone ) ->
                                                    Command.batch
                                                        [ LocalChangeResponse
                                                            changeId
                                                            (Local_Discord_SendMessage
                                                                discordMessage.timestamp
                                                                timezone
                                                                guildOrDmId
                                                                (RichText.toStringWithGetter
                                                                    timezone
                                                                    DiscordUserData.username
                                                                    False
                                                                    model2.discordUsers
                                                                    (LocalState.discordGuildChannelNames
                                                                        timezone
                                                                        (DiscordUserData.names
                                                                            (MembersAndOwner.membersAndOwner guild.membersAndOwner)
                                                                            model2.discordUsers
                                                                        )
                                                                        guild.channels
                                                                    )
                                                                    richText
                                                                    |> String.Nonempty.fromString
                                                                    |> Maybe.withDefault (NonemptyString ' ' "")
                                                                )
                                                                threadRoute
                                                                (SeqDict.map (\_ attachment -> Stored attachment.fileData) attachments)
                                                            )
                                                            |> Lamdera.sendToFrontend clientId
                                                        , Broadcast.toDiscordGuildChannelExcludingOne
                                                            clientId
                                                            discordGuildId
                                                            channelId
                                                            (Server_Discord_SendMessage
                                                                discordMessage.timestamp
                                                                guildOrDmId
                                                                (messageSender discordMessage.author model2)
                                                                richText
                                                                threadRoute
                                                                (SeqDict.map (\_ attachment -> Stored attachment.fileData) attachments)
                                                                stickers
                                                                |> ServerChange
                                                            )
                                                            model2
                                                        ]

                                                Nothing ->
                                                    Broadcast.toDiscordGuildChannel
                                                        discordGuildId
                                                        channelId
                                                        (Server_Discord_SendMessage
                                                            discordMessage.timestamp
                                                            guildOrDmId
                                                            (messageSender discordMessage.author model2)
                                                            richText
                                                            threadRoute
                                                            (SeqDict.map (\_ attachment -> Stored attachment.fileData) attachments)
                                                            stickers
                                                            |> ServerChange
                                                        )
                                                        model2
                                            , getUserAvatars model2.serverSecret model2.discordUsers [ discordMessage.author ]
                                            , Command.batch notificationCmds
                                            , embedCmds
                                            , logCmd
                                            ]
                                        )

                                    Err DiscordMessageAlreadyExists ->
                                        ( model, Command.none )

                Nothing ->
                    ( model, Command.none )

        _ ->
            ( model, Command.none )


{-| A new post in a guild forum arrives as a thread create event and nothing else. A post
in a normal channel would have arrived as a message in that channel, so this event is the
only chance we get to add the post to the forum it was posted in.

The post's text follows right after this as a message in the new thread. The text hangs off
the post's title the same way it does when a forum is reloaded, so the title has to be
added now or the text has nowhere to go.

Discord sends this event for threads the user is added to as well as for threads that were
just created, so a post we already have is left alone.

-}
handleForumPostCreated : Discord.Channel -> BackendModel -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleForumPostCreated thread model =
    case ( thread.guildId, thread.parentId, thread.name ) of
        ( Included guildId, Included (Just forumId), Included name ) ->
            case ( thread.ownerId, LocalState.getDiscordGuildAndChannel guildId forumId model ) of
                ( Included ownerId, Just ( guild, channel ) ) ->
                    if channel.isForum then
                        addForumPost
                            { guildId = guildId
                            , forumId = forumId
                            , threadId = thread.id
                            , name = Maybe.withDefault "Missing" name
                            , ownerId = ownerId
                            }
                            guild
                            channel
                            model

                    else
                        -- A thread in a normal channel is announced by a message in that
                        -- channel instead, which is what the thread hangs off of there
                        ( model, Command.none )

                _ ->
                    ( model, Command.none )

        _ ->
            ( model, Command.none )


addForumPost :
    { guildId : Discord.Id Discord.GuildId
    , forumId : Discord.Id Discord.ChannelId
    , threadId : Discord.Id Discord.ChannelId
    , name : String
    , ownerId : Discord.Id Discord.UserId
    }
    -> DiscordBackendGuild
    -> DiscordBackendChannel
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
addForumPost post guild channel model =
    let
        createdAt : Time.Posix
        createdAt =
            discordIdCreatedAt post.threadId

        richText : Nonempty (RichText (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId))
        richText =
            RichText.fromDiscord post.name SeqDict.empty 0 Missing Missing model.discordCustomEmojis SeqDict.empty [] Missing

        message : Message ChannelMessageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId)
        message =
            Message.userTextMessageNoEmbeds createdAt post.ownerId richText SeqDict.empty NoReply SeqDict.empty
                |> UserTextMessage
    in
    -- A forum post's thread has the same id as the message the post hangs off of, the same
    -- as every other thread
    case
        LocalState.createDiscordChannelMessageBackend
            (Discord.idToUInt64 post.threadId |> Discord.idFromUInt64)
            message
            channel
    of
        Ok ( _, channel2 ) ->
            let
                model2 : BackendModel
                model2 =
                    { model
                        | discordGuilds =
                            SeqDict.insert
                                post.guildId
                                { guild | channels = SeqDict.insert post.forumId channel2 guild.channels }
                                model.discordGuilds
                    }

                ( sessions, notificationCmds ) =
                    Broadcast.discordGuildMessageNotification
                        SeqSet.empty
                        createdAt
                        post.ownerId
                        post.guildId
                        post.forumId
                        NoThread
                        message
                        (MembersAndOwner.membersAndOwner guild.membersAndOwner)
                        model2
            in
            ( { model2 | sessions = sessions }
            , Command.batch
                [ Broadcast.toDiscordGuildChannel
                    post.guildId
                    post.forumId
                    (Server_Discord_SendMessage
                        createdAt
                        (DiscordGuildOrDmId_Guild { currentUserId = post.ownerId, guildId = post.guildId, channelId = post.forumId })
                        (forumPostSender post.ownerId model2)
                        richText
                        (NoThreadWithMaybeMessage Nothing)
                        SeqDict.empty
                        SeqDict.empty
                        |> ServerChange
                    )
                    model2
                , Command.batch notificationCmds
                ]
            )

        Err DiscordMessageAlreadyExists ->
            -- We were added to a post we already have rather than told about a new one
            ( model, Command.none )


{-| A renamed forum post arrives as a thread update event. The post's title is a message
here, so renaming the post edits that message.

Discord sends this event for everything else that can change about a thread too, such as
being archived or having its tags changed, and for threads in normal channels, where the
name isn't a message of ours. Editing a message to the content it already has does nothing,
so all of those leave the forum alone without having to be told apart.

-}
handleForumPostRenamed :
    Discord.Channel
    -> Time.Posix
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleForumPostRenamed thread time model =
    case ( thread.guildId, thread.parentId, thread.name ) of
        ( Included guildId, Included (Just forumId), Included (Just name) ) ->
            case ( thread.ownerId, LocalState.getDiscordGuildAndChannel guildId forumId model ) of
                ( Included ownerId, Just ( _, channel ) ) ->
                    case
                        -- A thread in a normal channel has the same id as the message it hangs
                        -- off of, so without this the message would be mistaken for a title and
                        -- rewritten to the thread's name
                        if channel.isForum then
                            DiscordMessageLinks.second
                                (Discord.idToUInt64 thread.id |> Discord.idFromUInt64)
                                channel.linkedMessageIds

                        else
                            Nothing
                    of
                        Just messageId ->
                            let
                                richText : Nonempty (RichText (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId))
                                richText =
                                    RichText.fromDiscord name SeqDict.empty 0 Missing Missing model.discordCustomEmojis SeqDict.empty [] Missing
                            in
                            case
                                LocalState.discordEditMessageHelper
                                    time
                                    ownerId
                                    richText
                                    DoNotChangeAttachments
                                    (NoThreadWithMessage messageId)
                                    channel
                            of
                                Ok channel2 ->
                                    let
                                        model2 : BackendModel
                                        model2 =
                                            { model
                                                | discordGuilds =
                                                    SeqDict.updateIfExists
                                                        guildId
                                                        (LocalState.updateChannel (\_ -> channel2) forumId)
                                                        model.discordGuilds
                                            }
                                    in
                                    ( model2
                                    , Broadcast.toDiscordGuildChannel
                                        guildId
                                        forumId
                                        (Server_DiscordSendEditGuildMessage
                                            time
                                            ownerId
                                            guildId
                                            forumId
                                            (NoThreadWithMessage messageId)
                                            richText
                                            DoNotChangeAttachments
                                            |> ServerChange
                                        )
                                        model2
                                    )

                                Err () ->
                                    -- The title is already what the post is called
                                    ( model, Command.none )

                        Nothing ->
                            ( model, Command.none )

                _ ->
                    ( model, Command.none )

        _ ->
            ( model, Command.none )


{-| A deleted forum post arrives as a thread delete event. Deleting a post deletes
everything written in it too, so the post's title and the thread hanging off it both go,
unlike deleting the message a thread in a normal channel hangs off of.

Discord sends this for threads in normal channels as well, where the thread outlives the
message it hangs off of and there's nothing for us to do.

-}
handleForumPostDeleted : Discord.Channel -> BackendModel -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleForumPostDeleted thread model =
    case ( thread.guildId, thread.parentId ) of
        ( Included guildId, Included (Just forumId) ) ->
            case LocalState.getDiscordGuildAndChannel guildId forumId model of
                Just ( guild, channel ) ->
                    case
                        -- A thread in a normal channel has the same id as the message it hangs
                        -- off of, and that message outlives the thread, so without this it
                        -- would be deleted along with it
                        if channel.isForum then
                            DiscordMessageLinks.second
                                (Discord.idToUInt64 thread.id |> Discord.idFromUInt64)
                                channel.linkedMessageIds

                        else
                            Nothing
                    of
                        Just messageId ->
                            let
                                channel2 : DiscordBackendChannel
                                channel2 =
                                    case DiscordMessageArray.get messageId channel.messages of
                                        Just (UserTextMessage message) ->
                                            { channel
                                                | messages =
                                                    DiscordMessageArray.set
                                                        messageId
                                                        (DeletedMessage message.createdAt)
                                                        channel.messages
                                                , threads = SeqDict.remove messageId channel.threads
                                            }

                                        _ ->
                                            { channel | threads = SeqDict.remove messageId channel.threads }

                                model2 : BackendModel
                                model2 =
                                    { model
                                        | discordGuilds =
                                            SeqDict.insert
                                                guildId
                                                { guild | channels = SeqDict.insert forumId channel2 guild.channels }
                                                model.discordGuilds
                                    }
                            in
                            ( model2
                            , Broadcast.toDiscordGuildChannel
                                guildId
                                forumId
                                (Server_DiscordForumPostDeleted guildId forumId messageId |> ServerChange)
                                model2
                            )

                        Nothing ->
                            -- A post older than the ones we loaded, so there's no title of ours
                            -- for it to have come from
                            ( model, Command.none )

                Nothing ->
                    ( model, Command.none )

        _ ->
            ( model, Command.none )


forumPostSender : Discord.Id Discord.UserId -> BackendModel -> DiscordFrontendUser
forumPostSender userId model =
    case SeqDict.get userId model.discordUsers of
        Just discordUser ->
            User.discordUserDataToFrontendUser model.users discordUser

        Nothing ->
            { name = PersonName.fromStringLossy "Missing", icon = Nothing, color = RichText.defaultColor }


{-| When a snowflake id was created. The top bits of the id hold the number of milliseconds
that had passed since the start of 2015 when Discord handed the id out.
-}
discordIdCreatedAt : Discord.Id idType -> Time.Posix
discordIdCreatedAt id =
    Discord.idToUInt64 id
        |> UInt64.shiftRightZfBy 22
        |> UInt64.toFloat
        |> round
        |> (+) 1420070400000
        |> Time.millisToPosix


{-| How often `GatewayReconnectTick` fires while the backend is waiting to reopen a gateway
websocket. The wait is counted down in steps this size, so it's also the granularity (and the
latency) of a reconnect that isn't being backed off at all.
-}
gatewayReconnectTickInterval : Duration.Duration
gatewayReconnectTickInterval =
    Duration.second


websocketCreateHandle : String -> (Websocket.Connection -> msg) -> String -> Command restriction toMsg msg
websocketCreateHandle debugName msg url =
    let
        _ =
            Debug.log "websocket created" debugName
    in
    Websocket.createHandle msg url


websocketClose : (Time.Posix -> WebsocketClosedEvent) -> Websocket.Connection -> Task BackendOnly x WebsocketClosedEvent
websocketClose debugName connection =
    Websocket.close connection |> Task.andThen (\() -> Time.now |> Task.map debugName)


closeEventCodeToInt : Websocket.CloseEventCode -> Int
closeEventCodeToInt code =
    case code of
        Websocket.NormalClosure ->
            1000

        Websocket.GoingAway ->
            1001

        Websocket.ProtocolError ->
            1002

        Websocket.UnsupportedData ->
            1003

        Websocket.NoStatusReceived ->
            1005

        Websocket.AbnormalClosure ->
            1006

        Websocket.InvalidFramePayloadData ->
            1007

        Websocket.PolicyViolation ->
            1008

        Websocket.MessageTooBig ->
            1009

        Websocket.MissingExtension ->
            1010

        Websocket.InternalError ->
            1011

        Websocket.ServiceRestart ->
            1012

        Websocket.TryAgainLater ->
            1013

        Websocket.BadGateway ->
            1014

        Websocket.TlsHandshake ->
            1015

        Websocket.UnknownCode int ->
            int


discordUserWebsocketMsg : Discord.Id Discord.UserId -> Discord.Msg -> BackendModel -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
discordUserWebsocketMsg discordUserId discordMsg model =
    case SeqDict.get discordUserId model.discordUsers of
        Just (FullData userData) ->
            let
                ( discordModel2, outMsgs ) =
                    Discord.userUpdate userData.auth Discord.noIntents discordMsg userData.connection
            in
            List.foldl
                (\outMsg ( model2, cmds ) ->
                    case outMsg of
                        Discord.UserOutMsg_CloseAndReopenHandle connection delay reconnectTo ->
                            ( model2
                            , Task.perform
                                (WebsocketClosedByBackendForUser
                                    discordUserId
                                    (Just { delay = delay, gatewayUrl = reconnectTo })
                                )
                                (websocketClose (WebsocketClosed_CloseAndReopenForUser discordUserId) connection)
                                :: cmds
                            )

                        Discord.UserOutMsg_OpenHandle delay maybeResumeGatewayUrl ->
                            ( { model2
                                | pendingGatewayReconnects =
                                    SeqDict.insert
                                        discordUserId
                                        { delay = delay
                                        , gatewayUrl = Maybe.withDefault Discord.websocketGatewayUrl maybeResumeGatewayUrl
                                        }
                                        model2.pendingGatewayReconnects
                              }
                            , cmds
                            )

                        Discord.UserOutMsg_AuthenticationIsNoLongerValid ->
                            ( { model2
                                | discordUsers =
                                    SeqDict.insert
                                        discordUserId
                                        (NeedsAuthAgain
                                            { user = userData.user
                                            , icon = userData.icon
                                            , linkedTo = userData.linkedTo
                                            , linkedAt = userData.linkedAt
                                            }
                                        )
                                        model2.discordUsers
                              }
                            , Broadcast.toUser
                                Nothing
                                Nothing
                                userData.linkedTo
                                (Server_DiscordNeedsAuthAgain discordUserId |> ServerChange)
                                model2
                                :: cmds
                            )

                        Discord.UserOutMsg_SendWebsocketData connection data ->
                            ( model2
                            , Task.attempt (WebsocketSentDataForUser discordUserId) (Websocket.sendString connection data)
                                :: cmds
                            )

                        Discord.UserOutMsg_SendWebsocketDataWithDelay connection duration data ->
                            ( model2
                            , (Process.sleep duration
                                |> Task.andThen (\() -> Websocket.sendString connection data)
                                |> Task.attempt (WebsocketSentDataForUser discordUserId)
                              )
                                :: cmds
                            )

                        Discord.UserOutMsg_UserCreatedMessage _ message ->
                            let
                                ( model3, messageCmds ) =
                                    handleUserCreatedMessage
                                        (case discordMsg of
                                            Discord.GotWebsocketData data ->
                                                data

                                            Discord.WebsocketClosed data ->
                                                data.reason
                                        )
                                        message
                                        model2
                            in
                            ( model3, messageCmds ++ cmds )

                        Discord.UserOutMsg_UserDeletedGuildMessage discordGuildId discordChannelId messageId ->
                            let
                                ( model3, cmd2 ) =
                                    handleDiscordDeleteGuildMessage discordGuildId discordChannelId messageId model2
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_UserDeletedDmMessage discordChannelId messageId ->
                            let
                                ( model3, cmd2 ) =
                                    handleDiscordDeleteDmMessage discordChannelId messageId model2
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_UserEditedMessage edit ->
                            let
                                attachments : SeqDict (Id FileId) { fileData : FileData, isSpoilered : Bool }
                                attachments =
                                    messageToFileData edit model2.discordAttachments
                            in
                            case
                                ( SeqDict.size attachments == List.length (attachmentsIncludingForwarded edit)
                                , List.Nonempty.fromList (attachmentsIncludingForwarded edit)
                                )
                            of
                                ( False, Just nonempty ) ->
                                    ( model2
                                    , Task.perform
                                        (DiscordMessageUpdate_AttachmentsUploaded edit)
                                        (nonemptyTaskSequence (List.Nonempty.map (loadMessageAttachment model2.serverSecret) nonempty))
                                        :: cmds
                                    )

                                _ ->
                                    let
                                        ( model3, cmd2 ) =
                                            handleEditMessage edit attachments model2
                                    in
                                    ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_FailedToParseWebsocketMessage error ->
                            let
                                _ =
                                    Debug.log "gateway error" (Json.Decode.errorToString error)
                            in
                            ( model2
                            , Task.perform
                                (GotTimeForFailedToParseDiscordWebsocket
                                    (case discordMsg of
                                        Discord.GotWebsocketData text ->
                                            Json.Decode.decodeString (Json.Decode.field "t" Json.Decode.string) text
                                                |> Result.toMaybe

                                        Discord.WebsocketClosed _ ->
                                            Just "Websocket closed"
                                    )
                                    (Json.Decode.errorToString error)
                                )
                                Time.now
                                :: cmds
                            )

                        Discord.UserOutMsg_ThreadCreatedOrUserAddedToThread thread ->
                            let
                                ( model3, cmd2 ) =
                                    handleForumPostCreated thread model2
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_ThreadUpdated thread ->
                            -- The event says nothing about when the thread was changed, and
                            -- renaming a post edits the message its title is
                            ( model2
                            , Task.perform (GotTimeForDiscordForumPostRenamed thread) Time.now :: cmds
                            )

                        Discord.UserOutMsg_ThreadDeleted thread ->
                            let
                                ( model3, cmd2 ) =
                                    handleForumPostDeleted thread model2
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_UserAddedReaction reaction ->
                            let
                                ( model3, cmd2 ) =
                                    addOrRemoveDiscordReaction True reaction model2
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_UserRemovedReaction reaction ->
                            let
                                ( model3, cmd2 ) =
                                    addOrRemoveDiscordReaction False reaction model2
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_AllReactionsRemoved reactionRemoveAll ->
                            let
                                ( model3, cmd2 ) =
                                    handleDiscordRemoveAllReactions reactionRemoveAll model2
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_ReactionsRemoveForEmoji reactionRemoveEmoji ->
                            let
                                ( model3, cmd2 ) =
                                    handleDiscordRemoveReactionForEmoji reactionRemoveEmoji model2
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_ListGuildMembersResponse chunkData ->
                            let
                                ( model3, cmd2 ) =
                                    handleListGuildMembersResponse chunkData model2
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_ReadyData readyData ->
                            if readyData.user.id == discordUserId then
                                let
                                    ( model3, leftGuildsCmd ) =
                                        removeFromGuildsMissingFromReady discordUserId readyData.guilds model2

                                    catchUpCmd : Command BackendOnly ToFrontend BackendMsg
                                    catchUpCmd =
                                        if userData.markEverythingAsViewedOnceLoaded then
                                            -- Just linked, so there's nothing to catch up on
                                            Command.none

                                        else
                                            -- Before syncChannelsFromReady so it can tell which channels are new
                                            catchUpAfterReady discordUserId (Discord.userToken userData.auth) readyData model3

                                    ( model4, channelsCmd ) =
                                        syncChannelsFromReady discordUserId readyData.guilds model3

                                    ( model5, readyCmd ) =
                                        handleReadyData userData.linkedTo (Discord.userToken userData.auth) readyData model4
                                in
                                ( model5
                                , leftGuildsCmd
                                    :: channelsCmd
                                    :: catchUpCmd
                                    :: readyCmd
                                    :: cmds
                                )

                            else
                                -- Not this account's READY, so it says nothing about what this account
                                -- missed. Effect.Test hands what's sent on one websocket to the
                                -- listeners of all of them, which is how this happens in the tests.
                                let
                                    ( model3, readyCmd ) =
                                        handleReadyData userData.linkedTo (Discord.userToken userData.auth) readyData model2
                                in
                                ( model3, readyCmd :: cmds )

                        Discord.UserOutMsg_SupplementalReadyData readySupplementalData ->
                            let
                                ( model3, cmd2 ) =
                                    handleReadySupplementalData readySupplementalData model2
                            in
                            ( model3, Command.batch cmd2 :: cmds )

                        Discord.UserOutMsg_ChannelCreated channel ->
                            let
                                ( model3, cmd2 ) =
                                    handleChannelCreated discordUserId channel model2
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_ChannelRecipientRemoved channelId removedUserId ->
                            let
                                ( model3, cmd2 ) =
                                    handleChannelRecipientRemoved channelId removedUserId model2
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_TypingStarted typingStart ->
                            let
                                ( model3, cmd2 ) =
                                    handleTypingStarted typingStart model2
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_EmbeddedActivityUpdateV2 embeddedActivityUpdateV2 ->
                            let
                                ( model3, cmd2 ) =
                                    case embeddedActivityUpdateV2.location.guildId of
                                        Included guildId ->
                                            case SeqDict.get guildId model2.discordGuilds of
                                                Just guild ->
                                                    let
                                                        ( discordUsers, guild3, users2 ) =
                                                            List.foldl
                                                                (\participant ( dict, guild2, users ) ->
                                                                    case participant.member of
                                                                        Included member ->
                                                                            ( addDiscordUserData
                                                                                (Discord.userToPartialUser member.user)
                                                                                dict
                                                                            , { guild2
                                                                                | membersAndOwner =
                                                                                    MembersAndOwner.addOrUpdateMember
                                                                                        participant.userId
                                                                                        { joinedAt = Just member.joinedAt
                                                                                        , roles = SeqSet.fromList member.roles
                                                                                        }
                                                                                        guild2.membersAndOwner
                                                                              }
                                                                            , member.user :: users
                                                                            )

                                                                        Missing ->
                                                                            ( dict, guild2, users )
                                                                )
                                                                ( model2.discordUsers, guild, [] )
                                                                embeddedActivityUpdateV2.participants
                                                    in
                                                    ( { model2
                                                        | discordUsers = discordUsers
                                                        , discordGuilds =
                                                            SeqDict.insert guildId guild3 model2.discordGuilds
                                                      }
                                                    , getUserAvatars model2.serverSecret model2.discordUsers users2
                                                    )

                                                Nothing ->
                                                    ( model2, Command.none )

                                        Missing ->
                                            let
                                                ( discordUsers, users2 ) =
                                                    List.foldl
                                                        (\participant ( dict, users ) ->
                                                            case participant.member of
                                                                Included member ->
                                                                    ( addDiscordUserData
                                                                        (Discord.userToPartialUser member.user)
                                                                        dict
                                                                    , member.user :: users
                                                                    )

                                                                Missing ->
                                                                    ( dict, users )
                                                        )
                                                        ( model2.discordUsers, [] )
                                                        embeddedActivityUpdateV2.participants
                                            in
                                            ( { model2 | discordUsers = discordUsers }
                                            , getUserAvatars model2.serverSecret model2.discordUsers users2
                                            )
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_GuildMemberAddEvent guildId guildMember ->
                            let
                                ( model3, cmd2 ) =
                                    handleGuildMemberUpdate guildId guildMember model2
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_GuildBanAdd guildBanAdd ->
                            ( model2, Task.perform (GotTimeForDiscordGuildBan guildBanAdd) Time.now :: cmds )

                        Discord.UserOutMsg_GuildMemberRemoveEvent guildId userId ->
                            ( case SeqDict.get guildId model2.discordGuilds of
                                Just guild ->
                                    { model2
                                        | discordGuilds =
                                            SeqDict.insert
                                                guildId
                                                { guild
                                                    | membersAndOwner =
                                                        MembersAndOwner.removeMember userId guild.membersAndOwner
                                                }
                                                model2.discordGuilds
                                    }

                                Nothing ->
                                    model2
                            , cmds
                            )

                        Discord.UserOutMsg_GuildMemberUpdateEvent guildMemberUpdate ->
                            let
                                ( model3, cmd2 ) =
                                    handleGuildMemberUpdate guildMemberUpdate.guildId guildMemberUpdate model2
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_VoiceStateUpdate voiceStateUpdate ->
                            let
                                ( model3, cmd2 ) =
                                    case ( voiceStateUpdate.guildId, voiceStateUpdate.member ) of
                                        ( Included (Just guildId), Included member ) ->
                                            handleGuildMemberUpdate guildId member model2

                                        _ ->
                                            ( model2, Command.none )
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_JoinedOrCreatedGuild gatewayGuild ->
                            let
                                ( model3, cmd2 ) =
                                    handleJoinOrCreateGuild discordUserId gatewayGuild model2
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_ChannelUpdated channel ->
                            let
                                ( model3, cmd2 ) =
                                    handleChannelUpdated discordUserId channel model2
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_ChannelDeleted channel ->
                            let
                                ( model3, cmd2 ) =
                                    handleChannelDeleted channel model2
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_GuildUpdate guildUpdate ->
                            let
                                ( model3, cmd2 ) =
                                    handleGuildUpdate guildUpdate model2
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_LeftOrDeletedGuild guildId ->
                            let
                                ( model3, cmd2 ) =
                                    handleLeftOrDeletedGuild discordUserId guildId model2
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_GuildRoleUpdate roleUpdate ->
                            let
                                ( model3, cmd2 ) =
                                    handleGuildRoleUpdate roleUpdate model2
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_GuildEmojisUpdate emojisUpdate ->
                            let
                                ( model3, cmd2 ) =
                                    handleGuildEmojisUpdate userData.linkedTo emojisUpdate model2
                            in
                            ( model3, cmd2 :: cmds )

                        Discord.UserOutMsg_ChannelPinsUpdate _ ->
                            ( model2, cmds )

                        Discord.UserOutMsg_UserUpdate user ->
                            ( { model2
                                | discordUsers =
                                    addDiscordUserData
                                        (Discord.userToPartialUser user)
                                        model2.discordUsers
                              }
                            , getUserAvatars model2.serverSecret model2.discordUsers [ user ] :: cmds
                            )

                        Discord.UserOutMsg_GuildScheduledEventUserAdd _ ->
                            ( model2, cmds )

                        Discord.UserOutMsg_GuildScheduledEventUserRemove _ ->
                            ( model2, cmds )
                )
                ( { model
                    | discordUsers =
                        SeqDict.insert
                            discordUserId
                            (FullData { userData | connection = discordModel2 })
                            model.discordUsers
                  }
                , []
                )
                outMsgs
                |> Tuple.mapSecond Command.batch

        _ ->
            ( model, Command.none )


handleJoinOrCreateGuild :
    Discord.Id Discord.UserId
    -> Discord.GatewayGuild
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleJoinOrCreateGuild discordUserId gatewayGuild model =
    let
        discordGuilds : SeqDict (Discord.Id Discord.GuildId) DiscordBackendGuild
        discordGuilds =
            addDiscordGuild model.discordStickers model.discordCustomEmojis [] gatewayGuild model.discordGuilds
    in
    case SeqDict.get gatewayGuild.properties.id model.discordGuilds of
        Just guild ->
            -- Subscribing to a guild's threads can make Discord send the guild again. That isn't
            -- a join, so loading it as one would mark everything in it as read.
            case MembersAndOwner.isMember discordUserId guild.membersAndOwner of
                IsMember ->
                    ( { model | discordGuilds = discordGuilds }, Command.none )

                IsOwner ->
                    ( { model | discordGuilds = discordGuilds }, Command.none )

                IsNotMember ->
                    ( { model | discordGuilds = discordGuilds }
                    , loadJoinedOrCreatedGuildData model.serverSecret discordUserId gatewayGuild
                    )

        Nothing ->
            ( { model | discordGuilds = discordGuilds }
            , loadJoinedOrCreatedGuildData model.serverSecret discordUserId gatewayGuild
            )


loadJoinedOrCreatedGuildData :
    SecretId ServerSecret
    -> Discord.Id Discord.UserId
    -> Discord.GatewayGuild
    -> Command BackendOnly ToFrontend BackendMsg
loadJoinedOrCreatedGuildData secretKey discordUserId gatewayGuild =
    getDiscordGuildData secretKey gatewayGuild
        |> Task.map (\( _, guildData ) -> Ok guildData)
        |> Task.onError (\error -> Err error |> Task.succeed)
        |> Task.andThen (\result -> Task.map (Tuple.pair result) Time.now)
        |> Task.perform
            (\( result, time ) ->
                DiscordGotDataForJoinedOrCreatedGuild
                    discordUserId
                    gatewayGuild.properties.id
                    time
                    result
            )


handleChannelUpdated :
    Discord.Id Discord.UserId
    -> Discord.Channel
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleChannelUpdated discordUserId channel model =
    case channel.guildId of
        Missing ->
            ( model, Command.none )

        Included guildId ->
            if channel.type_ == Discord.GuildCategory then
                handleCategoryCreatedOrUpdated guildId channel model

            else if Discord.channelIsObfuscated channel then
                handleObfuscatedChannel discordUserId guildId channel model

            else
                handleChannelUpdatedHelper guildId channel model


handleChannelUpdatedHelper :
    Discord.Id Discord.GuildId
    -> Discord.Channel
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleChannelUpdatedHelper guildId channel model =
    case LocalState.getDiscordGuildAndChannel guildId channel.id model of
        Just ( guild, existingChannel ) ->
            let
                updatedChannel : DiscordBackendChannel
                updatedChannel =
                    { existingChannel
                        | name =
                            case channel.name of
                                Included (Just name) ->
                                    ChannelName.fromStringLossy name

                                _ ->
                                    existingChannel.name
                        , description =
                            LocalState.discordTopicToDescription
                                channel.topic
                                existingChannel.description
                        , permissionOverwrites =
                            case channel.permissionOverwrites of
                                Missing ->
                                    existingChannel.permissionOverwrites

                                Included permissions ->
                                    permissions
                        , position = channelPosition channel existingChannel.position
                        , parentId = channelParentId channel existingChannel.parentId
                    }

                model2 : BackendModel
                model2 =
                    { model
                        | discordGuilds =
                            SeqDict.insert
                                guildId
                                { guild | channels = SeqDict.insert channel.id updatedChannel guild.channels }
                                model.discordGuilds
                    }
            in
            ( model2
              -- Broadcast against the updated model so recipients are resolved with the
              -- new overwrites: users who just lost access are excluded.
            , Command.batch
                [ Broadcast.toDiscordGuildChannel
                    guildId
                    channel.id
                    (Server_DiscordUpdateChannel
                        guildId
                        channel.id
                        channel.name
                        channel.topic
                        updatedChannel.permissionOverwrites
                        updatedChannel.position
                        updatedChannel.parentId
                        |> ServerChange
                    )
                    model2
                , if existingChannel.parentId == updatedChannel.parentId then
                    Command.none

                  else
                    sendChannelCategory guildId channel.id guild updatedChannel model2
                ]
            )

        Nothing ->
            ( model, Command.none )


{-| Someone who can see a channel that was just created in, or moved into, a category might not
have that category yet, since they're only sent categories they can see a channel in.
-}
sendChannelCategory :
    Discord.Id Discord.GuildId
    -> Discord.Id Discord.ChannelId
    -> DiscordBackendGuild
    -> DiscordBackendChannel
    -> BackendModel
    -> Command BackendOnly ToFrontend BackendMsg
sendChannelCategory guildId channelId guild channel model =
    case channel.parentId of
        Just parentId ->
            case SeqDict.get parentId guild.categories of
                Just category ->
                    Broadcast.toDiscordGuildChannel
                        guildId
                        channelId
                        (Server_DiscordUpdateCategory guildId parentId category |> ServerChange)
                        model

                Nothing ->
                    Command.none

        Nothing ->
            Command.none


handleCategoryCreatedOrUpdated :
    Discord.Id Discord.GuildId
    -> Discord.Channel
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleCategoryCreatedOrUpdated guildId channel model =
    case SeqDict.get guildId model.discordGuilds of
        Just guild ->
            let
                categories2 : SeqDict (Discord.Id Discord.ChannelId) DiscordCategory
                categories2 =
                    updateCategory channel guild.categories
            in
            case SeqDict.get channel.id categories2 of
                Just category ->
                    if SeqDict.get channel.id guild.categories == Just category then
                        ( model, Command.none )

                    else
                        let
                            model2 : BackendModel
                            model2 =
                                { model
                                    | discordGuilds =
                                        SeqDict.insert guildId { guild | categories = categories2 } model.discordGuilds
                                }
                        in
                        ( model2
                        , Broadcast.toDiscordGuildCategory
                            guildId
                            channel.id
                            (Server_DiscordUpdateCategory guildId channel.id category |> ServerChange)
                            model2
                        )

                Nothing ->
                    ( model, Command.none )

        Nothing ->
            ( model, Command.none )


{-| Discord sends an account a placeholder for a guild channel it can't view (see
`Discord.channelIsObfuscated`). Other linked accounts may still see the channel, so the placeholder's
name, topic and permission overwrites must not replace the real ones we have. What it does tell us
is that this account can't view the channel, so it gets a member overwrite denying View Channel,
and where the channel sits, since position and parent\_id are real. Once the account can view the
channel again, Discord sends a CHANNEL\_UPDATE with the real overwrites, which replaces this one.

A channel we don't have yet is left to `handleChannelCreated`, since a later CHANNEL\_UPDATE can
only fill in a channel we already hold.

-}
handleObfuscatedChannel :
    Discord.Id Discord.UserId
    -> Discord.Id Discord.GuildId
    -> Discord.Channel
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleObfuscatedChannel discordUserId guildId discordChannel model =
    case LocalState.getDiscordGuildAndChannel guildId discordChannel.id model of
        Just ( guild, channel ) ->
            let
                noPermissions : Discord.Permissions
                noPermissions =
                    Discord.noPermissions

                updatedChannel : DiscordBackendChannel
                updatedChannel =
                    { channel
                        | permissionOverwrites =
                            { id = Discord.RoleOrUserId_UserId discordUserId
                            , allow = noPermissions
                            , deny = { noPermissions | viewChannel = True }
                            }
                                :: List.filter
                                    (\overwrite -> overwrite.id /= Discord.RoleOrUserId_UserId discordUserId)
                                    channel.permissionOverwrites
                        , position = channelPosition discordChannel channel.position
                        , parentId = channelParentId discordChannel channel.parentId
                    }
            in
            if updatedChannel == channel then
                ( model, Command.none )

            else
                let
                    model2 : BackendModel
                    model2 =
                        { model
                            | discordGuilds =
                                SeqDict.insert
                                    guildId
                                    { guild | channels = SeqDict.insert discordChannel.id updatedChannel guild.channels }
                                    model.discordGuilds
                        }
                in
                ( model2
                , Command.batch
                    [ Broadcast.toDiscordGuildChannel
                        guildId
                        discordChannel.id
                        (Server_DiscordUpdateChannel
                            guildId
                            discordChannel.id
                            Missing
                            Missing
                            updatedChannel.permissionOverwrites
                            updatedChannel.position
                            updatedChannel.parentId
                            |> ServerChange
                        )
                        model2
                    , if channel.parentId == updatedChannel.parentId then
                        Command.none

                      else
                        sendChannelCategory guildId discordChannel.id guild updatedChannel model2
                    ]
                )

        Nothing ->
            ( model, Command.none )


{-| A DM getting closed in Discord also comes through as a CHANNEL\_DELETE, but that only hides it
from that user's DM list, so DMs are left alone.
-}
handleChannelDeleted : Discord.Channel -> BackendModel -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleChannelDeleted channel model =
    case channel.guildId of
        Missing ->
            ( model, Command.none )

        Included guildId ->
            case LocalState.getDiscordGuildAndChannel guildId channel.id model of
                Just ( guild, _ ) ->
                    ( { model
                        | discordGuilds =
                            SeqDict.insert
                                guildId
                                { guild | channels = SeqDict.remove channel.id guild.channels }
                                model.discordGuilds
                      }
                      -- This has to happen before the channel is removed, otherwise there's nobody
                      -- left to send it to.
                    , Broadcast.toDiscordGuildChannel
                        guildId
                        channel.id
                        (Server_DiscordChannelDeleted guildId channel.id |> ServerChange)
                        model
                    )

                Nothing ->
                    case SeqDict.get guildId model.discordGuilds of
                        Just guild ->
                            if SeqDict.member channel.id guild.categories then
                                ( { model
                                    | discordGuilds =
                                        SeqDict.insert
                                            guildId
                                            { guild | categories = SeqDict.remove channel.id guild.categories }
                                            model.discordGuilds
                                  }
                                , Broadcast.toDiscordGuildCategory
                                    guildId
                                    channel.id
                                    (Server_DiscordCategoryDeleted guildId channel.id |> ServerChange)
                                    model
                                )

                            else
                                ( model, Command.none )

                        Nothing ->
                            ( model, Command.none )


{-| One of our linked Discord accounts left a guild, was removed from it, or the guild
itself got deleted. Discord doesn't tell us which of those happened, only that the account
can't see the guild anymore.
-}
handleLeftOrDeletedGuild :
    Discord.Id Discord.UserId
    -> Discord.Id Discord.GuildId
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleLeftOrDeletedGuild discordUserId guildId model =
    case SeqDict.get guildId model.discordGuilds of
        Just guild ->
            let
                broadcast : Command BackendOnly ToFrontend BackendMsg
                broadcast =
                    -- This has to happen before the guild is removed, otherwise there's nobody
                    -- left to send it to.
                    Broadcast.toDiscordGuild
                        guildId
                        (Server_DiscordGuildLeftOrDeleted discordUserId guildId |> ServerChange)
                        model
            in
            case MembersAndOwner.isMember discordUserId guild.membersAndOwner of
                IsOwner ->
                    -- The owner of a guild can't leave it, so the guild must have been deleted
                    -- and it's gone for everyone else too.
                    ( { model | discordGuilds = SeqDict.remove guildId model.discordGuilds }, broadcast )

                _ ->
                    let
                        guild2 : DiscordBackendGuild
                        guild2 =
                            { guild
                                | membersAndOwner =
                                    MembersAndOwner.removeMember discordUserId guild.membersAndOwner
                            }
                    in
                    ( { model
                        | discordGuilds =
                            if hasLinkedDiscordUser guild2.membersAndOwner model then
                                SeqDict.insert guildId guild2 model.discordGuilds

                            else
                                -- No account is left that could see the guild, so there's no point
                                -- in holding onto it.
                                SeqDict.remove guildId model.discordGuilds
                      }
                    , broadcast
                    )

        Nothing ->
            ( model, Command.none )


{-| READY lists every guild the account is in, so a guild it was a member of that isn't listed was
left, or the account was removed from it, while we couldn't resume the gateway session.

Only the membership is removed. If that leaves nobody linked who can see the guild, HourlyUpdate
deletes it after its usual grace period. A guild the account owns is left alone, since READY can't
tell us whether it was deleted or handed to someone else first.

-}
removeFromGuildsMissingFromReady :
    Discord.Id Discord.UserId
    -> List Discord.GatewayGuild
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
removeFromGuildsMissingFromReady discordUserId readyGuilds model =
    let
        readyGuildIds : SeqSet (Discord.Id Discord.GuildId)
        readyGuildIds =
            List.map (\guild -> guild.properties.id) readyGuilds |> SeqSet.fromList
    in
    SeqDict.foldl
        (\guildId guild ( model2, cmds ) ->
            if SeqSet.member guildId readyGuildIds then
                ( model2, cmds )

            else
                case MembersAndOwner.isMember discordUserId guild.membersAndOwner of
                    IsMember ->
                        ( { model2
                            | discordGuilds =
                                SeqDict.insert
                                    guildId
                                    { guild | membersAndOwner = MembersAndOwner.removeMember discordUserId guild.membersAndOwner }
                                    model2.discordGuilds
                          }
                        , Broadcast.toDiscordGuild
                            guildId
                            (Server_DiscordGuildLeftOrDeleted discordUserId guildId |> ServerChange)
                            model2
                            :: cmds
                        )

                    IsOwner ->
                        ( model2, cmds )

                    IsNotMember ->
                        ( model2, cmds )
        )
        ( model, [] )
        model.discordGuilds
        |> Tuple.mapSecond Command.batch


{-| Brings the channels of guilds we already had up to date with READY, for when the gateway
couldn't resume and the CHANNEL\_CREATE and CHANNEL\_UPDATE events in between were lost. A guild
READY only sent the changes of is skipped, since its channel list isn't complete.

Channels missing from READY aren't deleted. That would throw away their history on the strength of
something not being there, so it's left to a CHANNEL\_DELETE.

-}
syncChannelsFromReady :
    Discord.Id Discord.UserId
    -> List Discord.GatewayGuild
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
syncChannelsFromReady discordUserId readyGuilds model =
    List.foldl
        (\readyGuild ( model2, cmds ) ->
            case ( readyGuild.dataMode, SeqDict.get readyGuild.properties.id model2.discordGuilds ) of
                ( "full", Just guild ) ->
                    List.foldl
                        (\readyChannel ( model3, cmds2 ) ->
                            let
                                channel : Discord.Channel
                                channel =
                                    { readyChannel | guildId = Included readyGuild.properties.id }
                            in
                            if channel.type_ == Discord.GuildCategory then
                                let
                                    ( model4, cmd ) =
                                        handleCategoryCreatedOrUpdated readyGuild.properties.id channel model3
                                in
                                ( model4, cmd :: cmds2 )

                            else
                                case ( addDiscordChannel channel, SeqDict.get channel.id guild.channels ) of
                                    ( Just _, Just existingChannel ) ->
                                        let
                                            ( updatedModel, cmd ) =
                                                handleChannelUpdated discordUserId channel model3
                                        in
                                        case LocalState.getDiscordGuildAndChannel readyGuild.properties.id channel.id updatedModel of
                                            Just ( _, updatedChannel ) ->
                                                if
                                                    (updatedChannel.name == existingChannel.name)
                                                        && (updatedChannel.description == existingChannel.description)
                                                        && (updatedChannel.permissionOverwrites == existingChannel.permissionOverwrites)
                                                        && (updatedChannel.position == existingChannel.position)
                                                        && (updatedChannel.parentId == existingChannel.parentId)
                                                then
                                                    ( model3, cmds2 )

                                                else
                                                    ( updatedModel, cmd :: cmds2 )

                                            Nothing ->
                                                ( model3, cmds2 )

                                    ( Just _, Nothing ) ->
                                        let
                                            ( model4, cmd ) =
                                                handleChannelCreated discordUserId channel model3
                                        in
                                        ( model4, cmd :: cmds2 )

                                    ( Nothing, _ ) ->
                                        ( model3, cmds2 )
                        )
                        ( model2, cmds )
                        readyGuild.channels

                _ ->
                    ( model2, cmds )
        )
        ( model, [] )
        readyGuilds
        |> Tuple.mapSecond Command.batch


{-| Where to look for messages sent while the gateway couldn't resume, and the newest message
we already have there.
-}
type alias CatchUpTarget =
    { channelId : Discord.Id Discord.ChannelId
    , guildId : Maybe (Discord.Id Discord.GuildId)
    , since : Maybe (Discord.Id Discord.MessageId)
    }


{-| READY says what the newest message in each channel, active thread and DM is. Wherever that's
newer than the newest one we have, the messages in between are fetched and then added as though
they had just arrived (see `handleCatchUpMessages`), so they're broadcast and notified about the
same way they would have been had the session resumed.

Guilds and DMs that are new to us aren't included, since `handleReadyData` loads those. This needs
the model from before `syncChannelsFromReady` to tell which channels are new.

-}
catchUpAfterReady :
    Discord.Id Discord.UserId
    -> Discord.Authentication
    -> Discord.ReadyData
    -> BackendModel
    -> Command BackendOnly ToFrontend BackendMsg
catchUpAfterReady discordUserId authentication readyData model =
    let
        guildTargets : List CatchUpTarget
        guildTargets =
            List.concatMap
                (\readyGuild ->
                    case SeqDict.get readyGuild.properties.id model.discordGuilds of
                        Just guild ->
                            List.filterMap
                                (\readyChannel ->
                                    case ( SeqDict.get readyChannel.id guild.channels, addDiscordChannel readyChannel ) of
                                        ( Just channel, _ ) ->
                                            -- A channel we have no messages for at all was never loaded for
                                            -- this guild, so everything in it would count as new
                                            case latestLinkedMessageId channel.linkedMessageIds of
                                                Just latest ->
                                                    if
                                                        channel.isForum
                                                            || Discord.channelIsObfuscated readyChannel
                                                            || not (LocalState.canViewDiscordChannel readyGuild.properties.id channel guild discordUserId)
                                                    then
                                                        Nothing

                                                    else
                                                        catchUpTarget readyChannel.id (Just readyGuild.properties.id) (Just latest) readyChannel.lastMessageId

                                                Nothing ->
                                                    Nothing

                                        ( Nothing, Just newChannel ) ->
                                            -- Created while we were away, so `syncChannelsFromReady` adds it
                                            if newChannel.isForum || not (LocalState.canViewDiscordChannel readyGuild.properties.id newChannel guild discordUserId) then
                                                Nothing

                                            else
                                                catchUpTarget readyChannel.id (Just readyGuild.properties.id) Nothing readyChannel.lastMessageId

                                        ( Nothing, Nothing ) ->
                                            Nothing
                                )
                                readyGuild.channels

                        Nothing ->
                            []
                )
                readyData.guilds

        threadTargets : List CatchUpTarget
        threadTargets =
            List.concatMap
                (\readyGuild ->
                    case SeqDict.get readyGuild.properties.id model.discordGuilds of
                        Just guild ->
                            List.filterMap
                                (\thread ->
                                    case thread.parentId of
                                        Included (Just parentId) ->
                                            case ( SeqDict.get parentId guild.channels, List.Extra.find (\readyChannel -> readyChannel.id == parentId) readyGuild.channels ) of
                                                ( Just channel, _ ) ->
                                                    if LocalState.canViewDiscordChannel readyGuild.properties.id channel guild discordUserId then
                                                        catchUpThreadTarget readyGuild.properties.id channel thread

                                                    else
                                                        Nothing

                                                ( Nothing, Just readyChannel ) ->
                                                    case addDiscordChannel readyChannel of
                                                        Just newChannel ->
                                                            if LocalState.canViewDiscordChannel readyGuild.properties.id newChannel guild discordUserId then
                                                                catchUpTarget thread.id (Just readyGuild.properties.id) Nothing thread.lastMessageId

                                                            else
                                                                Nothing

                                                        Nothing ->
                                                            Nothing

                                                ( Nothing, Nothing ) ->
                                                    Nothing

                                        Included Nothing ->
                                            Nothing

                                        Missing ->
                                            Nothing
                                )
                                readyGuild.threads

                        Nothing ->
                            []
                )
                readyData.guilds

        dmTargets : List CatchUpTarget
        dmTargets =
            case readyData.privateChannels of
                Included privateChannels ->
                    List.filterMap
                        (\privateChannel ->
                            case SeqDict.get privateChannel.id model.discordDmChannels of
                                Just dmChannel ->
                                    case latestLinkedMessageId dmChannel.linkedMessageIds of
                                        Just latest ->
                                            catchUpTarget
                                                (Discord.idToUInt64 privateChannel.id |> Discord.idFromUInt64)
                                                Nothing
                                                (Just latest)
                                                (Included privateChannel.lastMessageId)

                                        Nothing ->
                                            Nothing

                                Nothing ->
                                    Nothing
                        )
                        privateChannels

                Missing ->
                    []
    in
    case guildTargets ++ threadTargets ++ dmTargets of
        [] ->
            Command.none

        targets ->
            -- Threads come after the channels they hang off of so that a thread started while we
            -- were away finds the message it was started from.
            List.map
                (\target ->
                    getMessagesSince model.serverSecret authentication target.channelId target.since
                        |> Task.map
                            (\messages ->
                                case target.guildId of
                                    Just guildId ->
                                        -- Messages fetched over REST don't say which guild they're in
                                        List.map (\message -> { message | guildId = Included guildId }) messages

                                    Nothing ->
                                        messages
                            )
                )
                targets
                |> Task.sequence
                |> Task.andThen
                    (\messages ->
                        let
                            messages2 : List Discord.Message
                            messages2 =
                                List.concat messages
                        in
                        uploadAttachmentsForMessages model messages2
                            |> Task.map (GotDiscordCatchUpMessages messages2)
                    )
                |> Task.perform identity


catchUpTarget :
    Discord.Id Discord.ChannelId
    -> Maybe (Discord.Id Discord.GuildId)
    -> Maybe (Discord.Id Discord.MessageId)
    -> OptionalData (Maybe (Discord.Id Discord.MessageId))
    -> Maybe CatchUpTarget
catchUpTarget channelId guildId since lastMessageId =
    case lastMessageId of
        Included (Just lastMessageId2) ->
            if isNewerMessageId lastMessageId2 since then
                Just { channelId = channelId, guildId = guildId, since = since }

            else
                Nothing

        Included Nothing ->
            Nothing

        Missing ->
            Nothing


{-| A thread hanging off a message we have, or off a message newer than all of the ones we have
in its channel (so one sent while we were away), is caught up on. A thread whose starting message
we don't have would only have its messages thrown away.
-}
catchUpThreadTarget :
    Discord.Id Discord.GuildId
    -> DiscordBackendChannel
    -> Discord.Channel
    -> Maybe CatchUpTarget
catchUpThreadTarget guildId channel thread =
    let
        threadMessageId : Discord.Id Discord.MessageId
        threadMessageId =
            Discord.idToUInt64 thread.id |> Discord.idFromUInt64
    in
    case DiscordMessageLinks.second threadMessageId channel.linkedMessageIds of
        Just channelMessageIndex ->
            catchUpTarget
                thread.id
                (Just guildId)
                (case SeqDict.get channelMessageIndex channel.threads of
                    Just existingThread ->
                        latestLinkedMessageId existingThread.linkedMessageIds

                    Nothing ->
                        Nothing
                )
                thread.lastMessageId

        Nothing ->
            case latestLinkedMessageId channel.linkedMessageIds of
                Just latest ->
                    if not channel.isForum && isNewerMessageId threadMessageId (Just latest) then
                        catchUpTarget thread.id (Just guildId) Nothing thread.lastMessageId

                    else
                        Nothing

                Nothing ->
                    Nothing


isNewerMessageId : Discord.Id Discord.MessageId -> Maybe (Discord.Id Discord.MessageId) -> Bool
isNewerMessageId messageId maybeLatest =
    case maybeLatest of
        Just latest ->
            UInt64.compare (Discord.idToUInt64 messageId) (Discord.idToUInt64 latest) == GT

        Nothing ->
            True


latestLinkedMessageId : DiscordMessageLinks b -> Maybe (Discord.Id Discord.MessageId)
latestLinkedMessageId linkedMessageIds =
    List.foldl
        (\( messageId, _ ) maybeLatest ->
            if isNewerMessageId messageId maybeLatest then
                Just messageId

            else
                maybeLatest
        )
        Nothing
        (DiscordMessageLinks.toList linkedMessageIds)


{-| The messages in a channel newer than `since`, oldest first. Without a `since` it's the same
number of messages a channel that's new to us starts out with. Only the newest
`catchUpMaxMessages` are fetched, so a very long gap leaves a hole before them.
-}
getMessagesSince :
    SecretId ServerSecret
    -> Discord.Authentication
    -> Discord.Id Discord.ChannelId
    -> Maybe (Discord.Id Discord.MessageId)
    -> Task BackendOnly x (List Discord.Message)
getMessagesSince secretKey authentication channelId maybeSince =
    case maybeSince of
        Just since ->
            getMessagesSinceHelper secretKey authentication channelId since Discord.MostRecent []
                |> Task.map List.reverse
                |> Task.onError (\_ -> Task.succeed [])

        Nothing ->
            getNewChannelMessages secretKey authentication channelId
                |> Task.map List.reverse


getMessagesSinceHelper :
    SecretId ServerSecret
    -> Discord.Authentication
    -> Discord.Id Discord.ChannelId
    -> Discord.Id Discord.MessageId
    -> Discord.MessagesRelativeTo
    -> List Discord.Message
    -> Task BackendOnly Discord.HttpError (List Discord.Message)
getMessagesSinceHelper secretKey authentication channelId since relativeTo fetched =
    Discord.getMessagesPayload authentication { channelId = channelId, limit = 100, relativeTo = relativeTo }
        |> http secretKey
        |> retryWhenRateLimited
        |> Task.andThen
            (\messages ->
                let
                    newer : List Discord.Message
                    newer =
                        List.filter (\message -> isNewerMessageId message.id (Just since)) messages

                    fetched2 : List Discord.Message
                    fetched2 =
                        fetched ++ newer
                in
                case List.Extra.last messages of
                    Just oldest ->
                        if List.length newer == 100 && List.length fetched2 < catchUpMaxMessages then
                            getMessagesSinceHelper secretKey authentication channelId since (Discord.Before oldest.id) fetched2

                        else
                            Task.succeed fetched2

                    Nothing ->
                        Task.succeed fetched2
            )


catchUpMaxMessages : Int
catchUpMaxMessages =
    1000


{-| Adds the messages `catchUpAfterReady` fetched, in the order it fetched them, the same way
messages that arrive over the gateway are added. Any we got in the meantime are skipped.
-}
handleCatchUpMessages :
    List Discord.Message
    -> List (Result Http.Error ( DiscordAttachmentId, FileStatus.UploadResponse ))
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleCatchUpMessages messages attachments model =
    let
        authors : List Discord.PartialUser
        authors =
            List.map (\message -> Discord.userToPartialUser message.author) messages
                |> List.Extra.uniqueBy (\author -> Discord.idToString author.id)

        avatarsCmd : Command BackendOnly ToFrontend BackendMsg
        avatarsCmd =
            getUserAvatars model.serverSecret model.discordUsers authors

        model2 : BackendModel
        model2 =
            { model
                | discordAttachments = addUploadResponsesToDiscordAttachments attachments model.discordAttachments
                , discordUsers = List.foldl addDiscordUserData model.discordUsers authors
            }
    in
    List.foldl
        (\message ( model3, cmds ) ->
            let
                ( model4, messageCmds ) =
                    handleUserCreatedMessage "" message model3
            in
            ( model4, messageCmds ++ cmds )
        )
        ( model2, [ avatarsCmd ] )
        messages
        |> Tuple.mapSecond Command.batch


hasLinkedDiscordUser :
    MembersAndOwner (Discord.Id Discord.UserId) a
    -> BackendModel
    -> Bool
hasLinkedDiscordUser membersAndOwner model =
    List.any
        (\memberId ->
            case SeqDict.get memberId model.discordUsers of
                Just (FullData _) ->
                    True

                _ ->
                    False
        )
        (MembersAndOwner.membersAndOwner membersAndOwner)


{-| A GUILD\_UPDATE event describes the guild as it looks after one of its settings
changed. Renaming the guild, changing its icon and any change to its roles (including
a role being deleted, which no other event tells us about) all arrive here, so the
stored name, icon and roles are replaced with what the event says they are.

We store the uploaded icon rather than the hash Discord names it by, so there's no way
to tell from the event whether the icon changed. An icon that's still set is downloaded
again and only broadcast if the file turns out to be a different one, while an icon that
has been removed is cleared right away.

-}
handleGuildUpdate : Discord.GuildUpdate -> BackendModel -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleGuildUpdate guildUpdate model =
    case SeqDict.get guildUpdate.id model.discordGuilds of
        Just guild ->
            let
                name : GuildName.GuildName
                name =
                    GuildName.fromStringLossy guildUpdate.name

                roles : SeqDict (Discord.Id Discord.RoleId) DiscordRole
                roles =
                    Pages.Admin.rolesToDict guildUpdate.roles

                icon : Maybe FileHash
                icon =
                    case guildUpdate.icon of
                        Just _ ->
                            guild.icon

                        Nothing ->
                            Nothing

                model2 : BackendModel
                model2 =
                    { model
                        | discordGuilds =
                            SeqDict.insert
                                guildUpdate.id
                                { guild | name = name, icon = icon, roles = roles }
                                model.discordGuilds
                    }
            in
            ( model2
            , Command.batch
                [ Broadcast.toDiscordGuild
                    guildUpdate.id
                    (Server_DiscordUpdateGuild guildUpdate.id name icon roles |> ServerChange)
                    model2
                , case guildUpdate.icon of
                    Just iconHash ->
                        loadImage
                            model2.serverSecret
                            (Discord.guildIconUrl
                                { size = Discord.DefaultImageSize
                                , imageType = Discord.Choice1 Discord.Png
                                }
                                guildUpdate.id
                                iconHash
                            )
                            |> Task.perform (DiscordGotGuildIcon guildUpdate.id)

                    Nothing ->
                        Command.none
                ]
            )

        Nothing ->
            ( model, Command.none )


{-| A GUILD\_ROLE\_UPDATE event carries a role's current permissions. Those
permissions feed LocalState.canViewDiscordChannel (both the `administrator`
short-circuit and the base `viewChannel` value), so we must keep the stored role
in sync. Ignoring the event would let a user keep seeing channels after the role
granting that access has had the permission revoked on Discord.
-}
handleGuildRoleUpdate : Discord.GuildRoleUpdate -> BackendModel -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleGuildRoleUpdate roleUpdate model =
    case SeqDict.get roleUpdate.guildId model.discordGuilds of
        Just guild ->
            let
                role : Discord.Role
                role =
                    roleUpdate.role

                discordRole : DiscordRole
                discordRole =
                    { name = role.name
                    , description = role.description
                    , permissions = role.permissions
                    }
            in
            ( { model
                | discordGuilds =
                    SeqDict.insert
                        roleUpdate.guildId
                        { guild | roles = SeqDict.insert role.id discordRole guild.roles }
                        model.discordGuilds
              }
            , Broadcast.toDiscordGuild
                roleUpdate.guildId
                (Server_DiscordUpdateRole roleUpdate.guildId role.id discordRole |> ServerChange)
                model
            )

        Nothing ->
            ( model, Command.none )


{-| A GUILD\_EMOJIS\_UPDATE event carries the guild's complete emoji list as it
looks after the change, not just the emojis that were added or removed. Emojis we
haven't seen before get downloaded and stored, and the guild's emoji set is
replaced so that deleted emojis stop appearing in the emoji picker.

Renaming an emoji on Discord also shows up here. Custom emojis are keyed by id
_and_ name, so a rename is stored as a new custom emoji and the old name drops
out of the guild's set.

-}
handleGuildEmojisUpdate :
    Id UserId
    -> Discord.GuildEmojisUpdate
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleGuildEmojisUpdate userId emojisUpdate model =
    case SeqDict.get emojisUpdate.guildId model.discordGuilds of
        Just guild ->
            let
                emojis : List DiscordCustomEmojiIdAndName
                emojis =
                    emojiDataToEmojiIdAndName emojisUpdate.emojis

                customEmojiData :
                    { tasks : List (Task BackendOnly Never ( Id CustomEmojiId, Result Http.Error FileStatus.UploadResponse ))
                    , customEmojis : SeqDict (Id CustomEmojiId) CustomEmojiData
                    , discordCustomEmojis : OneToOne DiscordCustomEmojiIdAndName (Id CustomEmojiId)
                    }
                customEmojiData =
                    handleCustomEmojis
                        model.serverSecret
                        emojis
                        { tasks = []
                        , customEmojis = model.customEmojis
                        , discordCustomEmojis = model.discordCustomEmojis
                        }

                guildCustomEmojis : SeqSet (Id CustomEmojiId)
                guildCustomEmojis =
                    List.filterMap
                        (\emoji -> OneToOne.second emoji customEmojiData.discordCustomEmojis)
                        emojis
                        |> SeqSet.fromList

                model2 : BackendModel
                model2 =
                    { model
                        | discordGuilds =
                            SeqDict.insert
                                emojisUpdate.guildId
                                { guild | customEmojis = guildCustomEmojis }
                                model.discordGuilds
                        , customEmojis = customEmojiData.customEmojis
                        , discordCustomEmojis = customEmojiData.discordCustomEmojis
                    }
            in
            ( model2
            , Command.batch
                [ Broadcast.toDiscordGuild
                    emojisUpdate.guildId
                    (Server_DiscordUpdateGuildCustomEmojis emojisUpdate.guildId guildCustomEmojis |> ServerChange)
                    model2
                , Task.sequence customEmojiData.tasks
                    |> Task.andThen (\customEmojis -> Task.map (GotDiscordReadyDataCustomEmojis userId customEmojis) Time.now)
                    |> Task.perform identity
                ]
            )

        Nothing ->
            ( model, Command.none )


handleGuildMemberUpdate :
    Discord.Id Discord.GuildId
    -> { b | user : Discord.User, joinedAt : Time.Posix, roles : List (Discord.Id Discord.RoleId) }
    -> BackendModel
    -> ( BackendModel, Command restriction toMsg BackendMsg )
handleGuildMemberUpdate guildId guildMember model2 =
    case SeqDict.get guildId model2.discordGuilds of
        Just guild ->
            ( { model2
                | discordUsers = addDiscordUserData (Discord.userToPartialUser guildMember.user) model2.discordUsers
                , discordGuilds =
                    SeqDict.insert
                        guildId
                        { guild
                            | membersAndOwner =
                                MembersAndOwner.addOrUpdateMember
                                    guildMember.user.id
                                    { joinedAt = Just guildMember.joinedAt
                                    , roles = SeqSet.fromList guildMember.roles
                                    }
                                    guild.membersAndOwner
                        }
                        model2.discordGuilds
              }
            , getUserAvatars model2.serverSecret model2.discordUsers [ guildMember.user ]
            )

        Nothing ->
            ( model2, Command.none )


handleTypingStarted : Discord.TypingStart -> BackendModel -> ( BackendModel, Command BackendOnly ToFrontend msg )
handleTypingStarted typingStart model =
    case typingStart.guildId of
        Included guildId ->
            case SeqDict.get guildId model.discordGuilds of
                Just guild ->
                    case discordChannelIdToChannelIdNoMessage typingStart.channelId guild of
                        Just ( channelId, _, maybeThread ) ->
                            let
                                threadRoute : ThreadRoute
                                threadRoute =
                                    case maybeThread of
                                        Just a ->
                                            ViewThread a.threadId

                                        Nothing ->
                                            NoThread
                            in
                            if
                                -- If we just got a typing indicator two seconds ago then skip this new one
                                Duration.from
                                    (SeqDict.get typingStart.userId guild.lastTypedAt
                                        |> Maybe.map .time
                                        |> Maybe.withDefault (Time.millisToPosix 0)
                                    )
                                    typingStart.timestamp
                                    |> Quantity.lessThan (Duration.seconds 2)
                            then
                                ( model, Command.none )

                            else
                                ( { model
                                    | discordGuilds =
                                        SeqDict.insert
                                            guildId
                                            (LocalState.memberIsTyping typingStart.userId typingStart.timestamp channelId threadRoute guild)
                                            model.discordGuilds
                                  }
                                , Broadcast.toDiscordGuildChannel
                                    guildId
                                    channelId
                                    (Server_DiscordGuildMemberTyping
                                        typingStart.timestamp
                                        typingStart.userId
                                        guildId
                                        channelId
                                        threadRoute
                                        |> ServerChange
                                    )
                                    model
                                )

                        Nothing ->
                            ( model, Command.none )

                Nothing ->
                    ( model, Command.none )

        Missing ->
            let
                channelId : Discord.Id Discord.PrivateChannelId
                channelId =
                    Discord.idToUInt64 typingStart.channelId |> Discord.idFromUInt64
            in
            case SeqDict.get channelId model.discordDmChannels of
                Just channel ->
                    ( { model
                        | discordDmChannels =
                            SeqDict.insert
                                channelId
                                (LocalState.discordDmMemberIsTyping typingStart.userId typingStart.timestamp channel)
                                model.discordDmChannels
                      }
                    , Broadcast.toDiscordDmChannel
                        channelId
                        (Server_DiscordDmMemberTyping typingStart.timestamp typingStart.userId channelId
                            |> ServerChange
                        )
                        model
                    )

                Nothing ->
                    ( model, Command.none )


handleEditMessage :
    Discord.UserMessageUpdate
    -> SeqDict (Id FileId) { fileData : FileData, isSpoilered : Bool }
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleEditMessage edit attachments model2 =
    case edit.guildId of
        Included guildId ->
            case SeqDict.get guildId model2.discordGuilds of
                Just guild ->
                    handleDiscordGuildEditMessage guildId guild edit attachments model2

                Nothing ->
                    ( model2, Command.none )

        Missing ->
            handleDiscordDmEditMessage edit attachments model2


loadMessageAttachment :
    SecretId ServerSecret
    -> Discord.Attachment
    -> Task restriction x (Result Http.Error ( Discord.Id Discord.AttachmentId, FileStatus.UploadResponse ))
loadMessageAttachment secretKey attachment =
    FileStatus.uploadUrl secretKey attachment.url []
        |> Task.map (\uploadResponse -> Ok ( attachment.id, uploadResponse ))
        |> Task.onError (\error -> Task.succeed (Err error))


{-| A forwarded message keeps its attachments in its snapshots rather than in the message
itself. They're all stored together on the at-chat message, the message's own first.
-}
attachmentsIncludingForwarded :
    { a | attachments : List Discord.Attachment, messageSnapshots : OptionalData (List Discord.MessageSnapshot) }
    -> List Discord.Attachment
attachmentsIncludingForwarded message =
    case message.messageSnapshots of
        Included snapshots ->
            message.attachments ++ List.concatMap .attachments snapshots

        Missing ->
            message.attachments


{-| The file id is the attachment's position in `attachmentsIncludingForwarded`, counting from
1, even if an attachment before it failed to load. That's how `RichText.fromDiscord` knows
which files belong to which forwarded message.
-}
messageToFileData :
    { a | attachments : List Discord.Attachment, messageSnapshots : OptionalData (List Discord.MessageSnapshot) }
    -> SeqDict DiscordAttachmentId DiscordAttachmentData
    -> SeqDict (Id FileId) { fileData : FileData, isSpoilered : Bool }
messageToFileData message discordAttachments =
    attachmentsIncludingForwarded message
        |> List.indexedMap Tuple.pair
        |> List.filterMap
            (\( index, attachment ) ->
                case SeqDict.get (DiscordAttachmentId.fromUrl attachment.url) discordAttachments of
                    Just { fileHash, metadata } ->
                        ( Id.fromInt (index + 1)
                        , { fileData = attachmentsToFileData attachment fileHash metadata
                          , isSpoilered =
                                case attachment.flags of
                                    Included flag ->
                                        flag.isSpoiler

                                    Missing ->
                                        False
                          }
                        )
                            |> Just

                    Nothing ->
                        Nothing
            )
        |> SeqDict.fromList


attachmentsToFileData : Discord.Attachment -> FileHash -> Maybe FileMetadata -> FileData
attachmentsToFileData attachment fileHash metadata =
    { fileName = FileName.fromString attachment.filename
    , fileSize = attachment.size
    , metadata = metadata
    , contentType =
        case attachment.contentType of
            Included contentType ->
                FileStatus.contentType contentType

            Missing ->
                case metadata of
                    Just _ ->
                        FileStatus.webpContent

                    Nothing ->
                        FileStatus.unknownContentType
    , fileHash = fileHash
    , isEncrypted = IsNotEncrypted
    }


handleChannelRecipientRemoved :
    Discord.Id Discord.PrivateChannelId
    -> Discord.Id Discord.UserId
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleChannelRecipientRemoved channelId removedUserId model =
    case SeqDict.get channelId model.discordDmChannels of
        Just channel ->
            ( { model
                | discordDmChannels =
                    case NonemptyDict.remove removedUserId channel.members |> NonemptyDict.fromSeqDict of
                        Just members ->
                            SeqDict.insert channelId { channel | members = members } model.discordDmChannels

                        Nothing ->
                            SeqDict.remove channelId model.discordDmChannels
              }
            , Broadcast.toDiscordDmChannel
                channelId
                (Server_DiscordDmChannelRecipientRemoved channelId removedUserId |> ServerChange)
                model
            )

        Nothing ->
            ( model, Command.none )


handleChannelCreated :
    Discord.Id Discord.UserId
    -> Discord.Channel
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleChannelCreated discordUserId channel model =
    case channel.guildId of
        Missing ->
            case channel.recipients of
                Included recipients ->
                    let
                        channelId : Discord.Id Discord.PrivateChannelId
                        channelId =
                            Discord.idToUInt64 channel.id |> Discord.idFromUInt64

                        members : NonemptyDict (Discord.Id Discord.UserId) { messagesSent : Int }
                        members =
                            Nonempty
                                ( discordUserId, { messagesSent = 0 } )
                                (List.map (\user -> ( user.id, { messagesSent = 0 } )) recipients)
                                |> NonemptyDict.fromNonemptyList

                        existingUsers : SeqDict (Discord.Id Discord.UserId) DiscordUserData
                        existingUsers =
                            model.discordUsers

                        model2 : BackendModel
                        model2 =
                            { model
                                | discordDmChannels =
                                    SeqDict.update
                                        channelId
                                        (\maybeChannel ->
                                            case maybeChannel of
                                                Just _ ->
                                                    maybeChannel

                                                Nothing ->
                                                    { messages = DiscordMessageArray.empty
                                                    , lastTypedAt = SeqDict.empty
                                                    , linkedMessageIds = DiscordMessageLinks.empty
                                                    , members = members
                                                    , dateDividerDrawings = SeqDict.empty
                                                    }
                                                        |> Just
                                        )
                                        model.discordDmChannels
                                , discordUsers =
                                    List.map
                                        (\user ->
                                            { id = user.id
                                            , username = user.username
                                            , avatar = user.avatar
                                            , discriminator = user.discriminator
                                            }
                                        )
                                        recipients
                                        |> List.foldl addDiscordUserData model.discordUsers
                            }
                    in
                    ( model2
                    , Command.batch
                        [ Broadcast.toDiscordDmChannel
                            channelId
                            (Server_DiscordDmChannelCreated channelId members |> ServerChange)
                            model2
                        , getUserAvatars model2.serverSecret existingUsers recipients
                        ]
                    )

                _ ->
                    ( model, Command.none )

        Included guildId ->
            if channel.type_ == Discord.GuildCategory then
                handleCategoryCreatedOrUpdated guildId channel model

            else if Discord.channelIsObfuscated channel && LocalState.getDiscordGuildAndChannel guildId channel.id model /= Nothing then
                handleObfuscatedChannel discordUserId guildId channel model

            else
                handleChannelCreatedHelper guildId channel model


handleChannelCreatedHelper :
    Discord.Id Discord.GuildId
    -> Discord.Channel
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleChannelCreatedHelper guildId channel model =
    let
        name : ChannelName
        name =
            case channel.name of
                Included (Just name2) ->
                    ChannelName.fromStringLossy name2

                _ ->
                    ChannelName.fromStringLossy "New channel"

        overwrites : List Discord.Overwrite
        overwrites =
            case channel.permissionOverwrites of
                Missing ->
                    []

                Included permissions ->
                    permissions

        isForum : Bool
        isForum =
            channel.type_ == Discord.GuildForum

        model2 : BackendModel
        model2 =
            { model
                | discordGuilds =
                    SeqDict.updateIfExists
                        guildId
                        (\guild ->
                            { guild
                                | channels =
                                    SeqDict.update
                                        channel.id
                                        (\maybeChannel ->
                                            case maybeChannel of
                                                Just existingChannel ->
                                                    Just
                                                        { existingChannel
                                                            | name = name
                                                            , description =
                                                                LocalState.discordTopicToDescription
                                                                    channel.topic
                                                                    existingChannel.description
                                                            , isForum = isForum
                                                            , permissionOverwrites = overwrites
                                                            , position = channelPosition channel existingChannel.position
                                                            , parentId = channelParentId channel existingChannel.parentId
                                                        }

                                                Nothing ->
                                                    addDiscordChannel channel
                                        )
                                        guild.channels
                            }
                        )
                        model.discordGuilds
            }
    in
    case LocalState.getDiscordGuildAndChannel guildId channel.id model2 of
        Just ( guild, createdChannel ) ->
            ( model2
              -- Broadcast against the updated model so the newly created channel is found
              -- and delivered to exactly the members who are allowed to view it.
            , Command.batch
                [ Broadcast.toDiscordGuildChannel
                    guildId
                    channel.id
                    (Server_DiscordChannelCreated
                        guildId
                        channel.id
                        isForum
                        name
                        channel.topic
                        overwrites
                        createdChannel.position
                        createdChannel.parentId
                        |> ServerChange
                    )
                    model2
                , sendChannelCategory guildId channel.id guild createdChannel model2
                ]
            )

        Nothing ->
            ( model2, Command.none )


handleReadySupplementalData :
    Discord.ReadySupplementalData
    -> BackendModel
    -> ( BackendModel, List (Command BackendOnly ToFrontend BackendMsg) )
handleReadySupplementalData data model =
    List.map2 (\{ id } mergedMembers -> ( id, mergedMembers )) data.guilds data.mergedMembers
        |> List.foldl
            (\( guildId, mergedMembers ) ( model2, cmds ) ->
                case SeqDict.get guildId model2.discordGuilds of
                    Just guild ->
                        let
                            mergedMembers2 : MembersAndOwner (Discord.Id Discord.UserId) { joinedAt : Maybe Time.Posix, roles : SeqSet (Discord.Id Discord.RoleId) }
                            mergedMembers2 =
                                List.foldl
                                    (\mergedMember state ->
                                        MembersAndOwner.addOrUpdateMember
                                            mergedMember.userId
                                            { joinedAt = Just mergedMember.joinedAt
                                            , roles = SeqSet.fromList mergedMember.roles
                                            }
                                            state
                                    )
                                    guild.membersAndOwner
                                    mergedMembers

                            model3 : BackendModel
                            model3 =
                                { model2
                                    | discordGuilds =
                                        SeqDict.insert
                                            guildId
                                            { guild | membersAndOwner = mergedMembers2 }
                                            model2.discordGuilds
                                }
                        in
                        ( model3
                        , Broadcast.toDiscordGuild
                            guildId
                            (Server_UpdateDiscordMembers guildId mergedMembers2 |> ServerChange)
                            model3
                            :: cmds
                        )

                    Nothing ->
                        ( model2, cmds )
            )
            ( model, [] )


handleStickers :
    SecretId ServerSecret
    ->
        List
            { a
                | id : Discord.Id Discord.StickerId
                , stickerType : Discord.StickerType
                , formatType : Discord.StickerFormatType
                , name : String
            }
    ->
        { tasks : List (Task BackendOnly x ( Id StickerId, Result Http.Error FileStatus.UploadResponse ))
        , stickers : SeqDict (Id StickerId) StickerData
        , discordStickers : OneToOne (Discord.Id Discord.StickerId) (Id StickerId)
        }
    ->
        { tasks : List (Task BackendOnly x ( Id StickerId, Result Http.Error FileStatus.UploadResponse ))
        , stickers : SeqDict (Id StickerId) StickerData
        , discordStickers : OneToOne (Discord.Id Discord.StickerId) (Id StickerId)
        }
handleStickers secretKey stickersToCheck state =
    List.foldl
        (\sticker { stickers, tasks, discordStickers } ->
            case OneToOne.second sticker.id discordStickers of
                Just _ ->
                    { tasks = tasks, stickers = stickers, discordStickers = discordStickers }

                Nothing ->
                    case sticker.stickerType of
                        Discord.StandardSticker ->
                            { tasks = tasks
                            , stickers = stickers
                            , discordStickers = discordStickers
                            }

                        Discord.GuildSticker ->
                            let
                                stickerId : Id StickerId
                                stickerId =
                                    Id.nextId stickers
                            in
                            { tasks =
                                (FileStatus.uploadUrl
                                    secretKey
                                    (Discord.stickerUrl sticker.stickerType sticker.formatType sticker.id)
                                    []
                                    |> taskResult
                                    |> Task.map (\result -> ( stickerId, result ))
                                )
                                    :: tasks
                            , stickers =
                                SeqDict.insert
                                    stickerId
                                    { url = StickerLoading
                                    , name = sticker.name
                                    , format = sticker.formatType
                                    }
                                    stickers
                            , discordStickers = OneToOne.insert sticker.id stickerId discordStickers
                            }
        )
        state
        stickersToCheck


handleCustomEmojis :
    SecretId ServerSecret
    -> List DiscordCustomEmojiIdAndName
    ->
        { tasks : List (Task BackendOnly x ( Id CustomEmojiId, Result Http.Error FileStatus.UploadResponse ))
        , customEmojis : SeqDict (Id CustomEmojiId) CustomEmojiData
        , discordCustomEmojis : OneToOne DiscordCustomEmojiIdAndName (Id CustomEmojiId)
        }
    ->
        { tasks : List (Task BackendOnly x ( Id CustomEmojiId, Result Http.Error FileStatus.UploadResponse ))
        , customEmojis : SeqDict (Id CustomEmojiId) CustomEmojiData
        , discordCustomEmojis : OneToOne DiscordCustomEmojiIdAndName (Id CustomEmojiId)
        }
handleCustomEmojis secretKey emojisToCheck state =
    List.foldl
        (\emoji acc ->
            case OneToOne.second emoji acc.discordCustomEmojis of
                Just _ ->
                    acc

                Nothing ->
                    let
                        customEmojiId : Id CustomEmojiId
                        customEmojiId =
                            Id.nextId acc.customEmojis
                    in
                    { tasks =
                        (FileStatus.uploadUrl
                            secretKey
                            (Discord.customEmojiUrl
                                (Discord.TwoToNthPower 7)
                                Nothing
                                (Discord.idToUInt64 emoji.id |> Discord.idFromUInt64)
                            )
                            []
                            |> taskResult
                            |> Task.map (\result -> ( customEmojiId, result ))
                        )
                            :: acc.tasks
                    , customEmojis =
                        SeqDict.insert
                            customEmojiId
                            { url = CustomEmojiLoading
                            , name = emoji.name
                            , isAnimated = emoji.isAnimated
                            }
                            acc.customEmojis
                    , discordCustomEmojis = OneToOne.insert emoji customEmojiId acc.discordCustomEmojis
                    }
        )
        state
        emojisToCheck


emojiDataToEmojiIdAndName : List Discord.EmojiData -> List DiscordCustomEmojiIdAndName
emojiDataToEmojiIdAndName emojis =
    List.filterMap
        (\emoji ->
            case emoji.type_ of
                Discord.UnicodeEmojiType _ ->
                    Nothing

                Discord.CustomEmojiType idAndName ->
                    maybeEmojiNameAndIdToNameAndId emoji.animated idAndName
        )
        emojis


handleReadyData :
    Id UserId
    -> Discord.Authentication
    -> Discord.ReadyData
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleReadyData userId authentication readyData model =
    let
        discordDmChannels : List { dmChannelId : Discord.Id Discord.PrivateChannelId, members : List (Discord.Id Discord.UserId) }
        discordDmChannels =
            case readyData.privateChannels of
                Included privateChannels ->
                    List.filterMap
                        (\dmChannel ->
                            if SeqDict.member dmChannel.id model.discordDmChannels then
                                Nothing

                            else
                                Just { dmChannelId = dmChannel.id, members = dmChannel.recipientIds }
                        )
                        privateChannels

                Missing ->
                    []

        discordUsers : List Discord.PartialUser
        discordUsers =
            Discord.userToPartialUser readyData.user :: readyData.users

        stickerData :
            { tasks : List (Task BackendOnly x ( Id StickerId, Result Http.Error FileStatus.UploadResponse ))
            , stickers : SeqDict (Id StickerId) StickerData
            , discordStickers : OneToOne (Discord.Id Discord.StickerId) (Id StickerId)
            }
        stickerData =
            List.foldl
                (\guild state -> handleStickers model.serverSecret guild.stickers state)
                { tasks = [], stickers = model.stickers, discordStickers = model.discordStickers }
                readyData.guilds

        customEmojiData :
            { tasks : List (Task BackendOnly x ( Id CustomEmojiId, Result Http.Error FileStatus.UploadResponse ))
            , customEmojis : SeqDict (Id CustomEmojiId) CustomEmojiData
            , discordCustomEmojis : OneToOne DiscordCustomEmojiIdAndName (Id CustomEmojiId)
            }
        customEmojiData =
            List.foldl
                (\guild state -> handleCustomEmojis model.serverSecret (emojiDataToEmojiIdAndName guild.emojis) state)
                { tasks = [], customEmojis = model.customEmojis, discordCustomEmojis = model.discordCustomEmojis }
                readyData.guilds
    in
    ( { model
        | discordGuilds =
            List.foldl
                (\guild ( mergedMembers, guilds ) ->
                    case mergedMembers of
                        head :: rest ->
                            ( rest, addDiscordGuild stickerData.discordStickers customEmojiData.discordCustomEmojis head guild guilds )

                        [] ->
                            ( [], addDiscordGuild stickerData.discordStickers customEmojiData.discordCustomEmojis [] guild guilds )
                )
                ( case readyData.mergedMembers of
                    Included members2 ->
                        members2

                    Missing ->
                        []
                , model.discordGuilds
                )
                readyData.guilds
                |> Tuple.second
        , discordUsers = List.foldl addDiscordUserData model.discordUsers discordUsers
        , discordStickers = stickerData.discordStickers
        , stickers = stickerData.stickers
        , discordCustomEmojis = customEmojiData.discordCustomEmojis
        , customEmojis = customEmojiData.customEmojis
      }
    , Command.batch
        [ getUserAvatars model.serverSecret model.discordUsers discordUsers
        , Task.sequence stickerData.tasks
            |> Task.andThen (\stickers -> Task.map (GotDiscordReadyDataStickers userId stickers) Time.now)
            |> Task.perform identity
        , Task.sequence customEmojiData.tasks
            |> Task.andThen (\customEmojis -> Task.map (GotDiscordReadyDataCustomEmojis userId customEmojis) Time.now)
            |> Task.perform identity
        , (List.filterMap
            (\guild ->
                if SeqDict.member guild.properties.id model.discordGuilds then
                    Nothing

                else
                    getDiscordGuildData model.serverSecret guild |> Just
            )
            readyData.guilds
            |> Task.sequence
          )
            |> Task.andThen
                (\guilds ->
                    Task.map2
                        Tuple.pair
                        (List.map
                            (\dmChannel ->
                                getNewChannelMessages
                                    model.serverSecret
                                    authentication
                                    (Discord.idToUInt64 dmChannel.dmChannelId |> Discord.idFromUInt64)
                                    |> Task.map
                                        (\messages ->
                                            { dmChannelId = dmChannel.dmChannelId
                                            , members = dmChannel.members
                                            , messages = messages
                                            }
                                        )
                            )
                            discordDmChannels
                            |> Task.sequence
                        )
                        (List.concatMap
                            (\( _, guildData ) ->
                                List.filterMap
                                    (\channel ->
                                        case addDiscordChannel channel of
                                            Just { isForum } ->
                                                if isForum then
                                                    Nothing

                                                else
                                                    getNewChannelMessages model.serverSecret authentication channel.id
                                                        |> Task.andThen
                                                            (\messages ->
                                                                getNewThreadsForMessages model.serverSecret authentication messages
                                                                    |> Task.map
                                                                        (\threads ->
                                                                            ( channel.id, { messages = messages, threads = threads } )
                                                                        )
                                                            )
                                                        |> Just

                                            Nothing ->
                                                Nothing
                                    )
                                    guildData.channels
                            )
                            guilds
                            |> Task.sequence
                        )
                        |> Task.andThen
                            (\( dmChannels, channelMessages ) ->
                                uploadAttachmentsForMessages
                                    model
                                    (List.concatMap .messages dmChannels
                                        ++ List.concatMap (\( _, reload ) -> LocalState.discordChannelReloadMessages reload) channelMessages
                                    )
                                    |> Task.map
                                        (\attachments ->
                                            { dmChannels = dmChannels
                                            , guilds = guilds
                                            , channelMessages = SeqDict.fromList channelMessages
                                            , attachments = attachments
                                            }
                                        )
                            )
                )
            |> Task.andThen
                (\data -> Task.map (\time -> HandleReadyDataStep2 time readyData.user.id (Ok data)) Time.now)
            |> Task.onError (\error -> Task.map (\time -> HandleReadyDataStep2 time readyData.user.id (Err error)) Time.now)
            |> Task.perform identity
        ]
    )


emojiFromDiscord : OneToOne DiscordCustomEmojiIdAndName (Id CustomEmojiId) -> Discord.EmojiData -> EmojiOrCustomEmoji
emojiFromDiscord customEmojis emoji =
    case emoji.type_ of
        Discord.UnicodeEmojiType string ->
            EmojiOrCustomEmoji_Emoji (Emoji.fromString string)

        Discord.CustomEmojiType idAndName ->
            case maybeEmojiNameAndIdToNameAndId emoji.animated idAndName of
                Just idAndName2 ->
                    case OneToOne.second idAndName2 customEmojis of
                        Just customEmojiId ->
                            EmojiOrCustomEmoji_CustomEmoji customEmojiId

                        Nothing ->
                            EmojiOrCustomEmoji_Emoji (Emoji.fromString "❓")

                Nothing ->
                    EmojiOrCustomEmoji_Emoji (Emoji.fromString "❓")


maybeEmojiNameAndIdToNameAndId : OptionalData Bool -> { a | name : Maybe String, id : Discord.Id Discord.CustomEmojiId } -> Maybe DiscordCustomEmojiIdAndName
maybeEmojiNameAndIdToNameAndId isAnimated nameAndId =
    case nameAndId.name of
        Just name ->
            case CustomEmoji.emojiNameFromString name of
                Ok name3 ->
                    Just
                        { isAnimated =
                            case isAnimated of
                                Included bool ->
                                    bool

                                Missing ->
                                    False
                        , id = nameAndId.id
                        , name = name3
                        }

                Err () ->
                    Nothing

        Nothing ->
            Nothing


addDiscordGuild :
    OneToOne (Discord.Id Discord.StickerId) (Id StickerId)
    -> OneToOne DiscordCustomEmojiIdAndName (Id CustomEmojiId)
    -> List Discord.MergedMember
    -> Discord.GatewayGuild
    -> SeqDict (Discord.Id Discord.GuildId) DiscordBackendGuild
    -> SeqDict (Discord.Id Discord.GuildId) DiscordBackendGuild
addDiscordGuild existingStickers existingCustomEmojis members guild discordGuilds =
    SeqDict.update
        guild.properties.id
        (\maybe ->
            case maybe of
                Just existingGuild ->
                    { existingGuild
                        | name = GuildName.fromStringLossy guild.properties.name
                        , membersAndOwner =
                            List.foldl
                                (\member dict ->
                                    MembersAndOwner.addOrUpdateMember
                                        member.userId
                                        { joinedAt = Just member.joinedAt, roles = SeqSet.fromList member.roles }
                                        dict
                                )
                                existingGuild.membersAndOwner
                                members
                        , stickers =
                            List.filterMap
                                (\sticker -> OneToOne.second sticker.id existingStickers)
                                guild.stickers
                                |> SeqSet.fromList
                        , customEmojis =
                            List.filterMap
                                (\emoji ->
                                    case emoji.type_ of
                                        Discord.CustomEmojiType nameAndId ->
                                            case maybeEmojiNameAndIdToNameAndId emoji.animated nameAndId of
                                                Just nameAndId2 ->
                                                    OneToOne.second nameAndId2 existingCustomEmojis

                                                Nothing ->
                                                    Nothing

                                        Discord.UnicodeEmojiType _ ->
                                            Nothing
                                )
                                guild.emojis
                                |> SeqSet.fromList
                        , roles = Pages.Admin.rolesToDict guild.roles
                    }
                        |> Just

                Nothing ->
                    { name = GuildName.fromStringLossy guild.properties.name
                    , icon = Nothing
                    , channels = SeqDict.empty -- Gets filled after LinkDiscordUserStep2 is triggered
                    , categories = SeqDict.empty
                    , membersAndOwner =
                        MembersAndOwner.init
                            (List.map
                                (\member ->
                                    ( member.userId
                                    , { joinedAt = Just member.joinedAt, roles = SeqSet.fromList member.roles }
                                    )
                                )
                                members
                                |> SeqDict.fromList
                            )
                            guild.properties.ownerId
                    , stickers =
                        List.filterMap
                            (\sticker -> OneToOne.second sticker.id existingStickers)
                            guild.stickers
                            |> SeqSet.fromList
                    , customEmojis =
                        List.filterMap
                            (\emoji ->
                                case emoji.type_ of
                                    Discord.CustomEmojiType nameAndId ->
                                        case maybeEmojiNameAndIdToNameAndId emoji.animated nameAndId of
                                            Just nameAndId2 ->
                                                OneToOne.second nameAndId2 existingCustomEmojis

                                            Nothing ->
                                                Nothing

                                    Discord.UnicodeEmojiType _ ->
                                        Nothing
                            )
                            guild.emojis
                            |> SeqSet.fromList
                    , roles = Pages.Admin.rolesToDict guild.roles
                    , lastTypedAt = SeqDict.empty
                    }
                        |> Just
        )
        discordGuilds


uploadAttachmentsForMessages :
    BackendModel
    -> List Discord.Message
    -> Task restriction x (List (Result Http.Error ( DiscordAttachmentId, FileStatus.UploadResponse )))
uploadAttachmentsForMessages model messages =
    List.concatMap
        (\message ->
            List.filterMap
                (\attachment ->
                    if SeqDict.member (DiscordAttachmentId.fromUrl attachment.url) model.discordAttachments then
                        Nothing

                    else
                        Just ( DiscordAttachmentId.fromUrl attachment.url, attachment )
                )
                (attachmentsIncludingForwarded message)
        )
        messages
        |> SeqDict.fromList
        |> SeqDict.toList
        |> List.map
            (\( _, attachment ) ->
                FileStatus.uploadUrl model.serverSecret attachment.url []
                    |> Task.map (\uploadResponse -> Ok ( DiscordAttachmentId.fromUrl attachment.url, uploadResponse ))
                    |> Task.onError (\error -> Task.succeed (Err error))
            )
        |> Task.sequence


getDiscordGuildData :
    SecretId ServerSecret
    -> Discord.GatewayGuild
    ->
        Task
            BackendOnly
            Discord.HttpError
            ( Discord.Id Discord.GuildId
            , { guild : Discord.GatewayGuild, channels : List Discord.Channel, icon : Maybe FileStatus.UploadResponse }
            )
getDiscordGuildData secretKey gatewayGuild =
    Task.map
        (\maybeIcon ->
            ( gatewayGuild.properties.id
            , { guild = gatewayGuild
              , channels = gatewayGuild.channels
              , icon = maybeIcon
              }
            )
        )
        (case gatewayGuild.properties.icon of
            Just icon ->
                loadImage
                    secretKey
                    (Discord.guildIconUrl
                        { size = Discord.DefaultImageSize
                        , imageType = Discord.Choice1 Discord.Png
                        }
                        gatewayGuild.properties.id
                        icon
                    )

            Nothing ->
                Task.succeed Nothing
        )


{-| Loads the messages of the threads hanging off the given channel messages, so that
reloading a channel brings its threads back as well.

Discord sets the has-thread flag on the message a thread was started from, and on the
thread created message that stands in for a thread that was started without one, so the
messages themselves say which threads exist. That works for archived threads too, unlike
listing a guild's active threads, which is a bot-only endpoint.

Loading a thread's messages can fail on its own without the whole reload being worth
failing over, so a thread we can't load is left out instead.

-}
getThreadsForMessages :
    SecretId ServerSecret
    -> Discord.Authentication
    -> List Discord.Message
    -> Task BackendOnly x (List DiscordThreadReload)
getThreadsForMessages secretKey authentication messages =
    threadIdsOfMessages messages
        |> List.map
            (\threadId ->
                getManyMessages
                    secretKey
                    authentication
                    { channelId = threadId, limit = reloadThreadMaxMessages }
                    |> Task.onError (\_ -> Task.succeed [])
                    |> Task.map (\threadMessages -> { threadId = threadId, messages = threadMessages })
            )
        |> Task.sequence


{-| Loads the most recent messages of the threads hanging off the messages of a channel we
didn't have before a Discord account's data was loaded. Reading a thread doesn't require
joining it, so this works for threads the account isn't in.
-}
getNewThreadsForMessages :
    SecretId ServerSecret
    -> Discord.Authentication
    -> List Discord.Message
    -> Task BackendOnly x (List DiscordThreadReload)
getNewThreadsForMessages secretKey authentication messages =
    threadIdsOfMessages messages
        |> List.map
            (\threadId ->
                getNewChannelMessages secretKey authentication threadId
                    |> Task.map (\threadMessages -> { threadId = threadId, messages = threadMessages })
            )
        |> Task.sequence


threadIdsOfMessages : List Discord.Message -> List (Discord.Id Discord.ChannelId)
threadIdsOfMessages messages =
    List.filterMap
        (\message ->
            case message.flags of
                Included flags ->
                    if flags.hasThread then
                        -- A thread has the same id as the message it hangs off of
                        messageLinkId message |> Discord.idToUInt64 |> Discord.idFromUInt64 |> Just

                    else
                        Nothing

                Missing ->
                    Nothing
        )
        messages
        |> List.Extra.uniqueBy Discord.idToString


{-| Loads everything in a guild forum channel.

A forum holds no messages of its own, so asking it for messages always comes back empty.
Every post in a forum is a thread instead, and the post's text is the first message inside
that thread rather than a message in the forum, so the only way to find out which posts
exist is to ask the forum for its threads.

Discord announces a thread that was started without a message by posting a `ThreadCreated`
message named after the thread into the channel, and that message is what the thread hangs
off of here. Forum posts get the same treatment: each post becomes a `ThreadCreated`
message carrying the post's title, and the post's text and replies become the messages of
the thread hanging off of it.

A post we can't load the messages of is left out, the same as a thread we can't load when
a normal channel is reloaded.

-}
getForumChannelReload :
    SecretId ServerSecret
    -> Discord.Authentication
    -> Discord.Id Discord.ChannelId
    -> Task BackendOnly Discord.HttpError LocalState.DiscordChannelReload
getForumChannelReload secretKey authentication forumId =
    getForumPosts secretKey authentication forumId
        |> Task.andThen
            (\posts ->
                List.map
                    (\post ->
                        getManyMessages
                            secretKey
                            authentication
                            { channelId = post.threadId, limit = reloadThreadMaxMessages }
                            |> Task.map
                                (\messages ->
                                    -- Messages come back newest first, so the post's text is the last one
                                    case List.Extra.last messages of
                                        Just firstMessage ->
                                            Just { post = post, firstMessage = firstMessage, messages = messages }

                                        Nothing ->
                                            Nothing
                                )
                            |> Task.onError (\_ -> Task.succeed Nothing)
                    )
                    posts
                    |> Task.sequence
            )
        |> Task.map
            (\loadedPosts ->
                let
                    -- Newest post first, to match the order Discord returns messages in
                    loadedPosts2 : List { post : ForumPost, firstMessage : Discord.Message, messages : List Discord.Message }
                    loadedPosts2 =
                        List.filterMap identity loadedPosts
                            |> List.sortBy
                                (\loadedPost -> -(Time.posixToMillis loadedPost.firstMessage.timestamp))
                in
                { messages =
                    List.map
                        (\loadedPost -> forumPostTitleMessage loadedPost.post loadedPost.firstMessage)
                        loadedPosts2
                , threads =
                    List.map
                        (\loadedPost ->
                            { threadId = loadedPost.post.threadId, messages = loadedPost.messages }
                        )
                        loadedPosts2
                }
            )


type alias ForumPost =
    { threadId : Discord.Id Discord.ChannelId, name : String }


{-| The `ThreadCreated` message that stands in for a forum post. Discord doesn't send one
for forum posts, so we make it out of the post's first message, which is the message that
carries the author and the time the post was created.

The title is all this message shows. The post's text stays in the thread, so the
attachments, embeds, stickers and mentions that belong to it are dropped here to avoid
showing them twice.

-}
forumPostTitleMessage : ForumPost -> Discord.Message -> Discord.Message
forumPostTitleMessage post firstMessage =
    { firstMessage
        | id = Discord.idToUInt64 post.threadId |> Discord.idFromUInt64
        , content = post.name
        , type_ = Discord.ThreadCreated
        , messageReference =
            Included { messageId = Missing, channelId = Included post.threadId, guildId = Missing }

        -- The flags aren't ours to make up. Nothing needs them, since the thread this
        -- announces is loaded by getForumChannelReload rather than found via the
        -- has-thread flag the way a normal channel's threads are.
        , flags = Missing
        , editedTimestamp = Nothing
        , pinned = False
        , mentionEveryone = False
        , mentionRoles = []
        , attachments = []
        , embeds = Included []
        , reactions = Included []
        , referencedMessage = Discord.NoReference
        , stickerItems = Included []
        , stickers = Included []
        , messageSnapshots = Included []
        , components = Included []
    }


{-| The posts of a guild forum, newest first.

Searching a forum's threads is the only way to list its posts with a user token. Listing a
guild's active threads is bot-only, and the archived thread endpoints leave out the posts
that haven't been archived yet. Forum posts are archived after a few days of inactivity by
default, so most of the posts in a busy forum are archived and both have to be asked for.

-}
getForumPosts :
    SecretId ServerSecret
    -> Discord.Authentication
    -> Discord.Id Discord.ChannelId
    -> Task BackendOnly Discord.HttpError (List ForumPost)
getForumPosts secretKey authentication forumId =
    Task.map2
        (\activePosts archivedPosts ->
            activePosts
                ++ archivedPosts
                |> List.Extra.uniqueBy (\post -> Discord.idToString post.threadId)
                |> List.take reloadForumMaxPosts
        )
        (getForumPostsHelper secretKey authentication forumId { archived = False } 0 [])
        (getForumPostsHelper secretKey authentication forumId { archived = True } 0 [])


getForumPostsHelper :
    SecretId ServerSecret
    -> Discord.Authentication
    -> Discord.Id Discord.ChannelId
    -> { archived : Bool }
    -> Int
    -> List ForumPost
    -> Task BackendOnly Discord.HttpError (List ForumPost)
getForumPostsHelper secretKey authentication forumId { archived } offset postsSoFar =
    Discord.searchThreadsPayload
        authentication
        { channelId = forumId
        , name = Nothing
        , slop = Nothing
        , tag = Nothing
        , tagSetting = Nothing
        , archived = Just archived
        , sortBy = Just Discord.CreationTime
        , sortOrder = Just Discord.Descending
        , limit = Just forumPostsPerRequest
        , offset = Just offset
        , maxId = Nothing
        , minId = Nothing
        }
        |> http secretKey
        |> retryWhenRateLimited
        |> Task.andThen
            (\result ->
                let
                    postsSoFar2 : List ForumPost
                    postsSoFar2 =
                        postsSoFar
                            ++ List.filterMap
                                (\thread ->
                                    case thread.name of
                                        Included name ->
                                            Just { threadId = thread.id, name = Maybe.withDefault "Missing" name }

                                        Missing ->
                                            Nothing
                                )
                                result.threads
                in
                if
                    result.hasMore
                        && not (List.isEmpty result.threads)
                        && (List.length postsSoFar2 < reloadForumMaxPosts)
                then
                    getForumPostsHelper
                        secretKey
                        authentication
                        forumId
                        { archived = archived }
                        (offset + forumPostsPerRequest)
                        postsSoFar2

                else
                    Task.succeed (List.take reloadForumMaxPosts postsSoFar2)
            )


retryWhenRateLimited : Task BackendOnly Discord.HttpError a -> Task BackendOnly Discord.HttpError a
retryWhenRateLimited task =
    Task.onError
        (\error ->
            case error of
                Discord.TooManyRequests429 rateLimit ->
                    Process.sleep rateLimit.retryAfter |> Task.andThen (\() -> task)

                _ ->
                    Task.fail error
        )
        task


getManyMessages :
    SecretId ServerSecret
    -> Discord.Authentication
    -> { a | channelId : Discord.Id Discord.ChannelId, limit : Int }
    -> Task BackendOnly Discord.HttpError (List Discord.Message)
getManyMessages secretKey authentication { channelId, limit } =
    Discord.getMessagesPayload authentication { channelId = channelId, limit = min limit 100, relativeTo = Discord.MostRecent }
        |> http secretKey
        |> Task.andThen
            (\messages ->
                getManyMessagesHelper secretKey authentication channelId (limit - 100) Array.empty (Array.fromList messages)
            )


getManyMessagesHelper :
    SecretId ServerSecret
    -> Discord.Authentication
    -> Discord.Id Discord.ChannelId
    -> Int
    -> Array Discord.Message
    -> Array Discord.Message
    -> Task BackendOnly Discord.HttpError (List Discord.Message)
getManyMessagesHelper secretKey authentication channelId limit restOfMessages messages =
    case Array.Extra.last messages of
        Just last ->
            if Array.length messages >= 100 && limit > 0 then
                Discord.getMessagesPayload
                    authentication
                    { channelId = channelId, limit = min limit 100, relativeTo = Discord.Before last.id }
                    |> http secretKey
                    |> Task.onError
                        (\error ->
                            case error of
                                Discord.TooManyRequests429 rateLimit ->
                                    Process.sleep rateLimit.retryAfter
                                        |> Task.andThen
                                            (\() ->
                                                Discord.getMessagesPayload
                                                    authentication
                                                    { channelId = channelId
                                                    , limit = min limit 100
                                                    , relativeTo = Discord.Before last.id
                                                    }
                                                    |> http secretKey
                                            )

                                _ ->
                                    Task.fail error
                        )
                    |> Task.andThen
                        (\newMessages ->
                            getManyMessagesHelper
                                secretKey
                                authentication
                                channelId
                                (limit - 100)
                                (Array.append restOfMessages messages)
                                (Array.fromList newMessages)
                        )

            else
                Task.succeed (Array.append restOfMessages messages |> Array.toList)

        Nothing ->
            Task.succeed (Array.append restOfMessages messages |> Array.toList)


addDiscordUserData :
    Discord.PartialUser
    -> SeqDict (Discord.Id Discord.UserId) DiscordUserData
    -> SeqDict (Discord.Id Discord.UserId) DiscordUserData
addDiscordUserData user discordUsers =
    SeqDict.update
        user.id
        (\maybe ->
            (case maybe of
                Just (FullData data) ->
                    let
                        fullUser =
                            data.user
                    in
                    FullData
                        { data
                            | user =
                                { fullUser
                                    | username = user.username
                                    , avatar = user.avatar
                                    , discriminator = user.discriminator
                                }
                        }

                Just (BasicData data) ->
                    BasicData { data | user = user }

                Just (NeedsAuthAgain data) ->
                    let
                        fullUser =
                            data.user
                    in
                    NeedsAuthAgain
                        { data
                            | user =
                                { fullUser
                                    | username = user.username
                                    , avatar = user.avatar
                                    , discriminator = user.discriminator
                                }
                        }

                Nothing ->
                    BasicData { user = user, icon = Nothing }
            )
                |> Just
        )
        discordUsers


handleListGuildMembersResponse :
    Discord.GuildMembersChunkData
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleListGuildMembersResponse chunkData model =
    ( { model
        | discordUsers =
            List.foldl
                (\member discordUsers -> addDiscordUserData (Discord.userToPartialUser member.user) discordUsers)
                model.discordUsers
                chunkData.members
        , discordGuilds =
            SeqDict.updateIfExists
                chunkData.guildId
                (\guild ->
                    { guild
                        | membersAndOwner =
                            List.foldl
                                (\member guildMembers ->
                                    MembersAndOwner.addOrUpdateMember
                                        member.user.id
                                        { joinedAt = Just member.joinedAt, roles = SeqSet.fromList member.roles }
                                        guildMembers
                                )
                                guild.membersAndOwner
                                chunkData.members
                    }
                )
                model.discordGuilds
      }
    , List.map .user chunkData.members |> getUserAvatars model.serverSecret model.discordUsers
    )


userAvatar : DiscordUserData -> Maybe (Discord.ImageHash Discord.AvatarHash)
userAvatar user =
    case user of
        BasicData data ->
            data.user.avatar

        FullData data ->
            data.user.avatar

        NeedsAuthAgain data ->
            data.user.avatar


getUserAvatars :
    SecretId ServerSecret
    -> SeqDict (Discord.Id Discord.UserId) DiscordUserData
    -> List { a | id : Discord.Id Discord.UserId, avatar : Maybe (Discord.ImageHash Discord.AvatarHash) }
    -> Command restriction toMsg BackendMsg
getUserAvatars secretKey existingUsers users =
    Task.map2
        GotDiscordUserAvatars
        (List.filterMap
            (\user ->
                let
                    needsUpdate : Bool
                    needsUpdate =
                        case SeqDict.get user.id existingUsers of
                            Just existingUser ->
                                if userAvatar existingUser == user.avatar then
                                    user.avatar /= Nothing && DiscordUserData.icon existingUser == Nothing

                                else
                                    True

                            Nothing ->
                                True
                in
                if needsUpdate then
                    Task.map
                        (\maybeAvatar -> ( user.id, maybeAvatar ))
                        (case user.avatar of
                            Just avatar ->
                                loadImage
                                    secretKey
                                    (Discord.userAvatarUrl
                                        { size = Discord.DefaultImageSize
                                        , imageType = Discord.Choice1 Discord.Png
                                        }
                                        user.id
                                        avatar
                                    )

                            Nothing ->
                                Task.succeed Nothing
                        )
                        |> Just

                else
                    Nothing
            )
            users
            |> Task.sequence
            |> taskResult
        )
        Time.now
        |> Task.perform identity


loadImage : SecretId ServerSecret -> String -> Task restriction x (Maybe FileStatus.UploadResponse)
loadImage secretKey url =
    Http.task
        { method = "GET"
        , headers = []
        , url = url
        , body = Http.emptyBody
        , resolver =
            Http.bytesResolver
                (\result2 ->
                    case result2 of
                        Http.GoodStatus_ _ body ->
                            Ok (Just body)

                        _ ->
                            Ok Nothing
                )
        , timeout = Just (Duration.seconds 30)
        }
        |> Task.andThen
            (\maybeBytes ->
                case maybeBytes of
                    Just bytes ->
                        FileStatus.uploadBytes secretKey bytes
                            |> Task.map Just
                            |> Task.onError (\_ -> Task.succeed Nothing)

                    Nothing ->
                        Task.succeed Nothing
            )


http : SecretId ServerSecret -> Discord.HttpRequest value -> Task BackendOnly Discord.HttpError value
http secretKey request =
    Http.task
        { method = "POST"
        , headers = [ FileStatus.secretKeyHeader secretKey ]
        , url = FileStatus.domain ++ "/file/internal/custom-request"
        , body =
            Json.Encode.object
                [ ( "method", Json.Encode.string request.method )
                , ( "url", Json.Encode.string request.url )
                , ( "headers"
                  , Json.Encode.list
                        (\( key, value ) ->
                            Json.Encode.object
                                [ ( "key", Json.Encode.string key )
                                , ( "value", Json.Encode.string value )
                                ]
                        )
                        ((if request.method == "GET" then
                            []

                          else
                            [ ( "Content-Type", "application/json" ) ]
                         )
                            ++ request.headers
                        )
                  )
                , ( "body"
                  , case request.body of
                        Just body ->
                            Json.Encode.encode 0 body |> Json.Encode.string

                        Nothing ->
                            Json.Encode.null
                  )
                ]
                |> Http.jsonBody
        , resolver =
            Http.stringResolver
                (\response ->
                    case response of
                        Http.BadUrl_ badUrl ->
                            "Bad url " ++ badUrl |> Discord.UnexpectedError |> Err

                        Http.Timeout_ ->
                            Err Discord.Timeout

                        Http.NetworkError_ ->
                            Err Discord.NetworkError

                        Http.BadStatus_ metadata body ->
                            Discord.handleBadStatus metadata body

                        Http.GoodStatus_ _ body ->
                            Discord.handleGoodStatus request.decoder body
                )
        , timeout = Just Duration.minute
        }


{-| Discord rejects thread names that are empty or longer than 100 characters. Since we derive
the name from the message the thread was started from, we need to collapse whitespace (a name
can't span multiple lines), shorten it, and fall back to a placeholder if nothing is left.
-}
threadName : String -> String
threadName text =
    case String.words text |> String.join " " |> String.left 100 |> String.trimRight of
        "" ->
            "Thread"

        name ->
            name


sendMessage :
    SecretId ServerSecret
    -> DiscordFullUserData
    -> Discord.Id Discord.ChannelId
    -> Maybe (Discord.Id Discord.MessageId)
    -> SeqDict (Id FileId) FileData
    -> OneToOne (Discord.Id Discord.StickerId) (Id StickerId)
    -> String
    -> Nonempty (RichText (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId))
    -> Task BackendOnly Discord.HttpError Discord.Message
sendMessage secretKey discordUser channelId maybeReplyTo attachedFiles discordStickers discordText text =
    List.map
        (\( attachmentId, attachment ) ->
            Http.task
                { method = "GET"
                , headers = []
                , url = FileStatus.fileUrl attachment.contentType attachment.fileHash
                , body = Http.emptyBody
                , resolver =
                    Http.bytesResolver
                        (\response ->
                            case response of
                                Http.BadUrl_ _ ->
                                    Err ()

                                Http.Timeout_ ->
                                    Err ()

                                Http.NetworkError_ ->
                                    Err ()

                                Http.BadStatus_ _ _ ->
                                    Err ()

                                Http.GoodStatus_ _ body ->
                                    Ok body
                        )
                , timeout = Duration.seconds 30 |> Just
                }
                |> Task.map (\bytes -> Ok ( attachmentId, attachment, bytes ))
                |> Task.onError (\() -> Task.succeed (Err ()))
        )
        (SeqDict.toList attachedFiles)
        |> Task.sequence
        |> Task.andThen
            (\attachments ->
                let
                    attachments2 : List ( Id FileId, FileData, Bytes )
                    attachments2 =
                        List.filterMap Result.toMaybe attachments
                in
                (if List.isEmpty attachments2 then
                    Task.succeed []

                 else
                    Discord.uploadAttachmentsPayload
                        discordUser.auth
                        channelId
                        (List.map
                            (\( _, fileData, bytes ) ->
                                { fileSize = Bytes.width bytes
                                , filename = FileName.toString fileData.fileName
                                }
                            )
                            attachments2
                        )
                        |> http secretKey
                )
                    |> Task.andThen
                        (\uploadAttachmentsResponse ->
                            uploadAttachments attachments2 uploadAttachmentsResponse
                                |> Task.andThen
                                    (\_ ->
                                        let
                                            uploadAttachmentDict : SeqDict (Id FileId) { filename : String, uploadedFilename : String, contentType : String }
                                            uploadAttachmentDict =
                                                List.map2
                                                    (\a ( fileId, fileData, _ ) ->
                                                        ( fileId
                                                        , { filename = FileName.toString fileData.fileName
                                                          , uploadedFilename = a.uploadFilename
                                                          , contentType = FileStatus.contentTypeHeader fileData.contentType
                                                          }
                                                        )
                                                    )
                                                    uploadAttachmentsResponse
                                                    attachments2
                                                    |> SeqDict.fromList
                                        in
                                        Discord.createMessagePayload
                                            (Discord.userToken discordUser.auth)
                                            { channelId = channelId
                                            , content = discordText
                                            , replyTo = maybeReplyTo
                                            , attachments =
                                                List.filterMap
                                                    (\attachment ->
                                                        case SeqDict.get attachment.attachmentId uploadAttachmentDict of
                                                            Just data ->
                                                                { filename = data.filename
                                                                , uploadedFilename = data.uploadedFilename
                                                                , contentType = data.contentType
                                                                , isSpoilered = attachment.isSpoilered
                                                                }
                                                                    |> Just

                                                            Nothing ->
                                                                Nothing
                                                    )
                                                    (RichText.attachments text)
                                            , stickers =
                                                RichText.stickers text
                                                    |> List.filterMap (\stickerId -> OneToOne.first stickerId discordStickers)
                                                    |> SeqSet.fromList
                                                    |> SeqSet.toList
                                                    -- Discord will reject the message if it has more than 3 stickers
                                                    |> List.take 3
                                            }
                                            |> http secretKey
                                    )
                        )
            )


uploadAttachments : List ( Id FileId, FileData, Bytes ) -> List Discord.UploadAttachmentResponse -> Task BackendOnly x (List (Result () ()))
uploadAttachments files uploadAttachmentsResponses =
    List.map2
        (\( _, fileData, bytes ) uploadAttachmentsResponse ->
            Http.task
                { method = "PUT"
                , headers = []
                , url = uploadAttachmentsResponse.uploadUrl
                , body =
                    Http.bytesBody (FileStatus.contentTypeHeader fileData.contentType) bytes
                , resolver =
                    Http.bytesResolver
                        (\response ->
                            case response of
                                Http.BadUrl_ _ ->
                                    Err ()

                                Http.Timeout_ ->
                                    Err ()

                                Http.NetworkError_ ->
                                    Err ()

                                Http.BadStatus_ _ _ ->
                                    Err ()

                                Http.GoodStatus_ _ _ ->
                                    Ok ()
                        )
                , timeout = Duration.seconds 30 |> Just
                }
                |> Task.map (\() -> Ok ())
                |> Task.onError (\() -> Task.succeed (Err ()))
        )
        files
        uploadAttachmentsResponses
        |> Task.sequence


{-| Loads the most recent messages of a channel or DM we didn't have before a Discord
account's data was loaded. A channel we aren't allowed to read starts out empty rather than
failing the whole load.
-}
getNewChannelMessages :
    SecretId ServerSecret
    -> Discord.Authentication
    -> Discord.Id Discord.ChannelId
    -> Task BackendOnly x (List Discord.Message)
getNewChannelMessages secretKey authentication channelId =
    Discord.getMessagesPayload
        authentication
        { channelId = channelId, limit = newChannelMaxMessages, relativeTo = Discord.MostRecent }
        |> http secretKey
        |> retryWhenRateLimited
        |> Task.onError (\_ -> Task.succeed [])


newChannelMaxMessages : Int
newChannelMaxMessages =
    50


reloadChannelMaxMessages : Int
reloadChannelMaxMessages =
    10000


{-| How many messages to load from each of a channel's threads when the channel is
reloaded. A channel can have a lot of threads and each of them costs a request per 100
messages, so this is much lower than reloadChannelMaxMessages.
-}
reloadThreadMaxMessages : Int
reloadThreadMaxMessages =
    1000


{-| How many posts to load when a guild forum is reloaded. Every post is a thread that
costs at least one request of its own, so a forum is much more expensive to reload than a
channel of the same size.
-}
reloadForumMaxPosts : Int
reloadForumMaxPosts =
    200


{-| How many threads searching a forum's threads returns at most.
-}
forumPostsPerRequest : Int
forumPostsPerRequest =
    25
