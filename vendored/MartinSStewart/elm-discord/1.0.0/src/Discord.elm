module Discord exposing
    ( Authentication, botToken, bearerToken
    , HttpError(..), ErrorCode(..), RateLimit, httpErrorToString, errorCodeToString
    , getChannel, deleteChannel, getMessages, getMessage, MessagesRelativeTo(..), createMessage, getReactions, createReaction, deleteOwnReaction, deleteUserReaction, deleteAllReactions, deleteAllReactionsForEmoji, deleteMessage, bulkDeleteMessage, Channel, PartialChannel, ChannelId, Message, MessageId, Reaction, Attachment, AttachmentId
    , Emoji(..)
    , Guild, GuildId, GuildMember, RoleId, PartialGuild
    , Invite, InviteWithMetadata, InviteCode(..)
    , getCurrentUser, getCurrentUserGuilds, User, PartialUser, UserId, Permissions
    , WebhookId
    , ImageCdnConfig, Png(..), Jpg(..), WebP(..), Gif(..), Choices(..)
    , AchievementId, ActiveThreads, ApplicationId, ArchivedThreads, AttachmentFlags, AutoArchiveDuration(..), AvatarHash, Bits, CaptchaChallengeData, Channel2, ChannelInviteConfig, ChannelType(..), Component(..), ContentInventoryInboxStale, CreateGuildCategoryChannel, CreateGuildTextChannel, CreateGuildVoiceChannel, CustomEmojiId(..), DataUri(..), Embed, EmbedType(..), EmbeddedActivityLocation, EmbeddedActivityUpdateV2, EmojiData, EmojiType(..), GatewayCloseEventCode(..), GatewayCommand(..), GatewayEvent(..), GatewayGuild, GatewayGuildProperties, GatewayUserCommand, GuildBanAdd, GuildDelete, GuildEmojisUpdate, GuildMemberNoUser, GuildMembersChunkData, GuildModifications, GuildPreview, GuildRoleUpdate, GuildScheduledEventUserData, GuildUpdate, HttpRequest, Id(..), ImageHash(..), ImageSize(..), IntegrationId, Intents, LoginResponse, LoginSettings, MergedMember, MessageFlags, MessageReference, MessageSnapshot, MessageType(..), MessageUpdate, Model, Modify(..), Msg(..), Nickname, Nonce(..), OpDispatchBotEvent(..), OpDispatchUserEvent, OptionalData(..), OutMsg(..), Overwrite, OverwriteId, Participant, Presence, PrivateChannel, PrivateChannelId, ReactionAdd, ReactionRemove, ReactionRemoveAll, ReactionRemoveEmoji, ReadyData, ReadySupplementalData, ReferencedMessage(..), Relationship, Role, RoleColors, RoleIconHash, RoleOrUserId(..), RoleTags, Roles(..), ScheduledEventId(..), SearchTagSetting(..), SearchThreadsResult, SequenceCounter(..), SessionId(..), SortOrder(..), Sticker, StickerFormatType(..), StickerId, StickerItem, StickerPack, StickerPackId, StickerType(..), SubscriptionListingId, SupplementalGuild, TagId, TeamId, ThreadMember, ThreadSortType(..), TypingStart, UploadAttachment, UploadAttachmentResponse, UserAuth, UserDiscriminator(..), UserMessageUpdate, UserOutMsg(..), achievementIconUrl, addPinnedChannelMessage, addPinnedChannelMessagePayload, applicationAssetUrl, applicationIconUrl, bulkDeleteMessagePayload, channelIsObfuscated, createChannelInvite, createChannelInvitePayload, createDmChannel, createDmChannelPayload, createGuildCategoryChannel, createGuildCategoryChannelPayload, createGuildEmoji, createGuildEmojiPayload, createGuildTextChannel, createGuildTextChannelPayload, createGuildVoiceChannel, createGuildVoiceChannelPayload, createMessagePayload, createPrivateChannel, createPrivateChannelPayload, createReactionPayload, createdHandle, customEmojiUrl, decodeGatewayEvent, decodeRole, defaultChannelInviteConfig, defaultUserAvatarUrl, deleteAllReactionsForEmojiPayload, deleteAllReactionsPayload, deleteChannelPayload, deleteChannelPermission, deleteChannelPermissionPayload, deleteGuild, deleteGuildEmoji, deleteGuildEmojiPayload, deleteGuildPayload, deleteInvite, deleteInvitePayload, deleteMessagePayload, deleteOwnReactionPayload, deletePinnedChannelMessage, deletePinnedChannelMessagePayload, deleteUserReactionPayload, editMessage, editMessagePayload, encodeGatewayCommand, gatewayCloseEventCodeFromInt, getChannelInvites, getChannelInvitesPayload, getChannelPayload, getCurrentUserGuildsPayload, getCurrentUserPayload, getDirectMessages, getDirectMessagesPayload, getGuild, getGuildChannels, getGuildChannelsPayload, getGuildEmojis, getGuildEmojisPayload, getGuildMember, getGuildMemberPayload, getGuildPayload, getGuildPreview, getGuildPreviewPayload, getInvite, getInvitePayload, getMessagePayload, getMessagesPayload, getPinnedMessages, getPinnedMessagesPayload, getPrivateArchivedThreads, getPrivateArchivedThreadsPayload, getPublicArchivedThreadsPayload, getReactionsPayload, getRelationships, getRelationshipsPayload, getStickerPacks, getStickerPacksPayload, getUser, getUserPayload, guildBannerUrl, guildDiscoverySplashUrl, guildIconUrl, guildSplashUrl, handleBadStatus, handleGoodStatus, handleUserGateway, idFromString, idFromUInt64, idToString, idToUInt64, imageIsAnimated, init, joinThread, joinThreadPayload, leaveGuild, leaveGuildPayload, listActiveThreads, listActiveThreadsPayload, listGuildEmojis, listGuildEmojisPayload, listGuildMembers, listGuildMembersPayload, memberHasChannelPermission, modifyCurrentUser, modifyCurrentUserPayload, modifyGuild, modifyGuildEmoji, modifyGuildEmojiPayload, modifyGuildPayload, noCapabilities, noGuildModifications, noIntents, noPermissions, nonce, requestGuildMembers, searchThreads, searchThreadsPayload, startThreadFromMessage, startThreadFromMessagePayload, stickerUrl, stringToBinary, subscription, teamIconUrl, triggerTypingIndicator, triggerTypingIndicatorPayload, update, uploadAttachments, uploadAttachmentsPayload, userAvatarUrl, userToPartialUser, userToken, userUpdate, websocketGatewayUrl
    )

{-| Useful Discord links:

  - API documentation: <https://discord.com/developers/docs/intro>
    (A lot of their documentation has been reused here. Thanks Discord!)
  - Create bot invites: <https://discordapi.com/permissions.html>

Before starting, note that this package requires user credentials and creates tasks.
If I were evil (or my account got hacked) I could try to sneak in code that sends your Discord credentials to some other server.
For that reason it's probably a good idea to have a look at the source code and double check that it doesn't try anything sneaky!


# Authentication

@docs Authentication, botToken, bearerToken


# Errors

@docs HttpError, ErrorCode, RateLimit, httpErrorToString, errorCodeToString


# Audit Log


# Channel

@docs getChannel, deleteChannel, getMessages, getMessage, MessagesRelativeTo, createMessage, createMarkdownMessage, getReactions, createReaction, deleteOwnReaction, deleteUserReaction, deleteAllReactions, deleteAllReactionsForEmoji, deleteMessage, bulkDeleteMessage, Channel, PartialChannel, ChannelId, Message, MessageId, Reaction, Attachment, AttachmentId


# Emoji

@docs Emoji, EmojiId


# Guild

@docs getUsers, Guild, GuildId, GuildMember, RoleId, PartialGuild


# Invite

@docs Invite, InviteWithMetadata, InviteCode


# User

@docs getCurrentUser, getCurrentUserGuilds, User, PartialUser, UserId, Permissions


# Voice


# Webhook

@docs WebhookId


# CDN

These are functions that return a url pointing to a particular image.

@docs ImageCdnConfig, Png, Jpg, WebP, Gif, Choices, customEmoji, guildIcon, guildSplash, guildDiscoverySplash, guildBanner, defaultUserAvatar, userAvatar, applicationIcon, applicationAsset, achievementIcon, teamIcon

-}

import Array exposing (Array)
import Base64
import Bitwise
import Dict exposing (Dict)
import Duration exposing (Duration, Seconds)
import Http
import Iso8601
import Json.Decode as JD
import Json.Decode.Extra as JD
import Json.Encode as JE
import Json.Encode.Extra as JE
import Quantity exposing (Quantity(..), Rate)
import Random
import SafeJson exposing (SafeJson)
import Set exposing (Set)
import Task exposing (Task)
import Time exposing (Posix(..))
import UInt64 exposing (UInt64)
import Url exposing (Url)
import Url.Builder exposing (QueryParameter)



--- IDs ---


{-| OpaqueVariants
-}
type Id idType
    = Id UInt64


type MessageId
    = MessageId Never


type UserId
    = UserId Never


type RoleId
    = RoleId Never


type IntegrationId
    = IntegrationId Never


type SubscriptionListingId
    = SubscriptionListingId Never


type ChannelId
    = ChannelId Never


{-| Only for user tokens. Bots can't access private channels
-}
type PrivateChannelId
    = PrivateChannelId Never


type GuildId
    = GuildId Never


type WebhookId
    = WebhookId Never


type AttachmentId
    = AttachmentId Never


type CustomEmojiId
    = CustomEmojiId Never


type ApplicationId
    = ApplicationId Never


type OverwriteId
    = OverwriteId Never


type TeamId
    = TeamId Never


type AchievementId
    = AchievementId Never


type StickerId
    = StickerId Never


type StickerPackId
    = StickerPackId Never


type TagId
    = TagId Never


type ScheduledEventId
    = ScheduledEventId Never


encodeId : Id idType -> JE.Value
encodeId id =
    JE.string (idToString id)


decodeId : JD.Decoder (Id idType)
decodeId =
    JD.andThen
        (\text ->
            case idFromString text of
                Just id ->
                    JD.succeed id

                Nothing ->
                    JD.fail "Invalid snowflake ID."
        )
        JD.string


idToString : Id idType -> String
idToString id =
    idToUInt64 id |> UInt64.toString


idFromString : String -> Maybe (Id idType)
idFromString text =
    case UInt64.fromString text of
        Just uint ->
            Id uint |> Just

        Nothing ->
            Nothing


idToUInt64 : Id idType -> UInt64
idToUInt64 (Id id) =
    id


idFromUInt64 : UInt64 -> Id idType
idFromUInt64 =
    Id



--- CHANNEL ENDPOINTS ---


{-| Get a channel by ID.
-}
getChannel : Authentication -> Id ChannelId -> Task HttpError Channel
getChannel authentication channelId =
    getChannelPayload authentication channelId |> toTask


getChannelPayload : Authentication -> Id ChannelId -> HttpRequest Channel
getChannelPayload authentication channelId =
    httpGet authentication decodeChannel [ "channels", idToString channelId ] []



-- Modify channel excluded


{-| Delete a channel, or close a private message.
Requires the `MANAGE_CHANNELS` permission for the guild.
Deleting a category does not delete its child channels; they will have their `parent_id` removed and a Channel Update Gateway event will fire for each of them.
Returns a channel object on success.
Fires a Channel Delete Gateway event.

Deleting a guild channel cannot be undone.
Use this with caution, as it is impossible to undo this action when performed on a guild channel.
In contrast, when used with a private message, it is possible to undo the action by opening a private message with the recipient again.

For Public servers, the set Rules or Guidelines channel and the Moderators-only (Public Server Updates) channel cannot be deleted.

-}
deleteChannel : Authentication -> Id ChannelId -> Task HttpError Channel
deleteChannel authentication channelId =
    deleteChannelPayload authentication channelId |> toTask


deleteChannelPayload : Authentication -> Id ChannelId -> HttpRequest Channel
deleteChannelPayload authentication channelId =
    httpDelete authentication decodeChannel [ "channels", idToString channelId ] [] (JE.string "")


toTask : HttpRequest a -> Task HttpError a
toTask httpRequest =
    Http.task
        { method = httpRequest.method
        , headers = List.map (\( key, value ) -> Http.header key value) httpRequest.headers
        , url = httpRequest.url
        , body =
            case httpRequest.body of
                Just json ->
                    Http.jsonBody json

                Nothing ->
                    Http.emptyBody
        , resolver = Http.stringResolver (resolver httpRequest.decoder)
        , timeout = httpRequest.timeout
        }


{-| Returns the messages for a channel.
If operating on a guild channel, this endpoint requires the `VIEW_CHANNEL` permission to be present on the current user.
If the current user is missing the `READ_MESSAGE_HISTORY` permission in the channel then this will return no messages (since they cannot read the message history).

  - channelId: The channel to get messages from
  - limit: Max number of messages to return (1-100)
  - relativeTo: Relative to which message should we retrieve messages?
    Or should we get the most recent messages?

-}
getMessages : Authentication -> { channelId : Id ChannelId, limit : Int, relativeTo : MessagesRelativeTo } -> Task HttpError (List Message)
getMessages authentication data =
    getMessagesPayload authentication data |> toTask


getMessagesPayload : Authentication -> { channelId : Id ChannelId, limit : Int, relativeTo : MessagesRelativeTo } -> HttpRequest (List Message)
getMessagesPayload authentication { channelId, limit, relativeTo } =
    httpGet
        authentication
        (JD.list decodeMessage)
        [ "channels", idToString channelId, "messages" ]
        (Url.Builder.int "limit" limit
            :: (case relativeTo of
                    Around messageId ->
                        [ Url.Builder.string "around" (idToString messageId) ]

                    Before messageId ->
                        [ Url.Builder.string "before" (idToString messageId) ]

                    After messageId ->
                        [ Url.Builder.string "after" (idToString messageId) ]

                    MostRecent ->
                        []
               )
        )


getDirectMessages : UserAuth -> { channelId : Id PrivateChannelId, limit : Int, relativeTo : MessagesRelativeTo } -> Task HttpError (List Message)
getDirectMessages authentication data =
    getDirectMessagesPayload authentication data |> toTask


getDirectMessagesPayload : UserAuth -> { channelId : Id PrivateChannelId, limit : Int, relativeTo : MessagesRelativeTo } -> HttpRequest (List Message)
getDirectMessagesPayload authentication { channelId, limit, relativeTo } =
    httpGet
        (UserToken authentication)
        (JD.list decodeMessage)
        [ "channels", idToString channelId, "messages" ]
        (Url.Builder.int "limit" limit
            :: (case relativeTo of
                    Around messageId ->
                        [ Url.Builder.string "around" (idToString messageId) ]

                    Before messageId ->
                        [ Url.Builder.string "before" (idToString messageId) ]

                    After messageId ->
                        [ Url.Builder.string "after" (idToString messageId) ]

                    MostRecent ->
                        []
               )
        )


{-| Returns a specific message in the channel.
If operating on a guild channel, this endpoint requires the `READ_MESSAGE_HISTORY` permission to be present on the current user.
-}
getMessage : Authentication -> { channelId : Id ChannelId, messageId : Id MessageId } -> Task HttpError Message
getMessage authentication data =
    getMessagePayload authentication data |> toTask


getMessagePayload : Authentication -> { channelId : Id ChannelId, messageId : Id MessageId } -> HttpRequest Message
getMessagePayload authentication { channelId, messageId } =
    httpGet
        authentication
        decodeMessage
        [ "channels", idToString channelId, "messages", idToString messageId ]
        []


{-| Before using this endpoint, you must connect to and identify with a gateway at least once.

Discord may strip certain characters from message content, like invalid unicode characters or characters which cause unexpected message formatting.
If you are passing user-generated strings into message content, consider sanitizing the data to prevent unexpected behavior and utilizing `allowed_mentions` to prevent unexpected mentions.

Post a message to a guild text or DM channel.
If operating on a guild channel, this endpoint requires the `SEND_MESSAGES` permission to be present on the current user.
If the tts field is set to true, the `SEND_TTS_MESSAGES` permission is required for the message to be spoken.
Returns a message object. Fires a Message Create Gateway event.
See message formatting for more information on how to properly format messages.

The maximum request size when sending a message is 8MB.

-}
createMessage :
    Authentication
    ->
        { channelId : Id ChannelId
        , content : String
        , replyTo : Maybe (Id MessageId)
        , attachments : List CreateMessageAttachment
        , stickers : List (Id StickerId)
        }
    -> Task HttpError Message
createMessage authentication data =
    createMessagePayload authentication data |> toTask


createMessagePayload :
    Authentication
    ->
        { channelId : Id ChannelId
        , content : String
        , replyTo : Maybe (Id MessageId)
        , attachments : List CreateMessageAttachment
        , stickers : List (Id StickerId)
        }
    -> HttpRequest Message
createMessagePayload authentication { channelId, content, replyTo, attachments, stickers } =
    httpPost
        (Just "eyJsb2NhdGlvbiI6ImNoYXRfaW5wdXQifQ==")
        authentication
        decodeMessage
        [ "channels", idToString channelId, "messages" ]
        []
        (( "content", JE.string content )
            :: (case replyTo of
                    Just replyTo_ ->
                        [ ( "message_reference"
                          , JE.object
                                [ ( "message_id", encodeId replyTo_ ) ]
                          )
                        ]

                    Nothing ->
                        []
               )
            ++ (case stickers of
                    [] ->
                        []

                    _ ->
                        [ ( "sticker_ids", JE.list encodeId stickers ) ]
               )
            ++ (case attachments of
                    [] ->
                        []

                    _ ->
                        [ ( "attachments", JE.list identity (List.indexedMap encodeCreateMessageAttachment attachments) ) ]
               )
            |> JE.object
        )


type alias CreateMessageAttachment =
    { filename : String
    , uploadedFilename : String
    , contentType : String
    , isSpoilered : Bool
    }


encodeCreateMessageAttachment : Int -> CreateMessageAttachment -> JE.Value
encodeCreateMessageAttachment index attachment =
    JE.object
        [ ( "id", String.fromInt index |> JE.string )
        , ( "filename", JE.string attachment.filename )
        , ( "uploaded_filename", JE.string attachment.uploadedFilename )
        , ( "original_content_type", JE.string attachment.contentType )
        , ( "is_spoiler", JE.bool attachment.isSpoilered )
        ]


{-| Create a reaction for the message.
This endpoint requires the `READ_MESSAGE_HISTORY` permission to be present on the current user.
Additionally, if nobody else has reacted to the message using this emoji, this endpoint requires the `ADD_REACTIONS` permission to be present on the current user.
-}
createReaction : Authentication -> { channelId : Id ChannelId, messageId : Id MessageId, emoji : Emoji } -> Task HttpError ()
createReaction authentication data =
    createReactionPayload authentication data |> toTask


createReactionPayload : Authentication -> { channelId : Id ChannelId, messageId : Id MessageId, emoji : Emoji } -> HttpRequest ()
createReactionPayload authentication { channelId, messageId, emoji } =
    httpPut
        authentication
        (JD.succeed ())
        [ "channels"
        , idToString channelId
        , "messages"
        , idToString messageId
        , "reactions"
        , urlEncodeEmoji emoji
        , "@me"
        ]
        []
        (JE.object [])


{-| Delete a reaction the current user has made for the message.
-}
deleteOwnReaction : Authentication -> { channelId : Id ChannelId, messageId : Id MessageId, emoji : Emoji } -> Task HttpError ()
deleteOwnReaction authentication data =
    deleteOwnReactionPayload authentication data |> toTask


deleteOwnReactionPayload : Authentication -> { channelId : Id ChannelId, messageId : Id MessageId, emoji : Emoji } -> HttpRequest ()
deleteOwnReactionPayload authentication { channelId, messageId, emoji } =
    httpDelete
        authentication
        (JD.succeed ())
        [ "channels"
        , idToString channelId
        , "messages"
        , idToString messageId
        , "reactions"
        , urlEncodeEmoji emoji
        , "@me"
        ]
        []
        (JE.object [])


{-| Deletes another user's reaction.
This endpoint requires the `MANAGE_MESSAGES` permission to be present on the current user.
-}
deleteUserReaction :
    Authentication
    -> { channelId : Id ChannelId, messageId : Id MessageId, emoji : Emoji, userId : Id UserId }
    -> Task HttpError ()
deleteUserReaction authentication data =
    deleteUserReactionPayload authentication data |> toTask


deleteUserReactionPayload :
    Authentication
    -> { channelId : Id ChannelId, messageId : Id MessageId, emoji : Emoji, userId : Id UserId }
    -> HttpRequest ()
deleteUserReactionPayload authentication { channelId, messageId, emoji, userId } =
    httpDelete
        authentication
        (JD.succeed ())
        [ "channels"
        , idToString channelId
        , "messages"
        , idToString messageId
        , "reactions"
        , urlEncodeEmoji emoji
        , idToString userId
        ]
        []
        (JE.object [])


{-| Get a list of users that reacted with this emoji.
-}
getReactions : Authentication -> { channelId : Id ChannelId, messageId : Id MessageId, emoji : Emoji } -> Task HttpError ()
getReactions authentication data =
    getReactionsPayload authentication data |> toTask


getReactionsPayload : Authentication -> { channelId : Id ChannelId, messageId : Id MessageId, emoji : Emoji } -> HttpRequest ()
getReactionsPayload authentication { channelId, messageId, emoji } =
    httpGet
        authentication
        (JD.succeed ())
        [ "channels"
        , idToString channelId
        , "messages"
        , idToString messageId
        , "reactions"
        , urlEncodeEmoji emoji
        ]
        [ Url.Builder.int "limit" 100 ]


{-| Deletes all reactions on a message.
This endpoint requires the `MANAGE_MESSAGES` permission to be present on the current user.
-}
deleteAllReactions : Authentication -> { channelId : Id ChannelId, messageId : Id MessageId } -> Task HttpError ()
deleteAllReactions authentication data =
    deleteAllReactionsPayload authentication data |> toTask


deleteAllReactionsPayload : Authentication -> { channelId : Id ChannelId, messageId : Id MessageId } -> HttpRequest ()
deleteAllReactionsPayload authentication { channelId, messageId } =
    httpDelete
        authentication
        (JD.succeed ())
        [ "channels", idToString channelId, "messages", idToString messageId, "reactions" ]
        []
        (JE.object [])


{-| Deletes all the reactions for a given emoji on a message.
This endpoint requires the `MANAGE_MESSAGES` permission to be present on the current user.
-}
deleteAllReactionsForEmoji :
    Authentication
    -> { channelId : Id ChannelId, messageId : Id MessageId, emoji : Emoji }
    -> Task HttpError ()
deleteAllReactionsForEmoji authentication data =
    deleteAllReactionsForEmojiPayload authentication data |> toTask


deleteAllReactionsForEmojiPayload :
    Authentication
    -> { channelId : Id ChannelId, messageId : Id MessageId, emoji : Emoji }
    -> HttpRequest ()
deleteAllReactionsForEmojiPayload authentication { channelId, messageId, emoji } =
    httpDelete
        authentication
        (JD.succeed ())
        [ "channels"
        , idToString channelId
        , "messages"
        , idToString messageId
        , "reactions"
        , urlEncodeEmoji emoji
        ]
        []
        (JE.object [])


{-| Edit a previously sent message. The fields content can only be edited by the original message author.
The content field can have a maximum of 2000 characters.
-}
editMessage : Authentication -> { channelId : Id ChannelId, messageId : Id MessageId, content : String } -> Task HttpError ()
editMessage authentication data =
    editMessagePayload authentication data |> toTask


editMessagePayload : Authentication -> { channelId : Id ChannelId, messageId : Id MessageId, content : String } -> HttpRequest ()
editMessagePayload authentication { channelId, messageId, content } =
    httpPatch
        authentication
        (JD.succeed ())
        [ "channels", idToString channelId, "messages", idToString messageId ]
        []
        (JE.object [ ( "content", JE.string content ) ])


{-| Delete a message.
If operating on a guild channel and trying to delete a message that was not sent by the current user, this endpoint requires the `MANAGE_MESSAGES` permission.
-}
deleteMessage : Authentication -> { channelId : Id ChannelId, messageId : Id MessageId } -> Task HttpError ()
deleteMessage authentication data =
    deleteMessagePayload authentication data |> toTask


deleteMessagePayload : Authentication -> { channelId : Id ChannelId, messageId : Id MessageId } -> HttpRequest ()
deleteMessagePayload authentication { channelId, messageId } =
    httpDelete
        authentication
        (JD.succeed ())
        [ "channels", idToString channelId, "messages", idToString messageId ]
        []
        (JE.object [])


{-| Delete multiple messages in a single request.
This endpoint can only be used on guild channels and requires the `MANAGE_MESSAGES` permission.
Any message IDs given that do not exist or are invalid will count towards the minimum and maximum message count (currently 2 and 100 respectively).

This endpoint will not delete messages older than 2 weeks, and will fail with a 400 BAD REQUEST if any message provided is older than that or if any duplicate message IDs are provided.

-}
bulkDeleteMessage :
    Authentication
    ->
        { channelId : Id ChannelId
        , firstMessage : Id MessageId
        , secondMessage : Id MessageId
        , restOfMessages : List (Id MessageId)
        }
    -> Task HttpError ()
bulkDeleteMessage authentication data =
    bulkDeleteMessagePayload authentication data |> toTask


bulkDeleteMessagePayload :
    Authentication
    ->
        { channelId : Id ChannelId
        , firstMessage : Id MessageId
        , secondMessage : Id MessageId
        , restOfMessages : List (Id MessageId)
        }
    -> HttpRequest ()
bulkDeleteMessagePayload authentication { channelId, firstMessage, secondMessage, restOfMessages } =
    httpDelete
        authentication
        (JD.succeed ())
        [ "channels", idToString channelId, "messages", "bulk-delete" ]
        []
        (JE.list JE.string (idToString firstMessage :: idToString secondMessage :: List.map idToString restOfMessages))



-- Edit Channel Permissions excluded


{-| Returns a list of invites for the channel.
Only usable for guild channels. Requires the `MANAGE_CHANNELS` permission.
-}
getChannelInvites : Authentication -> Id ChannelId -> Task HttpError (List InviteWithMetadata)
getChannelInvites authentication channelId =
    getChannelInvitesPayload authentication channelId |> toTask


getChannelInvitesPayload : Authentication -> Id ChannelId -> HttpRequest (List InviteWithMetadata)
getChannelInvitesPayload authentication channelId =
    httpGet
        authentication
        (JD.list decodeInviteWithMetadata)
        [ "channels", idToString channelId, "invites" ]
        []


{-| Default invite settings. Can be used an unlimited number of times but expires after 1 day.
-}
defaultChannelInviteConfig : ChannelInviteConfig
defaultChannelInviteConfig =
    { maxAge = Just (Quantity.round Duration.day)
    , maxUses = Nothing
    , temporaryMembership = False
    , unique = False
    , targetUser = Nothing
    }


{-| Create a new invite object for the channel. Only usable for guild channels.
Requires the `CREATE_INSTANT_INVITE` permission.
-}
createChannelInvite :
    Authentication
    -> Id ChannelId
    -> ChannelInviteConfig
    -> Task HttpError Invite
createChannelInvite authentication channelId data =
    createChannelInvitePayload authentication channelId data |> toTask


createChannelInvitePayload :
    Authentication
    -> Id ChannelId
    -> ChannelInviteConfig
    -> HttpRequest Invite
createChannelInvitePayload authentication channelId { maxAge, maxUses, temporaryMembership, unique, targetUser } =
    httpPost
        Nothing
        authentication
        decodeInvite
        [ "channels", idToString channelId, "invites" ]
        []
        (JE.object
            (( "max_age"
             , case maxAge of
                Just (Quantity maxAge_) ->
                    max 1 maxAge_ |> JE.int

                Nothing ->
                    JE.int 0
             )
                :: ( "max_uses"
                   , case maxUses of
                        Just maxUses_ ->
                            max 1 maxUses_ |> JE.int

                        Nothing ->
                            JE.int 0
                   )
                :: ( "temporary", JE.bool temporaryMembership )
                :: ( "unique", JE.bool unique )
                :: (case targetUser of
                        Just targetUserId ->
                            [ ( "target_user", JE.string (idToString targetUserId) ) ]

                        Nothing ->
                            []
                   )
            )
        )


{-| Delete a channel permission overwrite for a user or role in a channel.
Only usable for guild channels.
Requires the `MANAGE_ROLES` permission. For more information about permissions, see [permissions](https://discord.com/developers/docs/topics/permissions#permissions).
-}
deleteChannelPermission :
    Authentication
    -> { channelId : Id ChannelId, overwriteId : Id OverwriteId }
    -> Task HttpError (List InviteWithMetadata)
deleteChannelPermission authentication data =
    deleteChannelPermissionPayload authentication data |> toTask


deleteChannelPermissionPayload :
    Authentication
    -> { channelId : Id ChannelId, overwriteId : Id OverwriteId }
    -> HttpRequest (List InviteWithMetadata)
deleteChannelPermissionPayload authentication { channelId, overwriteId } =
    httpDelete
        authentication
        (JD.list decodeInviteWithMetadata)
        [ "channels", idToString channelId, "permissions", idToString overwriteId ]
        []
        (JE.object [])


{-| Post a typing indicator for the specified channel.
Generally bots should not implement this route.
However, if a bot is responding to a command and expects the computation to take a few seconds, this endpoint may be called to let the user know that the bot is processing their message.
-}
triggerTypingIndicator : Authentication -> Id ChannelId -> Task HttpError ()
triggerTypingIndicator authentication channelId =
    triggerTypingIndicatorPayload authentication channelId |> toTask


triggerTypingIndicatorPayload : Authentication -> Id ChannelId -> HttpRequest ()
triggerTypingIndicatorPayload authentication channelId =
    httpPost
        Nothing
        authentication
        (JD.succeed ())
        [ "channels", idToString channelId, "typing" ]
        []
        (JE.object [])


{-| Returns all pinned messages in the channel.
-}
getPinnedMessages : Authentication -> Id ChannelId -> Task HttpError (List Message)
getPinnedMessages authentication channelId =
    getPinnedMessagesPayload authentication channelId |> toTask


getPinnedMessagesPayload : Authentication -> Id ChannelId -> HttpRequest (List Message)
getPinnedMessagesPayload authentication channelId =
    httpGet
        authentication
        (JD.list decodeMessage)
        [ "channels", idToString channelId, "pins" ]
        []


{-| Pin a message in a channel. Requires the `MANAGE_MESSAGES` permission.

The max pinned messages is 50.

-}
addPinnedChannelMessage : Authentication -> { channelId : Id ChannelId, messageId : Id MessageId } -> Task HttpError ()
addPinnedChannelMessage authentication data =
    addPinnedChannelMessagePayload authentication data |> toTask


addPinnedChannelMessagePayload : Authentication -> { channelId : Id ChannelId, messageId : Id MessageId } -> HttpRequest ()
addPinnedChannelMessagePayload authentication { channelId, messageId } =
    httpPut
        authentication
        (JD.succeed ())
        [ "channels", idToString channelId, "pins", idToString messageId ]
        []
        (JE.object [])


{-| Delete a pinned message in a channel. Requires the `MANAGE_MESSAGES` permission.
-}
deletePinnedChannelMessage : Authentication -> { channelId : Id ChannelId, messageId : Id MessageId } -> Task HttpError ()
deletePinnedChannelMessage authentication data =
    deletePinnedChannelMessagePayload authentication data |> toTask


deletePinnedChannelMessagePayload : Authentication -> { channelId : Id ChannelId, messageId : Id MessageId } -> HttpRequest ()
deletePinnedChannelMessagePayload authentication { channelId, messageId } =
    httpDelete
        authentication
        (JD.succeed ())
        [ "channels", idToString channelId, "pins", idToString messageId ]
        []
        (JE.object [])



-- Group DM Add Recipient excluded
-- Group DM Remove Recipient excluded
--
--- EMOJI ENDPOINTS ---


{-| Returns a list of emojis for the given guild.
-}
listGuildEmojis : Authentication -> Id GuildId -> Task HttpError (List EmojiData)
listGuildEmojis authentication guildId =
    listGuildEmojisPayload authentication guildId |> toTask


listGuildEmojisPayload : Authentication -> Id GuildId -> HttpRequest (List EmojiData)
listGuildEmojisPayload authentication guildId =
    httpGet
        authentication
        (JD.list decodeEmoji)
        [ "guilds", idToString guildId, "emojis" ]
        []


{-| Returns an emoji for the given guild and emoji IDs.
-}
getGuildEmojis : Authentication -> { guildId : Id GuildId, emojiId : Id Emoji } -> Task HttpError EmojiData
getGuildEmojis authentication data =
    getGuildEmojisPayload authentication data |> toTask


getGuildEmojisPayload : Authentication -> { guildId : Id GuildId, emojiId : Id Emoji } -> HttpRequest EmojiData
getGuildEmojisPayload authentication { guildId, emojiId } =
    httpGet
        authentication
        decodeEmoji
        [ "guilds", idToString guildId, "emojis", idToString emojiId ]
        []


{-| Create a new emoji for the guild. Requires the `MANAGE_EMOJIS` permission.

  - emojiName: Name of the emoji
  - image: A 128x128 emoji image
  - roles: A list of roles in this guild that can use this emoji

Emojis and animated emojis have a maximum file size of 256kb.

-}
createGuildEmoji :
    Authentication
    -> { guildId : Id GuildId, emojiName : String, image : DataUri, roles : Roles }
    -> Task HttpError EmojiData
createGuildEmoji authentication data =
    createGuildEmojiPayload authentication data |> toTask


createGuildEmojiPayload :
    Authentication
    -> { guildId : Id GuildId, emojiName : String, image : DataUri, roles : Roles }
    -> HttpRequest EmojiData
createGuildEmojiPayload authentication { guildId, emojiName, image, roles } =
    httpPost
        Nothing
        authentication
        decodeEmoji
        [ "guilds", idToString guildId, "emojis" ]
        []
        (JE.object
            [ ( "name", JE.string emojiName )
            , ( "image", JE.string (rawDataUri image) )
            , ( "roles", encodeRoles roles )
            ]
        )


{-| Modify the given emoji. Requires the MANAGE\_EMOJIS permission.
-}
modifyGuildEmoji :
    Authentication
    ->
        { guildId : Id GuildId
        , emojiId : Id Emoji
        , emojiName : Modify String
        , roles : Modify Roles
        }
    -> Task HttpError EmojiData
modifyGuildEmoji authentication data =
    modifyGuildEmojiPayload authentication data |> toTask


modifyGuildEmojiPayload :
    Authentication
    ->
        { guildId : Id GuildId
        , emojiId : Id Emoji
        , emojiName : Modify String
        , roles : Modify Roles
        }
    -> HttpRequest EmojiData
modifyGuildEmojiPayload authentication { guildId, emojiId, emojiName, roles } =
    httpPost
        Nothing
        authentication
        decodeEmoji
        [ "guilds", idToString guildId, "emojis" ]
        []
        (JE.object
            ((case emojiName of
                Replace emojiName_ ->
                    [ ( "name", JE.string emojiName_ ) ]

                Unchanged ->
                    []
             )
                ++ (case roles of
                        Replace roles_ ->
                            [ ( "roles", encodeRoles roles_ ) ]

                        Unchanged ->
                            []
                   )
            )
        )


{-| Delete the given emoji. Requires the `MANAGE_EMOJIS` permission.
-}
deleteGuildEmoji : Authentication -> { guildId : Id GuildId, emojiId : Id Emoji } -> Task HttpError ()
deleteGuildEmoji authentication data =
    deleteGuildEmojiPayload authentication data |> toTask


deleteGuildEmojiPayload : Authentication -> { guildId : Id GuildId, emojiId : Id Emoji } -> HttpRequest ()
deleteGuildEmojiPayload authentication { guildId, emojiId } =
    httpDelete
        authentication
        (JD.succeed ())
        [ "guilds", idToString guildId, "emojis", idToString emojiId ]
        []
        (JE.object [])



--- GUILD ENDPOINTS ---


{-| Returns the guild for the given id.
-}
getGuild : Authentication -> Id GuildId -> Task HttpError Guild
getGuild authentication guildId =
    getGuildPayload authentication guildId |> toTask


getGuildPayload : Authentication -> Id GuildId -> HttpRequest Guild
getGuildPayload authentication guildId =
    httpGet
        authentication
        decodeGuild
        [ "guilds", idToString guildId ]
        []


{-| Returns a preview of a guild for the given id.

This endpoint is only for Public guilds

-}
getGuildPreview : Authentication -> Id GuildId -> Task HttpError GuildPreview
getGuildPreview authentication guildId =
    getGuildPreviewPayload authentication guildId |> toTask


getGuildPreviewPayload : Authentication -> Id GuildId -> HttpRequest GuildPreview
getGuildPreviewPayload authentication guildId =
    httpGet
        authentication
        decodeGuildPreview
        [ "guilds", idToString guildId, "preview" ]
        []


noGuildModifications : GuildModifications
noGuildModifications =
    { name = Unchanged
    , region = Unchanged
    , verificationLevel = Unchanged
    , defaultMessageNotifications = Unchanged
    , explicitContentFilter = Unchanged
    , afkChannelId = Unchanged
    , afkTimeout = Unchanged
    , icon = Unchanged
    , ownerId = Unchanged
    , splash = Unchanged
    , banner = Unchanged
    , systemChannelId = Unchanged
    , rulesChannelId = Unchanged
    , publicUpdatesChannelId = Unchanged
    , preferredLocale = Unchanged
    }


{-| Modify a guild's settings. Requires the `MANAGE_GUILD` permission.

If you only plan on changing one or two things then I recommend this approach:

    import Discord exposing (Modify(..))

    noChanges =
        Discord.noGuildModifications

    changeGuildName =
        Discord.modifyGuild
            myAuth
            myGuildId
            { noChange | name = Replace "New Guild Name" }

-}
modifyGuild : Authentication -> Id GuildId -> GuildModifications -> Task HttpError Guild
modifyGuild authentication guildId modifications =
    modifyGuildPayload authentication guildId modifications |> toTask


modifyGuildPayload : Authentication -> Id GuildId -> GuildModifications -> HttpRequest Guild
modifyGuildPayload authentication guildId modifications =
    httpPatch
        authentication
        decodeGuild
        [ "guilds", idToString guildId ]
        []
        (JE.object
            (encodeModify "name" JE.string modifications.name
                ++ encodeModify "region" (JE.maybe JE.string) modifications.region
                ++ encodeModify "verification_level" (JE.maybe JE.int) modifications.verificationLevel
                ++ encodeModify "default_message_notifications" (JE.maybe JE.int) modifications.defaultMessageNotifications
                ++ encodeModify "explicit_content_filter" (JE.maybe JE.int) modifications.explicitContentFilter
                ++ encodeModify "afk_channel_id" (JE.maybe encodeId) modifications.afkChannelId
                ++ encodeModify "afk_timeout" encodeQuantityInt modifications.afkTimeout
                ++ encodeModify "icon" (JE.maybe encodeDataUri) modifications.icon
                ++ encodeModify "owner_id" encodeId modifications.ownerId
                ++ encodeModify "splash" (JE.maybe encodeDataUri) modifications.splash
                ++ encodeModify "banner" (JE.maybe encodeDataUri) modifications.banner
                ++ encodeModify "system_channel_id" (JE.maybe encodeId) modifications.systemChannelId
                ++ encodeModify "rules_channel_id" (JE.maybe encodeId) modifications.rulesChannelId
                ++ encodeModify "public_updates_channel_id" (JE.maybe encodeId) modifications.publicUpdatesChannelId
                ++ encodeModify "preferred_locale" (JE.maybe JE.string) modifications.preferredLocale
            )
        )


{-| Delete a guild permanently. User must be owner.
-}
deleteGuild : Authentication -> Id GuildId -> Task HttpError ()
deleteGuild authentication guildId =
    deleteGuildPayload authentication guildId |> toTask


deleteGuildPayload : Authentication -> Id GuildId -> HttpRequest ()
deleteGuildPayload authentication guildId =
    httpDelete authentication (JD.succeed ()) [ "guilds", idToString guildId ] [] (JE.object [])


{-| Returns a list of guild channels.
-}
getGuildChannels : Authentication -> Id GuildId -> Task HttpError (List Channel2)
getGuildChannels authentication guildId =
    getGuildChannelsPayload authentication guildId |> toTask


getGuildChannelsPayload : Authentication -> Id GuildId -> HttpRequest (List Channel2)
getGuildChannelsPayload authentication guildId =
    httpGet authentication (JD.list decodeChannel2) [ "guilds", idToString guildId, "channels" ] []


{-| Create a new text channel for the guild. Requires the `MANAGE_CHANNELS` permission.
-}
createGuildTextChannel : Authentication -> CreateGuildTextChannel -> Task HttpError Channel
createGuildTextChannel authentication config =
    createGuildTextChannelPayload authentication config |> toTask


createGuildTextChannelPayload : Authentication -> CreateGuildTextChannel -> HttpRequest Channel
createGuildTextChannelPayload authentication config =
    httpPost
        Nothing
        authentication
        decodeChannel
        [ "guilds", idToString config.guildId, "channels" ]
        []
        (JE.object
            (( "name", JE.string config.name )
                :: ( "type", JE.int 0 )
                :: ( "topic", JE.string config.topic )
                :: ( "nsfw", JE.bool config.nsfw )
                :: encodeOptionalData "parent_id" encodeId config.parentId
                ++ encodeOptionalData "position" JE.int config.position
                ++ encodeOptionalData "rate_limit_per_user" encodeQuantityInt config.rateLimitPerUser
            )
        )


{-| Create a new voice channel for the guild. Requires the `MANAGE_CHANNELS` permission.
-}
createGuildVoiceChannel : Authentication -> CreateGuildVoiceChannel -> Task HttpError Channel
createGuildVoiceChannel authentication config =
    createGuildVoiceChannelPayload authentication config |> toTask


createGuildVoiceChannelPayload : Authentication -> CreateGuildVoiceChannel -> HttpRequest Channel
createGuildVoiceChannelPayload authentication config =
    httpPost
        Nothing
        authentication
        decodeChannel
        [ "guilds", idToString config.guildId, "channels" ]
        []
        (JE.object
            (( "name", JE.string config.name )
                :: ( "type", JE.int 2 )
                :: ( "topic", JE.string config.topic )
                :: ( "nsfw", JE.bool config.nsfw )
                :: encodeOptionalData "parent_id" encodeId config.parentId
                ++ encodeOptionalData "position" JE.int config.position
                ++ encodeOptionalData "bitrate" encodeQuantityInt config.bitrate
                ++ encodeOptionalData "user_limit" JE.int config.userLimit
            )
        )


{-| Create a new category for the guild that you can place other channels in.
Requires the `MANAGE_CHANNELS` permission.
-}
createGuildCategoryChannel : Authentication -> CreateGuildCategoryChannel -> Task HttpError Channel
createGuildCategoryChannel authentication config =
    createGuildCategoryChannelPayload authentication config |> toTask


createGuildCategoryChannelPayload : Authentication -> CreateGuildCategoryChannel -> HttpRequest Channel
createGuildCategoryChannelPayload authentication config =
    httpPost
        Nothing
        authentication
        decodeChannel
        [ "guilds", idToString config.guildId, "channels" ]
        []
        (JE.object
            (( "name", JE.string config.name )
                :: ( "type", JE.int 4 )
                :: encodeOptionalData "position" JE.int config.position
            )
        )



--Modify Guild Channel Positions excluded


{-| Returns a guild member for the specified user.
-}
getGuildMember : Authentication -> Id GuildId -> Id UserId -> Task HttpError GuildMember
getGuildMember authentication guildId userId =
    getGuildMemberPayload authentication guildId userId |> toTask


getGuildMemberPayload : Authentication -> Id GuildId -> Id UserId -> HttpRequest GuildMember
getGuildMemberPayload authentication guildId userId =
    httpGet
        authentication
        decodeGuildMember
        [ "guilds", idToString guildId, "members", idToString userId ]
        []


{-| Returns a list of guild members that are members of the guild. (not supported for user tokens)

  - limit: Max number of members to return (1-1000)
  - after: The highest user id in the previous page

<https://discord.com/developers/docs/resources/guild#list-guild-members>

-}
listGuildMembers :
    Authentication
    -> { guildId : Id GuildId, limit : Int, after : OptionalData (Id UserId) }
    -> Task HttpError (List GuildMember)
listGuildMembers authentication data =
    listGuildMembersPayload authentication data |> toTask


listGuildMembersPayload :
    Authentication
    -> { guildId : Id GuildId, limit : Int, after : OptionalData (Id UserId) }
    -> HttpRequest (List GuildMember)
listGuildMembersPayload authentication { guildId, limit, after } =
    httpGet
        authentication
        (JD.list decodeGuildMember)
        [ "guilds", idToString guildId, "members" ]
        (Url.Builder.int "limit" limit
            :: (case after of
                    Included after_ ->
                        [ Url.Builder.string "after" (idToString after_) ]

                    Missing ->
                        []
               )
        )


type AutoArchiveDuration
    = ArchiveAfter60Minutes
    | ArchiveAfter1440Minutes
    | ArchiveAfter4320Minutes
    | ArchiveAfter10080Minutes


{-| <https://discord.com/developers/docs/resources/guild#list-active-guild-threads> (not allowed for user tokens)
-}
listActiveThreads : Authentication -> Id GuildId -> Task HttpError ActiveThreads
listActiveThreads authentication guildId =
    listActiveThreadsPayload authentication guildId |> toTask


listActiveThreadsPayload : Authentication -> Id GuildId -> HttpRequest ActiveThreads
listActiveThreadsPayload authentication guildId =
    httpGet
        authentication
        decodeActiveThreads
        [ "guilds", idToString guildId, "threads", "active" ]
        []


{-| <https://docs.discord.food/resources/channel#get-public-archived-threads>
-}
getPublicArchivedThreads :
    Authentication
    ->
        { channelId : Id ChannelId
        , before : Maybe Time.Posix
        , limit : Maybe Int
        }
    -> Task HttpError ArchivedThreads
getPublicArchivedThreads authentication params =
    getPublicArchivedThreadsPayload authentication params |> toTask


getPublicArchivedThreadsPayload :
    Authentication
    ->
        { channelId : Id ChannelId
        , before : Maybe Time.Posix
        , limit : Maybe Int
        }
    -> HttpRequest ArchivedThreads
getPublicArchivedThreadsPayload authentication { channelId, before, limit } =
    let
        queryParams : List QueryParameter
        queryParams =
            List.filterMap identity
                [ Maybe.map (\t -> Url.Builder.string "before" (Iso8601.fromTime t)) before
                , Maybe.map (\l -> Url.Builder.string "limit" (String.fromInt l)) limit
                ]
    in
    httpGet
        authentication
        decodeArchivedThreads
        [ "channels", idToString channelId, "threads", "archived", "public" ]
        queryParams


{-| <https://docs.discord.food/resources/channel#get-private-archived-threads>
-}
getPrivateArchivedThreads :
    Authentication
    ->
        { channelId : Id ChannelId
        , before : Maybe Time.Posix
        , limit : Maybe Int
        }
    -> Task HttpError ArchivedThreads
getPrivateArchivedThreads authentication params =
    getPrivateArchivedThreadsPayload authentication params |> toTask


getPrivateArchivedThreadsPayload :
    Authentication
    ->
        { channelId : Id ChannelId
        , before : Maybe Time.Posix
        , limit : Maybe Int
        }
    -> HttpRequest ArchivedThreads
getPrivateArchivedThreadsPayload authentication { channelId, before, limit } =
    let
        queryParams : List QueryParameter
        queryParams =
            List.filterMap identity
                [ Maybe.map (\t -> Url.Builder.string "before" (Iso8601.fromTime t)) before
                , Maybe.map (\l -> Url.Builder.string "limit" (String.fromInt l)) limit
                ]
    in
    httpGet
        authentication
        decodeArchivedThreads
        [ "channels", idToString channelId, "threads", "archived", "private" ]
        queryParams


{-| <https://discord.com/developers/docs/resources/channel#start-thread-from-message>
-}
startThreadFromMessage :
    Authentication
    ->
        { channelId : Id ChannelId
        , messageId : Id MessageId
        , name : String
        , autoArchiveDuration : OptionalData AutoArchiveDuration
        , rateLimitPerUser : OptionalData (Quantity Int Seconds)
        }
    -> Task HttpError Channel
startThreadFromMessage authentication data =
    startThreadFromMessagePayload authentication data |> toTask


startThreadFromMessagePayload :
    Authentication
    ->
        { channelId : Id ChannelId
        , messageId : Id MessageId
        , name : String
        , autoArchiveDuration : OptionalData AutoArchiveDuration
        , rateLimitPerUser : OptionalData (Quantity Int Seconds)
        }
    -> HttpRequest Channel
startThreadFromMessagePayload authentication { channelId, messageId, name, autoArchiveDuration, rateLimitPerUser } =
    httpPost
        Nothing
        authentication
        decodeChannel
        [ "channels", idToString channelId, "messages", idToString messageId, "threads" ]
        []
        (JE.object
            ([ ( "name", JE.string name )
             ]
                ++ (case autoArchiveDuration of
                        Included duration ->
                            [ ( "auto_archive_duration"
                              , case duration of
                                    ArchiveAfter60Minutes ->
                                        JE.int 60

                                    ArchiveAfter1440Minutes ->
                                        JE.int 1440

                                    ArchiveAfter4320Minutes ->
                                        JE.int 4320

                                    ArchiveAfter10080Minutes ->
                                        JE.int 10080
                              )
                            ]

                        Missing ->
                            []
                   )
                ++ (case rateLimitPerUser of
                        Included duration ->
                            [ ( "rate_limit_per_user", JE.int (Quantity.unwrap duration) ) ]

                        Missing ->
                            []
                   )
            )
        )


{-| <https://docs.discord.com/developers/resources/channel#join-thread>
-}
joinThread : Authentication -> Id MessageId -> Task HttpError ()
joinThread authentication channelId =
    joinThreadPayload authentication channelId |> toTask


{-| <https://docs.discord.com/developers/resources/channel#join-thread>
-}
joinThreadPayload : Authentication -> Id MessageId -> HttpRequest ()
joinThreadPayload authentication channelId =
    httpPut
        authentication
        (JD.succeed ())
        [ "channels", idToString channelId, "thread-members", "@me" ]
        []
        (JE.object [])


type alias ActiveThreads =
    { threads : List Channel
    , members : List ThreadMember
    }


type alias ArchivedThreads =
    { threads : List Channel
    , members : List ThreadMember
    , hasMore : Bool
    }


type alias ThreadMember =
    { threadId : Id ChannelId
    , userId : Id UserId
    , joinTimestamp : Time.Posix
    , flags : Int
    }


type alias SearchThreadsResult =
    { threads : List Channel
    , members : List ThreadMember
    , hasMore : Bool
    , totalResults : Int
    , firstMessages : Maybe (List Message)
    }


type ThreadSortType
    = LastMessageTime
    | ArchiveTime
    | Relevance
    | CreationTime


type SortOrder
    = Ascending
    | Descending


type SearchTagSetting
    = MatchSome
    | MatchAll
    | MatchNone


{-| <https://docs.discord.food/resources/channel#search-threads>
-}
searchThreads :
    Authentication
    ->
        { channelId : Id ChannelId
        , name : Maybe String
        , slop : Maybe Int
        , tag : Maybe (List (Id TagId))
        , tagSetting : Maybe SearchTagSetting
        , archived : Maybe Bool
        , sortBy : Maybe ThreadSortType
        , sortOrder : Maybe SortOrder
        , limit : Maybe Int
        , offset : Maybe Int
        , maxId : Maybe (Id ChannelId)
        , minId : Maybe (Id ChannelId)
        }
    -> Task HttpError SearchThreadsResult
searchThreads authentication params =
    searchThreadsPayload authentication params |> toTask


searchThreadsPayload :
    Authentication
    ->
        { channelId : Id ChannelId
        , name : Maybe String
        , slop : Maybe Int
        , tag : Maybe (List (Id TagId))
        , tagSetting : Maybe SearchTagSetting
        , archived : Maybe Bool
        , sortBy : Maybe ThreadSortType
        , sortOrder : Maybe SortOrder
        , limit : Maybe Int
        , offset : Maybe Int
        , maxId : Maybe (Id ChannelId)
        , minId : Maybe (Id ChannelId)
        }
    -> HttpRequest SearchThreadsResult
searchThreadsPayload authentication { channelId, name, slop, tag, tagSetting, archived, sortBy, sortOrder, limit, offset, maxId, minId } =
    let
        tagParams : List QueryParameter
        tagParams =
            tag
                |> Maybe.map (List.map (\t -> Url.Builder.string "tag" (idToString t)))
                |> Maybe.withDefault []

        queryParams : List QueryParameter
        queryParams =
            tagParams
                ++ List.filterMap identity
                    [ Maybe.map (\n -> Url.Builder.string "name" n) name
                    , Maybe.map (\s -> Url.Builder.int "slop" s) slop
                    , Maybe.map
                        (\setting ->
                            Url.Builder.string "tag_setting"
                                (case setting of
                                    MatchSome ->
                                        "match_some"

                                    MatchAll ->
                                        "match_all"

                                    MatchNone ->
                                        "match_none"
                                )
                        )
                        tagSetting
                    , Maybe.map
                        (\a ->
                            Url.Builder.string "archived"
                                (if a then
                                    "true"

                                 else
                                    "false"
                                )
                        )
                        archived
                    , Maybe.map
                        (\sort ->
                            Url.Builder.string "sort_by"
                                (case sort of
                                    LastMessageTime ->
                                        "last_message_time"

                                    ArchiveTime ->
                                        "archive_time"

                                    Relevance ->
                                        "relevance"

                                    CreationTime ->
                                        "creation_time"
                                )
                        )
                        sortBy
                    , Maybe.map
                        (\order ->
                            Url.Builder.string "sort_order"
                                (case order of
                                    Ascending ->
                                        "asc"

                                    Descending ->
                                        "desc"
                                )
                        )
                        sortOrder
                    , Maybe.map (\l -> Url.Builder.int "limit" l) limit
                    , Maybe.map (\o -> Url.Builder.int "offset" o) offset
                    , Maybe.map (\id -> Url.Builder.string "max_id" (idToString id)) maxId
                    , Maybe.map (\id -> Url.Builder.string "min_id" (idToString id)) minId
                    ]
    in
    httpGet
        authentication
        decodeSearchThreadsResult
        [ "channels", idToString channelId, "threads", "search" ]
        queryParams



--- INVITE ENDPOINTS ---


{-| Returns an invite for the given code.
-}
getInvite : Authentication -> InviteCode -> Task HttpError Invite
getInvite authentication inviteCode =
    getInvitePayload authentication inviteCode |> toTask


getInvitePayload : Authentication -> InviteCode -> HttpRequest Invite
getInvitePayload authentication (InviteCode inviteCode) =
    httpGet
        authentication
        decodeInvite
        [ "invites", inviteCode ]
        [ Url.Builder.string "with_counts" "true" ]


{-| Delete an invite.
Requires the `MANAGE_CHANNELS` permission on the channel this invite belongs to, or `MANAGE_GUILD` to remove any invite across the guild.
-}
deleteInvite : Authentication -> InviteCode -> Task HttpError Invite
deleteInvite authentication inviteCode =
    deleteInvitePayload authentication inviteCode |> toTask


deleteInvitePayload : Authentication -> InviteCode -> HttpRequest Invite
deleteInvitePayload authentication (InviteCode inviteCode) =
    httpDelete
        authentication
        decodeInvite
        [ "invites", inviteCode ]
        []
        (JE.object [])



--- USER ENDPOINTS ---


{-| Returns the user object of the requester's account.
For OAuth2, this requires the identify scope, which will return the object without an email, and optionally the email scope, which returns the object with an email.
-}
getCurrentUser : Authentication -> Task HttpError User
getCurrentUser authentication =
    getCurrentUserPayload authentication |> toTask


getCurrentUserPayload : Authentication -> HttpRequest User
getCurrentUserPayload authentication =
    httpGet
        authentication
        decodeUser
        [ "users", "@me" ]
        []


{-| Returns a user object for a given user ID.
-}
getUser : Authentication -> Id UserId -> Task HttpError User
getUser authentication userId =
    getUserPayload authentication userId |> toTask


getUserPayload : Authentication -> Id UserId -> HttpRequest User
getUserPayload authentication userId =
    httpGet authentication decodeUser [ "users", idToString userId ] []


createDmChannel : Authentication -> Id UserId -> Task HttpError Channel
createDmChannel authentication userId =
    createDmChannelPayload authentication userId |> toTask


createDmChannelPayload : Authentication -> Id UserId -> HttpRequest Channel
createDmChannelPayload authentication userId =
    httpPost
        Nothing
        authentication
        decodeChannel
        [ "users", "@me", "channels" ]
        []
        (JE.object [ ( "recipient_id", encodeId userId ) ])


{-| Modify the requester's user account settings.

  - username: The user's username. If changed, may cause the [`user's discriminator`](#UserDiscriminator) to be randomized.
  - avatar: Modifies the user's avatar (aka profile picture)

-}
modifyCurrentUser :
    Authentication
    -> { username : Modify String, avatar : Modify (Maybe DataUri) }
    -> Task HttpError User
modifyCurrentUser authentication modifications =
    modifyCurrentUserPayload authentication modifications |> toTask


modifyCurrentUserPayload :
    Authentication
    -> { username : Modify String, avatar : Modify (Maybe DataUri) }
    -> HttpRequest User
modifyCurrentUserPayload authentication modifications =
    httpPatch
        authentication
        decodeUser
        [ "users", "@me" ]
        []
        (JE.object
            (encodeModify "username" JE.string modifications.username
                ++ encodeModify "avatar" (JE.maybe encodeDataUri) modifications.avatar
            )
        )


{-| Returns a list of partial guilds the current user is a member of. Requires the guilds OAuth2 scope.
-}
getCurrentUserGuilds : Authentication -> Task HttpError (List PartialGuild)
getCurrentUserGuilds authentication =
    getCurrentUserGuildsPayload authentication |> toTask


getCurrentUserGuildsPayload : Authentication -> HttpRequest (List PartialGuild)
getCurrentUserGuildsPayload authentication =
    httpGet
        authentication
        (JD.list decodePartialGuild)
        [ "users", "@me", "guilds" ]
        []


{-| Leave a guild.
-}
leaveGuild : Authentication -> Id GuildId -> Task HttpError ()
leaveGuild authentication guildId =
    leaveGuildPayload authentication guildId |> toTask


leaveGuildPayload : Authentication -> Id GuildId -> HttpRequest ()
leaveGuildPayload authentication guildId =
    httpDelete
        authentication
        (JD.succeed ())
        [ "users", "@me", "guilds", idToString guildId ]
        []
        (JE.object [])



-- Get User DMs excluded
-- Create DM excluded
-- Create Group DM excluded
-- Get User Connections excluded
--- VOICE ENDPOINTS ---
--- WEBHOOK ENDPOINTS ---
--- CDN ENDPOINTS ---


imageIsAnimated : ImageHash hashType -> Bool
imageIsAnimated (ImageHash hash) =
    String.startsWith "a_" hash


customEmojiUrl : ImageSize -> Maybe (Choices Png Gif Never Never) -> Id Emoji -> String
customEmojiUrl size imageType emojiId =
    Url.Builder.crossOrigin
        discordCdnUrl
        [ "emojis"
        , idToString emojiId
            ++ (case imageType of
                    Just imageType2 ->
                        imageExtensionPngGif imageType2

                    Nothing ->
                        ""
               )
        ]
        (imageSizeQuery size)


stickerUrl : StickerType -> StickerFormatType -> Id StickerId -> String
stickerUrl stickerType stickerFormat stickerId =
    let
        fileExtension : String
        fileExtension =
            case stickerFormat of
                PngFormat ->
                    ".png"

                ApngFormat ->
                    ".png"

                LottieFormat ->
                    ".json"

                GifFormat ->
                    ".gif"
    in
    case stickerType of
        GuildSticker ->
            Url.Builder.crossOrigin
                "https://media.discordapp.net"
                [ "stickers", idToString stickerId ++ fileExtension ]
                [ Url.Builder.int "size" 480
                , Url.Builder.string "quality" "lossless"
                ]

        StandardSticker ->
            Url.Builder.crossOrigin "https://discord.com" [ "stickers", idToString stickerId ++ fileExtension ] []


guildIconUrl : ImageCdnConfig (Choices Png Jpg WebP Gif) -> Id GuildId -> ImageHash IconHash -> String
guildIconUrl { size, imageType } guildId iconHash =
    Url.Builder.crossOrigin
        discordCdnUrl
        [ "icons", idToString guildId, rawHash iconHash ++ imageExtensionPngJpgWebpGif imageType ]
        (imageSizeQuery size)


guildSplashUrl : ImageCdnConfig (Choices Png Jpg WebP Never) -> Id GuildId -> ImageHash SplashHash -> String
guildSplashUrl { size, imageType } guildId splashHash =
    Url.Builder.crossOrigin
        discordCdnUrl
        [ "splashes", idToString guildId, rawHash splashHash ++ imageExtensionPngJpgWebp imageType ]
        (imageSizeQuery size)


guildDiscoverySplashUrl : ImageCdnConfig (Choices Png Jpg WebP Never) -> Id GuildId -> ImageHash DiscoverySplashHash -> String
guildDiscoverySplashUrl { size, imageType } guildId discoverySplashHash =
    Url.Builder.crossOrigin
        discordCdnUrl
        [ "discovery-splashes", idToString guildId, rawHash discoverySplashHash ++ imageExtensionPngJpgWebp imageType ]
        (imageSizeQuery size)


guildBannerUrl : ImageCdnConfig (Choices Png Jpg WebP Never) -> Id GuildId -> ImageHash BannerHash -> String
guildBannerUrl { size, imageType } guildId splashHash =
    Url.Builder.crossOrigin
        discordCdnUrl
        [ "banners", idToString guildId, rawHash splashHash ++ imageExtensionPngJpgWebp imageType ]
        (imageSizeQuery size)


defaultUserAvatarUrl : ImageSize -> Id UserId -> String
defaultUserAvatarUrl size userId =
    let
        discriminator : String
        discriminator =
            UInt64.mod (UInt64.shiftRightZfBy 22 (idToUInt64 userId)) (UInt64.fromInt 6) |> UInt64.toString
    in
    Url.Builder.crossOrigin
        discordCdnUrl
        [ "embed", "avatars", discriminator ++ ".png" ]
        (imageSizeQuery size)


userAvatarUrl : ImageCdnConfig (Choices Png Jpg WebP Gif) -> Id UserId -> ImageHash AvatarHash -> String
userAvatarUrl { size, imageType } guildId avatarHash =
    Url.Builder.crossOrigin
        discordCdnUrl
        [ "avatars", idToString guildId, rawHash avatarHash ++ imageExtensionPngJpgWebpGif imageType ]
        (imageSizeQuery size)


applicationIconUrl : ImageCdnConfig (Choices Png Jpg WebP Never) -> Id ApplicationId -> ImageHash ApplicationIconHash -> String
applicationIconUrl { size, imageType } applicationId applicationIconHash =
    Url.Builder.crossOrigin
        discordCdnUrl
        [ "app-icons", idToString applicationId, rawHash applicationIconHash ++ imageExtensionPngJpgWebp imageType ]
        (imageSizeQuery size)


applicationAssetUrl : ImageCdnConfig (Choices Png Jpg WebP Never) -> Id ApplicationId -> ImageHash ApplicationAssetHash -> String
applicationAssetUrl { size, imageType } applicationId applicationAssetHash =
    Url.Builder.crossOrigin
        discordCdnUrl
        [ "app-assets", idToString applicationId, rawHash applicationAssetHash ++ imageExtensionPngJpgWebp imageType ]
        (imageSizeQuery size)


achievementIconUrl : ImageCdnConfig (Choices Png Jpg WebP Never) -> Id ApplicationId -> Id AchievementId -> ImageHash AchievementIconHash -> String
achievementIconUrl { size, imageType } applicationId achievementId achievementIconHash =
    Url.Builder.crossOrigin
        discordCdnUrl
        [ "app-assets"
        , idToString applicationId
        , "achievements"
        , idToString achievementId
        , "icons"
        , rawHash achievementIconHash ++ imageExtensionPngJpgWebp imageType
        ]
        (imageSizeQuery size)


teamIconUrl : ImageCdnConfig (Choices Png Jpg WebP Never) -> Id TeamId -> ImageHash TeamIconHash -> String
teamIconUrl { size, imageType } teamId teamIconHash =
    Url.Builder.crossOrigin
        discordCdnUrl
        [ "team-icons", idToString teamId, rawHash teamIconHash ++ ".png" ]
        (imageSizeQuery size)



--- STICKERS ---


getStickerPacks : Task HttpError (List StickerPack)
getStickerPacks =
    toTask getStickerPacksPayload


getStickerPacksPayload : HttpRequest (List StickerPack)
getStickerPacksPayload =
    { method = "GET"
    , headers = []
    , url =
        Url.Builder.crossOrigin
            discordApiUrl
            [ "sticker-packs" ]
            []
    , decoder = JD.field "sticker_packs" (JD.list decodeStickerPack)
    , body = Nothing
    , timeout = Just 60000
    }


type alias StickerPack =
    { id : Id StickerPackId
    , stickers : List Sticker
    , name : String
    , description : String
    }


decodeStickerPack : JD.Decoder StickerPack
decodeStickerPack =
    JD.succeed StickerPack
        |> JD.andMap (JD.field "id" decodeId)
        |> JD.andMap (JD.field "stickers" (JD.list decodeSticker))
        |> JD.andMap (JD.field "name" JD.string)
        |> JD.andMap (JD.field "description" JD.string)



--- MISCELLANEOUS ---


discordApiUrl : String
discordApiUrl =
    "https://discord.com/api/v9"


discordCdnUrl : String
discordCdnUrl =
    "https://cdn.discordapp.com"


{-| Looks something like this `MTk4NjIyNDzNDcxOTI1MjQ4.Cl2FMQ.ZnCjm1XVWvRze4b7Cq4se7kKWs`.
See the [Discord documentation](https://discord.com/developers/docs/reference#authentication) for more info.
-}
botToken : String -> Authentication
botToken =
    BotToken


{-| Looks something like this `CZhtkLDpNYXgPH9Ml6shqh2OwykChw`.
See the [Discord documentation](https://discord.com/developers/docs/reference#authentication) for more info.
-}
bearerToken : String -> Authentication
bearerToken =
    BearerToken


userToken : UserAuth -> Authentication
userToken =
    UserToken


rawHash : ImageHash hashType -> String
rawHash (ImageHash hash) =
    hash


httpPost : Maybe String -> Authentication -> JD.Decoder a -> List String -> List QueryParameter -> JE.Value -> HttpRequest a
httpPost maybeXContextProperties authentication decoder path queryParameters body =
    http maybeXContextProperties authentication "POST" decoder path queryParameters (Just body)


httpPut : Authentication -> JD.Decoder a -> List String -> List QueryParameter -> JE.Value -> HttpRequest a
httpPut authentication decoder path queryParameters body =
    http Nothing authentication "PUT" decoder path queryParameters (Just body)


httpPatch : Authentication -> JD.Decoder a -> List String -> List QueryParameter -> JE.Value -> HttpRequest a
httpPatch authentication decoder path queryParameters body =
    http Nothing authentication "PATCH" decoder path queryParameters (Just body)


httpDelete : Authentication -> JD.Decoder a -> List String -> List QueryParameter -> JE.Value -> HttpRequest a
httpDelete authentication decoder path queryParameters body =
    http Nothing authentication "DELETE" decoder path queryParameters (Just body)


httpGet : Authentication -> JD.Decoder a -> List String -> List QueryParameter -> HttpRequest a
httpGet authentication decoder path queryParameters =
    http Nothing authentication "GET" decoder path queryParameters Nothing


type alias HttpRequest a =
    { method : String
    , headers : List ( String, String )
    , url : String
    , body : Maybe JE.Value
    , decoder : JD.Decoder a
    , timeout : Maybe Float
    }


header : String -> String -> ( String, String )
header key value =
    ( key, value )


http : Maybe String -> Authentication -> String -> JD.Decoder a -> List String -> List QueryParameter -> Maybe JE.Value -> HttpRequest a
http maybeXContextProperties authentication requestType decoder path queryParameters body =
    { method = requestType
    , headers =
        header "Authorization"
            (case authentication of
                BotToken token ->
                    "Bot " ++ token

                BearerToken token ->
                    "Bearer " ++ token

                UserToken record ->
                    record.token
            )
            :: (case authentication of
                    UserToken data ->
                        [ header "Host" "discord.com"
                        , header "Pragma" "no-cache"
                        , header "Referer" "https://discord.com/"
                        , header "Sec-Fetch-Dest" "empty"
                        , header "Sec-Fetch-Mode" "cors"
                        , header "Sec-Fetch-Site" "same-origin"
                        , header "User-Agent" data.userAgent
                        ]
                            ++ (case maybeXContextProperties of
                                    Just xContextProperties ->
                                        [ header "X-Context-Properties" xContextProperties ]

                                    Nothing ->
                                        []
                               )
                            ++ [ header "X-Debug-Options" "bugReporterEnabled"
                               , header "X-Discord-Locale" "en-US"
                               , header "X-Discord-Timezone" "Europe/Stockholm"
                               , header
                                    "X-Super-Properties"
                                    (Base64.fromString (SafeJson.toString 0 data.xSuperProperties) |> Maybe.withDefault "")
                               ]

                    _ ->
                        [ header "User-Agent" "DiscordBot (no website sorry, 1.0.0)" ]
               )
    , url =
        Url.Builder.crossOrigin
            discordApiUrl
            (List.map (Url.percentEncode >> String.replace "%40" "@") path)
            queryParameters
    , decoder = decoder
    , body = body
    , timeout = Just 60000
    }


resolver : JD.Decoder a -> Http.Response String -> Result HttpError a
resolver decoder response =
    case response of
        Http.BadUrl_ badUrl ->
            "Bad url " ++ badUrl |> UnexpectedError |> Err

        Http.Timeout_ ->
            Err Timeout

        Http.NetworkError_ ->
            Err NetworkError

        Http.BadStatus_ metadata body ->
            handleBadStatus metadata body

        Http.GoodStatus_ _ body ->
            handleGoodStatus decoder body


handleGoodStatus : JD.Decoder value -> String -> Result HttpError value
handleGoodStatus decoder body =
    let
        fixedBody =
            {- Sometimes the discord response will be empty.
               This will cause our json decoder to fail even if it's just Json.Decode.succeed.
               For this reason we replace empty responses with a valid json empty string.
            -}
            if body == "" then
                "\"\""

            else
                body
    in
    case JD.decodeString decoder fixedBody of
        Ok data ->
            Ok data

        Err error ->
            "Error decoding good status json: " ++ JD.errorToString error |> UnexpectedError |> Err


handleBadStatus : Http.Metadata -> String -> Result HttpError value
handleBadStatus metadata body =
    let
        decodeErrorCode_ wrapper =
            case JD.decodeString decodeErrorCode body of
                Ok errorCode ->
                    wrapper errorCode

                Err error ->
                    "Error decoding error code json: "
                        ++ JD.errorToString error
                        |> UnexpectedError
    in
    (case metadata.statusCode of
        304 ->
            decodeErrorCode_ NotModified304

        400 ->
            -- Some 400 responses, like changing your avatar too fast, have no error code
            case JD.decodeString decodeErrorCode body of
                Ok errorCode ->
                    BadRequest400 errorCode

                Err _ ->
                    "Unexpected status code 400. Body: " ++ body |> UnexpectedError

        401 ->
            decodeErrorCode_ Unauthorized401

        403 ->
            decodeErrorCode_ Forbidden403

        404 ->
            decodeErrorCode_ NotFound404

        --405 ->
        --    MethodNotAllowed405 errorData
        429 ->
            case JD.decodeString decodeRateLimit body of
                Ok rateLimit ->
                    TooManyRequests429 rateLimit

                Err error ->
                    ("Error decoding rate limit json: " ++ JD.errorToString error)
                        |> UnexpectedError

        502 ->
            decodeErrorCode_ GatewayUnavailable502

        statusCode ->
            if statusCode >= 500 && statusCode < 600 then
                decodeErrorCode_
                    (\errorCode -> ServerError5xx { statusCode = metadata.statusCode, errorCode = errorCode })

            else
                "Unexpected status code " ++ String.fromInt statusCode ++ ". Body: " ++ body |> UnexpectedError
    )
        |> Err


rawDataUri : DataUri -> String
rawDataUri (DataUri dataUri) =
    dataUri


imageExtensionPngGif : Choices Png Gif Never Never -> String
imageExtensionPngGif choice =
    case choice of
        Choice1 _ ->
            ".png"

        _ ->
            ".gif"


imageExtensionPngJpgWebpGif : Choices Png Jpg WebP Gif -> String
imageExtensionPngJpgWebpGif choice =
    case choice of
        Choice1 _ ->
            ".png"

        Choice2 _ ->
            ".jpg"

        Choice3 _ ->
            ".webp"

        Choice4 _ ->
            ".gif"


imageExtensionPngJpgWebp : Choices Png Jpg WebP Never -> String
imageExtensionPngJpgWebp choice =
    case choice of
        Choice1 _ ->
            ".png"

        Choice2 _ ->
            ".jpg"

        _ ->
            ".webp"


imageSizeQuery : ImageSize -> List QueryParameter
imageSizeQuery size =
    case size of
        TwoToNthPower size_ ->
            2 ^ size_ |> clamp 16 4096 |> Url.Builder.int "size" |> List.singleton

        DefaultImageSize ->
            []


httpErrorToString : HttpError -> String
httpErrorToString httpError =
    let
        statusCodeText statusCode errorCode =
            "Status code " ++ String.fromInt statusCode ++ ": " ++ errorCodeToString errorCode
    in
    case httpError of
        NotModified304 errorCode ->
            statusCodeText 304 errorCode

        BadRequest400 errorCode ->
            statusCodeText 400 errorCode

        Unauthorized401 errorCode ->
            statusCodeText 401 errorCode

        Forbidden403 errorCode ->
            statusCodeText 403 errorCode

        NotFound404 errorCode ->
            statusCodeText 404 errorCode

        --MethodNotAllowed405 { headers, body } ->
        --    statusCodeText 405 ++ ": " ++ body
        TooManyRequests429 rateLimit ->
            let
                value =
                    Duration.inMilliseconds rateLimit.retryAfter |> round |> String.fromInt
            in
            "Status code " ++ String.fromInt 429 ++ ": Too many requests. Retry after " ++ value ++ " milliseconds."

        GatewayUnavailable502 errorCode ->
            statusCodeText 502 errorCode

        ServerError5xx { statusCode, errorCode } ->
            statusCodeText statusCode errorCode

        NetworkError ->
            "Network error"

        Timeout ->
            "Request timed out"

        UnexpectedError message ->
            "Unexpected error: " ++ message



--- TYPES ---


type Authentication
    = BotToken String
    | BearerToken String
    | UserToken UserAuth


type alias UserAuth =
    { token : String, userAgent : String, xSuperProperties : SafeJson }


type OptionalData a
    = Included a
    | Missing


{-| These are possible error responses you can get when making an HTTP request.

  - `NotModified304`: The entity was not modified (no action was taken).
  - `BadRequest400`: The request was improperly formatted, or the server couldn't understand it.
    A 400 response without an error code, such as changing your avatar too fast, is an `UnexpectedError` instead.
  - `Unauthorized401`: The `Authorization` header was missing or invalid.
  - `Forbidden403`: The `Authorization` token you passed did not have permission to the resource.
  - `NotFound404`: The resource at the location specified doesn't exist.
  - `TooManyRequests429`: You are being rate limited, see [Rate Limits](https://discord.com/developers/docs/topics/rate-limits#rate-limits).
  - `GatewayUnavailable502`: There was not a gateway available to process your request. Wait a bit and retry.
  - `ServerError5xx`: The server had an error processing your request (these are rare).
  - `NetworkError`: You don't have an internet connection, you're getting blocked by CORS, etc.
  - `Timeout`: The request took too long to complete.
  - `UnexpectedError`: Something that shouldn't have happened, happened.
    Maybe file a github issue about this including the contents of the unknown error and the context when you got it?

-}
type HttpError
    = NotModified304 ErrorCode
    | BadRequest400 ErrorCode
    | Unauthorized401 ErrorCode
    | Forbidden403 ErrorCode
    | NotFound404 ErrorCode
      -- This is disabled because, provided there are no bugs in this package, this should never happen.
      --| MethodNotAllowed405 { headers : Dict String String, body : String }
    | TooManyRequests429 RateLimit
    | GatewayUnavailable502 ErrorCode
    | ServerError5xx { statusCode : Int, errorCode : ErrorCode }
    | NetworkError
    | Timeout
    | UnexpectedError String


type ErrorCode
    = GeneralError0
    | UnknownAccount10001
    | UnknownApp10002
    | UnknownChannel10003
    | UnknownGuild10004
    | UnknownIntegration1005
    | UnknownInvite10006
    | UnknownMember10007
    | UnknownMessage10008
    | UnknownPermissionOverwrite10009
    | UnknownProvider10010
    | UnknownRole10011
    | UnknownToken10012
    | UnknownUser10013
    | UnknownEmoji10014
    | UnknownWebhook10015
    | UnknownBan10026
    | UnknownSku10027
    | UnknownStoreListing10028
    | UnknownEntitlement10029
    | UnknownBuild10030
    | UnknownLobby10031
    | UnknownBranch10032
    | UnknownRedistributable10036
    | BotsCannotUseThisEndpoint20001
    | OnlyBotsCanUseThisEndpoint20002
    | MaxNumberOfGuilds30001
    | MaxNumberOfFriends30002
    | MaxNumberOfPinsForChannel30003
    | MaxNumberOfGuildsRoles30005
    | MaxNumberOfWebhooks30007
    | MaxNumberOfReactions30010
    | MaxNumberOfGuildChannels30013
    | MaxNumberOfAttachmentsInAMessage30015
    | MaxNumberOfInvitesReached30016
    | UnauthorizedProvideAValidTokenAndTryAgain40001
    | VerifyYourAccount40002
    | RequestEntityTooLarge40005
    | FeatureTemporarilyDisabledServerSide40006
    | UserIsBannedFromThisGuild40007
    | MissingAccess50001
    | InvalidAccountType50002
    | CannotExecuteActionOnADmChannel50003
    | GuildWidgetDisabled50004
    | CannotEditAMessageAuthoredByAnotherUser50005
    | CannotSendAnEmptyMessage50006
    | CannotSendMessagesToThisUser50007
    | CannotSendMessagesInAVoiceChannel50008
    | ChannelVerificationLevelTooHigh50009
    | OAuth2AppDoesNotHaveABot50010
    | OAuth2AppLimitReached50011
    | InvalidOAuth2State50012
    | YouLackPermissionsToPerformThatAction50013
    | InvalidAuthenticationTokenProvided50014
    | NoteWasTooLong50015
    | ProvidedTooFewOrTooManyMessagesToDelete50016
    | MessageCanOnlyBePinnedToChannelItIsIn50019
    | InviteCodeWasEitherInvalidOrTaken50020
    | CannotExecuteActionOnASystemMessage50021
    | InvalidOAuth2AccessTokenProvided50025
    | MessageProvidedWasTooOldToBulkDelete50034
    | InvalidFormBody50035
    | InviteWasAcceptedToAGuildTheAppsBotIsNotIn50036
    | InvalidApiVersionProvided50041
    | ReactionWasBlocked90001
    | ApiIsCurrentlyOverloaded130000


errorCodeToString : ErrorCode -> String
errorCodeToString errorCode =
    case errorCode of
        GeneralError0 ->
            "General error (such as a malformed request body, amongst other things)"

        UnknownAccount10001 ->
            "Unknown account"

        UnknownApp10002 ->
            "Unknown application"

        UnknownChannel10003 ->
            "Unknown channel"

        UnknownGuild10004 ->
            "Unknown guild"

        UnknownIntegration1005 ->
            "Unknown integration"

        UnknownInvite10006 ->
            "Unknown invite"

        UnknownMember10007 ->
            "Unknown member"

        UnknownMessage10008 ->
            "Unknown message"

        UnknownPermissionOverwrite10009 ->
            "Unknown permission overwrite"

        UnknownProvider10010 ->
            "Unknown provider"

        UnknownRole10011 ->
            "Unknown role"

        UnknownToken10012 ->
            "Unknown token"

        UnknownUser10013 ->
            "Unknown user"

        UnknownEmoji10014 ->
            "Unknown emoji"

        UnknownWebhook10015 ->
            "Unknown webhook"

        UnknownBan10026 ->
            "Unknown ban"

        UnknownSku10027 ->
            "Unknown SKU"

        UnknownStoreListing10028 ->
            "Unknown Store Listing"

        UnknownEntitlement10029 ->
            "Unknown entitlement"

        UnknownBuild10030 ->
            "Unknown build"

        UnknownLobby10031 ->
            "Unknown lobby"

        UnknownBranch10032 ->
            "Unknown branch"

        UnknownRedistributable10036 ->
            "Unknown redistributable"

        BotsCannotUseThisEndpoint20001 ->
            "Bots cannot use this endpoint"

        OnlyBotsCanUseThisEndpoint20002 ->
            "Only bots can use this endpoint"

        MaxNumberOfGuilds30001 ->
            "Maximum number of guilds reached (100)"

        MaxNumberOfFriends30002 ->
            "Maximum number of friends reached (1000)"

        MaxNumberOfPinsForChannel30003 ->
            "Maximum number of pins reached for the channel (50)"

        MaxNumberOfGuildsRoles30005 ->
            "Maximum number of guild roles reached (250)"

        MaxNumberOfWebhooks30007 ->
            "Maximum number of webhooks reached (10)"

        MaxNumberOfReactions30010 ->
            "Maximum number of reactions reached (20)"

        MaxNumberOfGuildChannels30013 ->
            "Maximum number of guild channels reached (500)"

        MaxNumberOfAttachmentsInAMessage30015 ->
            "Maximum number of attachments in a message reached (10)"

        MaxNumberOfInvitesReached30016 ->
            "Maximum number of invites reached (1000)"

        UnauthorizedProvideAValidTokenAndTryAgain40001 ->
            "Unauthorized. Provide a valid token and try again"

        VerifyYourAccount40002 ->
            "You need to verify your account in order to perform this action"

        RequestEntityTooLarge40005 ->
            "Request entity too large. Try sending something smaller in size"

        FeatureTemporarilyDisabledServerSide40006 ->
            "This feature has been temporarily disabled server-side"

        UserIsBannedFromThisGuild40007 ->
            "The user is banned from this guild"

        MissingAccess50001 ->
            "Missing access"

        InvalidAccountType50002 ->
            "Invalid account type"

        CannotExecuteActionOnADmChannel50003 ->
            "Cannot execute action on a DM channel"

        GuildWidgetDisabled50004 ->
            "Guild widget disabled"

        CannotEditAMessageAuthoredByAnotherUser50005 ->
            "Cannot edit a message authored by another user"

        CannotSendAnEmptyMessage50006 ->
            "Cannot send an empty message"

        CannotSendMessagesToThisUser50007 ->
            "Cannot send messages to this user"

        CannotSendMessagesInAVoiceChannel50008 ->
            "Cannot send messages in a voice channel"

        ChannelVerificationLevelTooHigh50009 ->
            "Channel verification level is too high for you to gain access"

        OAuth2AppDoesNotHaveABot50010 ->
            "OAuth2 application does not have a bot"

        OAuth2AppLimitReached50011 ->
            "OAuth2 application limit reached"

        InvalidOAuth2State50012 ->
            "Invalid OAuth2 state"

        YouLackPermissionsToPerformThatAction50013 ->
            "You lack permissions to perform that action"

        InvalidAuthenticationTokenProvided50014 ->
            "Invalid authentication token provided"

        NoteWasTooLong50015 ->
            "Note was too long"

        ProvidedTooFewOrTooManyMessagesToDelete50016 ->
            "Provided too few or too many messages to delete. Must provide at least 2 and fewer than 100 messages to delete"

        MessageCanOnlyBePinnedToChannelItIsIn50019 ->
            "A message can only be pinned to the channel it was sent in"

        InviteCodeWasEitherInvalidOrTaken50020 ->
            "Invite code was either invalid or taken"

        CannotExecuteActionOnASystemMessage50021 ->
            "Cannot execute action on a system message"

        InvalidOAuth2AccessTokenProvided50025 ->
            "Invalid OAuth2 access token provided"

        MessageProvidedWasTooOldToBulkDelete50034 ->
            "A message provided was too old to bulk delete"

        InvalidFormBody50035 ->
            "Invalid form body (returned for both application/json and multipart/form-data bodies), or invalid Content-Type provided"

        InviteWasAcceptedToAGuildTheAppsBotIsNotIn50036 ->
            "An invite was accepted to a guild the application's bot is not in"

        InvalidApiVersionProvided50041 ->
            "Invalid API version provided"

        ReactionWasBlocked90001 ->
            "Reaction was blocked"

        ApiIsCurrentlyOverloaded130000 ->
            "API resource is currently overloaded. Try again a little later"


{-| Additional info about a rate limit error.

  - `retryAfter`: How long until you can make a new request
  - `isGlobal`: Does this rate limit affect this specific request type or does it affect all requests?

-}
type alias RateLimit =
    { retryAfter : Duration
    , isGlobal : Bool

    -- This isn't needed as it just says the same thing everytime.
    --, message : String
    }


type alias Guild =
    { id : Id GuildId
    , name : String
    , icon : Maybe (ImageHash IconHash)
    , splash : Maybe (ImageHash SplashHash)
    , discoverySplash : Maybe (ImageHash DiscoverySplashHash)
    , owner : OptionalData Bool
    , ownerId : Id UserId
    , region : String
    , afkChannelId : Maybe (Id ChannelId)
    , afkTimeout : Quantity Int Seconds
    , embedEnabled : OptionalData Bool
    , embedChannelId : OptionalData (Maybe (Id ChannelId))
    , verificationLevel : Int
    , defaultMessageNotifications : Int
    , explicitContentFilter : Int
    , roles : List Role
    , emojis : List EmojiData
    , features : List String
    , mfaLevel : Int
    , applicationId : Maybe (Id ApplicationId)
    , widgetEnabled : OptionalData Bool
    , widgetChannelId : OptionalData (Maybe (Id ChannelId))
    , systemChannelId : Maybe (Id ChannelId)
    , systemChannelFlags : Int
    , rulesChannelId : Maybe (Id ChannelId)
    , joinedAt : OptionalData Time.Posix
    , large : OptionalData Bool
    , unavailable : OptionalData Bool
    , memberCount : OptionalData Int

    -- voiceStates field excluded
    , members : OptionalData (List GuildMember)
    , channels : OptionalData (List Channel)

    -- presences field excluded
    , maxPresences : OptionalData (Maybe Int)
    , maxMembers : OptionalData Int
    , vanityUrlCode : Maybe String
    , description : Maybe String
    , banner : Maybe (ImageHash BannerHash)
    , premiumTier : Int
    , premiumSubscriptionCount : OptionalData Int
    , preferredLocale : String
    , publicUpdatesChannelId : Maybe (Id ChannelId)
    , approximateMemberCount : OptionalData Int
    , approximatePresenceCount : OptionalData Int
    }


type Nickname
    = Nickname String


type alias GuildMember =
    { user : User
    , nickname : Maybe String
    , roles : List (Id RoleId)
    , joinedAt : Time.Posix
    , premiumSince : OptionalData (Maybe Time.Posix)
    , deaf : Bool
    , mute : Bool
    }


type alias GuildMemberNoUser =
    { nickname : Maybe String
    , roles : List (Id RoleId)
    , joinedAt : Time.Posix
    , premiumSince : OptionalData (Maybe Time.Posix)
    , deaf : Bool
    , mute : Bool
    }


{-| <https://docs.discord.food/resources/guild#role-object>
-}
type alias Role =
    { id : Id RoleId
    , name : String
    , description : Maybe String
    , colors : OptionalData RoleColors
    , hoist : Bool
    , icon : Maybe (ImageHash RoleIconHash)
    , unicodeEmoji : Maybe String
    , position : Int
    , permissions : Permissions
    , managed : Bool
    , mentionable : Bool
    , flags : OptionalData Int
    , tags : OptionalData RoleTags

    -- version field excluded (only included in gateway guild role events)
    }


type alias RoleColors =
    { primaryColor : Int
    , secondaryColor : Maybe Int
    , tertiaryColor : Maybe Int
    }


{-| The tags this role has. Boolean tags are represented by Discord as fields
that are present and set to null when true, and absent when false.
-}
type alias RoleTags =
    { botId : OptionalData (Id UserId)
    , integrationId : OptionalData (Id IntegrationId)
    , premiumSubscriber : Bool
    , subscriptionListingId : OptionalData (Id SubscriptionListingId)
    , availableForPurchase : Bool
    , guildConnections : Bool
    }


type alias PartialGuild =
    { id : Id GuildId
    , name : String
    , icon : Maybe (ImageHash IconHash)
    , emojis : List EmojiData
    , stickers : List Sticker
    }


type alias GuildPreview =
    { id : Id GuildId
    , name : String
    , icon : Maybe (ImageHash IconHash)
    , splash : Maybe (ImageHash SplashHash)
    , discoverySplash : Maybe (ImageHash DiscoverySplashHash)
    , emojis : List EmojiData
    , features : List String
    , approximateMemberCount : Int
    , approximatePresenceCount : Int
    , description : Maybe String
    }


type alias Reaction =
    { count : Int
    , me : Bool
    , emoji : EmojiData
    }


type alias EmojiData =
    { type_ : EmojiType
    , roles : OptionalData (List (Id RoleId))
    , user : OptionalData User
    , requireColons : OptionalData Bool
    , managed : OptionalData Bool
    , animated : OptionalData Bool
    , available : OptionalData Bool
    }


{-| Don't include any `:` characters when providing a custom emoji name.
-}
type Emoji
    = UnicodeEmoji String
    | CustomEmoji { id : Id CustomEmojiId, name : String }


type EmojiType
    = UnicodeEmojiType String
    | CustomEmojiType { id : Id CustomEmojiId, name : Maybe String }


type Bits
    = Bits Never


type alias Channel =
    { id : Id ChannelId
    , type_ : ChannelType
    , guildId : OptionalData (Id GuildId)
    , position : OptionalData Int
    , permissionOverwrites : OptionalData (List Overwrite)
    , name : OptionalData (Maybe String)
    , topic : OptionalData (Maybe String)
    , nsfw : OptionalData Bool
    , lastMessageId : OptionalData (Maybe (Id MessageId))
    , bitrate : OptionalData (Quantity Int (Rate Bits Seconds))
    , userLimit : OptionalData Int
    , rateLimitPerUser : OptionalData (Quantity Int Seconds)
    , recipients : OptionalData (List User)
    , icon : OptionalData (Maybe String)
    , ownerId : OptionalData (Id UserId)
    , applicationId : OptionalData (Maybe (Id ApplicationId))
    , parentId : OptionalData (Maybe (Id ChannelId))
    , lastPinTimestamp : OptionalData (Maybe Time.Posix)
    , permissions : OptionalData Permissions
    , flags : OptionalData Int
    }


{-| Discord sends a placeholder for guild channels the account receiving it can't view. Only id,
type, position and parent\_id are real. The name and topic are both `___hidden___` and the permission
overwrites are replaced with one that denies @everyone View Channel. User accounts get these even
without the CHANNEL\_OBFUSCATION gateway capability. Only the gateway does this; the HTTP API leaves
such channels out instead.

<https://docs.discord.food/resources/channel#channel-flags>

-}
channelIsObfuscated : Channel -> Bool
channelIsObfuscated channel =
    case channel.flags of
        Included flags ->
            Bitwise.and flags (Bitwise.shiftLeftBy 17 1) /= 0

        Missing ->
            False


type alias Channel2 =
    { id : Id ChannelId
    , type_ : ChannelType
    , guildId : OptionalData (Id GuildId)
    , position : OptionalData Int
    , name : OptionalData String
    , topic : OptionalData (Maybe String)
    , nsfw : OptionalData Bool
    , lastMessageId : OptionalData (Maybe (Id MessageId))
    , bitrate : OptionalData (Quantity Int (Rate Bits Seconds))
    , parentId : OptionalData (Maybe (Id ChannelId))
    , permissionOverwrites : List Overwrite
    , permissions : OptionalData Permissions
    }


type RoleOrUserId
    = RoleOrUserId_RoleId (Id RoleId)
    | RoleOrUserId_UserId (Id UserId)


type alias Overwrite =
    { id : RoleOrUserId
    , allow : Permissions
    , deny : Permissions
    }


noPermissions : Permissions
noPermissions =
    { createInstantInvite = False
    , kickMembers = False
    , banMembers = False
    , administrator = False
    , manageChannels = False
    , manageGuild = False
    , addReaction = False
    , viewAuditLog = False
    , prioritySpeaker = False
    , stream = False
    , viewChannel = False
    , sendMessages = False
    , sentTextToSpeechMessages = False
    , manageMessages = False
    , embedLinks = False
    , attachFiles = False
    , readMessageHistory = False
    , mentionEveryone = False
    , useExternalEmojis = False
    , viewGuildInsights = False
    , connect = False
    , speak = False
    , muteMembers = False
    , deafenMembers = False
    , moveMembers = False
    , useVoiceActivityDetection = False
    , changeNickname = False
    , manageNicknames = False
    , manageRoles = False
    , manageWebhooks = False
    , manageGuildExpressions = False
    , useApplicationCommands = False
    , requestToSpeak = False
    , manageEvents = False
    , manageThreads = False
    , createPublicThreads = False
    , createPrivateThreads = False
    , useExternalStickers = False
    , sendMessagesInThreads = False
    , useEmbeddedActivities = False
    , moderateMembers = False
    , viewCreatorMontetizationAnalytics = False
    , useSoundboard = False
    , createGuildExpressions = False
    , createEvents = False
    , useExternalSounds = False
    , sendVoiceMessages = False
    , sendPolls = False
    , useExternalApps = False
    }


decodeOverwrite : JD.Decoder Overwrite
decodeOverwrite =
    JD.map4
        (\id type_ allow deny ->
            case type_ of
                0 ->
                    { id = RoleOrUserId_RoleId id
                    , allow = allow
                    , deny = deny
                    }
                        |> JD.succeed

                1 ->
                    { id = RoleOrUserId_UserId (idToUInt64 id |> idFromUInt64)
                    , allow = allow
                    , deny = deny
                    }
                        |> JD.succeed

                _ ->
                    JD.fail ("Invalid overwrite object type. Expected a 0 or a 1 but got " ++ String.fromInt type_)
        )
        (JD.field "id" decodeId)
        (JD.field "type" JD.int)
        (JD.optionalNullableField "allow" decodePermissions |> JD.map (Maybe.withDefault noPermissions))
        (JD.optionalNullableField "deny" decodePermissions |> JD.map (Maybe.withDefault noPermissions))
        |> JD.andThen identity



--memberCanReadChannel : Id UserId -> List Overwrite -> Bool
--memberCanReadChannel id overwrites =
--    memberHasChannelPermission .viewChannel id overwrites


{-| Check if a guild member has a permission in a channel, following Discord's
permission resolution order: the guild owner and administrators are allowed
everything, otherwise role permissions are combined and then the channel's
@everyone overwrite, role overwrites, and member overwrite are applied in
turn (an allow beats a deny within the same step).

<https://docs.discord.food/topics/permissions#permission-overwrites>

-}
memberHasChannelPermission :
    (Permissions -> Bool)
    -> Id GuildId
    -> Id UserId
    -> List { role | id : Id RoleId, permissions : Permissions }
    -> { userId : Id UserId, roles : List (Id RoleId) }
    -> List Overwrite
    -> Bool
memberHasChannelPermission permission guildId ownerId roles member overwrites =
    let
        everyoneRoleId : Id RoleId
        everyoneRoleId =
            idToUInt64 guildId |> idFromUInt64

        memberRoleIds : List (Id RoleId)
        memberRoleIds =
            everyoneRoleId :: member.roles

        memberRoles =
            List.filter (\role -> List.member role.id memberRoleIds) roles
    in
    if member.userId == ownerId || List.any (\role -> role.permissions.administrator) memberRoles then
        True

    else
        let
            applyOverwrites : List Overwrite -> Bool -> Bool
            applyOverwrites relevantOverwrites value =
                if List.any (\overwrite -> permission overwrite.allow) relevantOverwrites then
                    True

                else if List.any (\overwrite -> permission overwrite.deny) relevantOverwrites then
                    False

                else
                    value
        in
        List.any (\role -> permission role.permissions) memberRoles
            |> applyOverwrites
                (List.filter (\overwrite -> overwrite.id == RoleOrUserId_RoleId everyoneRoleId) overwrites)
            |> applyOverwrites
                (List.filter
                    (\overwrite ->
                        case overwrite.id of
                            RoleOrUserId_RoleId roleId ->
                                roleId /= everyoneRoleId && List.member roleId member.roles

                            RoleOrUserId_UserId _ ->
                                False
                    )
                    overwrites
                )
            |> applyOverwrites
                (List.filter (\overwrite -> overwrite.id == RoleOrUserId_UserId member.userId) overwrites)


type alias PartialChannel =
    { id : Id ChannelId
    , name : String
    , type_ : ChannelType
    }


type ChannelType
    = GuildText
    | DirectMessage
    | GuildVoice
    | GroupDirectMessage
    | GuildCategory
    | GuildAnnouncement
    | AnnouncementThread
    | PublicThread
    | PrivateThread
    | GuildStageVoice
    | GuildDirectory
    | GuildForum
    | GuildMedia
    | UnknownChannelType Int


type alias Invite =
    { code : InviteCode
    , guild : OptionalData PartialGuild
    , channel : PartialChannel
    , inviter : OptionalData User
    , targetUser : OptionalData PartialUser
    , targetUserType : OptionalData Int
    , approximatePresenceCount : OptionalData Int
    , approximateMemberCount : OptionalData Int
    }


type alias InviteWithMetadata =
    { code : InviteCode
    , guild : OptionalData PartialGuild
    , channel : PartialChannel
    , inviter : OptionalData User
    , targetUser : OptionalData PartialUser
    , targetUserType : OptionalData Int
    , approximatePresenceCount : OptionalData Int
    , approximateMemberCount : OptionalData Int
    , uses : Int
    , maxUses : Int
    , maxAge : Maybe (Quantity Int Seconds)
    , temporaryMembership : Bool
    , createdAt : Time.Posix
    }


{-| -maxAge: Duration of invite in before it expires. `Nothing` means it never expires.
-maxUsers: Max number of uses. `Nothing` means it has unlimited uses.
-temporaryMembership: Whether this invite only grants temporary membership.
-unique: If true, don't try to reuse a similar invite (useful for creating many unique one time use invites).
-targetUser: The target user id for this invite.
-}
type alias ChannelInviteConfig =
    { maxAge : Maybe (Quantity Int Seconds)
    , maxUses : Maybe Int
    , temporaryMembership : Bool
    , unique : Bool
    , targetUser : Maybe (Id UserId)
    }


type alias Permissions =
    { createInstantInvite : Bool --0
    , kickMembers : Bool -- 1
    , banMembers : Bool -- 2
    , administrator : Bool -- 3
    , manageChannels : Bool -- 4
    , manageGuild : Bool -- 5
    , addReaction : Bool -- 6
    , viewAuditLog : Bool -- 7
    , prioritySpeaker : Bool -- 8
    , stream : Bool -- 9
    , viewChannel : Bool -- 10
    , sendMessages : Bool -- 11
    , sentTextToSpeechMessages : Bool -- 12
    , manageMessages : Bool -- 13
    , embedLinks : Bool -- 14
    , attachFiles : Bool -- 15
    , readMessageHistory : Bool -- 16
    , mentionEveryone : Bool -- 17
    , useExternalEmojis : Bool -- 18
    , viewGuildInsights : Bool -- 19
    , connect : Bool -- 20
    , speak : Bool -- 21
    , muteMembers : Bool -- 22
    , deafenMembers : Bool -- 23
    , moveMembers : Bool -- 24
    , useVoiceActivityDetection : Bool -- 25
    , changeNickname : Bool -- 26
    , manageNicknames : Bool -- 27
    , manageRoles : Bool -- 28
    , manageWebhooks : Bool -- 29
    , manageGuildExpressions : Bool -- 30
    , useApplicationCommands : Bool -- 31
    , requestToSpeak : Bool -- 32
    , manageEvents : Bool -- 33
    , manageThreads : Bool -- 34
    , createPublicThreads : Bool -- 35
    , createPrivateThreads : Bool -- 36
    , useExternalStickers : Bool -- 37
    , sendMessagesInThreads : Bool -- 38
    , useEmbeddedActivities : Bool -- 39
    , moderateMembers : Bool -- 40
    , viewCreatorMontetizationAnalytics : Bool -- 41
    , useSoundboard : Bool -- 42
    , createGuildExpressions : Bool -- 43
    , createEvents : Bool -- 44
    , useExternalSounds : Bool -- 45
    , sendVoiceMessages : Bool -- 46
    , sendPolls : Bool -- 49
    , useExternalApps : Bool -- 50
    }


type alias Attachment =
    { id : Id AttachmentId
    , filename : String
    , size : Int
    , url : String
    , proxyUrl : String
    , height : Maybe Int
    , width : Maybe Int
    , contentType : OptionalData String
    , flags : OptionalData AttachmentFlags
    }


type alias User =
    { id : Id UserId
    , username : String
    , discriminator : UserDiscriminator
    , avatar : Maybe (ImageHash AvatarHash)
    , bot : OptionalData Bool
    , system : OptionalData Bool
    , mfaEnabled : OptionalData Bool
    , locale : OptionalData String
    , verified : OptionalData Bool
    , email : OptionalData (Maybe String)
    , flags : OptionalData Int
    , premiumType : OptionalData Int
    , publicFlags : OptionalData Int
    }


type alias PartialUser =
    { id : Id UserId
    , username : String
    , avatar : Maybe (ImageHash AvatarHash)
    , discriminator : UserDiscriminator
    }


userToPartialUser :
    { a
        | id : Id UserId
        , username : String
        , avatar : Maybe (ImageHash AvatarHash)
        , discriminator : UserDiscriminator
    }
    -> PartialUser
userToPartialUser user =
    { id = user.id
    , username = user.username
    , avatar = user.avatar
    , discriminator = user.discriminator
    }


type ImageHash hashType
    = ImageHash String


type AvatarHash
    = AvatarHash Never


type BannerHash
    = BannerHash Never


type IconHash
    = IconHash Never


type SplashHash
    = SplashHash Never


type DiscoverySplashHash
    = DiscoverSplashHash Never


type AchievementIconHash
    = AchievementIconHash Never


type ApplicationAssetHash
    = ApplicationAssetHash Never


type TeamIconHash
    = TeamIconHash Never


type ApplicationIconHash
    = ApplicationIconHash Never


type RoleIconHash
    = RoleIconHash Never


type SessionId
    = SessionId String


type SequenceCounter
    = SequenceCounter Int


type InviteCode
    = InviteCode String


type alias Message =
    { id : Id MessageId
    , channelId : Id ChannelId
    , guildId : OptionalData (Id GuildId)
    , author : User

    -- member field is excluded
    , content : String
    , timestamp : Time.Posix
    , editedTimestamp : Maybe Time.Posix
    , textToSpeech : Bool
    , mentionEveryone : Bool

    -- mentions field is excluded
    , mentionRoles : List (Id RoleId)

    -- mention_channels field is excluded
    , attachments : List Attachment
    , embeds : OptionalData (List Embed)
    , reactions : OptionalData (List Reaction)

    -- nonce field is excluded
    , pinned : Bool
    , webhookId : OptionalData (Id WebhookId)
    , type_ : MessageType

    -- activity field is excluded
    -- application field is excluded
    -- message_reference field is excluded
    , flags : OptionalData MessageFlags
    , referencedMessage : ReferencedMessage
    , messageReference : OptionalData MessageReference
    , stickerItems : OptionalData (List StickerItem)
    , stickers : OptionalData (List Sticker)
    , messageSnapshots : OptionalData (List MessageSnapshot)
    , components : OptionalData (List Component)
    }


type alias MessageSnapshot =
    { content : String
    , timestamp : Time.Posix
    , editedTimestamp : Maybe Time.Posix
    , attachments : List Attachment
    , embeds : List Embed
    , type_ : MessageType
    , flags : MessageFlags
    , stickerItems : OptionalData (List StickerItem)
    , components : OptionalData (List Component)
    }


decodeMessageSnapshot : JD.Decoder MessageSnapshot
decodeMessageSnapshot =
    JD.field
        "message"
        (JD.succeed MessageSnapshot
            |> JD.andMap (JD.field "content" JD.string)
            |> JD.andMap (JD.field "timestamp" Iso8601.decoder)
            |> JD.andMap (JD.field "edited_timestamp" (JD.nullable Iso8601.decoder))
            |> JD.andMap (JD.field "attachments" (JD.list decodeAttachment))
            |> JD.andMap (JD.field "embeds" (JD.list decodeEmbed))
            |> JD.andMap (JD.field "type" decodeMessageType)
            |> JD.andMap (JD.field "flags" decodeMessageFlags)
            |> JD.andMap (decodeOptionalData "stickerItems" (JD.list decodeStickerItem))
            |> JD.andMap (decodeOptionalData "components" (JD.list decodeComponent))
        )


type alias StickerItem =
    { id : Id StickerId
    , name : String
    , formatType : StickerFormatType
    }


decodeStickerItem : JD.Decoder StickerItem
decodeStickerItem =
    JD.succeed StickerItem
        |> JD.andMap (JD.field "id" decodeId)
        |> JD.andMap (JD.field "name" JD.string)
        |> JD.andMap (JD.field "format_type" decodeStickerFormatType)


type alias Embed =
    { title : OptionalData String
    , type_ : OptionalData EmbedType
    , description : OptionalData String
    , url : OptionalData String
    }


type EmbedType
    = EmbedType_AgeVerificationSystemNotification
    | EmbedType_Article
    | EmbedType_AutoModerationMessage
    | EmbedType_AutoModerationNotification
    | EmbedType_Components
    | EmbedType_Gift
    | EmbedType_Gifv
    | EmbedType_Image
    | EmbedType_Link
    | EmbedType_PollResult
    | EmbedType_PostPreview
    | EmbedType_Rich
    | EmbedType_SafetyPolicyNotice
    | EmbedType_SafetySystemNotification
    | EmbedType_Video


decodeEmbedType : JD.Decoder EmbedType
decodeEmbedType =
    JD.andThen
        (\text ->
            case text of
                "age_verification_system_notification" ->
                    JD.succeed EmbedType_AgeVerificationSystemNotification

                "article" ->
                    JD.succeed EmbedType_Article

                "auto_moderation_message" ->
                    JD.succeed EmbedType_AutoModerationMessage

                "auto_moderation_notification" ->
                    JD.succeed EmbedType_AutoModerationNotification

                "components" ->
                    JD.succeed EmbedType_Components

                "gift" ->
                    JD.succeed EmbedType_Gift

                "gifv" ->
                    JD.succeed EmbedType_Gifv

                "image" ->
                    JD.succeed EmbedType_Image

                "link" ->
                    JD.succeed EmbedType_Link

                "poll_result" ->
                    JD.succeed EmbedType_PollResult

                "post_preview" ->
                    JD.succeed EmbedType_PostPreview

                "rich" ->
                    JD.succeed EmbedType_Rich

                "safety_policy_notice" ->
                    JD.succeed EmbedType_SafetyPolicyNotice

                "safety_system_notification" ->
                    JD.succeed EmbedType_SafetySystemNotification

                "video" ->
                    JD.succeed EmbedType_Video

                _ ->
                    JD.fail ("Unknown embed type: " ++ text)
        )
        JD.string


{-| Only the component types that carry text are decoded. Component\_Unknown holds the type number of anything else, so that new component types don't stop the whole message from decoding.
-}
type Component
    = Component_ActionRow (List Component)
    | Component_Button { label : OptionalData String, url : OptionalData String }
    | Component_Section { components : List Component, accessory : Component }
    | Component_TextDisplay String
    | Component_Container (List Component)
    | Component_Unknown Int


decodeComponent : JD.Decoder Component
decodeComponent =
    JD.field "type" JD.int
        |> JD.andThen
            (\componentType ->
                case componentType of
                    1 ->
                        JD.field "components" (JD.list (JD.lazy (\() -> decodeComponent)))
                            |> JD.map Component_ActionRow

                    2 ->
                        JD.map2
                            (\label url -> Component_Button { label = label, url = url })
                            (decodeOptionalData "label" JD.string)
                            (decodeOptionalData "url" JD.string)

                    9 ->
                        JD.map2
                            (\components accessory -> Component_Section { components = components, accessory = accessory })
                            (JD.field "components" (JD.list (JD.lazy (\() -> decodeComponent))))
                            (JD.field "accessory" (JD.lazy (\() -> decodeComponent)))

                    10 ->
                        JD.field "content" JD.string |> JD.map Component_TextDisplay

                    17 ->
                        JD.field "components" (JD.list (JD.lazy (\() -> decodeComponent)))
                            |> JD.map Component_Container

                    _ ->
                        JD.succeed (Component_Unknown componentType)
            )


decodeEmbed : JD.Decoder Embed
decodeEmbed =
    JD.succeed Embed
        |> JD.andMap (decodeOptionalData "title" JD.string)
        |> JD.andMap (decodeOptionalData "type" decodeEmbedType)
        |> JD.andMap (decodeOptionalData "description" JD.string)
        |> JD.andMap (decodeOptionalData "url" JD.string)


{-| A message that is being referenced (probably because a user is replying to a message)
-}
type ReferencedMessage
    = Referenced Message
    | ReferenceDeleted
    | NoReference


{-| Points at what a message relates to. A reply points at the message being replied to,
a thread starter message (`ThreadStarterMessage`) points at the message its thread was
started from, and a thread created message (`ThreadCreated`) only sets `channelId`, which
points at the thread that was created.
-}
type alias MessageReference =
    { messageId : OptionalData (Id MessageId)
    , channelId : OptionalData (Id ChannelId)
    , guildId : OptionalData (Id GuildId)
    }


decodeMessageReference : JD.Decoder MessageReference
decodeMessageReference =
    JD.succeed MessageReference
        |> JD.andMap (decodeOptionalData "message_id" decodeId)
        |> JD.andMap (decodeOptionalData "channel_id" decodeId)
        |> JD.andMap (decodeOptionalData "guild_id" decodeId)


type MessageType
    = DefaultMessageType
    | RecipientAdd
    | RecipientRemove
    | Call
    | ChannelNameChange
    | ChannelIconChange
    | ChannelPinnedMessage
    | GuildMemberJoin
    | UserPremiumGuildSubscription
    | UserPremiumGuildSubscriptionTier1
    | UserPremiumGuildSubscriptionTier2
    | UserPremiumGuildSubscriptionTier3
    | ChannelFollowAdd
    | GuildDiscoveryDisqualified
    | GuildDiscoveryRequalified
    | GuildDiscoveryGracePeriodInitialWarning
    | GuildDiscoveryGracePeriodFinalWarning
    | ThreadCreated
    | Reply
    | ApplicationCommand
    | ThreadStarterMessage
    | GuildInviteReminder
    | ContextMenuCommand
    | AutoModerationAction
    | RoleSubscriptionPurchase
    | InteractionPremiumUpsell
    | StageStart
    | StageEnd
    | StageSpeaker
    | StageRaiseHand
    | StageTopic
    | GuildApplicationPremiumSubscription
    | PrivateChannelIntegrationAdded
    | PrivateChannelIntegrationRemoved
    | PremiumReferral
    | GuildIncidentAlertModeEnabled
    | GuildIncidentAlertModeDisabled
    | GuildIncidentReportRaid
    | GuildIncidentReportFalseAlarm
    | GuildDeadChatRevivePrompt
    | CustomGift
    | GuildGamingStatsPrompt
    | Poll
    | PurchaseNotification
    | VoiceHangoutInvite
    | PollResult
    | Changelog
    | NitroNotification
    | ChannelLinkedToLobby
    | GiftingPrompt
    | InGameMessageNux
    | GuildJoinRequestAcceptNotification
    | GuildJoinRequestRejectNotification
    | GuildJoinRequestWithdrawnNotification
    | HdStreamingUpgraded
    | ChatWallpaperSet
    | ChatWallpaperRemove
    | ReportToModDeletedMessage
    | ReportToModTimeoutUser
    | ReportToModKickUser
    | ReportToModBanUser
    | ReportToModClosedReport
    | EmojiAdded
    | UnknownMessageType


{-| -}
type MessagesRelativeTo
    = Around (Id MessageId)
    | Before (Id MessageId)
    | After (Id MessageId)
    | MostRecent


type Modify a
    = Replace a
    | Unchanged


type Roles
    = RoleList (List (Id RoleId))
    | AllRoles


{-| A [data URI](https://en.wikipedia.org/wiki/Data_URI_scheme) (they look like this `data:image/jpeg;base64,BASE64_ENCODED_JPEG_IMAGE_DATA`)
-}
type DataUri
    = DataUri String


type UserDiscriminator
    = UserDiscriminator Int


type alias GuildModifications =
    { name : Modify String
    , region : Modify (Maybe String)
    , verificationLevel : Modify (Maybe Int)
    , defaultMessageNotifications : Modify (Maybe Int)
    , explicitContentFilter : Modify (Maybe Int)
    , afkChannelId : Modify (Maybe (Id ChannelId))
    , afkTimeout : Modify (Quantity Int Seconds)
    , icon : Modify (Maybe DataUri)
    , ownerId : Modify (Id UserId)
    , splash : Modify (Maybe DataUri)
    , banner : Modify (Maybe DataUri)
    , systemChannelId : Modify (Maybe (Id ChannelId))
    , rulesChannelId : Modify (Maybe (Id ChannelId))
    , publicUpdatesChannelId : Modify (Maybe (Id ChannelId))
    , preferredLocale : Modify (Maybe String)
    }


{-| Specify the size of an image you want to get a link to.
It can either be the default size of the image or a size in the form of `n ^ 2` (the resulting image size will get clamped between 16 and 4096)
-}
type ImageSize
    = DefaultImageSize
    | TwoToNthPower Int


{-| Choose the image size and image file type.
The available image types is shown in a function's type signature.

    import Discord exposing (Choices(..), Gif(..), ImageSize)


    -- Returns a url that points to a 32px (2^5) large, gif file of our custom emoji.
    myEmoji =
        Discord.customEmojiUrl { size = TwoToNthPower 5, imageType = Choice2 Gif }

-}
type alias ImageCdnConfig imageTypeChoices =
    { size : ImageSize
    , imageType : imageTypeChoices
    }


type Choices a b c d
    = Choice1 a
    | Choice2 b
    | Choice3 c
    | Choice4 d


type Png
    = Png


type Gif
    = Gif


type Jpg
    = Jpg


type WebP
    = WebP


type alias CreateGuildTextChannel =
    { guildId : Id GuildId
    , name : String
    , topic : String
    , nsfw : Bool
    , position : OptionalData Int
    , parentId : OptionalData (Id ChannelId)
    , rateLimitPerUser : OptionalData (Quantity Int Seconds)
    }


type alias CreateGuildVoiceChannel =
    { guildId : Id GuildId
    , name : String
    , topic : String
    , nsfw : Bool
    , position : OptionalData Int
    , parentId : OptionalData (Id ChannelId)
    , bitrate : OptionalData (Quantity Int (Rate Bits Seconds))
    , userLimit : OptionalData Int
    }


type alias CreateGuildCategoryChannel =
    { guildId : Id GuildId
    , name : String
    , position : OptionalData Int
    }



--- DECODERS ---


decodeActiveThreads : JD.Decoder ActiveThreads
decodeActiveThreads =
    JD.map2
        ActiveThreads
        (JD.field "threads" (JD.list decodeChannel))
        (JD.field "members" (JD.list decodeThreadMember))


decodeArchivedThreads : JD.Decoder ArchivedThreads
decodeArchivedThreads =
    JD.map3
        ArchivedThreads
        (JD.field "threads" (JD.list decodeChannel))
        (JD.field "members" (JD.list decodeThreadMember))
        (JD.field "has_more" JD.bool)


decodeThreadMember : JD.Decoder ThreadMember
decodeThreadMember =
    JD.map4
        ThreadMember
        (JD.field "id" decodeId)
        (JD.field "user_id" decodeId)
        (JD.field "join_timestamp" Iso8601.decoder)
        (JD.field "flags" JD.int)


decodeSearchThreadsResult : JD.Decoder SearchThreadsResult
decodeSearchThreadsResult =
    JD.map5
        SearchThreadsResult
        (JD.field "threads" (JD.list decodeChannel))
        (JD.field "members" (JD.list decodeThreadMember))
        (JD.field "has_more" JD.bool)
        (JD.field "total_results" JD.int)
        (JD.optionalField "first_messages" (JD.list decodeMessage))


decodeSessionId : JD.Decoder SessionId
decodeSessionId =
    JD.string
        |> JD.andThen
            (\text ->
                if String.all Char.isHexDigit text then
                    JD.succeed (SessionId text)

                else
                    JD.fail "Invalid session ID"
            )


decodeRateLimit : JD.Decoder RateLimit
decodeRateLimit =
    JD.succeed RateLimit
        |> JD.andMap (JD.field "retry_after" (JD.float |> JD.map Duration.milliseconds))
        |> JD.andMap (JD.field "global" JD.bool)


decodeErrorCode : JD.Decoder ErrorCode
decodeErrorCode =
    JD.field "code" JD.int
        |> JD.andThen
            (\rawCode ->
                case Dict.get rawCode errorCodeDict of
                    Just errorCode ->
                        JD.succeed errorCode

                    Nothing ->
                        JD.fail ("Invalid error code: " ++ String.fromInt rawCode)
            )


errorCodeDict : Dict Int ErrorCode
errorCodeDict =
    [ ( 0, GeneralError0 )
    , ( 10001, UnknownAccount10001 )
    , ( 10002, UnknownApp10002 )
    , ( 10003, UnknownChannel10003 )
    , ( 10004, UnknownGuild10004 )
    , ( 10005, UnknownIntegration1005 )
    , ( 10006, UnknownInvite10006 )
    , ( 10007, UnknownMember10007 )
    , ( 10008, UnknownMessage10008 )
    , ( 10009, UnknownPermissionOverwrite10009 )
    , ( 10010, UnknownProvider10010 )
    , ( 10011, UnknownRole10011 )
    , ( 10012, UnknownToken10012 )
    , ( 10013, UnknownUser10013 )
    , ( 10014, UnknownEmoji10014 )
    , ( 10015, UnknownWebhook10015 )
    , ( 10026, UnknownBan10026 )
    , ( 10027, UnknownSku10027 )
    , ( 10028, UnknownStoreListing10028 )
    , ( 10029, UnknownEntitlement10029 )
    , ( 10030, UnknownBuild10030 )
    , ( 10031, UnknownLobby10031 )
    , ( 10032, UnknownBranch10032 )
    , ( 10036, UnknownRedistributable10036 )
    , ( 20001, BotsCannotUseThisEndpoint20001 )
    , ( 20002, OnlyBotsCanUseThisEndpoint20002 )
    , ( 30001, MaxNumberOfGuilds30001 )
    , ( 30002, MaxNumberOfFriends30002 )
    , ( 30003, MaxNumberOfPinsForChannel30003 )
    , ( 30005, MaxNumberOfGuildsRoles30005 )
    , ( 30007, MaxNumberOfWebhooks30007 )
    , ( 30010, MaxNumberOfReactions30010 )
    , ( 30013, MaxNumberOfGuildChannels30013 )
    , ( 30015, MaxNumberOfAttachmentsInAMessage30015 )
    , ( 30016, MaxNumberOfInvitesReached30016 )
    , ( 40001, UnauthorizedProvideAValidTokenAndTryAgain40001 )
    , ( 40002, VerifyYourAccount40002 )
    , ( 40005, RequestEntityTooLarge40005 )
    , ( 40006, FeatureTemporarilyDisabledServerSide40006 )
    , ( 40007, UserIsBannedFromThisGuild40007 )
    , ( 50001, MissingAccess50001 )
    , ( 50002, InvalidAccountType50002 )
    , ( 50003, CannotExecuteActionOnADmChannel50003 )
    , ( 50004, GuildWidgetDisabled50004 )
    , ( 50005, CannotEditAMessageAuthoredByAnotherUser50005 )
    , ( 50006, CannotSendAnEmptyMessage50006 )
    , ( 50007, CannotSendMessagesToThisUser50007 )
    , ( 50008, CannotSendMessagesInAVoiceChannel50008 )
    , ( 50009, ChannelVerificationLevelTooHigh50009 )
    , ( 50010, OAuth2AppDoesNotHaveABot50010 )
    , ( 50011, OAuth2AppLimitReached50011 )
    , ( 50012, InvalidOAuth2State50012 )
    , ( 50013, YouLackPermissionsToPerformThatAction50013 )
    , ( 50014, InvalidAuthenticationTokenProvided50014 )
    , ( 50015, NoteWasTooLong50015 )
    , ( 50016, ProvidedTooFewOrTooManyMessagesToDelete50016 )
    , ( 50019, MessageCanOnlyBePinnedToChannelItIsIn50019 )
    , ( 50020, InviteCodeWasEitherInvalidOrTaken50020 )
    , ( 50021, CannotExecuteActionOnASystemMessage50021 )
    , ( 50025, InvalidOAuth2AccessTokenProvided50025 )
    , ( 50034, MessageProvidedWasTooOldToBulkDelete50034 )
    , ( 50035, InvalidFormBody50035 )
    , ( 50036, InviteWasAcceptedToAGuildTheAppsBotIsNotIn50036 )
    , ( 50041, InvalidApiVersionProvided50041 )
    , ( 90001, ReactionWasBlocked90001 )
    , ( 130000, ApiIsCurrentlyOverloaded130000 )
    ]
        |> Dict.fromList


decodeGuildMember : JD.Decoder GuildMember
decodeGuildMember =
    JD.succeed GuildMember
        |> JD.andMap (JD.field "user" decodeUser)
        |> JD.andMap (JD.field "nick" (JD.nullable JD.string))
        |> JD.andMap (JD.field "roles" (JD.list decodeId))
        |> JD.andMap (JD.field "joined_at" Iso8601.decoder)
        |> JD.andMap (decodeOptionalData "premium_since" (JD.nullable Iso8601.decoder))
        |> JD.andMap (JD.field "deaf" JD.bool)
        |> JD.andMap (JD.field "mute" JD.bool)


decodeGuildMemberNoUser : JD.Decoder GuildMemberNoUser
decodeGuildMemberNoUser =
    JD.succeed GuildMemberNoUser
        |> JD.andMap (JD.field "nick" (JD.nullable JD.string))
        |> JD.andMap (JD.field "roles" (JD.list decodeId))
        |> JD.andMap (JD.field "joined_at" Iso8601.decoder)
        |> JD.andMap (decodeOptionalData "premium_since" (JD.nullable Iso8601.decoder))
        |> JD.andMap (JD.field "deaf" JD.bool)
        |> JD.andMap (JD.field "mute" JD.bool)


decodeOptionalData : String -> JD.Decoder a -> JD.Decoder (OptionalData a)
decodeOptionalData field decoder =
    JD.optionalField field decoder
        |> JD.map
            (\value ->
                case value of
                    Just a ->
                        Included a

                    Nothing ->
                        Missing
            )


decodeHash : JD.Decoder (ImageHash hashType)
decodeHash =
    JD.map ImageHash JD.string


decodeMessage : JD.Decoder Message
decodeMessage =
    JD.succeed Message
        |> JD.andMap (JD.field "id" decodeId)
        |> JD.andMap (JD.field "channel_id" decodeId)
        |> JD.andMap (decodeOptionalData "guild_id" decodeId)
        |> JD.andMap (JD.field "author" decodeUser)
        |> JD.andMap (JD.field "content" JD.string)
        |> JD.andMap (JD.field "timestamp" Iso8601.decoder)
        |> JD.andMap (JD.field "edited_timestamp" (JD.nullable Iso8601.decoder))
        |> JD.andMap (JD.field "tts" JD.bool)
        |> JD.andMap (JD.field "mention_everyone" JD.bool)
        |> JD.andMap (JD.field "mention_roles" (JD.list decodeId))
        |> JD.andMap (JD.field "attachments" (JD.list decodeAttachment))
        |> JD.andMap (decodeOptionalData "embeds" (JD.list decodeEmbed))
        |> JD.andMap (decodeOptionalData "reactions" (JD.list decodeReaction))
        |> JD.andMap (JD.field "pinned" JD.bool)
        |> JD.andMap (decodeOptionalData "webhook_id" decodeId)
        |> JD.andMap (JD.field "type" decodeMessageType)
        |> JD.andMap (decodeOptionalData "flags" decodeMessageFlags)
        |> JD.andMap
            (JD.optionalField "referenced_message" (JD.nullable (JD.lazy (\() -> decodeMessage)))
                |> JD.map
                    (\maybe ->
                        case maybe of
                            Just maybe2 ->
                                case maybe2 of
                                    Just message ->
                                        Referenced message

                                    Nothing ->
                                        ReferenceDeleted

                            Nothing ->
                                NoReference
                    )
            )
        |> JD.andMap (decodeOptionalData "message_reference" decodeMessageReference)
        |> JD.andMap (decodeOptionalData "sticker_items" (JD.list decodeStickerItem))
        |> JD.andMap (decodeOptionalData "stickers" (JD.list decodeSticker))
        |> JD.andMap (decodeOptionalData "message_snapshots" (JD.list decodeMessageSnapshot))
        |> JD.andMap (decodeOptionalData "components" (JD.list decodeComponent))


decodeMessageType : JD.Decoder MessageType
decodeMessageType =
    JD.map
        (\messageType ->
            case messageType of
                0 ->
                    DefaultMessageType

                1 ->
                    RecipientAdd

                2 ->
                    RecipientRemove

                3 ->
                    Call

                4 ->
                    ChannelNameChange

                5 ->
                    ChannelIconChange

                6 ->
                    ChannelPinnedMessage

                7 ->
                    GuildMemberJoin

                8 ->
                    UserPremiumGuildSubscription

                9 ->
                    UserPremiumGuildSubscriptionTier1

                10 ->
                    UserPremiumGuildSubscriptionTier2

                11 ->
                    UserPremiumGuildSubscriptionTier3

                12 ->
                    ChannelFollowAdd

                14 ->
                    GuildDiscoveryDisqualified

                15 ->
                    GuildDiscoveryRequalified

                16 ->
                    GuildDiscoveryGracePeriodInitialWarning

                17 ->
                    GuildDiscoveryGracePeriodFinalWarning

                18 ->
                    ThreadCreated

                19 ->
                    Reply

                20 ->
                    ApplicationCommand

                21 ->
                    ThreadStarterMessage

                22 ->
                    GuildInviteReminder

                23 ->
                    ContextMenuCommand

                24 ->
                    AutoModerationAction

                25 ->
                    RoleSubscriptionPurchase

                26 ->
                    InteractionPremiumUpsell

                27 ->
                    StageStart

                28 ->
                    StageEnd

                29 ->
                    StageSpeaker

                30 ->
                    StageRaiseHand

                31 ->
                    StageTopic

                32 ->
                    GuildApplicationPremiumSubscription

                33 ->
                    PrivateChannelIntegrationAdded

                34 ->
                    PrivateChannelIntegrationRemoved

                35 ->
                    PremiumReferral

                36 ->
                    GuildIncidentAlertModeEnabled

                37 ->
                    GuildIncidentAlertModeDisabled

                38 ->
                    GuildIncidentReportRaid

                39 ->
                    GuildIncidentReportFalseAlarm

                40 ->
                    GuildDeadChatRevivePrompt

                41 ->
                    CustomGift

                42 ->
                    GuildGamingStatsPrompt

                43 ->
                    Poll

                44 ->
                    PurchaseNotification

                45 ->
                    VoiceHangoutInvite

                46 ->
                    PollResult

                47 ->
                    Changelog

                48 ->
                    NitroNotification

                49 ->
                    ChannelLinkedToLobby

                50 ->
                    GiftingPrompt

                51 ->
                    InGameMessageNux

                52 ->
                    GuildJoinRequestAcceptNotification

                53 ->
                    GuildJoinRequestRejectNotification

                54 ->
                    GuildJoinRequestWithdrawnNotification

                55 ->
                    HdStreamingUpgraded

                56 ->
                    ChatWallpaperSet

                57 ->
                    ChatWallpaperRemove

                58 ->
                    ReportToModDeletedMessage

                59 ->
                    ReportToModTimeoutUser

                60 ->
                    ReportToModKickUser

                61 ->
                    ReportToModBanUser

                62 ->
                    ReportToModClosedReport

                63 ->
                    EmojiAdded

                _ ->
                    UnknownMessageType
        )
        JD.int


decodeUser : JD.Decoder User
decodeUser =
    JD.succeed User
        |> JD.andMap (JD.field "id" decodeId)
        |> JD.andMap (JD.field "username" JD.string)
        |> JD.andMap (JD.field "discriminator" decodeDiscriminator)
        |> JD.andMap (JD.field "avatar" (JD.nullable decodeHash))
        |> JD.andMap (decodeOptionalData "bot" JD.bool)
        |> JD.andMap (decodeOptionalData "system" JD.bool)
        |> JD.andMap (decodeOptionalData "mfa_enabled" JD.bool)
        |> JD.andMap (decodeOptionalData "locale" JD.string)
        |> JD.andMap (decodeOptionalData "verified" JD.bool)
        |> JD.andMap (decodeOptionalData "email" (JD.nullable JD.string))
        |> JD.andMap (decodeOptionalData "flags" JD.int)
        |> JD.andMap (decodeOptionalData "premium_type" JD.int)
        |> JD.andMap (decodeOptionalData "public_flags" JD.int)


decodeAttachment : JD.Decoder Attachment
decodeAttachment =
    JD.succeed Attachment
        |> JD.andMap (JD.field "id" decodeId)
        |> JD.andMap (JD.field "filename" JD.string)
        |> JD.andMap (JD.field "size" JD.int)
        |> JD.andMap (JD.field "url" JD.string)
        |> JD.andMap (JD.field "proxy_url" JD.string)
        |> JD.andMap
            {- Sometimes the width and height don't get included even though Discord's documentation says they should.
               If that happens, we just pretend we did get that field and it contained a null value.
            -}
            (decodeOptionalData "height" (JD.nullable JD.int)
                |> JD.map flattenMaybeOptional
            )
        |> JD.andMap
            (decodeOptionalData "width" (JD.nullable JD.int)
                |> JD.map flattenMaybeOptional
            )
        |> JD.andMap (decodeOptionalData "content_type" JD.string)
        |> JD.andMap (decodeOptionalData "flags" decodeAttachmentFlags)


flattenMaybeOptional : OptionalData (Maybe a) -> Maybe a
flattenMaybeOptional optionalData =
    case optionalData of
        Included maybe ->
            maybe

        Missing ->
            Nothing


decodeReaction : JD.Decoder Reaction
decodeReaction =
    JD.succeed Reaction
        |> JD.andMap (JD.field "count" JD.int)
        |> JD.andMap (JD.field "me" JD.bool)
        |> JD.andMap (JD.field "emoji" decodeEmoji)


decodeEmoji : JD.Decoder EmojiData
decodeEmoji =
    JD.succeed EmojiData
        |> JD.andMap decodeEmojiType
        |> JD.andMap (decodeOptionalData "roles" (JD.list decodeId))
        |> JD.andMap (decodeOptionalData "user" decodeUser)
        |> JD.andMap (decodeOptionalData "require_colons" JD.bool)
        |> JD.andMap (decodeOptionalData "managed" JD.bool)
        |> JD.andMap (decodeOptionalData "animated" JD.bool)
        |> JD.andMap (decodeOptionalData "available" JD.bool)


decodeEmojiType : JD.Decoder EmojiType
decodeEmojiType =
    JD.succeed Tuple.pair
        |> JD.andMap (JD.field "id" (JD.nullable decodeId))
        |> JD.andMap (JD.field "name" (JD.nullable JD.string))
        |> JD.andThen
            (\tuple ->
                case tuple of
                    ( Just id, name ) ->
                        CustomEmojiType { id = id, name = name } |> JD.succeed

                    ( Nothing, Just name ) ->
                        UnicodeEmojiType name |> JD.succeed

                    ( Nothing, Nothing ) ->
                        JD.fail "Emoji must have id or name field."
            )


decodePartialGuild : JD.Decoder PartialGuild
decodePartialGuild =
    JD.succeed PartialGuild
        |> JD.andMap (JD.field "id" decodeId)
        |> JD.andMap (JD.field "name" JD.string)
        |> JD.andMap (JD.field "icon" (JD.nullable decodeHash))
        |> JD.andMap (JD.field "emojis" (JD.list decodeEmoji))
        |> JD.andMap (JD.field "stickers" (JD.list decodeSticker))


decodeGuild : JD.Decoder Guild
decodeGuild =
    JD.succeed Guild
        |> JD.andMap (JD.field "id" decodeId)
        |> JD.andMap (JD.field "name" JD.string)
        |> JD.andMap (JD.field "icon" (JD.nullable decodeHash))
        |> JD.andMap (JD.field "splash" (JD.nullable decodeHash))
        |> JD.andMap (JD.field "discovery_splash" (JD.nullable decodeHash))
        |> JD.andMap (decodeOptionalData "owner" JD.bool)
        |> JD.andMap (JD.field "owner_id" decodeId)
        |> JD.andMap (JD.field "region" JD.string)
        |> JD.andMap (JD.field "afk_channel_id" (JD.nullable decodeId))
        |> JD.andMap (JD.field "afk_timeout" (JD.map Quantity JD.int))
        |> JD.andMap (decodeOptionalData "embed_enabled" JD.bool)
        |> JD.andMap (decodeOptionalData "embed_channel_id" (JD.nullable decodeId))
        |> JD.andMap (JD.field "verification_level" JD.int)
        |> JD.andMap (JD.field "default_message_notifications" JD.int)
        |> JD.andMap (JD.field "explicit_content_filter" JD.int)
        |> JD.andMap (JD.field "roles" (JD.list decodeRole))
        |> JD.andMap (JD.field "emojis" (JD.list decodeEmoji))
        |> JD.andMap (JD.field "features" (JD.list JD.string))
        |> JD.andMap (JD.field "mfa_level" JD.int)
        |> JD.andMap (JD.field "application_id" (JD.nullable decodeId))
        |> JD.andMap (decodeOptionalData "widget_enabled" JD.bool)
        |> JD.andMap (decodeOptionalData "widget_channel_id" (JD.nullable decodeId))
        |> JD.andMap (JD.field "system_channel_id" (JD.nullable decodeId))
        |> JD.andMap (JD.field "system_channel_flags" JD.int)
        |> JD.andMap (JD.field "rules_channel_id" (JD.nullable decodeId))
        |> JD.andMap (decodeOptionalData "joined_at" Iso8601.decoder)
        |> JD.andMap (decodeOptionalData "large" JD.bool)
        |> JD.andMap (decodeOptionalData "unavailable" JD.bool)
        |> JD.andMap (decodeOptionalData "member_count" JD.int)
        |> JD.andMap (decodeOptionalData "members" (JD.list decodeGuildMember))
        |> JD.andMap (decodeOptionalData "channels" (JD.list decodeChannel))
        |> JD.andMap (decodeOptionalData "max_presences" (JD.nullable JD.int))
        |> JD.andMap (decodeOptionalData "max_members" JD.int)
        |> JD.andMap (JD.field "vanity_url_code" (JD.nullable JD.string))
        |> JD.andMap (JD.field "description" (JD.nullable JD.string))
        |> JD.andMap (JD.field "banner" (JD.nullable decodeHash))
        |> JD.andMap (JD.field "premium_tier" JD.int)
        |> JD.andMap (decodeOptionalData "premium_subscription_count" JD.int)
        |> JD.andMap (JD.field "preferred_locale" JD.string)
        |> JD.andMap (JD.field "public_updates_channel_id" (JD.nullable decodeId))
        |> JD.andMap (decodeOptionalData "approximate_member_count" JD.int)
        |> JD.andMap (decodeOptionalData "approximate_presence_count" JD.int)


decodeRole : JD.Decoder Role
decodeRole =
    JD.succeed Role
        |> JD.andMap (JD.field "id" decodeId)
        |> JD.andMap (JD.field "name" JD.string)
        |> JD.andMap (JD.optionalNullableField "description" JD.string)
        |> JD.andMap (decodeOptionalData "colors" decodeRoleColors)
        |> JD.andMap (JD.field "hoist" JD.bool)
        |> JD.andMap (JD.optionalNullableField "icon" decodeHash)
        |> JD.andMap (JD.optionalNullableField "unicode_emoji" JD.string)
        |> JD.andMap (JD.field "position" JD.int)
        |> JD.andMap (JD.field "permissions" decodePermissions)
        |> JD.andMap (JD.field "managed" JD.bool)
        |> JD.andMap (JD.field "mentionable" JD.bool)
        |> JD.andMap (decodeOptionalData "flags" JD.int)
        |> JD.andMap (decodeOptionalData "tags" decodeRoleTags)


decodeRoleColors : JD.Decoder RoleColors
decodeRoleColors =
    JD.succeed RoleColors
        |> JD.andMap (JD.field "primary_color" JD.int)
        |> JD.andMap (JD.field "secondary_color" (JD.nullable JD.int))
        |> JD.andMap (JD.field "tertiary_color" (JD.nullable JD.int))


decodeRoleTags : JD.Decoder RoleTags
decodeRoleTags =
    JD.succeed RoleTags
        |> JD.andMap (decodeOptionalData "bot_id" decodeId)
        |> JD.andMap (decodeOptionalData "integration_id" decodeId)
        |> JD.andMap (decodeNullBool "premium_subscriber")
        |> JD.andMap (decodeOptionalData "subscription_listing_id" decodeId)
        |> JD.andMap (decodeNullBool "available_for_purchase")
        |> JD.andMap (decodeNullBool "guild_connections")


{-| Decodes a field that Discord represents as being present and set to null
when true, and absent when false.
-}
decodeNullBool : String -> JD.Decoder Bool
decodeNullBool fieldName =
    JD.oneOf [ JD.field fieldName (JD.null True), JD.succeed False ]


exp : Int
exp =
    32


base : Int
base =
    2 ^ exp


stringToBinary : String -> Array Bool
stringToBinary str =
    String.foldl
        (\c acc ->
            case acc of
                Nothing ->
                    Nothing

                Just list ->
                    case charToInt c of
                        Nothing ->
                            Nothing

                        Just n ->
                            Just (normalize n (List.map (\k -> k * 10) list))
        )
        (Just [])
        str
        |> Maybe.map
            (\list ->
                list
                    |> List.concatMap
                        (\b ->
                            b
                                |> intToBinaryListFixed exp
                                |> List.reverse
                        )
                    |> Array.fromList
            )
        |> Maybe.withDefault Array.empty


intToBinaryListFixed : Int -> Int -> List Bool
intToBinaryListFixed len i =
    let
        go rl r acc =
            if rl == 0 then
                acc

            else
                go (rl - 1) (r // 2) ((modBy 2 r == 1) :: acc)
    in
    go len i []


normalize : Int -> List Int -> List Int
normalize carry list =
    case list of
        [] ->
            if carry == 0 then
                []

            else
                [ carry ]

        head :: tail ->
            let
                newHead : Int
                newHead =
                    head + carry
            in
            if newHead >= base then
                modBy base newHead :: normalize (newHead // base) tail

            else
                newHead :: normalize 0 tail


charToInt : Char -> Maybe Int
charToInt c =
    let
        n =
            Char.toCode c - Char.toCode '0'
    in
    if n >= 0 && n <= 9 then
        Just n

    else
        Nothing


decodePermissions : JD.Decoder Permissions
decodePermissions =
    JD.map
        (\value ->
            let
                permissions : Array Bool
                permissions =
                    stringToBinary value

                getPermission : Int -> Bool
                getPermission position =
                    Array.get position permissions |> Maybe.withDefault False
            in
            Permissions
                (getPermission 0)
                (getPermission 1)
                (getPermission 2)
                (getPermission 3)
                (getPermission 4)
                (getPermission 5)
                (getPermission 6)
                (getPermission 7)
                (getPermission 8)
                (getPermission 9)
                (getPermission 10)
                (getPermission 11)
                (getPermission 12)
                (getPermission 13)
                (getPermission 14)
                (getPermission 15)
                (getPermission 16)
                (getPermission 17)
                (getPermission 18)
                (getPermission 19)
                (getPermission 20)
                (getPermission 21)
                (getPermission 22)
                (getPermission 23)
                (getPermission 24)
                (getPermission 25)
                (getPermission 26)
                (getPermission 27)
                (getPermission 28)
                (getPermission 29)
                (getPermission 30)
                (getPermission 31)
                (getPermission 32)
                (getPermission 33)
                (getPermission 34)
                (getPermission 35)
                (getPermission 36)
                (getPermission 37)
                (getPermission 38)
                (getPermission 39)
                (getPermission 40)
                (getPermission 41)
                (getPermission 42)
                (getPermission 43)
                (getPermission 44)
                (getPermission 45)
                (getPermission 46)
                -- This isn't a mistake, discord skips 47 and 48
                (getPermission 49)
                (getPermission 50)
        )
        JD.string


decodeChannel : JD.Decoder Channel
decodeChannel =
    JD.succeed Channel
        |> JD.andMap (JD.field "id" decodeId)
        |> JD.andMap (JD.field "type" decodeChannelType)
        |> JD.andMap (decodeOptionalData "guild_id" decodeId)
        |> JD.andMap (decodeOptionalData "position" JD.int)
        |> JD.andMap (decodeOptionalData "permission_overwrites" (JD.list decodeOverwrite))
        |> JD.andMap (decodeOptionalData "name" (JD.nullable JD.string))
        |> JD.andMap (decodeOptionalData "topic" (JD.nullable JD.string))
        |> JD.andMap (decodeOptionalData "nsfw" JD.bool)
        |> JD.andMap (decodeOptionalData "last_message_id" (JD.nullable decodeId))
        |> JD.andMap (decodeOptionalData "bitrate" (JD.map Quantity JD.int))
        |> JD.andMap (decodeOptionalData "user_limit" JD.int)
        |> JD.andMap (decodeOptionalData "rate_limit_per_user" (JD.map Quantity JD.int))
        |> JD.andMap (decodeOptionalData "recipients" (JD.list decodeUser))
        |> JD.andMap (decodeOptionalData "icon" (JD.nullable JD.string))
        |> JD.andMap (decodeOptionalData "owner_id" decodeId)
        |> JD.andMap (decodeOptionalData "application_id" (JD.nullable decodeId))
        |> JD.andMap (decodeOptionalData "parent_id" (JD.nullable decodeId))
        |> JD.andMap (decodeOptionalData "last_pin_timestamp" (JD.nullable Iso8601.decoder))
        |> JD.andMap (decodeOptionalData "permissions" decodePermissions)
        |> JD.andMap (decodeOptionalData "flags" (JD.oneOf [ JD.int, JD.succeed 0 ]))


type alias PrivateChannel =
    { type_ : ChannelType
    , recipientIds : List (Id UserId)
    , recipientFlags : Int
    , lastMessageId : Maybe (Id MessageId)
    , isSpam : OptionalData Bool
    , isMessageRequestTimestamp : OptionalData (Maybe Time.Posix)
    , isMessageRequest : OptionalData Bool
    , id : Id PrivateChannelId
    , flags : Int
    }


decodePrivateChannel : JD.Decoder PrivateChannel
decodePrivateChannel =
    JD.succeed PrivateChannel
        |> JD.andMap (JD.field "type" decodeChannelType)
        |> JD.andMap (JD.field "recipient_ids" (JD.list decodeId))
        |> JD.andMap (JD.field "recipient_flags" JD.int)
        |> JD.andMap (JD.field "last_message_id" (JD.nullable decodeId))
        |> JD.andMap (decodeOptionalData "is_spam" JD.bool)
        |> JD.andMap (decodeOptionalData "is_message_request_timestamp" (JD.nullable Iso8601.decoder))
        |> JD.andMap (decodeOptionalData "is_message_request" JD.bool)
        |> JD.andMap (JD.field "id" decodeId)
        |> JD.andMap (JD.field "flags" JD.int)


decodeChannel2 : JD.Decoder Channel2
decodeChannel2 =
    JD.succeed Channel2
        |> JD.andMap (JD.field "id" decodeId)
        |> JD.andMap (JD.field "type" decodeChannelType)
        |> JD.andMap (decodeOptionalData "guild_id" decodeId)
        |> JD.andMap (decodeOptionalData "position" JD.int)
        |> JD.andMap (decodeOptionalData "name" JD.string)
        |> JD.andMap (decodeOptionalData "topic" (JD.nullable JD.string))
        |> JD.andMap (decodeOptionalData "nsfw" JD.bool)
        |> JD.andMap (decodeOptionalData "last_message_id" (JD.nullable decodeId))
        |> JD.andMap (decodeOptionalData "bitrate" (JD.map Quantity JD.int))
        |> JD.andMap (decodeOptionalData "parent_id" (JD.nullable decodeId))
        |> JD.andMap (JD.field "permission_overwrites" (JD.list decodeOverwrite))
        |> JD.andMap (decodeOptionalData "permissions" decodePermissions)


decodeChannelType : JD.Decoder ChannelType
decodeChannelType =
    JD.andThen
        (\value ->
            case value of
                0 ->
                    JD.succeed GuildText

                1 ->
                    JD.succeed DirectMessage

                2 ->
                    JD.succeed GuildVoice

                3 ->
                    JD.succeed GroupDirectMessage

                4 ->
                    JD.succeed GuildCategory

                5 ->
                    JD.succeed GuildAnnouncement

                10 ->
                    JD.succeed AnnouncementThread

                11 ->
                    JD.succeed PublicThread

                12 ->
                    JD.succeed PrivateThread

                13 ->
                    JD.succeed GuildStageVoice

                14 ->
                    JD.succeed GuildDirectory

                15 ->
                    JD.succeed GuildForum

                16 ->
                    JD.succeed GuildMedia

                _ ->
                    JD.succeed (UnknownChannelType value)
        )
        JD.int


decodeInviteCode : JD.Decoder InviteCode
decodeInviteCode =
    JD.map InviteCode JD.string


decodeInvite : JD.Decoder Invite
decodeInvite =
    JD.map8 Invite
        (JD.field "code" decodeInviteCode)
        (decodeOptionalData "guild" decodePartialGuild)
        (JD.field "channel" decodePartialChannel)
        (decodeOptionalData "inviter" decodeUser)
        (decodeOptionalData "target_user" decodePartialUser)
        (decodeOptionalData "target_user_type" JD.int)
        (decodeOptionalData "approximate_presence_count" JD.int)
        (decodeOptionalData "approximate_member_count" JD.int)


decodeInviteWithMetadata : JD.Decoder InviteWithMetadata
decodeInviteWithMetadata =
    JD.succeed InviteWithMetadata
        |> JD.andMap (JD.field "code" decodeInviteCode)
        |> JD.andMap (decodeOptionalData "guild" decodePartialGuild)
        |> JD.andMap (JD.field "channel" decodePartialChannel)
        |> JD.andMap (decodeOptionalData "inviter" decodeUser)
        |> JD.andMap (decodeOptionalData "target_user" decodePartialUser)
        |> JD.andMap (decodeOptionalData "target_user_type" JD.int)
        |> JD.andMap (decodeOptionalData "approximate_presence_count" JD.int)
        |> JD.andMap (decodeOptionalData "approximate_member_count" JD.int)
        |> JD.andMap (JD.field "uses" JD.int)
        |> JD.andMap (JD.field "max_uses" JD.int)
        |> JD.andMap
            (JD.field "max_age"
                (JD.map
                    (\value ->
                        if value == 0 then
                            Nothing

                        else
                            Just (Quantity value)
                    )
                    JD.int
                )
            )
        |> JD.andMap (JD.field "temporary" JD.bool)
        |> JD.andMap (JD.field "created_at" Iso8601.decoder)


decodePartialChannel : JD.Decoder PartialChannel
decodePartialChannel =
    JD.map3 PartialChannel
        (JD.field "id" decodeId)
        (JD.field "name" JD.string)
        (JD.field "type" decodeChannelType)


decodePartialUser : JD.Decoder PartialUser
decodePartialUser =
    JD.map4 PartialUser
        (JD.field "id" decodeId)
        (JD.field "username" JD.string)
        (JD.field "avatar" (JD.nullable decodeHash))
        (JD.field "discriminator" decodeDiscriminator)


decodeDiscriminator : JD.Decoder UserDiscriminator
decodeDiscriminator =
    JD.andThen
        (\text ->
            case String.toInt text of
                Just value ->
                    JD.succeed (UserDiscriminator value)

                Nothing ->
                    JD.fail "Invalid discriminator"
        )
        JD.string


decodeGuildPreview : JD.Decoder GuildPreview
decodeGuildPreview =
    JD.succeed GuildPreview
        |> JD.andMap (JD.field "id" decodeId)
        |> JD.andMap (JD.field "name" JD.string)
        |> JD.andMap (JD.field "icon" (JD.nullable decodeHash))
        |> JD.andMap (JD.field "splash" (JD.nullable decodeHash))
        |> JD.andMap (JD.field "discovery_splash" (JD.nullable decodeHash))
        |> JD.andMap (JD.field "emojis" (JD.list decodeEmoji))
        |> JD.andMap (JD.field "features" (JD.list JD.string))
        |> JD.andMap (JD.field "approximate_member_count" JD.int)
        |> JD.andMap (JD.field "approximate_presence_count" JD.int)
        |> JD.andMap (JD.field "description" (JD.nullable JD.string))



--- ENCODERS ---


encodeSessionId : SessionId -> JE.Value
encodeSessionId (SessionId sessionId) =
    JE.string sessionId


encodeRoles : Roles -> JE.Value
encodeRoles roles =
    case roles of
        RoleList roles_ ->
            JE.list encodeId roles_

        AllRoles ->
            JE.null


urlEncodeEmoji : Emoji -> String
urlEncodeEmoji emojiId =
    case emojiId of
        UnicodeEmoji emoji ->
            emoji

        CustomEmoji emoji ->
            emoji.name ++ ":" ++ idToString emoji.id |> Url.percentEncode


encodeModify : String -> (a -> JE.Value) -> Modify a -> List ( String, JE.Value )
encodeModify fieldName encoder modify =
    case modify of
        Replace value ->
            [ ( fieldName, encoder value ) ]

        Unchanged ->
            []


encodeDataUri : DataUri -> JE.Value
encodeDataUri (DataUri dataUri) =
    JE.string dataUri


encodeQuantityInt : Quantity Int units -> JE.Value
encodeQuantityInt (Quantity quantity) =
    JE.int quantity


encodeOptionalData : String -> (a -> JE.Value) -> OptionalData a -> List ( String, JE.Value )
encodeOptionalData fieldName encoder optionalData =
    case optionalData of
        Included value ->
            [ ( fieldName, encoder value ) ]

        Missing ->
            []



--- GATEWAY ---


type alias GatewayGuild =
    { joinedAt : Time.Posix
    , large : Bool
    , unavailable : OptionalData Bool
    , geoRestricted : OptionalData Bool
    , memberCount : Int
    , channels : List Channel
    , threads : List Channel

    --, presences : List Presence
    --, voiceStates : List VoiceState
    --, activityInstances : List EmbeddedActivityInstance
    --, stageInstances : List StageInstance
    --, guildScheduledEvents : List GuildScheduledEvent
    , dataMode : String
    , properties : GatewayGuildProperties
    , stickers : List Sticker
    , roles : List Role
    , emojis : List EmojiData

    --, soundboardSounds : List SoundboardSound
    , premiumSubscriptionCount : Int
    }


type alias GatewayGuildProperties =
    { nsfwLevel : Int
    , systemChannelFlags : Int
    , icon : Maybe (ImageHash IconHash)
    , maxVideoChannelUsers : Int
    , id : Id GuildId
    , systemChannelId : Maybe (Id ChannelId)
    , afkChannelId : Maybe (Id ChannelId)
    , name : String
    , maxMembers : Maybe Int
    , nsfw : Bool
    , description : Maybe String
    , preferredLocale : String
    , rulesChannelId : Maybe (Id ChannelId)
    , ownerId : Id UserId
    }


decodeGatewayGuildProperties : JD.Decoder GatewayGuildProperties
decodeGatewayGuildProperties =
    JD.succeed GatewayGuildProperties
        |> JD.andMap (JD.field "nsfw_level" JD.int)
        |> JD.andMap (JD.field "system_channel_flags" JD.int)
        |> JD.andMap (JD.field "icon" (JD.nullable decodeHash))
        |> JD.andMap (JD.field "max_video_channel_users" JD.int)
        |> JD.andMap (JD.field "id" decodeId)
        |> JD.andMap (JD.field "system_channel_id" (JD.nullable decodeId))
        |> JD.andMap (JD.field "afk_channel_id" (JD.nullable decodeId))
        |> JD.andMap (JD.field "name" JD.string)
        |> JD.andMap (JD.field "max_members" (JD.nullable JD.int))
        |> JD.andMap (JD.field "nsfw" JD.bool)
        |> JD.andMap (JD.field "description" (JD.nullable JD.string))
        |> JD.andMap (JD.field "preferred_locale" JD.string)
        |> JD.andMap (JD.field "rules_channel_id" (JD.nullable decodeId))
        |> JD.andMap (JD.field "owner_id" decodeId)


type alias Sticker =
    { id : Id StickerId
    , packId : OptionalData (Id StickerPackId)
    , name : String
    , description : Maybe String
    , tags : String
    , stickerType : StickerType
    , formatType : StickerFormatType
    , available : OptionalData Bool
    , guildId : OptionalData String
    , user : OptionalData PartialUser
    , sortValue : OptionalData Int
    }


type StickerType
    = StandardSticker
    | GuildSticker


type StickerFormatType
    = PngFormat
    | ApngFormat
    | LottieFormat
    | GifFormat


decodeSticker : JD.Decoder Sticker
decodeSticker =
    JD.succeed Sticker
        |> JD.andMap (JD.field "id" decodeId)
        |> JD.andMap (decodeOptionalData "pack_id" decodeId)
        |> JD.andMap (JD.field "name" JD.string)
        |> JD.andMap (JD.field "description" (JD.nullable JD.string))
        |> JD.andMap (JD.field "tags" JD.string)
        |> JD.andMap (JD.field "type" decodeStickerType)
        |> JD.andMap (JD.field "format_type" decodeStickerFormatType)
        |> JD.andMap (decodeOptionalData "available" JD.bool)
        |> JD.andMap (decodeOptionalData "guild_id" JD.string)
        |> JD.andMap (decodeOptionalData "user" decodePartialUser)
        |> JD.andMap (decodeOptionalData "sort_value" JD.int)


decodeStickerType : JD.Decoder StickerType
decodeStickerType =
    JD.andThen
        (\typeInt ->
            case typeInt of
                1 ->
                    JD.succeed StandardSticker

                2 ->
                    JD.succeed GuildSticker

                _ ->
                    JD.fail ("Invalid sticker  type: " ++ String.fromInt typeInt)
        )
        JD.int


decodeStickerFormatType : JD.Decoder StickerFormatType
decodeStickerFormatType =
    JD.andThen
        (\formatInt ->
            case formatInt of
                1 ->
                    JD.succeed PngFormat

                2 ->
                    JD.succeed ApngFormat

                3 ->
                    JD.succeed LottieFormat

                4 ->
                    JD.succeed GifFormat

                _ ->
                    JD.fail ("Invalid sticker format type: " ++ String.fromInt formatInt)
        )
        JD.int


type alias ReadySupplementalData =
    { guilds : List SupplementalGuild
    , mergedMembers : List (List MergedMember)
    , lazyPrivateChannels : List PrivateChannel
    , disclose : List String
    }


decodeReadySupplemental : JD.Decoder ReadySupplementalData
decodeReadySupplemental =
    JD.succeed ReadySupplementalData
        |> JD.andMap (JD.field "guilds" (JD.list decodeSupplementalGuild))
        |> JD.andMap (JD.field "merged_members" (JD.list (JD.list decodeMergedMember)))
        |> JD.andMap (JD.field "lazy_private_channels" (JD.list decodePrivateChannel))
        |> JD.andMap (JD.field "disclose" (JD.list JD.string))


type alias MergedMember =
    { userId : Id UserId
    , premiumSince : Maybe Time.Posix
    , pending : Bool
    , nick : Maybe String
    , roles : List (Id RoleId)
    , mute : Bool
    , joinedAt : Time.Posix
    , flags : Int
    , deaf : Bool
    , avatar : Maybe (ImageHash AvatarHash)
    }


decodeMergedMember : JD.Decoder MergedMember
decodeMergedMember =
    JD.succeed MergedMember
        |> JD.andMap (JD.field "user_id" decodeId)
        |> JD.andMap (JD.field "premium_since" (JD.nullable Iso8601.decoder))
        |> JD.andMap (JD.field "pending" JD.bool)
        |> JD.andMap (JD.field "nick" (JD.nullable JD.string))
        |> JD.andMap (JD.field "roles" (JD.list decodeId))
        |> JD.andMap (JD.field "mute" JD.bool)
        |> JD.andMap (JD.field "joined_at" Iso8601.decoder)
        |> JD.andMap (JD.field "flags" JD.int)
        |> JD.andMap (JD.field "deaf" JD.bool)
        |> JD.andMap (JD.field "avatar" (JD.nullable decodeHash))


type alias SupplementalGuild =
    { id : Id GuildId
    }


decodeSupplementalGuild : JD.Decoder SupplementalGuild
decodeSupplementalGuild =
    JD.map SupplementalGuild (JD.field "id" decodeId)


type alias ReadyData =
    { trace : List String
    , v : Int
    , user : User
    , userSettingsProto : OptionalData String

    --, notificationSettings : OptionalData NotificationSettings
    --, userGuildSettings : OptionalData VersionedUserGuildSettings
    , guilds : List GatewayGuild

    --, guildJoinRequests : OptionalData (List PartialGuildJoinRequest)
    , relationships : OptionalData (List Relationship)

    --, gameRelationships : OptionalData (List GameRelationship)
    , friendSuggestionCount : OptionalData Int
    , privateChannels : OptionalData (List PrivateChannel)

    --, connectedAccounts : List Connection
    --, notes : OptionalData (Dict String String)
    --, presences : List Presence
    --, mergedPresences : OptionalData MergedPresences
    , mergedMembers : OptionalData (List (List MergedMember))
    , users : List PartialUser

    --, application : OptionalData GatewayApplication
    , scopes : OptionalData (List String)
    , sessionId : SessionId
    , sessionType : SessionType

    --, sessions : OptionalData (List Session)
    , staticClientSessionId : String
    , authSessionIdHash : OptionalData String
    , authToken : OptionalData String
    , analyticsToken : OptionalData String
    , requiredAction : OptionalData RequiredAction
    , countryCode : OptionalData String
    , geoOrderedRtcRegions : List String

    --, consents : OptionalData Consents
    --, tutorial : Maybe (Maybe Tutorial)
    , shard : OptionalData ( Int, Int )
    , resumeGatewayUrl : String
    , apiCodeVersion : OptionalData Int

    --, experiments : OptionalData (List UserExperiment)
    --, guildExperiments : OptionalData (List GuildExperiment)
    --, apexExperiments : OptionalData ApexExperiments
    , explicitContentScanVersion : Int
    , avSfProtocolFloor : OptionalData Int

    --, featureFlags : OptionalData GatewayFeatureFlags
    --, lobbies : OptionalData (List Lobby)
    --, userApplicationProfiles : OptionalData (Dict String (List UserApplicationProfile))
    }


type SessionType
    = SessionType_Normal
    | SessionType_OAuth


type RequiredAction
    = RequiresAgreementToTerms
    | RequiresVerifiedEmail
    | RequiresReverifiedEmail
    | RequiresVerifiedPhone
    | RequiresReverifiedPhone
    | RequiresVerifiedEmailOrVerifiedPhone
    | RequiresReverifiedEmailOrVerifiedPhone
    | RequiresVerifiedEmailOrReverifiedPhone
    | RequiresReverifiedEmailOrReverifiedPhone


decodeReadyEvent : JD.Decoder ReadyData
decodeReadyEvent =
    JD.succeed ReadyData
        |> JD.andMap (JD.field "_trace" (JD.list JD.string))
        |> JD.andMap (JD.field "v" JD.int)
        |> JD.andMap (JD.field "user" decodeUser)
        |> JD.andMap (decodeOptionalData "user_settings_proto" JD.string)
        |> JD.andMap (JD.field "guilds" (JD.list decodeGatewayGuild))
        |> JD.andMap (decodeOptionalData "relationships" (JD.list decodeRelationship))
        |> JD.andMap (decodeOptionalData "friend_suggestion_count" JD.int)
        |> JD.andMap (decodeOptionalData "private_channels" (JD.list decodePrivateChannel))
        |> JD.andMap (decodeOptionalData "merged_members" (JD.list (JD.list decodeMergedMember)))
        |> JD.andMap (JD.field "users" (JD.list decodePartialUser))
        |> JD.andMap (decodeOptionalData "scopes" (JD.list JD.string))
        |> JD.andMap (JD.field "session_id" decodeSessionId)
        |> JD.andMap (JD.field "session_type" decodeSessionType)
        |> JD.andMap (JD.field "static_client_session_id" JD.string)
        |> JD.andMap (decodeOptionalData "auth_session_id_hash" JD.string)
        |> JD.andMap (decodeOptionalData "auth_token" JD.string)
        |> JD.andMap (decodeOptionalData "analytics_token" JD.string)
        |> JD.andMap (decodeOptionalData "required_action" decodeRequiredAction)
        |> JD.andMap (decodeOptionalData "country_code" JD.string)
        |> JD.andMap (JD.field "geo_ordered_rtc_regions" (JD.list JD.string))
        |> JD.andMap (decodeOptionalData "shard" decodeShard)
        |> JD.andMap (JD.field "resume_gateway_url" JD.string)
        |> JD.andMap (decodeOptionalData "api_code_version" JD.int)
        |> JD.andMap (JD.field "explicit_content_scan_version" JD.int)
        |> JD.andMap (decodeOptionalData "av_sf_protocol_floor" JD.int)


decodeSessionType : JD.Decoder SessionType
decodeSessionType =
    JD.andThen
        (\str ->
            case str of
                "normal" ->
                    JD.succeed SessionType_Normal

                "oauth" ->
                    JD.succeed SessionType_OAuth

                _ ->
                    JD.fail ("Invalid session type: " ++ str)
        )
        JD.string


decodeRequiredAction : JD.Decoder RequiredAction
decodeRequiredAction =
    JD.andThen
        (\str ->
            case str of
                "AGREEMENTS" ->
                    JD.succeed RequiresAgreementToTerms

                "REQUIRE_VERIFIED_EMAIL" ->
                    JD.succeed RequiresVerifiedEmail

                "REQUIRE_REVERIFIED_EMAIL" ->
                    JD.succeed RequiresReverifiedEmail

                "REQUIRE_VERIFIED_PHONE" ->
                    JD.succeed RequiresVerifiedPhone

                "REQUIRE_REVERIFIED_PHONE" ->
                    JD.succeed RequiresReverifiedPhone

                "REQUIRE_VERIFIED_EMAIL_OR_VERIFIED_PHONE" ->
                    JD.succeed RequiresVerifiedEmailOrVerifiedPhone

                "REQUIRE_REVERIFIED_EMAIL_OR_VERIFIED_PHONE" ->
                    JD.succeed RequiresReverifiedEmailOrVerifiedPhone

                "REQUIRE_VERIFIED_EMAIL_OR_REVERIFIED_PHONE" ->
                    JD.succeed RequiresVerifiedEmailOrReverifiedPhone

                "REQUIRE_REVERIFIED_EMAIL_OR_REVERIFIED_PHONE" ->
                    JD.succeed RequiresReverifiedEmailOrReverifiedPhone

                _ ->
                    JD.fail ("Invalid required action: " ++ str)
        )
        JD.string


decodeShard : JD.Decoder ( Int, Int )
decodeShard =
    JD.list JD.int
        |> JD.andThen
            (\list ->
                case list of
                    [ shardId, numShards ] ->
                        JD.succeed ( shardId, numShards )

                    _ ->
                        JD.fail "Expected array of two integers for shard"
            )


decodeGatewayGuild : JD.Decoder GatewayGuild
decodeGatewayGuild =
    JD.succeed GatewayGuild
        |> JD.andMap (JD.field "joined_at" Iso8601.decoder)
        |> JD.andMap (JD.field "large" JD.bool)
        |> JD.andMap (decodeOptionalData "unavailable" JD.bool)
        |> JD.andMap (decodeOptionalData "geo_restricted" JD.bool)
        |> JD.andMap (JD.field "member_count" JD.int)
        |> JD.andMap (JD.field "channels" (JD.list decodeChannel))
        |> JD.andMap (JD.field "threads" (JD.list decodeChannel))
        --|> JD.andMap (JD.field "presences" (JD.list presenceDecoder))
        --|> JD.andMap (JD.field "voice_states" (JD.list voiceStateDecoder))
        --|> JD.andMap (JD.field "activity_instances" (JD.list activityInstanceDecoder))
        --|> JD.andMap (JD.field "stage_instances" (JD.list stageInstanceDecoder))
        --|> JD.andMap (JD.field "guild_scheduled_events" (JD.list scheduledEventDecoder))
        |> JD.andMap (JD.field "data_mode" JD.string)
        |> JD.andMap (JD.field "properties" decodeGatewayGuildProperties)
        |> JD.andMap (JD.field "stickers" (JD.list decodeSticker))
        |> JD.andMap (JD.field "roles" (JD.list decodeRole))
        |> JD.andMap (JD.field "emojis" (JD.list decodeEmoji))
        --|> JD.andMap (JD.field "soundboard_sounds" (JD.list soundboardSoundDecoder))
        |> JD.andMap (JD.field "premium_subscription_count" JD.int)


decodeDispatchEvent : String -> JD.Decoder OpDispatchBotEvent
decodeDispatchEvent eventName =
    case eventName of
        "READY" ->
            JD.field
                "d"
                (JD.map2
                    DispatchBot_ReadyEvent
                    (JD.field "session_id" decodeSessionId)
                    (JD.field "resume_gateway_url" JD.string)
                )

        "RESUMED" ->
            JD.field "d" (JD.succeed DispatchBot_ResumedEvent)

        "MESSAGE_CREATE" ->
            JD.map2
                DispatchBot_MessageCreateEvent
                (JD.at [ "d", "channel_type" ] decodeChannelType)
                (JD.field "d" decodeMessage)

        "MESSAGE_UPDATE" ->
            JD.field "d" decodeMessageUpdate |> JD.map DispatchBot_MessageUpdateEvent

        "MESSAGE_DELETE" ->
            JD.field "d"
                (JD.succeed DispatchBot_MessageDeleteEvent
                    |> JD.andMap (JD.field "id" decodeId)
                    |> JD.andMap (JD.field "channel_id" decodeId)
                    |> JD.andMap (decodeOptionalData "guild_id" decodeId)
                )

        "MESSAGE_DELETE_BULK" ->
            JD.field "d"
                (JD.succeed DispatchBot_MessageDeleteBulkEvent
                    |> JD.andMap (JD.field "ids" (JD.list decodeId))
                    |> JD.andMap (JD.field "channel_id" decodeId)
                    |> JD.andMap (decodeOptionalData "guild_id" decodeId)
                )

        "GUILD_MEMBER_ADD" ->
            JD.field "d"
                (JD.succeed DispatchBot_GuildMemberAddEvent
                    |> JD.andMap (JD.field "guild_id" decodeId)
                    |> JD.andMap decodeGuildMember
                )

        "GUILD_MEMBER_REMOVE" ->
            JD.field "d"
                (JD.succeed DispatchBot_GuildMemberRemoveEvent
                    |> JD.andMap (JD.field "guild_id" decodeId)
                    |> JD.andMap (JD.at [ "user", "id" ] decodeId)
                )

        "GUILD_MEMBER_UPDATE" ->
            JD.field "d" decodeGuildMemberUpdate |> JD.map DispatchBot_GuildMemberUpdateEvent

        "THREAD_CREATE" ->
            JD.field "d" decodeChannel |> JD.map DispatchBot_ThreadCreatedOrUserAddedToThreadEvent

        "MESSAGE_REACTION_ADD" ->
            JD.field "d" decodeReactionAdd |> JD.map DispatchBot_MessageReactionAdd

        "MESSAGE_REACTION_REMOVE" ->
            JD.field "d" decodeReactionRemove |> JD.map DispatchBot_MessageReactionRemove

        "MESSAGE_REACTION_REMOVE_ALL" ->
            JD.field "d" decodeReactionRemoveAll |> JD.map DispatchBot_MessageReactionRemoveAll

        "MESSAGE_REACTION_REMOVE_EMOJI" ->
            JD.field "d" decodeReactionRemoveEmoji |> JD.map DispatchBot_MessageReactionRemoveEmoji

        "TYPING_START" ->
            JD.field "d" decodeTypingStart |> JD.map DispatchBot_TypingStart

        _ ->
            JD.fail <| "Invalid event name: " ++ eventName


type alias TypingStart =
    { guildId : OptionalData (Id GuildId)
    , channelId : Id ChannelId
    , userId : Id UserId
    , timestamp : Time.Posix
    }


decodeTypingStart : JD.Decoder TypingStart
decodeTypingStart =
    JD.succeed TypingStart
        |> JD.andMap (decodeOptionalData "guild_id" decodeId)
        |> JD.andMap (JD.field "channel_id" decodeId)
        |> JD.andMap (JD.field "user_id" decodeId)
        |> JD.andMap (JD.field "timestamp" decodePosixTime)


type alias GuildScheduledEventUserData =
    { guildId : Id GuildId
    , scheduledEventId : Id ScheduledEventId
    , userId : Id UserId
    }


decodeGuildScheduledEventUserData : JD.Decoder GuildScheduledEventUserData
decodeGuildScheduledEventUserData =
    JD.succeed GuildScheduledEventUserData
        |> JD.andMap (JD.field "guild_id" decodeId)
        |> JD.andMap (JD.field "guild_scheduled_event_id" decodeId)
        |> JD.andMap (JD.field "user_id" decodeId)


decodePosixTime : JD.Decoder Posix
decodePosixTime =
    JD.map (\value -> Time.millisToPosix (value * 1000)) JD.int


decodeDispatchUserEvent : String -> JD.Decoder OpDispatchUserEvent
decodeDispatchUserEvent eventName =
    case eventName of
        "READY" ->
            JD.field "d" (JD.map DispatchUser_ReadyEvent decodeReadyEvent)

        "READY_SUPPLEMENTAL" ->
            JD.field "d" (JD.map DispatchUser_ReadySupplementalEvent decodeReadySupplemental)

        "RESUMED" ->
            JD.field "d" (JD.succeed DispatchUser_ResumedEvent)

        "MESSAGE_CREATE" ->
            JD.map2
                DispatchUser_MessageCreateEvent
                (JD.at [ "d", "channel_type" ] decodeChannelType)
                (JD.field "d" decodeMessage)

        "MESSAGE_UPDATE" ->
            JD.field "d" decodeUserMessageUpdate |> JD.map DispatchUser_MessageUpdateEvent

        "MESSAGE_DELETE" ->
            JD.field "d"
                (JD.succeed DispatchUser_MessageDeleteEvent
                    |> JD.andMap (JD.field "id" decodeId)
                    |> JD.andMap (JD.field "channel_id" decodeId)
                    |> JD.andMap (decodeOptionalData "guild_id" decodeId)
                )

        "MESSAGE_DELETE_BULK" ->
            JD.field "d"
                (JD.succeed DispatchUser_MessageDeleteBulkEvent
                    |> JD.andMap (JD.field "ids" (JD.list decodeId))
                    |> JD.andMap (JD.field "channel_id" decodeId)
                    |> JD.andMap (decodeOptionalData "guild_id" decodeId)
                )

        "GUILD_MEMBER_ADD" ->
            JD.field "d"
                (JD.succeed DispatchUser_GuildMemberAddEvent
                    |> JD.andMap (JD.field "guild_id" decodeId)
                    |> JD.andMap decodeGuildMember
                )

        "GUILD_MEMBER_REMOVE" ->
            JD.field "d"
                (JD.succeed DispatchUser_GuildMemberRemoveEvent
                    |> JD.andMap (JD.field "guild_id" decodeId)
                    |> JD.andMap (JD.at [ "user", "id" ] decodeId)
                )

        "GUILD_MEMBER_UPDATE" ->
            JD.field "d" decodeGuildMemberUpdate |> JD.map DispatchUser_GuildMemberUpdateEvent

        "THREAD_CREATE" ->
            JD.field "d" decodeChannel |> JD.map DispatchUser_ThreadCreatedOrUserAddedToThreadEvent

        "MESSAGE_REACTION_ADD" ->
            JD.field "d" decodeReactionAdd |> JD.map DispatchUser_MessageReactionAdd

        "MESSAGE_REACTION_ADD_MANY" ->
            JD.field "d" decodeReactionAddMany |> JD.map DispatchUser_MessageReactionAddMany

        "MESSAGE_REACTION_REMOVE" ->
            JD.field "d" decodeReactionRemove |> JD.map DispatchUser_MessageReactionRemove

        "MESSAGE_REACTION_REMOVE_ALL" ->
            JD.field "d" decodeReactionRemoveAll |> JD.map DispatchUser_MessageReactionRemoveAll

        "MESSAGE_REACTION_REMOVE_EMOJI" ->
            JD.field "d" decodeReactionRemoveEmoji |> JD.map DispatchUser_MessageReactionRemoveEmoji

        "GUILD_MEMBERS_CHUNK" ->
            JD.field "d" decodeGuildMembersChunk |> JD.map DispatchUser_GuildMembersChunk

        "CHANNEL_CREATE" ->
            JD.field "d" decodeChannel |> JD.map DispatchUser_ChannelCreateEvent

        "CHANNEL_RECIPIENT_REMOVE" ->
            JD.field "d"
                (JD.succeed DispatchUser_ChannelRecipientRemoveEvent
                    |> JD.andMap (JD.field "channel_id" decodeId)
                    |> JD.andMap (JD.at [ "user", "id" ] decodeId)
                )

        "TYPING_START" ->
            JD.field "d" decodeTypingStart |> JD.map DispatchUser_TypingStart

        "PRESENCE_UPDATE" ->
            JD.succeed DispatchUser_PresenceUpdate

        "GUILD_INTEGRATIONS_UPDATE" ->
            JD.field "d" (JD.field "guild_id" decodeId) |> JD.map DispatchUser_GuildIntegrationsUpdate

        "INTEGRATION_UPDATE" ->
            JD.field "d" decodeIntegrationUpdate |> JD.map DispatchUser_IntegrationUpdate

        "SESSIONS_REPLACE" ->
            JD.succeed DispatchUser_SessionsReplace

        "EMBEDDED_ACTIVITY_UPDATE_V2" ->
            JD.field "d" decodeEmbeddedActivityUpdateV2 |> JD.map DispatchUser_EmbeddedActivityUpdateV2

        "MESSAGE_ACK" ->
            JD.succeed DispatchUser_MessageAck

        "CONVERSATION_SUMMARY_UPDATE" ->
            JD.succeed DispatchUser_ConversationSummaryUpdate

        "USER_SETTINGS_PROTO_UPDATE" ->
            JD.succeed DispatchUser_UserSettingsProtoUpdate

        "CONTENT_INVENTORY_INBOX_STALE" ->
            JD.field "d" decodeContentInventoryInboxStale |> JD.map DispatchUser_ContentInventoryInboxStale

        "VOICE_STATE_UPDATE" ->
            JD.field "d" decodeVoiceStateUpdate |> JD.map DispatchUser_VoiceStateUpdate

        "VOICE_STATE_UPDATE_BATCH" ->
            JD.at [ "d", "voice_states" ] (JD.list decodeVoiceStateUpdate)
                |> JD.map DispatchUser_VoiceStateUpdateBatch

        "VOICE_CHANNEL_START_TIME_UPDATE" ->
            JD.succeed DispatchUser_VoiceChannelStartTimeUpdate

        "VOICE_CHANNEL_STATUS_UPDATE" ->
            JD.succeed DispatchUser_VoiceChannelStatusUpdate

        "GUILD_AUDIT_LOG_ENTRY_CREATE" ->
            JD.succeed DispatchUser_GuildAuditLogEntryCreate

        "THREAD_MEMBER_UPDATE" ->
            JD.succeed DispatchUser_ThreadMemberUpdate

        "GENERIC_PUSH_NOTIFICATION_SENT" ->
            JD.succeed DispatchUser_GenericPushNotificationSent

        "REACTION_NOTIFICATION_SENT" ->
            JD.succeed DispatchUser_ReactionNotificationSent

        "THREAD_MEMBERS_UPDATE" ->
            JD.succeed DispatchUser_ThreadMembersUpdate

        "THREAD_UPDATE" ->
            JD.field "d" decodeChannel |> JD.map DispatchUser_ThreadUpdate

        "THREAD_DELETE" ->
            JD.field "d" decodeChannel |> JD.map DispatchUser_ThreadDelete

        "CALL_CREATE" ->
            JD.succeed DispatchUser_CallCreate

        "CALL_UPDATE" ->
            JD.succeed DispatchUser_CallUpdate

        "CALL_DELETE" ->
            JD.succeed DispatchUser_CallDelete

        "STATE_UPDATE" ->
            JD.succeed DispatchUser_StateUpdate

        "PASSIVE_UPDATE_V2" ->
            JD.succeed DispatchUser_PassiveUpdateV2

        "QUESTS_USER_STATUS_UPDATE" ->
            JD.succeed DispatchUser_QuestsUserStatusUpdate

        "GUILD_CREATE" ->
            JD.field "d" decodeGatewayGuild |> JD.map DispatchUser_GuildCreate

        "CHANNEL_UPDATE" ->
            JD.field "d" decodeChannel |> JD.map DispatchUser_ChannelUpdate

        "CHANNEL_DELETE" ->
            JD.field "d" decodeChannel |> JD.map DispatchUser_ChannelDelete

        "GUILD_UPDATE" ->
            JD.field "d" decodeGuildUpdate |> JD.map DispatchUser_GuildUpdate

        "GUILD_DELETE" ->
            JD.field "d" decodeGuildDelete |> JD.map DispatchUser_GuildDelete

        "GUILD_APPLIED_BOOSTS_UPDATE" ->
            JD.succeed DispatchUser_GuildAppliedBoostsUpdate

        "GUILD_POWERUP_ENTITLEMENTS_CREATE" ->
            JD.succeed DispatchUser_GuildPowerupEntitlementsCreate

        "GUILD_POWERUP_ENTITLEMENTS_DELETE" ->
            JD.succeed DispatchUser_GuildPowerupEntitlementsDelete

        "GUILD_ROLE_UPDATE" ->
            JD.field "d" decodeGuildRoleUpdate |> JD.map DispatchUser_GuildRoleUpdate

        "GUILD_EMOJIS_UPDATE" ->
            JD.field "d" decodeGuildEmojisUpdate |> JD.map DispatchUser_GuildEmojisUpdate

        "CHANNEL_PINS_UPDATE" ->
            JD.field "d" decodeChannelPinsUpdate |> JD.map DispatchUser_ChannelPinsUpdate

        "USER_UPDATE" ->
            JD.field "d" decodeUser |> JD.map DispatchUser_UserUpdate

        "GUILD_SCHEDULED_EVENT_UPDATE" ->
            JD.succeed DispatchUser_GuildScheduledEventUpdate

        "GUILD_SCHEDULED_EVENT_USER_ADD" ->
            JD.field "d" decodeGuildScheduledEventUserData
                |> JD.map DispatchUser_GuildScheduledEventUserAdd

        "GUILD_SCHEDULED_EVENT_USER_REMOVE" ->
            JD.field "d" decodeGuildScheduledEventUserData
                |> JD.map DispatchUser_GuildScheduledEventUserRemove

        "RELATIONSHIP_ADD" ->
            JD.succeed DispatchUser_RelationshipAdd

        "RELATIONSHIP_UPDATE" ->
            JD.succeed DispatchUser_RelationshipUpdate

        "RELATIONSHIP_REMOVE" ->
            JD.succeed DispatchUser_RelationshipRemove

        "THREAD_LIST_SYNC" ->
            JD.succeed DispatchUser_ThreadListSync

        "GUILD_BAN_ADD" ->
            JD.field "d" decodeGuildBanAdd |> JD.map DispatchUser_GuildBanAdd

        "GUILD_BAN_REMOVE" ->
            JD.succeed DispatchUser_GuildBanRemove

        "GUILD_BULK_BAN_UPDATE" ->
            JD.succeed DispatchUser_GuildBulkBanUpdate

        _ ->
            JD.fail <| "Invalid event name: " ++ eventName


type alias VoiceStateUpdate =
    { guildId : OptionalData (Maybe (Id GuildId))
    , channelId : Maybe (Id ChannelId)
    , userId : Id UserId
    , member : OptionalData GuildMember
    }


decodeVoiceStateUpdate : JD.Decoder VoiceStateUpdate
decodeVoiceStateUpdate =
    JD.succeed VoiceStateUpdate
        |> JD.andMap (decodeOptionalData "guild_id" (JD.nullable decodeId))
        |> JD.andMap (JD.field "channel_id" (JD.nullable decodeId))
        |> JD.andMap (JD.field "user_id" decodeId)
        |> JD.andMap (decodeOptionalData "member" decodeGuildMember)


type alias MessageUpdate =
    { id : Id MessageId
    , channelId : Id ChannelId
    , guildId : Id GuildId
    , author : User
    , content : String
    , timestamp : Time.Posix
    }


decodeMessageUpdate : JD.Decoder MessageUpdate
decodeMessageUpdate =
    JD.succeed MessageUpdate
        |> JD.andMap (JD.field "id" decodeId)
        |> JD.andMap (JD.field "channel_id" decodeId)
        |> JD.andMap (JD.field "guild_id" decodeId)
        |> JD.andMap (JD.field "author" decodeUser)
        |> JD.andMap (JD.field "content" JD.string)
        |> JD.andMap (JD.field "timestamp" Iso8601.decoder)


type alias UserMessageUpdate =
    { id : Id MessageId
    , channelId : Id ChannelId
    , guildId : OptionalData (Id GuildId)
    , author : User
    , content : String
    , timestamp : Time.Posix
    , embeds : List Embed
    , attachments : List Attachment
    , flags : MessageFlags
    , stickerItems : OptionalData (List StickerItem)
    , stickers : OptionalData (List Sticker)
    , messageSnapshots : OptionalData (List MessageSnapshot)
    , components : OptionalData (List Component)
    }


type alias MessageFlags =
    { crossposted : Bool
    , isCrosspost : Bool
    , suppressEmbeds : Bool
    , sourceMessageDeleted : Bool
    , urgent : Bool
    , hasThread : Bool
    , ephemeral : Bool
    , loading : Bool
    , failedToMentionSomeRolesInThread : Bool
    , guildFeedHidden : Bool
    , shouldShowLinkNotDiscordWarning : Bool
    , suppressNotifications : Bool
    , isVoiceMessage : Bool
    , hasSnapshot : Bool
    , isComponentsV2 : Bool
    , sentBySocialLayerIntegration : Bool
    }


decodeMessageFlags : JD.Decoder MessageFlags
decodeMessageFlags =
    JD.map
        (\bits ->
            let
                getBit : Int -> Bool
                getBit n =
                    Bitwise.and bits (Bitwise.shiftLeftBy n 1) /= 0
            in
            { crossposted = getBit 0
            , isCrosspost = getBit 1
            , suppressEmbeds = getBit 2
            , sourceMessageDeleted = getBit 3
            , urgent = getBit 4
            , hasThread = getBit 5
            , ephemeral = getBit 6
            , loading = getBit 7
            , failedToMentionSomeRolesInThread = getBit 8
            , guildFeedHidden = getBit 9
            , shouldShowLinkNotDiscordWarning = getBit 10
            , suppressNotifications = getBit 12
            , isVoiceMessage = getBit 13
            , hasSnapshot = getBit 14
            , isComponentsV2 = getBit 15
            , sentBySocialLayerIntegration = getBit 16
            }
        )
        JD.int


type alias AttachmentFlags =
    { isClip : Bool
    , isThumbnail : Bool
    , isRemix : Bool
    , isSpoiler : Bool
    , containsExplicitMedia : Bool
    , isAnimated : Bool
    , containsGoreContent : Bool
    , containsSelfHarmContent : Bool
    }


decodeAttachmentFlags : JD.Decoder AttachmentFlags
decodeAttachmentFlags =
    JD.map
        (\bits ->
            let
                getBit : Int -> Bool
                getBit n =
                    Bitwise.and bits (Bitwise.shiftLeftBy n 1) /= 0
            in
            { isClip = getBit 0
            , isThumbnail = getBit 1
            , isRemix = getBit 2
            , isSpoiler = getBit 3
            , containsExplicitMedia = getBit 4
            , isAnimated = getBit 5
            , containsGoreContent = getBit 6
            , containsSelfHarmContent = getBit 7
            }
        )
        JD.int


decodeUserMessageUpdate : JD.Decoder UserMessageUpdate
decodeUserMessageUpdate =
    JD.succeed UserMessageUpdate
        |> JD.andMap (JD.field "id" decodeId)
        |> JD.andMap (JD.field "channel_id" decodeId)
        |> JD.andMap (decodeOptionalData "guild_id" decodeId)
        |> JD.andMap (JD.field "author" decodeUser)
        |> JD.andMap (JD.field "content" JD.string)
        |> JD.andMap (JD.field "timestamp" Iso8601.decoder)
        |> JD.andMap (JD.field "embeds" (JD.list decodeEmbed))
        |> JD.andMap (JD.field "attachments" (JD.list decodeAttachment))
        |> JD.andMap (JD.field "flags" decodeMessageFlags)
        |> JD.andMap (decodeOptionalData "sticker_items" (JD.list decodeStickerItem))
        |> JD.andMap (decodeOptionalData "stickers" (JD.list decodeSticker))
        |> JD.andMap (decodeOptionalData "message_snapshots" (JD.list decodeMessageSnapshot))
        |> JD.andMap (decodeOptionalData "components" (JD.list decodeComponent))


decodeGatewayEvent : (String -> JD.Decoder event) -> JD.Decoder (GatewayEvent event)
decodeGatewayEvent eventDecoder =
    JD.field "op" JD.int
        |> JD.andThen
            (\opCode ->
                case opCode of
                    0 ->
                        JD.field "t" JD.string
                            |> JD.andThen eventDecoder
                            |> JD.andThen
                                (\event ->
                                    JD.field "s" JD.int
                                        |> JD.map
                                            (\s ->
                                                OpDispatch (SequenceCounter s) event
                                            )
                                )

                    1 ->
                        JD.map3
                            (\() () () -> OpHeartbeat)
                            (JD.field "d" (JD.null ()))
                            (JD.field "t" (JD.null ()))
                            (JD.field "s" (JD.null ()))

                    7 ->
                        JD.succeed OpReconnect

                    9 ->
                        -- d tells us whether the session can still be resumed. It's usually false,
                        -- which means we have to throw the session away and identify again. Assume
                        -- the same if d is missing or isn't a bool, since guessing wrong the other
                        -- way leaves us resuming a session that no longer exists.
                        JD.oneOf [ JD.field "d" JD.bool, JD.succeed False ]
                            |> JD.map OpInvalidSession

                    10 ->
                        JD.at [ "d", "heartbeat_interval" ] JD.int
                            |> JD.map
                                (\ms ->
                                    OpHello
                                        { heartbeatInterval = Duration.milliseconds (toFloat ms) }
                                )

                    11 ->
                        JD.succeed OpAck

                    _ ->
                        JD.fail <| "Invalid op code: " ++ String.fromInt opCode
            )


type Nonce
    = Nonce String


nonce : String -> Nonce
nonce =
    Nonce


encodeNonce : Nonce -> JE.Value
encodeNonce (Nonce a) =
    JE.string a


decodeNonce : JD.Decoder Nonce
decodeNonce =
    JD.map Nonce JD.string


type GatewayCommand
    = OpIdentify Authentication Intents
    | OpResume Authentication SessionId SequenceCounter
    | OpHeatbeat (Maybe SequenceCounter)
    | OpRequestGuildMembers (List (Id GuildId)) (OptionalData Nonce)
    | OpUpdateVoiceState
    | OpUpdatePresence


type GatewayUserCommand
    = GatewayUser_OpIdentify UserAuth Intents
    | GatewayUser_OpResume UserAuth SessionId SequenceCounter
    | GatewayUser_OpHeatbeat (Maybe SequenceCounter)
    | GatewayUser_OpRequestGuildMembers (List (Id GuildId)) (OptionalData Nonce)
    | GatewayUser_OpGuildSubscriptionsBulk (List (Id GuildId))
    | GatewayUser_OpUpdateVoiceState
    | GatewayUser_OpUpdatePresence


type GatewayEvent event
    = OpHello { heartbeatInterval : Duration }
    | -- Not sure about this one. Payload always looks like this { "t": null, "s": null, "op": 1, "d": null }
      OpHeartbeat
    | OpAck
    | OpDispatch SequenceCounter event
    | OpReconnect
    | OpInvalidSession Bool


type OpDispatchBotEvent
    = DispatchBot_ReadyEvent SessionId String
    | DispatchBot_ResumedEvent
    | DispatchBot_MessageCreateEvent ChannelType Message
    | DispatchBot_MessageUpdateEvent MessageUpdate
    | DispatchBot_MessageDeleteEvent (Id MessageId) (Id ChannelId) (OptionalData (Id GuildId))
    | DispatchBot_MessageDeleteBulkEvent (List (Id MessageId)) (Id ChannelId) (OptionalData (Id GuildId))
    | DispatchBot_GuildMemberAddEvent (Id GuildId) GuildMember
    | DispatchBot_GuildMemberRemoveEvent (Id GuildId) (Id UserId)
    | DispatchBot_GuildMemberUpdateEvent GuildMemberUpdate
    | DispatchBot_ThreadCreatedOrUserAddedToThreadEvent Channel
    | DispatchBot_MessageReactionAdd ReactionAdd
    | DispatchBot_MessageReactionRemove ReactionRemove
    | DispatchBot_MessageReactionRemoveAll ReactionRemoveAll
    | DispatchBot_MessageReactionRemoveEmoji ReactionRemoveEmoji
    | DispatchBot_TypingStart TypingStart


type OpDispatchUserEvent
    = DispatchUser_ReadyEvent ReadyData
    | DispatchUser_ReadySupplementalEvent ReadySupplementalData
    | DispatchUser_ResumedEvent
    | DispatchUser_MessageCreateEvent ChannelType Message
    | DispatchUser_MessageUpdateEvent UserMessageUpdate
    | DispatchUser_MessageDeleteEvent (Id MessageId) (Id ChannelId) (OptionalData (Id GuildId))
    | DispatchUser_MessageDeleteBulkEvent (List (Id MessageId)) (Id ChannelId) (OptionalData (Id GuildId))
    | DispatchUser_GuildMemberAddEvent (Id GuildId) GuildMember
    | DispatchUser_GuildMemberRemoveEvent (Id GuildId) (Id UserId)
    | DispatchUser_GuildMemberUpdateEvent GuildMemberUpdate
    | DispatchUser_ThreadCreatedOrUserAddedToThreadEvent Channel
    | DispatchUser_MessageReactionAdd ReactionAdd
    | DispatchUser_MessageReactionAddMany (List ReactionAdd)
    | DispatchUser_MessageReactionRemove ReactionRemove
    | DispatchUser_MessageReactionRemoveAll ReactionRemoveAll
    | DispatchUser_MessageReactionRemoveEmoji ReactionRemoveEmoji
    | DispatchUser_GuildMembersChunk GuildMembersChunkData -- aka response(s) to OpRequestGuildMembers
    | DispatchUser_ChannelCreateEvent Channel
    | DispatchUser_ChannelRecipientRemoveEvent (Id ChannelId) (Id UserId)
    | DispatchUser_TypingStart TypingStart
    | DispatchUser_PresenceUpdate
    | DispatchUser_GuildIntegrationsUpdate (Id GuildId)
    | DispatchUser_IntegrationUpdate IntegrationUpdate
    | DispatchUser_SessionsReplace
    | DispatchUser_EmbeddedActivityUpdateV2 EmbeddedActivityUpdateV2
    | DispatchUser_MessageAck
    | DispatchUser_ConversationSummaryUpdate
    | DispatchUser_UserSettingsProtoUpdate
    | DispatchUser_ContentInventoryInboxStale ContentInventoryInboxStale
    | DispatchUser_VoiceStateUpdate VoiceStateUpdate
    | DispatchUser_VoiceStateUpdateBatch (List VoiceStateUpdate)
    | DispatchUser_VoiceChannelStartTimeUpdate
    | DispatchUser_VoiceChannelStatusUpdate
    | DispatchUser_GuildAuditLogEntryCreate
    | DispatchUser_ThreadMemberUpdate
    | DispatchUser_GenericPushNotificationSent
    | DispatchUser_ReactionNotificationSent
    | DispatchUser_ThreadMembersUpdate
    | DispatchUser_ThreadUpdate Channel
    | DispatchUser_ThreadDelete Channel
    | DispatchUser_CallCreate
    | DispatchUser_CallUpdate
    | DispatchUser_CallDelete
    | DispatchUser_StateUpdate
    | DispatchUser_PassiveUpdateV2
    | DispatchUser_QuestsUserStatusUpdate
    | DispatchUser_GuildCreate GatewayGuild
    | DispatchUser_GuildUpdate GuildUpdate
    | DispatchUser_GuildDelete GuildDelete
    | DispatchUser_GuildAppliedBoostsUpdate
    | DispatchUser_GuildPowerupEntitlementsCreate
    | DispatchUser_GuildPowerupEntitlementsDelete
    | DispatchUser_ChannelUpdate Channel
    | DispatchUser_ChannelDelete Channel
    | DispatchUser_GuildRoleUpdate GuildRoleUpdate
    | DispatchUser_GuildEmojisUpdate GuildEmojisUpdate
    | DispatchUser_ChannelPinsUpdate ChannelPinsUpdate
    | DispatchUser_UserUpdate User
    | DispatchUser_GuildScheduledEventUpdate
    | DispatchUser_GuildScheduledEventUserAdd GuildScheduledEventUserData
    | DispatchUser_GuildScheduledEventUserRemove GuildScheduledEventUserData
    | DispatchUser_RelationshipAdd
    | DispatchUser_RelationshipUpdate
    | DispatchUser_RelationshipRemove
    | DispatchUser_ThreadListSync
    | DispatchUser_GuildBanAdd GuildBanAdd
    | DispatchUser_GuildBanRemove
    | DispatchUser_GuildBulkBanUpdate


type alias GuildBanAdd =
    { guildId : Id GuildId
    , userId : Id UserId
    , deleteMessageSeconds : OptionalData Int
    }


decodeGuildBanAdd : JD.Decoder GuildBanAdd
decodeGuildBanAdd =
    JD.succeed GuildBanAdd
        |> JD.andMap (JD.field "guild_id" decodeId)
        |> JD.andMap (JD.at [ "user", "id" ] decodeId)
        |> JD.andMap (decodeOptionalData "delete_message_secs" JD.int)


type alias ContentInventoryInboxStale =
    { refreshAfter : Duration }


decodeContentInventoryInboxStale : JD.Decoder ContentInventoryInboxStale
decodeContentInventoryInboxStale =
    JD.succeed (\refreshAfter -> ContentInventoryInboxStale (Duration.milliseconds refreshAfter))
        |> JD.andMap (JD.field "refresh_after_ms" JD.float)


decodeEmbeddedActivityUpdateV2 : JD.Decoder EmbeddedActivityUpdateV2
decodeEmbeddedActivityUpdateV2 =
    JD.succeed EmbeddedActivityUpdateV2
        |> JD.andMap (JD.field "participants" (JD.list decodeParticipant))
        |> JD.andMap (JD.field "location" decodeEmbeddedActivityLocation)


decodeParticipant : JD.Decoder Participant
decodeParticipant =
    JD.succeed Participant
        |> JD.andMap (JD.field "user_id" decodeId)
        |> JD.andMap (decodeOptionalData "member" decodeGuildMember)


decodeEmbeddedActivityLocation : JD.Decoder EmbeddedActivityLocation
decodeEmbeddedActivityLocation =
    JD.succeed EmbeddedActivityLocation
        |> JD.andMap (decodeOptionalData "guild_id" decodeId)
        |> JD.andMap (JD.field "channel_id" decodeId)


type alias EmbeddedActivityUpdateV2 =
    { participants : List Participant
    , location : EmbeddedActivityLocation
    }


type alias Participant =
    { userId : Id UserId
    , member : OptionalData GuildMember
    }


type alias EmbeddedActivityLocation =
    { guildId : OptionalData (Id GuildId)
    , channelId : Id ChannelId
    }


type alias IntegrationUpdate =
    { type_ : String
    , guildId : Id GuildId
    }


decodeIntegrationUpdate =
    JD.succeed IntegrationUpdate
        |> JD.andMap (JD.field "type" JD.string)
        |> JD.andMap (JD.field "guild_id" decodeId)


requestGuildMembers : (connection -> String -> cmd) -> List (Id GuildId) -> Model connection -> Result () cmd
requestGuildMembers sendRequest guildIds model =
    case model.websocketHandle of
        Just connection ->
            OpRequestGuildMembers guildIds Missing
                |> encodeGatewayCommand
                |> JE.encode 0
                |> sendRequest connection
                |> Ok

        Nothing ->
            Err ()


type alias GuildMembersChunkData =
    { guildId : Id GuildId
    , members : List GuildMember
    , chunkIndex : Int
    , chunkCount : Int
    , nonce : OptionalData Nonce
    }


type alias ReactionAdd =
    { userId : Id UserId
    , channelId : Id ChannelId
    , messageId : Id MessageId
    , guildId : OptionalData (Id GuildId)
    , member : OptionalData GuildMember
    , emoji : EmojiData
    , messageAuthorId : OptionalData (Id UserId)
    , burst : Bool
    , burstColors : OptionalData (List String)
    }


decodeReactionAdd : JD.Decoder ReactionAdd
decodeReactionAdd =
    JD.succeed ReactionAdd
        |> JD.andMap (JD.field "user_id" decodeId)
        |> JD.andMap (JD.field "channel_id" decodeId)
        |> JD.andMap (JD.field "message_id" decodeId)
        |> JD.andMap (decodeOptionalData "guild_id" decodeId)
        |> JD.andMap (decodeOptionalData "member" decodeGuildMember)
        |> JD.andMap (JD.field "emoji" decodeEmoji)
        |> JD.andMap (decodeOptionalData "message_author_id" decodeId)
        |> JD.andMap (JD.field "burst" JD.bool)
        |> JD.andMap (decodeOptionalData "burst_colors" (JD.list JD.string))


{-| User accounts get MESSAGE\_REACTION\_ADD\_MANY instead of one MESSAGE\_REACTION\_ADD per
reaction when several people react to a message in quick succession. It only has the ids of
the people who reacted, so it's turned into the same reactions MESSAGE\_REACTION\_ADD would
have given with everything else left out.
-}
decodeReactionAddMany : JD.Decoder (List ReactionAdd)
decodeReactionAddMany =
    JD.map4
        (\reactions channelId messageId guildId ->
            List.concatMap
                (\( userIds, emoji ) ->
                    List.map
                        (\userId ->
                            { userId = userId
                            , channelId = channelId
                            , messageId = messageId
                            , guildId = guildId
                            , member = Missing
                            , emoji = emoji
                            , messageAuthorId = Missing
                            , burst = False
                            , burstColors = Missing
                            }
                        )
                        userIds
                )
                reactions
        )
        (JD.field
            "reactions"
            (JD.list
                (JD.map2 Tuple.pair
                    (JD.field "users" (JD.list decodeId))
                    (JD.field "emoji" decodeEmoji)
                )
            )
        )
        (JD.field "channel_id" decodeId)
        (JD.field "message_id" decodeId)
        (decodeOptionalData "guild_id" decodeId)


type alias ReactionRemove =
    { userId : Id UserId
    , channelId : Id ChannelId
    , messageId : Id MessageId
    , guildId : OptionalData (Id GuildId)
    , member : OptionalData GuildMember
    , emoji : EmojiData
    , burst : Bool
    }


decodeReactionRemove : JD.Decoder ReactionRemove
decodeReactionRemove =
    JD.succeed ReactionRemove
        |> JD.andMap (JD.field "user_id" decodeId)
        |> JD.andMap (JD.field "channel_id" decodeId)
        |> JD.andMap (JD.field "message_id" decodeId)
        |> JD.andMap (decodeOptionalData "guild_id" decodeId)
        |> JD.andMap (decodeOptionalData "member" decodeGuildMember)
        |> JD.andMap (JD.field "emoji" decodeEmoji)
        |> JD.andMap (JD.field "burst" JD.bool)


type alias ReactionRemoveAll =
    { channelId : Id ChannelId
    , messageId : Id MessageId
    , guildId : OptionalData (Id GuildId)
    }


decodeReactionRemoveAll : JD.Decoder ReactionRemoveAll
decodeReactionRemoveAll =
    JD.succeed ReactionRemoveAll
        |> JD.andMap (JD.field "channel_id" decodeId)
        |> JD.andMap (JD.field "message_id" decodeId)
        |> JD.andMap (decodeOptionalData "guild_id" decodeId)


type alias ReactionRemoveEmoji =
    { channelId : Id ChannelId
    , guildId : OptionalData (Id GuildId)
    , messageId : Id MessageId
    , emoji : EmojiData
    }


decodeReactionRemoveEmoji : JD.Decoder ReactionRemoveEmoji
decodeReactionRemoveEmoji =
    JD.succeed ReactionRemoveEmoji
        |> JD.andMap (JD.field "channel_id" decodeId)
        |> JD.andMap (decodeOptionalData "guild_id" decodeId)
        |> JD.andMap (JD.field "message_id" decodeId)
        |> JD.andMap (JD.field "emoji" decodeEmoji)


decodeGuildMembersChunk : JD.Decoder GuildMembersChunkData
decodeGuildMembersChunk =
    JD.succeed GuildMembersChunkData
        |> JD.andMap (JD.field "guild_id" decodeId)
        |> JD.andMap (JD.field "members" (JD.list decodeGuildMember))
        |> JD.andMap (JD.field "chunk_index" JD.int)
        |> JD.andMap (JD.field "chunk_count" JD.int)
        |> JD.andMap (decodeOptionalData "nonce" decodeNonce)


type GatewayCloseEventCode
    = UnknownError
    | UnknownOpcode
    | DecodeError
    | NotAuthenticated
    | AuthenticationFailed
    | AlreadyAuthenticated
    | InvalidSequenceNumber
    | RateLimited
    | SessionTimedOut
    | InvalidShard
    | ShardingRequired
    | InvalidApiVersion
    | InvalidIntents
    | DisallowedIntents


gatewayCloseEventCodeFromInt : Int -> Maybe GatewayCloseEventCode
gatewayCloseEventCodeFromInt closeEventCode =
    case closeEventCode of
        4000 ->
            Just UnknownError

        4001 ->
            Just UnknownOpcode

        4002 ->
            Just DecodeError

        4003 ->
            Just NotAuthenticated

        4004 ->
            Just AuthenticationFailed

        4005 ->
            Just AlreadyAuthenticated

        4007 ->
            Just InvalidSequenceNumber

        4008 ->
            Just RateLimited

        4009 ->
            Just SessionTimedOut

        4010 ->
            Just InvalidShard

        4011 ->
            Just ShardingRequired

        4012 ->
            Just InvalidApiVersion

        4013 ->
            Just InvalidIntents

        4014 ->
            Just DisallowedIntents

        _ ->
            Nothing


type alias GuildMemberUpdate =
    { guildId : Id GuildId
    , roles : List (Id RoleId)
    , user : User
    , nickname : OptionalData (Maybe String)
    , joinedAt : Time.Posix
    , premiumSince : OptionalData (Maybe Time.Posix)
    , deaf : OptionalData Bool
    , mute : OptionalData Bool
    , pending : OptionalData Bool
    }


decodeGuildMemberUpdate : JD.Decoder GuildMemberUpdate
decodeGuildMemberUpdate =
    JD.succeed GuildMemberUpdate
        |> JD.andMap (JD.field "guild_id" decodeId)
        |> JD.andMap (JD.field "roles" (JD.list decodeId))
        |> JD.andMap (JD.field "user" decodeUser)
        |> JD.andMap (decodeOptionalData "nick" (JD.nullable JD.string))
        |> JD.andMap (JD.field "joined_at" Iso8601.decoder)
        |> JD.andMap (decodeOptionalData "premium_since" (JD.nullable Iso8601.decoder))
        |> JD.andMap (decodeOptionalData "deaf" JD.bool)
        |> JD.andMap (decodeOptionalData "mute" JD.bool)
        |> JD.andMap (decodeOptionalData "pending" JD.bool)


type alias GuildRoleUpdate =
    { guildId : Id GuildId
    , role : Role
    }


decodeGuildRoleUpdate : JD.Decoder GuildRoleUpdate
decodeGuildRoleUpdate =
    JD.succeed GuildRoleUpdate
        |> JD.andMap (JD.field "guild_id" decodeId)
        |> JD.andMap (JD.field "role" decodeRole)


{-| <https://docs.discord.food/gateway/gateway-events#guild-emojis-update>

`emojis` is the guild's full emoji list after the change, not just the emojis
that were added or removed.

-}
type alias GuildEmojisUpdate =
    { guildId : Id GuildId
    , emojis : List EmojiData
    }


decodeGuildEmojisUpdate : JD.Decoder GuildEmojisUpdate
decodeGuildEmojisUpdate =
    JD.succeed GuildEmojisUpdate
        |> JD.andMap (JD.field "guild_id" decodeId)
        |> JD.andMap (JD.field "emojis" (JD.list decodeEmoji))


{-| <https://docs.discord.food/gateway/gateway-events#guild-update>

Sent when a guild's settings change. The payload describes the guild as it looks
after the change and has the same shape as the `properties` of a GUILD\_CREATE,
except that the roles are inlined rather than sent separately. Only the fields
we keep track of are decoded.

-}
type alias GuildUpdate =
    { id : Id GuildId
    , name : String
    , icon : Maybe (ImageHash IconHash)
    , roles : List Role
    }


decodeGuildUpdate : JD.Decoder GuildUpdate
decodeGuildUpdate =
    JD.succeed GuildUpdate
        |> JD.andMap (JD.field "id" decodeId)
        |> JD.andMap (JD.field "name" JD.string)
        |> JD.andMap (JD.field "icon" (JD.nullable decodeHash))
        |> JD.andMap (JD.field "roles" (JD.list decodeRole))


{-| <https://docs.discord.food/gateway/gateway-events#guild-delete>

Sent when the user leaves or is removed from a guild, or when the guild is deleted.
It's also sent when the guild becomes unavailable due to a Discord outage, in which
case `isUnavailable` is True and a GUILD\_CREATE follows once the outage is over.

-}
type alias GuildDelete =
    { id : Id GuildId
    , isUnavailable : Bool
    }


decodeGuildDelete : JD.Decoder GuildDelete
decodeGuildDelete =
    JD.succeed GuildDelete
        |> JD.andMap (JD.field "id" decodeId)
        |> JD.andMap (JD.oneOf [ JD.field "unavailable" JD.bool, JD.succeed False ])


type alias ChannelPinsUpdate =
    { guildId : OptionalData (Id GuildId)
    , channelId : Id ChannelId
    }


decodeChannelPinsUpdate : JD.Decoder ChannelPinsUpdate
decodeChannelPinsUpdate =
    JD.succeed ChannelPinsUpdate
        |> JD.andMap (decodeOptionalData "guild_id" decodeId)
        |> JD.andMap (JD.field "channel_id" decodeId)


{-| <https://docs.discord.food/topics/gateway#gateway-capabilities>
-}
type alias Capabilities =
    { lazyUserNotes : Bool
    , noAffineUserIds : Bool
    , versionedReadStates : Bool
    , versionedUserGuildSettings : Bool
    , dedupeUserObjects : Bool
    , prioritizedReadyPayload : Bool
    , multipleGuildExperimentPopulations : Bool
    , nonChannelReadStates : Bool
    , authTokenRefresh : Bool
    , userSettingsProto : Bool
    , clientStateV2 : Bool
    , passiveGuildUpdate : Bool
    , autoCallConnect : Bool
    , debounceMessageReactions : Bool
    , passiveGuildUpdateV2 : Bool
    , autoLobbyConnect : Bool
    }


defaultUserCapabilities : Capabilities
defaultUserCapabilities =
    { noCapabilities
        | lazyUserNotes = True
        , versionedReadStates = True
        , versionedUserGuildSettings = True
        , dedupeUserObjects = True
        , prioritizedReadyPayload = True
        , multipleGuildExperimentPopulations = True
        , nonChannelReadStates = True
        , authTokenRefresh = True
        , userSettingsProto = True
        , clientStateV2 = True
        , autoCallConnect = True
        , debounceMessageReactions = True
        , passiveGuildUpdateV2 = True
    }


noCapabilities : Capabilities
noCapabilities =
    { lazyUserNotes = False
    , noAffineUserIds = False
    , versionedReadStates = False
    , versionedUserGuildSettings = False
    , dedupeUserObjects = False
    , prioritizedReadyPayload = False
    , multipleGuildExperimentPopulations = False
    , nonChannelReadStates = False
    , authTokenRefresh = False
    , userSettingsProto = False
    , clientStateV2 = False
    , passiveGuildUpdate = False
    , autoCallConnect = False
    , debounceMessageReactions = False
    , passiveGuildUpdateV2 = False
    , autoLobbyConnect = False
    }


encodeCapabilities : Capabilities -> JE.Value
encodeCapabilities intents =
    let
        setBit position bool previousValue =
            if bool then
                Bitwise.shiftLeftBy position 1 |> Bitwise.or previousValue

            else
                previousValue
    in
    setBit 0 intents.lazyUserNotes 0
        |> setBit 1 intents.noAffineUserIds
        |> setBit 2 intents.versionedReadStates
        |> setBit 3 intents.versionedUserGuildSettings
        |> setBit 4 intents.dedupeUserObjects
        |> setBit 5 intents.prioritizedReadyPayload
        |> setBit 6 intents.multipleGuildExperimentPopulations
        |> setBit 7 intents.nonChannelReadStates
        |> setBit 8 intents.authTokenRefresh
        |> setBit 9 intents.userSettingsProto
        |> setBit 10 intents.clientStateV2
        |> setBit 11 intents.passiveGuildUpdate
        |> setBit 12 intents.autoCallConnect
        |> setBit 13 intents.debounceMessageReactions
        |> setBit 14 intents.passiveGuildUpdateV2
        |> setBit 16 intents.autoLobbyConnect
        |> JE.int


type alias Intents =
    { guild : Bool
    , guildMembers : Bool
    , guildModeration : Bool
    , guildExpressions : Bool
    , guildIntegrations : Bool
    , guildWebhooks : Bool
    , guildInvites : Bool
    , guildVoiceStates : Bool
    , guildPresences : Bool
    , guildMessages : Bool
    , guildMessageReactions : Bool
    , guildMessageTyping : Bool
    , directMessages : Bool
    , directMessageReactions : Bool
    , directMessageTyping : Bool
    , messageContent : Bool
    , guildScheduledEvents : Bool
    , autoModerationConfiguration : Bool
    , autoModerationExecution : Bool
    , userRelationships : Bool -- Not allowed for bots
    , userPresence : Bool -- Not allowed for bots
    , guildMessagePolls : Bool
    , directMessagePolls : Bool
    , directEmbeddedActivities : Bool
    , lobbies : Bool
    , lobbyDelete : Bool
    }


noIntents : Intents
noIntents =
    { guild = False
    , guildMembers = False
    , guildModeration = False
    , guildExpressions = False
    , guildIntegrations = False
    , guildWebhooks = False
    , guildInvites = False
    , guildVoiceStates = False
    , guildPresences = False
    , guildMessages = False
    , guildMessageReactions = False
    , guildMessageTyping = False
    , directMessages = False
    , directMessageReactions = False
    , directMessageTyping = False
    , messageContent = False
    , guildScheduledEvents = False
    , autoModerationConfiguration = False
    , autoModerationExecution = False
    , userRelationships = False
    , userPresence = False
    , guildMessagePolls = False
    , directMessagePolls = False
    , directEmbeddedActivities = False
    , lobbies = False
    , lobbyDelete = False
    }


encodeIntents : Intents -> JE.Value
encodeIntents intents =
    let
        setBit position bool previousValue =
            if bool then
                Bitwise.shiftLeftBy position 1 |> Bitwise.or previousValue

            else
                previousValue
    in
    setBit 0 intents.guild 0
        |> setBit 1 intents.guildMembers
        |> setBit 2 intents.guildModeration
        |> setBit 3 intents.guildExpressions
        |> setBit 4 intents.guildIntegrations
        |> setBit 5 intents.guildWebhooks
        |> setBit 6 intents.guildInvites
        |> setBit 7 intents.guildVoiceStates
        |> setBit 8 intents.guildPresences
        |> setBit 9 intents.guildMessages
        |> setBit 10 intents.guildMessageReactions
        |> setBit 11 intents.guildMessageTyping
        |> setBit 12 intents.directMessages
        |> setBit 13 intents.directMessageReactions
        |> setBit 14 intents.directMessageTyping
        |> setBit 15 intents.messageContent
        |> setBit 16 intents.guildScheduledEvents
        |> setBit 20 intents.autoModerationConfiguration
        |> setBit 21 intents.autoModerationExecution
        |> setBit 22 intents.userRelationships
        |> setBit 23 intents.userPresence
        |> setBit 24 intents.guildMessagePolls
        |> setBit 25 intents.directMessagePolls
        |> setBit 26 intents.directEmbeddedActivities
        |> setBit 27 intents.lobbies
        |> setBit 28 intents.lobbyDelete
        |> JE.int


encodeGatewayCommand : GatewayCommand -> JE.Value
encodeGatewayCommand gatewayCommand =
    case gatewayCommand of
        OpIdentify authToken intents ->
            JE.object
                [ ( "op", JE.int 2 )
                , ( "d"
                  , [ ( "token"
                      , (case authToken of
                            BotToken token ->
                                token

                            BearerToken token ->
                                token

                            UserToken record ->
                                record.token
                        )
                            |> JE.string
                      )
                    , ( "properties"
                      , case authToken of
                            UserToken userAuth ->
                                SafeJson.encoder userAuth.xSuperProperties

                            _ ->
                                JE.object
                                    [ ( "$os", JE.string "Linux" )
                                    , ( "$browser", JE.string "Firefox" )
                                    , ( "$device", JE.string "Computer" )
                                    ]
                      )
                    ]
                        ++ (case authToken of
                                UserToken _ ->
                                    [ ( "presence"
                                      , JE.object
                                            [ ( "status", JE.string "unknown" )
                                            , ( "since", JE.int 0 )
                                            , ( "activities", JE.list identity [] )
                                            , ( "afk", JE.bool False )
                                            ]
                                      )
                                    , ( "client_state", JE.object [ ( "guild_versions", JE.object [] ) ] )
                                    , ( "capabilities", JE.int 1734653 )
                                    ]

                                _ ->
                                    [ ( "intents", encodeIntents intents ) ]
                           )
                        |> JE.object
                  )
                ]

        OpResume authToken sessionId (SequenceCounter sequenceCounter) ->
            JE.object
                [ ( "op", JE.int 6 )
                , ( "d"
                  , JE.object
                        [ ( "token"
                          , (case authToken of
                                BotToken token ->
                                    token

                                BearerToken token ->
                                    token

                                UserToken record ->
                                    record.token
                            )
                                |> JE.string
                          )
                        , ( "session_id", encodeSessionId sessionId )
                        , ( "seq", JE.int sequenceCounter )
                        ]
                  )
                ]

        OpHeatbeat maybeSequenceCounter ->
            JE.object [ ( "op", JE.int 1 ), ( "d", encodeHeartbeatSequenceCounter maybeSequenceCounter ) ]

        OpRequestGuildMembers guildIds nonce2 ->
            encodeRequestGuildMembers guildIds nonce2

        OpUpdateVoiceState ->
            JE.object []

        OpUpdatePresence ->
            JE.object []


{-| Discord expects the last sequence number we received in the heartbeat, or null if we haven't
received any events yet.
-}
encodeHeartbeatSequenceCounter : Maybe SequenceCounter -> JE.Value
encodeHeartbeatSequenceCounter maybeSequenceCounter =
    case maybeSequenceCounter of
        Just (SequenceCounter sequenceCounter) ->
            JE.int sequenceCounter

        Nothing ->
            JE.null


encodeRequestGuildMembers : List (Id idType) -> OptionalData Nonce -> JE.Value
encodeRequestGuildMembers guildIds nonce2 =
    JE.object
        [ ( "op", JE.int 8 )
        , ( "d"
          , [ ( "guild_id", JE.list encodeId guildIds )
            , ( "query", JE.string "" )
            , ( "limit", JE.int 1000 )
            ]
                ++ encodeOptionalData "nonce" encodeNonce nonce2
                |> JE.object
          )
        ]


encodeUserGatewayCommand : GatewayUserCommand -> JE.Value
encodeUserGatewayCommand gatewayCommand =
    case gatewayCommand of
        GatewayUser_OpIdentify authToken intents ->
            JE.object
                [ ( "op", JE.int 2 )
                , ( "d"
                  , [ ( "token", authToken.token |> JE.string )
                    , ( "capabilities", JE.int 1734653 )
                    , ( "properties", SafeJson.encoder authToken.xSuperProperties )

                    --, ( "presence"
                    --  , JE.object
                    --        [ ( "status", JE.string "unknown" )
                    --        , ( "since", JE.int 0 )
                    --        , ( "activities", JE.list identity [] )
                    --        , ( "afk", JE.bool False )
                    --        ]
                    --  )
                    , ( "client_state", JE.object [ ( "guild_versions", JE.object [] ) ] )
                    ]
                        |> JE.object
                  )
                ]

        GatewayUser_OpResume authToken sessionId (SequenceCounter sequenceCounter) ->
            JE.object
                [ ( "op", JE.int 6 )
                , ( "d"
                  , JE.object
                        [ ( "token", authToken.token |> JE.string )
                        , ( "session_id", encodeSessionId sessionId )
                        , ( "seq", JE.int sequenceCounter )
                        ]
                  )
                ]

        GatewayUser_OpHeatbeat maybeSequenceCounter ->
            JE.object [ ( "op", JE.int 1 ), ( "d", encodeHeartbeatSequenceCounter maybeSequenceCounter ) ]

        GatewayUser_OpRequestGuildMembers guildIds nonce2 ->
            encodeRequestGuildMembers guildIds nonce2

        GatewayUser_OpGuildSubscriptionsBulk guildIds ->
            JE.object
                [ ( "op", JE.int 37 )
                , ( "d"
                  , JE.object
                        [ ( "subscriptions"
                          , JE.object
                                (List.map
                                    (\guildId ->
                                        ( idToString guildId
                                        , JE.object [ ( "typing", JE.bool True ), ( "threads", JE.bool True ) ]
                                        )
                                    )
                                    guildIds
                                )
                          )
                        ]
                  )
                ]

        GatewayUser_OpUpdateVoiceState ->
            JE.object []

        GatewayUser_OpUpdatePresence ->
            JE.object []



--- Gateway code


type OutMsg connection
    = CloseAndReopenHandle connection Duration String
    | OpenHandle Duration (Maybe String)
    | AuthenticationIsNoLongerValid
    | SendWebsocketData connection String
    | SendWebsocketDataWithDelay connection Duration String
    | UserCreatedMessage ChannelType Message
    | UserDeletedMessage (Id GuildId) (Id ChannelId) (Id MessageId)
    | UserEditedMessage MessageUpdate
    | FailedToParseWebsocketMessage JD.Error
    | ThreadCreatedOrUserAddedToThread Channel
    | UserAddedReaction ReactionAdd
    | UserRemovedReaction ReactionRemove
    | AllReactionsRemoved ReactionRemoveAll
    | ReactionsRemoveForEmoji ReactionRemoveEmoji
    | TypingStarted TypingStart
    | GuildMemberRemoved (Id GuildId) (Id UserId)


type UserOutMsg connection
    = UserOutMsg_CloseAndReopenHandle connection Duration String
    | UserOutMsg_OpenHandle Duration (Maybe String)
    | UserOutMsg_AuthenticationIsNoLongerValid
    | UserOutMsg_SendWebsocketData connection String
    | UserOutMsg_SendWebsocketDataWithDelay connection Duration String
    | UserOutMsg_UserCreatedMessage ChannelType Message
    | UserOutMsg_UserDeletedGuildMessage (Id GuildId) (Id ChannelId) (Id MessageId)
    | UserOutMsg_UserDeletedDmMessage (Id PrivateChannelId) (Id MessageId)
    | UserOutMsg_UserEditedMessage UserMessageUpdate
    | UserOutMsg_FailedToParseWebsocketMessage JD.Error
    | UserOutMsg_ThreadCreatedOrUserAddedToThread Channel
    | UserOutMsg_ThreadUpdated Channel
    | UserOutMsg_ThreadDeleted Channel
    | UserOutMsg_UserAddedReaction ReactionAdd
    | UserOutMsg_UserRemovedReaction ReactionRemove
    | UserOutMsg_AllReactionsRemoved ReactionRemoveAll
    | UserOutMsg_ReactionsRemoveForEmoji ReactionRemoveEmoji
    | UserOutMsg_ListGuildMembersResponse GuildMembersChunkData
    | UserOutMsg_ReadyData ReadyData
    | UserOutMsg_SupplementalReadyData ReadySupplementalData
    | UserOutMsg_ChannelCreated Channel
    | UserOutMsg_ChannelRecipientRemoved (Id PrivateChannelId) (Id UserId)
    | UserOutMsg_TypingStarted TypingStart
    | UserOutMsg_EmbeddedActivityUpdateV2 EmbeddedActivityUpdateV2
    | UserOutMsg_GuildMemberAddEvent (Id GuildId) GuildMember
    | UserOutMsg_GuildMemberRemoveEvent (Id GuildId) (Id UserId)
    | UserOutMsg_GuildMemberUpdateEvent GuildMemberUpdate
    | UserOutMsg_VoiceStateUpdate VoiceStateUpdate
    | UserOutMsg_JoinedOrCreatedGuild GatewayGuild
    | UserOutMsg_ChannelUpdated Channel
    | UserOutMsg_ChannelDeleted Channel
    | UserOutMsg_GuildUpdate GuildUpdate
    | UserOutMsg_LeftOrDeletedGuild (Id GuildId)
    | UserOutMsg_GuildRoleUpdate GuildRoleUpdate
    | UserOutMsg_GuildEmojisUpdate GuildEmojisUpdate
    | UserOutMsg_ChannelPinsUpdate ChannelPinsUpdate
    | UserOutMsg_UserUpdate User
    | UserOutMsg_GuildScheduledEventUserAdd GuildScheduledEventUserData
    | UserOutMsg_GuildScheduledEventUserRemove GuildScheduledEventUserData
    | UserOutMsg_GuildBanAdd GuildBanAdd


type alias Presence =
    { userId : Id UserId
    , guildId : OptionalData (Id GuildId)
    , status : String
    }


decodePresence : JD.Decoder Presence
decodePresence =
    JD.succeed Presence
        |> JD.andMap (JD.at [ "user", "id" ] decodeId)
        |> JD.andMap (decodeOptionalData "guild_id" decodeId)
        |> JD.andMap (JD.field "status" JD.string)


type alias Model connection =
    { websocketHandle : Maybe connection
    , gatewayState : Maybe { sessionId : SessionId, sequenceCounter : SequenceCounter, resumeGatewayUrl : String }
    , heartbeatInterval : Maybe Duration
    , reconnect : { failedAttempts : Int, seed : Int }
    , subscribedGuilds : Set String
    }


{-| The seed is only used to jitter reconnect delays (see `nextReconnectDelay`), so anything that
differs between connections will do.
-}
init : Int -> Model connection
init seed =
    { websocketHandle = Nothing
    , gatewayState = Nothing
    , heartbeatInterval = Nothing
    , reconnect = { failedAttempts = 0, seed = seed }
    , subscribedGuilds = Set.empty
    }


type Msg
    = GotWebsocketData String
    | WebsocketClosed { code : Int, reason : String }


websocketGatewayUrl : String
websocketGatewayUrl =
    "wss://gateway.discord.gg/?v=9&encoding=json"


resumeUrl : { a | resumeGatewayUrl : String } -> String
resumeUrl gatewayState =
    gatewayState.resumeGatewayUrl ++ "/?v=9&encoding=json"


setSequenceCounter : SequenceCounter -> Model connection -> Model connection
setSequenceCounter sequenceCounter model =
    case model.gatewayState of
        Just gatewayState ->
            { model | gatewayState = Just { gatewayState | sequenceCounter = sequenceCounter } }

        Nothing ->
            model


{-| Discord destroys the session when the connection is closed with 1000 or 1001, so there's
nothing left to resume in that case (this includes us calling `Websocket.close` ourselves, since
that closes with 1000). 4007 means we sent a bad sequence number and 4009 means the session timed
out, both of which also leave us without a session. Everything else is worth trying to resume.
-}
canResumeAfterClose : Int -> Bool
canResumeAfterClose closeCode =
    not (List.member closeCode [ 1000, 1001, 4007, 4009 ])


maxReconnectDelay : Duration
maxReconnectDelay =
    Duration.seconds 60


nextReconnectDelay : Model connection -> ( Duration, Model connection )
nextReconnectDelay model =
    let
        ( ( jitter, nextSeed ), _ ) =
            Random.step
                (Random.map2 Tuple.pair (Random.float 0.5 1) (Random.int Random.minInt Random.maxInt))
                (Random.initialSeed model.reconnect.seed)
    in
    ( Duration.seconds (2 ^ toFloat model.reconnect.failedAttempts - 1)
        |> Quantity.min maxReconnectDelay
        |> Quantity.multiplyBy jitter
    , { model | reconnect = { failedAttempts = model.reconnect.failedAttempts + 1, seed = nextSeed } }
    )


createdHandle : connection -> Model connection -> Model connection
createdHandle connection model =
    { model | websocketHandle = Just connection }


subscription :
    (connection -> (String -> Msg) -> ({ code : Int, reason : String } -> Msg) -> sub)
    -> Model connection
    -> Maybe sub
subscription listen model =
    case model.websocketHandle of
        Just handle ->
            listen handle GotWebsocketData WebsocketClosed |> Just

        Nothing ->
            Nothing


update : Authentication -> Intents -> Msg -> Model connection -> ( Model connection, List (OutMsg connection) )
update authToken intents msg model =
    case msg of
        GotWebsocketData data ->
            handleGateway authToken intents data model

        WebsocketClosed { code, reason } ->
            let
                _ =
                    Debug.log "WebsocketClosed" ( code, reason )

                ( delay, model2 ) =
                    nextReconnectDelay { model | websocketHandle = Nothing }
            in
            if code == 4004 || reason == "Authentication failed." then
                ( { model | websocketHandle = Nothing }, [ AuthenticationIsNoLongerValid ] )

            else
                case ( model.gatewayState, canResumeAfterClose code ) of
                    ( Just gatewayState, True ) ->
                        ( model2
                        , [ OpenHandle delay (Just (resumeUrl gatewayState)) ]
                        )

                    _ ->
                        -- The session is gone, so start over with an identify on the main gateway.
                        ( { model2 | gatewayState = Nothing }
                        , [ OpenHandle delay Nothing ]
                        )


userUpdate : UserAuth -> Intents -> Msg -> Model connection -> ( Model connection, List (UserOutMsg connection) )
userUpdate authToken intents msg model =
    case msg of
        GotWebsocketData data ->
            handleUserGateway authToken intents data model

        WebsocketClosed { code, reason } ->
            let
                _ =
                    Debug.log "WebsocketClosed" ( code, reason )

                ( delay, model2 ) =
                    nextReconnectDelay { model | websocketHandle = Nothing }
            in
            if code == 4004 || reason == "Authentication failed." then
                ( { model | websocketHandle = Nothing }, [ UserOutMsg_AuthenticationIsNoLongerValid ] )

            else
                case ( model.gatewayState, canResumeAfterClose code ) of
                    ( Just gatewayState, True ) ->
                        ( model2
                        , [ UserOutMsg_OpenHandle delay (Just (resumeUrl gatewayState)) ]
                        )

                    _ ->
                        -- The session is gone, so start over with an identify on the main gateway.
                        ( { model2 | gatewayState = Nothing }
                        , [ UserOutMsg_OpenHandle delay Nothing ]
                        )


handleGateway : Authentication -> Intents -> String -> Model connection -> ( Model connection, List (OutMsg connection) )
handleGateway authToken intents response model =
    case ( model.websocketHandle, JD.decodeString (decodeGatewayEvent decodeDispatchEvent) response ) of
        ( Just connection, Ok data ) ->
            let
                heartbeat : String
                heartbeat =
                    encodeGatewayCommand (OpHeatbeat (Maybe.map .sequenceCounter model.gatewayState))
                        |> JE.encode 0
            in
            case data of
                OpHello { heartbeatInterval } ->
                    let
                        command =
                            (case model.gatewayState of
                                Just gatewayState ->
                                    OpResume authToken gatewayState.sessionId gatewayState.sequenceCounter

                                Nothing ->
                                    OpIdentify authToken intents
                            )
                                |> encodeGatewayCommand
                                |> JE.encode 0
                    in
                    ( { model | heartbeatInterval = Just heartbeatInterval }
                    , [ SendWebsocketDataWithDelay connection heartbeatInterval heartbeat
                      , SendWebsocketData connection command
                      ]
                    )

                OpHeartbeat ->
                    ( model, [] )

                OpAck ->
                    ( model
                    , [ SendWebsocketDataWithDelay
                            connection
                            (Maybe.withDefault (Duration.seconds 60) model.heartbeatInterval)
                            heartbeat
                      ]
                    )

                OpDispatch sequenceCounter opDispatchEvent ->
                    let
                        updateCounter : Model connection -> Model connection
                        updateCounter =
                            setSequenceCounter sequenceCounter
                    in
                    case opDispatchEvent of
                        DispatchBot_ReadyEvent discordSessionId resumeGatewayUrl ->
                            ( { model
                                | gatewayState =
                                    Just
                                        { sessionId = discordSessionId
                                        , sequenceCounter = sequenceCounter
                                        , resumeGatewayUrl = resumeGatewayUrl
                                        }
                                , reconnect = { failedAttempts = 0, seed = model.reconnect.seed }
                              }
                            , []
                            )

                        DispatchBot_ResumedEvent ->
                            let
                                model2 =
                                    updateCounter model
                            in
                            ( { model2 | reconnect = { failedAttempts = 0, seed = model.reconnect.seed } }, [] )

                        DispatchBot_MessageCreateEvent channelType message ->
                            ( updateCounter model, [ UserCreatedMessage channelType message ] )

                        DispatchBot_MessageUpdateEvent messageUpdate ->
                            ( updateCounter model, [ UserEditedMessage messageUpdate ] )

                        DispatchBot_MessageDeleteEvent messageId channelId maybeGuildId ->
                            case maybeGuildId of
                                Included guildId ->
                                    ( updateCounter model
                                    , [ UserDeletedMessage guildId channelId messageId ]
                                    )

                                Missing ->
                                    ( updateCounter model
                                    , []
                                    )

                        DispatchBot_MessageDeleteBulkEvent messageIds channelId maybeGuildId ->
                            case maybeGuildId of
                                Included guildId ->
                                    ( updateCounter model
                                    , List.map
                                        (UserDeletedMessage guildId channelId)
                                        messageIds
                                    )

                                Missing ->
                                    ( updateCounter model, [] )

                        DispatchBot_GuildMemberAddEvent guildId guildMember ->
                            ( updateCounter model
                            , []
                            )

                        DispatchBot_GuildMemberRemoveEvent guildId userId ->
                            ( updateCounter model, [ GuildMemberRemoved guildId userId ] )

                        DispatchBot_GuildMemberUpdateEvent _ ->
                            ( updateCounter model, [] )

                        DispatchBot_ThreadCreatedOrUserAddedToThreadEvent channel ->
                            ( updateCounter model, [ ThreadCreatedOrUserAddedToThread channel ] )

                        DispatchBot_MessageReactionAdd reactionAdd ->
                            ( updateCounter model, [ UserAddedReaction reactionAdd ] )

                        DispatchBot_MessageReactionRemove reactionRemove ->
                            ( updateCounter model, [ UserRemovedReaction reactionRemove ] )

                        DispatchBot_MessageReactionRemoveAll reactionRemoveAll ->
                            ( updateCounter model, [ AllReactionsRemoved reactionRemoveAll ] )

                        DispatchBot_MessageReactionRemoveEmoji reactionRemoveEmoji ->
                            ( updateCounter model, [ ReactionsRemoveForEmoji reactionRemoveEmoji ] )

                        DispatchBot_TypingStart typingStart ->
                            ( updateCounter model, [ TypingStarted typingStart ] )

                OpReconnect ->
                    -- Discord closes the connection itself right after sending this, and we handle
                    -- the reconnect in WebsocketClosed. We deliberately don't close the connection
                    -- ourselves: Websocket.close closes with 1000, which makes Discord throw the
                    -- session away and leaves us with nothing to resume.
                    ( model, [] )

                OpInvalidSession canResume ->
                    if canResume then
                        -- Same as OpReconnect. Discord is about to close the connection and the
                        -- session survives, so leave the closing to Discord and resume afterwards.
                        ( model, [] )

                    else
                        -- The session is unrecoverable, so closing it ourselves costs us nothing.
                        let
                            ( delay, model2 ) =
                                nextReconnectDelay model
                        in
                        ( { model2 | websocketHandle = Nothing, gatewayState = Nothing }
                        , [ CloseAndReopenHandle connection delay websocketGatewayUrl ]
                        )

        ( _, Err error ) ->
            ( model, [ FailedToParseWebsocketMessage error ] )

        ( Nothing, Ok _ ) ->
            ( model, [] )


{-| User accounts only get told about messages in threads they've joined, unless they've
subscribed to the guild's threads. The official client subscribes when a guild is opened.

Discord doesn't say how big a gateway payload can be, so the guilds are split into small
batches to stay well clear of any limit.

-}
subscribeToGuilds : connection -> List (Id GuildId) -> List (UserOutMsg connection)
subscribeToGuilds connection guildIds =
    case guildIds of
        [] ->
            []

        _ ->
            UserOutMsg_SendWebsocketData
                connection
                (encodeUserGatewayCommand (GatewayUser_OpGuildSubscriptionsBulk (List.take 20 guildIds))
                    |> JE.encode 0
                )
                :: subscribeToGuilds connection (List.drop 20 guildIds)


handleUserGateway : UserAuth -> Intents -> String -> Model connection -> ( Model connection, List (UserOutMsg connection) )
handleUserGateway authToken intents response model =
    case ( model.websocketHandle, JD.decodeString (decodeGatewayEvent decodeDispatchUserEvent) response ) of
        ( Just connection, Ok data ) ->
            let
                heartbeat : String
                heartbeat =
                    encodeUserGatewayCommand (GatewayUser_OpHeatbeat (Maybe.map .sequenceCounter model.gatewayState))
                        |> JE.encode 0
            in
            case data of
                OpHello { heartbeatInterval } ->
                    let
                        command =
                            (case model.gatewayState of
                                Just gatewayState ->
                                    GatewayUser_OpResume authToken gatewayState.sessionId gatewayState.sequenceCounter

                                Nothing ->
                                    GatewayUser_OpIdentify authToken intents
                            )
                                |> encodeUserGatewayCommand
                                |> JE.encode 0
                    in
                    ( { model | heartbeatInterval = Just heartbeatInterval }
                    , [ UserOutMsg_SendWebsocketDataWithDelay connection heartbeatInterval heartbeat
                      , UserOutMsg_SendWebsocketData connection command
                      ]
                    )

                OpHeartbeat ->
                    ( model, [] )

                OpAck ->
                    ( model
                    , [ UserOutMsg_SendWebsocketDataWithDelay
                            connection
                            (Maybe.withDefault (Duration.seconds 60) model.heartbeatInterval)
                            heartbeat
                      ]
                    )

                OpDispatch sequenceCounter opDispatchEvent ->
                    (case opDispatchEvent of
                        DispatchUser_ReadyEvent readyEvent ->
                            let
                                guildIds : List (Id GuildId)
                                guildIds =
                                    List.map (\guild -> guild.properties.id) readyEvent.guilds
                            in
                            ( { model
                                | gatewayState =
                                    Just
                                        { sessionId = readyEvent.sessionId
                                        , sequenceCounter = sequenceCounter
                                        , resumeGatewayUrl = readyEvent.resumeGatewayUrl
                                        }
                                , reconnect = { failedAttempts = 0, seed = model.reconnect.seed }
                                , subscribedGuilds = List.map idToString guildIds |> Set.fromList
                              }
                            , UserOutMsg_ReadyData readyEvent :: subscribeToGuilds connection guildIds
                            )

                        DispatchUser_ReadySupplementalEvent readySupplementalEvent ->
                            ( model, [ UserOutMsg_SupplementalReadyData readySupplementalEvent ] )

                        DispatchUser_ResumedEvent ->
                            ( { model | reconnect = { failedAttempts = 0, seed = model.reconnect.seed } }, [] )

                        DispatchUser_MessageCreateEvent channelType message ->
                            ( model, [ UserOutMsg_UserCreatedMessage channelType message ] )

                        DispatchUser_MessageUpdateEvent messageUpdate ->
                            ( model, [ UserOutMsg_UserEditedMessage messageUpdate ] )

                        DispatchUser_MessageDeleteEvent messageId channelId maybeGuildId ->
                            case maybeGuildId of
                                Included guildId ->
                                    ( model, [ UserOutMsg_UserDeletedGuildMessage guildId channelId messageId ] )

                                Missing ->
                                    ( model
                                    , [ UserOutMsg_UserDeletedDmMessage
                                            (idToUInt64 channelId |> idFromUInt64)
                                            messageId
                                      ]
                                    )

                        DispatchUser_MessageDeleteBulkEvent messageIds channelId maybeGuildId ->
                            case maybeGuildId of
                                Included guildId ->
                                    ( model
                                    , List.map
                                        (UserOutMsg_UserDeletedGuildMessage guildId channelId)
                                        messageIds
                                    )

                                Missing ->
                                    ( model
                                    , List.map
                                        (UserOutMsg_UserDeletedDmMessage (idToUInt64 channelId |> idFromUInt64))
                                        messageIds
                                    )

                        DispatchUser_GuildMemberAddEvent guildId guildMember ->
                            ( model, [ UserOutMsg_GuildMemberAddEvent guildId guildMember ] )

                        DispatchUser_GuildMemberRemoveEvent guildId userId ->
                            ( model, [ UserOutMsg_GuildMemberRemoveEvent guildId userId ] )

                        DispatchUser_GuildMemberUpdateEvent guildMemberUpdate ->
                            ( model, [ UserOutMsg_GuildMemberUpdateEvent guildMemberUpdate ] )

                        DispatchUser_ThreadCreatedOrUserAddedToThreadEvent channel ->
                            ( model, [ UserOutMsg_ThreadCreatedOrUserAddedToThread channel ] )

                        DispatchUser_ThreadDelete channel ->
                            ( model, [ UserOutMsg_ThreadDeleted channel ] )

                        DispatchUser_MessageReactionAdd reactionAdd ->
                            ( model, [ UserOutMsg_UserAddedReaction reactionAdd ] )

                        DispatchUser_MessageReactionAddMany reactionAdds ->
                            ( model, List.map UserOutMsg_UserAddedReaction reactionAdds )

                        DispatchUser_MessageReactionRemove reactionRemove ->
                            ( model, [ UserOutMsg_UserRemovedReaction reactionRemove ] )

                        DispatchUser_MessageReactionRemoveAll reactionRemoveAll ->
                            ( model, [ UserOutMsg_AllReactionsRemoved reactionRemoveAll ] )

                        DispatchUser_MessageReactionRemoveEmoji reactionRemoveEmoji ->
                            ( model, [ UserOutMsg_ReactionsRemoveForEmoji reactionRemoveEmoji ] )

                        DispatchUser_GuildMembersChunk guildMembersChunkData ->
                            ( model, [ UserOutMsg_ListGuildMembersResponse guildMembersChunkData ] )

                        DispatchUser_ChannelCreateEvent channel ->
                            ( model, [ UserOutMsg_ChannelCreated channel ] )

                        DispatchUser_ChannelRecipientRemoveEvent channelId userId ->
                            ( model
                            , [ UserOutMsg_ChannelRecipientRemoved
                                    (idToUInt64 channelId |> idFromUInt64)
                                    userId
                              ]
                            )

                        DispatchUser_TypingStart typingStart ->
                            ( model, [ UserOutMsg_TypingStarted typingStart ] )

                        DispatchUser_PresenceUpdate ->
                            ( model, [] )

                        DispatchUser_GuildIntegrationsUpdate _ ->
                            ( model, [] )

                        DispatchUser_IntegrationUpdate integrationUpdate ->
                            ( model, [] )

                        DispatchUser_SessionsReplace ->
                            ( model, [] )

                        DispatchUser_EmbeddedActivityUpdateV2 embeddedActivityUpdateV2 ->
                            ( model, [ UserOutMsg_EmbeddedActivityUpdateV2 embeddedActivityUpdateV2 ] )

                        DispatchUser_MessageAck ->
                            ( model, [] )

                        DispatchUser_ConversationSummaryUpdate ->
                            ( model, [] )

                        DispatchUser_UserSettingsProtoUpdate ->
                            ( model, [] )

                        DispatchUser_ContentInventoryInboxStale _ ->
                            ( model, [] )

                        DispatchUser_VoiceStateUpdate voiceStateUpdate ->
                            ( model, [ UserOutMsg_VoiceStateUpdate voiceStateUpdate ] )

                        DispatchUser_VoiceStateUpdateBatch voiceStateUpdates ->
                            ( model, List.map UserOutMsg_VoiceStateUpdate voiceStateUpdates )

                        DispatchUser_VoiceChannelStartTimeUpdate ->
                            ( model, [] )

                        DispatchUser_VoiceChannelStatusUpdate ->
                            ( model, [] )

                        DispatchUser_GuildAuditLogEntryCreate ->
                            ( model, [] )

                        DispatchUser_ThreadMemberUpdate ->
                            ( model, [] )

                        DispatchUser_GenericPushNotificationSent ->
                            ( model, [] )

                        DispatchUser_ReactionNotificationSent ->
                            ( model, [] )

                        DispatchUser_ThreadMembersUpdate ->
                            ( model, [] )

                        DispatchUser_ThreadUpdate channel ->
                            ( model, [ UserOutMsg_ThreadUpdated channel ] )

                        DispatchUser_CallCreate ->
                            ( model, [] )

                        DispatchUser_CallUpdate ->
                            ( model, [] )

                        DispatchUser_CallDelete ->
                            ( model, [] )

                        DispatchUser_StateUpdate ->
                            ( model, [] )

                        DispatchUser_PassiveUpdateV2 ->
                            ( model, [] )

                        DispatchUser_QuestsUserStatusUpdate ->
                            ( model, [] )

                        DispatchUser_GuildCreate gatewayGuild ->
                            let
                                guildId : String
                                guildId =
                                    idToString gatewayGuild.properties.id
                            in
                            if Set.member guildId model.subscribedGuilds then
                                -- Subscribing to a guild can itself cause a GUILD_CREATE, and
                                -- subscribing again in response would never end
                                ( model, [ UserOutMsg_JoinedOrCreatedGuild gatewayGuild ] )

                            else
                                ( { model | subscribedGuilds = Set.insert guildId model.subscribedGuilds }
                                , UserOutMsg_JoinedOrCreatedGuild gatewayGuild
                                    :: subscribeToGuilds connection [ gatewayGuild.properties.id ]
                                )

                        DispatchUser_GuildUpdate guildUpdate ->
                            ( model, [ UserOutMsg_GuildUpdate guildUpdate ] )

                        DispatchUser_GuildDelete guildDelete ->
                            if guildDelete.isUnavailable then
                                -- The guild is only gone for the duration of a Discord outage and
                                -- we get a GUILD_CREATE again once it's over.
                                ( model, [] )

                            else
                                ( model, [ UserOutMsg_LeftOrDeletedGuild guildDelete.id ] )

                        DispatchUser_GuildAppliedBoostsUpdate ->
                            ( model, [] )

                        DispatchUser_GuildPowerupEntitlementsCreate ->
                            ( model, [] )

                        DispatchUser_GuildPowerupEntitlementsDelete ->
                            ( model, [] )

                        DispatchUser_ChannelUpdate channel ->
                            ( model, [ UserOutMsg_ChannelUpdated channel ] )

                        DispatchUser_ChannelDelete channel ->
                            ( model, [ UserOutMsg_ChannelDeleted channel ] )

                        DispatchUser_GuildRoleUpdate guildRoleUpdate ->
                            ( model, [ UserOutMsg_GuildRoleUpdate guildRoleUpdate ] )

                        DispatchUser_GuildEmojisUpdate guildEmojisUpdate ->
                            ( model, [ UserOutMsg_GuildEmojisUpdate guildEmojisUpdate ] )

                        DispatchUser_ChannelPinsUpdate channelPinsUpdate ->
                            ( model, [ UserOutMsg_ChannelPinsUpdate channelPinsUpdate ] )

                        DispatchUser_UserUpdate user ->
                            ( model, [ UserOutMsg_UserUpdate user ] )

                        DispatchUser_GuildScheduledEventUpdate ->
                            ( model, [] )

                        DispatchUser_GuildScheduledEventUserAdd eventUserData ->
                            ( model, [ UserOutMsg_GuildScheduledEventUserAdd eventUserData ] )

                        DispatchUser_GuildScheduledEventUserRemove eventUserData ->
                            ( model, [ UserOutMsg_GuildScheduledEventUserRemove eventUserData ] )

                        DispatchUser_RelationshipAdd ->
                            ( model, [] )

                        DispatchUser_RelationshipUpdate ->
                            ( model, [] )

                        DispatchUser_RelationshipRemove ->
                            ( model, [] )

                        DispatchUser_ThreadListSync ->
                            ( model, [] )

                        DispatchUser_GuildBanAdd guildBanAdd ->
                            ( model, [ UserOutMsg_GuildBanAdd guildBanAdd ] )

                        DispatchUser_GuildBanRemove ->
                            ( model, [] )

                        DispatchUser_GuildBulkBanUpdate ->
                            ( model, [] )
                    )
                        |> Tuple.mapFirst (setSequenceCounter sequenceCounter)

                OpReconnect ->
                    -- Discord closes the connection itself right after sending this, and we handle
                    -- the reconnect in WebsocketClosed. We deliberately don't close the connection
                    -- ourselves: Websocket.close closes with 1000, which makes Discord throw the
                    -- session away and leaves us with nothing to resume.
                    ( model, [] )

                OpInvalidSession canResume ->
                    if canResume then
                        -- Same as OpReconnect. Discord is about to close the connection and the
                        -- session survives, so leave the closing to Discord and resume afterwards.
                        ( model, [] )

                    else
                        -- The session is unrecoverable, so closing it ourselves costs us nothing.
                        let
                            ( delay, model2 ) =
                                nextReconnectDelay model
                        in
                        ( { model2 | websocketHandle = Nothing, gatewayState = Nothing }
                        , [ UserOutMsg_CloseAndReopenHandle connection delay websocketGatewayUrl ]
                        )

        ( _, Err error ) ->
            ( model, [ UserOutMsg_FailedToParseWebsocketMessage error ] )

        ( Nothing, Ok _ ) ->
            ( model, [] )



-- Internal API


type alias Relationship =
    { id : Id UserId
    , type_ : RelationshipType
    , nickname : Maybe String
    , isSpamRequest : OptionalData Bool
    , strangerRequest : OptionalData Bool
    , userIgnored : Bool
    , since : OptionalData Time.Posix
    , hasPlayedGame : OptionalData Bool
    }


decodeRelationship : JD.Decoder Relationship
decodeRelationship =
    JD.succeed Relationship
        |> JD.andMap (JD.field "id" decodeId)
        |> JD.andMap (JD.field "type" decodeRelationshipType)
        |> JD.andMap (JD.field "nickname" (JD.nullable JD.string))
        |> JD.andMap (decodeOptionalData "is_spam_request" JD.bool)
        |> JD.andMap (decodeOptionalData "stranger_request" JD.bool)
        |> JD.andMap (JD.field "user_ignored" JD.bool)
        |> JD.andMap (decodeOptionalData "since" Iso8601.decoder)
        |> JD.andMap (decodeOptionalData "has_played_game" JD.bool)


type RelationshipType
    = RelationshipType_None
    | RelationshipType_Friend
    | RelationshipType_Blocked
    | RelationshipType_IncomingRequest
    | RelationshipType_OutgoingRequest
    | RelationshipType_Implicit


decodeRelationshipType : JD.Decoder RelationshipType
decodeRelationshipType =
    JD.andThen
        (\int ->
            case int of
                0 ->
                    JD.succeed RelationshipType_None

                1 ->
                    JD.succeed RelationshipType_Friend

                2 ->
                    JD.succeed RelationshipType_Blocked

                3 ->
                    JD.succeed RelationshipType_IncomingRequest

                4 ->
                    JD.succeed RelationshipType_OutgoingRequest

                5 ->
                    JD.succeed RelationshipType_Implicit

                _ ->
                    JD.fail ("Invalid relationship type: " ++ String.fromInt int)
        )
        JD.int


type alias UploadAttachment =
    { fileSize : Int
    , filename : String

    --, id : Int
    --, isClip : Bool
    --, contentType : String
    }


encodeUploadAttachment : UploadAttachment -> JE.Value
encodeUploadAttachment a =
    JE.object
        [ ( "file_size", JE.int a.fileSize )
        , ( "filename", JE.string a.filename )
        ]


type alias UploadAttachmentResponse =
    { uploadUrl : String
    , uploadFilename : String
    }


decodeUploadAttachmentResponse : JD.Decoder (List UploadAttachmentResponse)
decodeUploadAttachmentResponse =
    JD.map2
        UploadAttachmentResponse
        (JD.field "upload_url" JD.string)
        (JD.field "upload_filename" JD.string)
        |> JD.list
        |> JD.field "attachments"


{-| <https://docs.discord.food/reference#uploading-to-google-cloud>
-}
uploadAttachments : UserAuth -> Id ChannelId -> List UploadAttachment -> Task HttpError (List UploadAttachmentResponse)
uploadAttachments auth channelId attachments =
    uploadAttachmentsPayload auth channelId attachments |> toTask


uploadAttachmentsPayload : UserAuth -> Id ChannelId -> List UploadAttachment -> HttpRequest (List UploadAttachmentResponse)
uploadAttachmentsPayload auth channelId attachments =
    httpPost
        Nothing
        (userToken auth)
        decodeUploadAttachmentResponse
        [ "channels", idToString channelId, "attachments" ]
        []
        (JE.object [ ( "files", JE.list encodeUploadAttachment attachments ) ])


{-| <https://docs.discord.food/resources/relationships#get-relationships>
-}
getRelationships : UserAuth -> Task HttpError (List Relationship)
getRelationships auth =
    getRelationshipsPayload auth |> toTask


{-| <https://docs.discord.food/resources/relationships#get-relationships>
-}
getRelationshipsPayload : UserAuth -> HttpRequest (List Relationship)
getRelationshipsPayload auth =
    httpGet
        (userToken auth)
        (JD.list decodeRelationship)
        [ "users", "@me", "relationships" ]
        []


{-| <https://docs.discord.food/resources/channel#create-private-channel>

I recommend not using this endpoint. Discord immediately locked my account for suspicious behavior.
Trying to start a new DM channel is probably too similar to spam bot behavior.

-}
createPrivateChannel : UserAuth -> List (Id UserId) -> Task HttpError Channel
createPrivateChannel auth recipients =
    createPrivateChannelPayload auth recipients |> toTask


{-| <https://docs.discord.food/resources/channel#create-private-channel>

I recommend not using this endpoint. Discord immediately locked my account for suspicious behavior.
Trying to start a new DM channel is probably too similar to spam bot behavior.

-}
createPrivateChannelPayload : UserAuth -> List (Id UserId) -> HttpRequest Channel
createPrivateChannelPayload auth recipients =
    httpPost
        (Just "eyJsb2NhdGlvbiI6Ik5ldyBHcm91cCBETSJ9")
        (userToken auth)
        decodeChannel
        [ "users", "@me", "channels" ]
        []
        (JE.object [ ( "recipients", JE.list encodeId recipients ) ])



--
--login : String -> String -> Task HttpErrorInternal LoginResponse
--login loginEmail loginPassword =
--    Http.task
--        { method = "POST"
--        , headers =
--            [ header "User-Agent" exampleUserAgent
--            , JE.encode 0 (encodeClientProperties exampleClientProperties)
--                |> Base64.fromString
--                |> Maybe.withDefault ""
--                |> header "X-Super-Properties"
--            ]
--        , url =
--            Url.Builder.crossOrigin
--                discordApiUrlInternal
--                [ "auth", "login" ]
--                []
--        , resolver =
--            Http.stringResolver
--                (\response ->
--                    case response of
--                        Http.BadUrl_ badUrl ->
--                            "Bad url " ++ badUrl |> UnexpectedError_Internal |> Err
--
--                        Http.Timeout_ ->
--                            Err Timeout_Internal
--
--                        Http.NetworkError_ ->
--                            Err NetworkError_Internal
--
--                        Http.BadStatus_ metadata body ->
--                            let
--                                decodeErrorCode_ : (ErrorCode -> HttpErrorInternal) -> HttpErrorInternal
--                                decodeErrorCode_ wrapper =
--                                    case JD.decodeString decodeErrorCode body of
--                                        Ok errorCode ->
--                                            wrapper errorCode
--
--                                        Err error ->
--                                            "Error decoding error code json: "
--                                                ++ JD.errorToString error
--                                                |> UnexpectedError_Internal
--                            in
--                            (case metadata.statusCode of
--                                304 ->
--                                    decodeErrorCode_ NotModified304_Internal
--
--                                400 ->
--                                    case JD.decodeString captchaChallengeDecoder body of
--                                        Ok ok ->
--                                            CaptchaChallenge_Internal ok
--
--                                        Err _ ->
--                                            "Unexpected status code "
--                                                ++ String.fromInt metadata.statusCode
--                                                ++ ". Body: "
--                                                ++ body
--                                                |> UnexpectedError_Internal
--
--                                401 ->
--                                    decodeErrorCode_ Unauthorized401_Internal
--
--                                403 ->
--                                    decodeErrorCode_ Forbidden403_Internal
--
--                                404 ->
--                                    decodeErrorCode_ NotFound404_Internal
--
--                                --405 ->
--                                --    MethodNotAllowed405 errorData
--                                429 ->
--                                    case JD.decodeString decodeRateLimit body of
--                                        Ok rateLimit ->
--                                            TooManyRequests429_Internal rateLimit
--
--                                        Err error ->
--                                            ("Error decoding rate limit json: " ++ JD.errorToString error)
--                                                |> UnexpectedError_Internal
--
--                                502 ->
--                                    decodeErrorCode_ GatewayUnavailable502_Internal
--
--                                statusCode ->
--                                    if statusCode >= 500 && statusCode < 600 then
--                                        decodeErrorCode_
--                                            (\errorCode -> ServerError5xx_Internal { statusCode = metadata.statusCode, errorCode = errorCode })
--
--                                    else
--                                        "Unexpected status code " ++ String.fromInt statusCode ++ ". Body: " ++ body |> UnexpectedError_Internal
--                            )
--                                |> Err
--
--                        Http.GoodStatus_ _ body ->
--                            case JD.decodeString loginResponseDecoder body of
--                                Ok data ->
--                                    Ok data
--
--                                Err error ->
--                                    "Error decoding good status json: " ++ JD.errorToString error |> UnexpectedError_Internal |> Err
--                )
--        , body =
--            JE.object
--                [ ( "login", JE.string loginEmail )
--                , ( "password", JE.string loginPassword )
--                ]
--                |> Http.jsonBody
--        , timeout = Nothing
--        }


type alias CaptchaChallengeData =
    { captcha_key : Array String
    , captcha_service : String
    , captcha_sitekey : String
    , captcha_session_id : OptionalData String
    , captcha_rqdata : OptionalData String
    , captcha_rqtoken : OptionalData String
    , should_serve_invisible : OptionalData Bool
    }


decodeCaptchaChallenge : JD.Decoder CaptchaChallengeData
decodeCaptchaChallenge =
    JD.succeed CaptchaChallengeData
        |> JD.andMap (JD.field "captcha_key" (JD.array JD.string))
        |> JD.andMap (JD.field "captcha_service" JD.string)
        |> JD.andMap (JD.field "captcha_sitekey" JD.string)
        |> JD.andMap (decodeOptionalData "captcha_session_id" JD.string)
        |> JD.andMap (decodeOptionalData "captcha_rqdata" JD.string)
        |> JD.andMap (decodeOptionalData "captcha_rqtoken" JD.string)
        |> JD.andMap (decodeOptionalData "should_serve_invisible" JD.bool)


type alias LoginResponse =
    { userId : Id UserId
    , token : OptionalData String
    , userSettings : OptionalData LoginSettings
    , requiredActions : OptionalData (Array String)
    , ticket : OptionalData String
    , mfa : OptionalData Bool
    , totp : OptionalData Bool
    , sms : OptionalData Bool
    , backup : OptionalData Bool
    , webauthn : OptionalData Bool
    }


decodeLoginResponse : JD.Decoder LoginResponse
decodeLoginResponse =
    JD.succeed LoginResponse
        |> JD.andMap (JD.field "user_id" decodeId)
        |> JD.andMap (decodeOptionalData "token" JD.string)
        |> JD.andMap (decodeOptionalData "user_settings" decodeUserSettings)
        |> JD.andMap (decodeOptionalData "required_actions" (JD.array JD.string))
        |> JD.andMap (decodeOptionalData "ticket" JD.string)
        |> JD.andMap (decodeOptionalData "mfa" JD.bool)
        |> JD.andMap (decodeOptionalData "totp" JD.bool)
        |> JD.andMap (decodeOptionalData "sms" JD.bool)
        |> JD.andMap (decodeOptionalData "backup" JD.bool)
        |> JD.andMap (decodeOptionalData "webauthn" JD.bool)


type alias LoginSettings =
    { locale : String, theme : String }


decodeUserSettings : JD.Decoder LoginSettings
decodeUserSettings =
    JD.succeed LoginSettings
        |> JD.andMap (JD.field "locale" JD.string)
        |> JD.andMap (JD.field "theme" JD.string)


exampleUserAgent : String
exampleUserAgent =
    "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) discord/0.0.670 Chrome/134.0.6998.179 Electron/35.1.5 Safari/537.36"


exampleClientProperties : ClientProperties
exampleClientProperties =
    { os = "Linux"
    , osVersion = Just "5.15.153.1-microsoft-standard-WSL2"
    , osSdkVersion = Nothing
    , osArch = Just "x64"
    , appArch = Just "x64"
    , browser = "Discord Client"
    , browserUserAgent = exampleUserAgent
    , browserVersion = "35.1.5"
    , clientBuildNumber = 397417
    , nativeBuildNumber = Nothing
    , clientVersion = Just "0.0.670"
    , clientEventSource = Nothing
    , clientAppState = Nothing
    , clientLaunchId = Just "50c86b65-6069-425e-bfdb-d03bd3122ec6"
    , clientHeartbeatSessionId = Just "8fa130ef-1285-4868-b43c-283f9994b360"
    , releaseChannel = "canary"
    , systemLocale = "en-US"
    , device = Nothing
    , deviceVendorId = Nothing
    , designId = Nothing
    , windowManager = Just "Hyprland,unknown"
    , distro = Just "Ubuntu 24.04.4 LTS"
    , referrer = Nothing
    , referrerCurrent = Nothing
    , referringDomain = Nothing
    , referringDomainCurrent = Nothing
    , searchEngine = Nothing
    , searchEngineCurrent = Nothing
    , mpKeyword = Nothing
    , mpKeywordCurrent = Nothing
    , utmCampaign = Nothing
    , utmCampaignCurrent = Nothing
    , utmContent = Nothing
    , utmContentCurrent = Nothing
    , utmMedium = Nothing
    , utmMediumCurrent = Nothing
    , utmSource = Nothing
    , utmSourceCurrent = Nothing
    , utmTerm = Nothing
    , utmTermCurrent = Nothing
    , hasClientMods = Just False
    , isFastConnect = Nothing
    , version = Nothing
    }


type alias ClientProperties =
    { os : String
    , osVersion : Maybe String
    , osSdkVersion : Maybe String
    , osArch : Maybe String
    , appArch : Maybe String
    , browser : String
    , browserUserAgent : String
    , browserVersion : String
    , clientBuildNumber : Int
    , nativeBuildNumber : Maybe Int
    , clientVersion : Maybe String
    , clientEventSource : Maybe String
    , clientAppState : Maybe String
    , clientLaunchId : Maybe String
    , clientHeartbeatSessionId : Maybe String
    , releaseChannel : String
    , systemLocale : String
    , device : Maybe String
    , deviceVendorId : Maybe String
    , designId : Maybe Int
    , windowManager : Maybe String
    , distro : Maybe String
    , referrer : Maybe String
    , referrerCurrent : Maybe String
    , referringDomain : Maybe String
    , referringDomainCurrent : Maybe String
    , searchEngine : Maybe String
    , searchEngineCurrent : Maybe String
    , mpKeyword : Maybe String
    , mpKeywordCurrent : Maybe String
    , utmCampaign : Maybe String
    , utmCampaignCurrent : Maybe String
    , utmContent : Maybe String
    , utmContentCurrent : Maybe String
    , utmMedium : Maybe String
    , utmMediumCurrent : Maybe String
    , utmSource : Maybe String
    , utmSourceCurrent : Maybe String
    , utmTerm : Maybe String
    , utmTermCurrent : Maybe String
    , hasClientMods : Maybe Bool
    , isFastConnect : Maybe Bool
    , version : Maybe String
    }


encodeClientProperties : ClientProperties -> JE.Value
encodeClientProperties props =
    let
        optionalFields =
            [ optionalField "os_version" JE.string props.osVersion
            , optionalField "os_sdk_version" JE.string props.osSdkVersion
            , optionalField "os_arch" JE.string props.osArch
            , optionalField "app_arch" JE.string props.appArch
            , optionalField "native_build_number" JE.int props.nativeBuildNumber
            , optionalField "client_version" JE.string props.clientVersion
            , optionalField "client_event_source" JE.string props.clientEventSource
            , optionalField "client_app_state" JE.string props.clientAppState
            , optionalField "client_launch_id" JE.string props.clientLaunchId
            , optionalField "client_heartbeat_session_id" JE.string props.clientHeartbeatSessionId
            , optionalField "device" JE.string props.device
            , optionalField "device_vendor_id" JE.string props.deviceVendorId
            , optionalField "design_id" JE.int props.designId
            , optionalField "window_manager" JE.string props.windowManager
            , optionalField "distro" JE.string props.distro
            , optionalField "referrer" JE.string props.referrer
            , optionalField "referrer_current" JE.string props.referrerCurrent
            , optionalField "referring_domain" JE.string props.referringDomain
            , optionalField "referring_domain_current" JE.string props.referringDomainCurrent
            , optionalField "search_engine" JE.string props.searchEngine
            , optionalField "search_engine_current" JE.string props.searchEngineCurrent
            , optionalField "mp_keyword" JE.string props.mpKeyword
            , optionalField "mp_keyword_current" JE.string props.mpKeywordCurrent
            , optionalField "utm_campaign" JE.string props.utmCampaign
            , optionalField "utm_campaign_current" JE.string props.utmCampaignCurrent
            , optionalField "utm_content" JE.string props.utmContent
            , optionalField "utm_content_current" JE.string props.utmContentCurrent
            , optionalField "utm_medium" JE.string props.utmMedium
            , optionalField "utm_medium_current" JE.string props.utmMediumCurrent
            , optionalField "utm_source" JE.string props.utmSource
            , optionalField "utm_source_current" JE.string props.utmSourceCurrent
            , optionalField "utm_term" JE.string props.utmTerm
            , optionalField "utm_term_current" JE.string props.utmTermCurrent
            , optionalField "has_client_mods" JE.bool props.hasClientMods
            , optionalField "is_fast_connect" JE.bool props.isFastConnect
            , optionalField "version" JE.string props.version
            ]
                |> List.filterMap identity

        requiredFields =
            [ ( "os", JE.string props.os )
            , ( "browser", JE.string props.browser )
            , ( "browser_user_agent", JE.string props.browserUserAgent )
            , ( "browser_version", JE.string props.browserVersion )
            , ( "client_build_number", JE.int props.clientBuildNumber )
            , ( "release_channel", JE.string props.releaseChannel )
            , ( "system_locale", JE.string props.systemLocale )
            ]
    in
    JE.object (requiredFields ++ optionalFields)


optionalField : String -> (a -> JE.Value) -> Maybe a -> Maybe ( String, JE.Value )
optionalField name encoder maybeValue =
    Maybe.map (\value -> ( name, encoder value )) maybeValue
