module User exposing
    ( BackendUser
    , BackendUserStatus(..)
    , DeletedMessageVisibility(..)
    , EmailNotifications(..)
    , EmbedVisibility(..)
    , FrontendCurrentUser
    , FrontendUser
    , LastDmViewed(..)
    , LocalUser
    , NotificationLevel(..)
    , accountDeletionDelayInWeeks
    , addDirectMention
    , addDiscordDirectMention
    , addNewCustomEmojis
    , addNewStickers
    , addRecentlyUsedEmoji
    , addRecentlyUsedEmojis
    , addSlackDirectMention
    , allUsers
    , backendToFrontendCurrent
    , backendToFrontendForUser
    , commonlyUsedEmojis
    , discordFullDataUserToFrontendCurrentUser
    , discordProfileImage
    , discordUserColor
    , discordUserDataToFrontendUser
    , getDiscordUser
    , getUser
    , init
    , linkDiscordDataCodec
    , missingName
    , multipleDiscordProfileImages
    , multipleProfileImages
    , multipleSlackProfileImages
    , privateKeyForAccount
    , profileImage
    , profileImageHtml
    , profileImageNoRounding
    , profileImageRounding
    , profileImageSize
    , redactPrivateKeys
    , setColor
    , setDeletedMessageVisibility
    , setDiscordGuildNotificationLevel
    , setDomainWhitelist
    , setEmailNotifications
    , setEmbedVisibility
    , setEmojiSkinTone
    , setGuildNotificationLevel
    , setIcon
    , setLastChannelViewed
    , setLastDiscordChannelViewed
    , setLastDiscordDmViewed
    , setLastDmViewed
    , setLastSlackChannelViewed
    , setLastViewedMessage
    , setName
    , setSlackWorkspaceNotificationLevel
    , slackUserColor
    , smallDiscordProfileImage
    , smallProfileImage
    , smallProfileImageRounding
    , toColoredString
    , toString
    , toStringAlt
    , userColor
    )

import Array
import Base64
import Codec exposing (Codec)
import CustomEmoji exposing (CustomEmojiData)
import Discord exposing (OptionalData(..))
import DiscordUserData exposing (DiscordUserData, DiscordUserLoadingData)
import Effect.Time as Time
import EmailAddress exposing (EmailAddress)
import Emoji exposing (EmojiConfig, EmojiOrCustomEmoji(..), SkinTone)
import Encryption exposing (BytesHash)
import FileStatus exposing (FileHash)
import GuildIcon
import Html exposing (Html)
import Html.Attributes
import Id exposing (AnyGuildId, AnyGuildOrDmId(..), ChannelId, ChannelMessageId, CustomEmojiId, DiscordGuildOrDmId(..), GuildId, GuildOrDmId(..), Id, SlackGuildOrDmId(..), StickerId, ThreadMessageId, ThreadRoute(..), ThreadRouteWithMaybeMessage(..), ThreadRouteWithMessage(..), UserId, Viewing_ChannelId, Viewing_DiscordChannelId, Viewing_DmId, Viewing_SlackChannelId)
import Json.Decode
import LinkedAndOtherDiscordUsers exposing (DiscordFrontendCurrentUser, LinkedAndOtherDiscordUsers)
import Message exposing (MessageContent)
import MuteSettings
import MyUi
import NonemptyDict exposing (NonemptyDict)
import OneOrGreater exposing (OneOrGreater)
import Pagination exposing (PageId)
import PeerToPeer
import PersonName exposing (PersonName)
import RichText exposing (Domain)
import SafeJson exposing (SafeJson)
import SeqDict exposing (SeqDict)
import SeqSet exposing (SeqSet)
import Slack
import Sticker exposing (StickerData)
import String.Nonempty exposing (NonemptyString)
import Ui exposing (Element)
import Ui.Font
import UserAgent exposing (UserAgent)
import UserColor exposing (UserColor)
import UserSession exposing (DiscordFrontendUser, SlackFrontendUser, UserSession)
import X25519


missingName : String
missingName =
    "<missing>"


{-| Contains sensitive data that should only be accessible by admins, the backend, and the user themselves.
-}
type alias BackendUser =
    { name : PersonName
    , color : UserColor
    , isAdmin : Bool
    , email : BackendUserStatus
    , recentLoginEmails : List Time.Posix
    , lastLogPageViewed : Id PageId
    , createdAt : Time.Posix
    , emailNotifications : EmailNotifications
    , embedVisibility : EmbedVisibility
    , deletedMessageVisibility : DeletedMessageVisibility
    , lastEmailNotification : Time.Posix
    , lastViewedMessage : SeqDict AnyGuildOrDmId (Id ChannelMessageId)
    , lastViewedThreadMessage : SeqDict ( AnyGuildOrDmId, Id ChannelMessageId ) (Id ThreadMessageId)
    , lastDmViewed : LastDmViewed
    , lastChannelViewed : SeqDict (Id GuildId) ( Id ChannelId, ThreadRoute )
    , lastDiscordChannelViewed : SeqDict (Discord.Id Discord.GuildId) ( Discord.Id Discord.ChannelId, ThreadRoute )
    , lastSlackChannelViewed : SeqDict (Slack.Id Slack.TeamId) ( Slack.Id Slack.ChannelId, ThreadRoute )
    , icon : Maybe FileHash
    , notifyOnAllMessages : SeqSet (Id GuildId)
    , discordNotifyOnAllMessages : SeqSet (Discord.Id Discord.GuildId)
    , slackNotifyOnAllMessages : SeqSet (Slack.Id Slack.TeamId)
    , directMentions : SeqDict (Id GuildId) (NonemptyDict ( Id ChannelId, ThreadRoute ) OneOrGreater)
    , discordDirectMentions : SeqDict (Discord.Id Discord.GuildId) (NonemptyDict ( Discord.Id Discord.ChannelId, ThreadRoute ) OneOrGreater)
    , slackDirectMentions : SeqDict (Slack.Id Slack.TeamId) (NonemptyDict ( Slack.Id Slack.ChannelId, ThreadRoute ) OneOrGreater)
    , lastPushNotification : Maybe Time.Posix
    , linkDiscordAcknowledgementIsChecked : Bool
    , linkSlackAcknowledgementIsChecked : Bool
    , domainWhitelist : SeqSet Domain
    , emojiConfig : EmojiConfig
    , availableStickers : SeqSet (Id StickerId)
    , availableCustomEmojis : SeqSet (Id CustomEmojiId)
    , muteSettings : MuteSettings.Model
    , -- The public half of the key this account encrypts to. The private half is only
      -- ever shown to the user once, when they generate it, and is never sent here.
      publicKey : Maybe X25519.PublicKey
    , -- Whether the warning about losing your private key has been accepted. Kept on the
      -- account rather than per conversation so that it is only answered once.
      e2eeRisksAccepted : Bool
    , deleteAccountAt : Maybe Time.Posix
    , -- The order of the guild column. Guilds that aren't listed go after the ones that are.
      guildOrder : List AnyGuildId
    }


type BackendUserStatus
    = DeletedUser
    | UserHasEmail EmailAddress


setLastViewedMessage :
    AnyGuildOrDmId
    -> ThreadRouteWithMessage
    ->
        { b
            | lastViewedThreadMessage : SeqDict ( AnyGuildOrDmId, Id ChannelMessageId ) (Id ThreadMessageId)
            , lastViewedMessage : SeqDict AnyGuildOrDmId (Id ChannelMessageId)
        }
    ->
        { b
            | lastViewedThreadMessage : SeqDict ( AnyGuildOrDmId, Id ChannelMessageId ) (Id ThreadMessageId)
            , lastViewedMessage : SeqDict AnyGuildOrDmId (Id ChannelMessageId)
        }
setLastViewedMessage guildOrDmId threadRoute user =
    case threadRoute of
        ViewThreadWithMessage threadMessageId messageId ->
            { user
                | lastViewedThreadMessage =
                    SeqDict.insert ( guildOrDmId, threadMessageId ) messageId user.lastViewedThreadMessage
            }

        NoThreadWithMessage messageId ->
            { user | lastViewedMessage = SeqDict.insert guildOrDmId messageId user.lastViewedMessage }


{-| The emojis to offer as one-click reactions, most used first. `availableCustomEmojis`
is the set of custom emojis that can be used where the reaction is going, so that a
custom emoji picked up somewhere else isn't offered in a Discord conversation, where
reacting with it is rejected.
-}
commonlyUsedEmojis : SeqSet (Id CustomEmojiId) -> FrontendCurrentUser -> List ( EmojiOrCustomEmoji, Int )
commonlyUsedEmojis availableCustomEmojis user =
    Array.foldl
        (\emoji dict ->
            if canUseEmoji availableCustomEmojis emoji then
                SeqDict.update emoji (\maybe -> Maybe.withDefault 0 maybe |> (+) 1 |> Just) dict

            else
                dict
        )
        (SeqDict.fromList
            [ ( EmojiOrCustomEmoji_Emoji Emoji.heart, 0 )
            , ( EmojiOrCustomEmoji_Emoji Emoji.thumbsUp, 0 )
            , ( EmojiOrCustomEmoji_Emoji Emoji.smiley, 0 )
            ]
        )
        user.emojiConfig.lastUsedEmojis
        |> SeqDict.toList
        |> List.sortBy (\( _, count ) -> -count)


canUseEmoji : SeqSet (Id CustomEmojiId) -> EmojiOrCustomEmoji -> Bool
canUseEmoji availableCustomEmojis emoji =
    case emoji of
        EmojiOrCustomEmoji_Emoji _ ->
            True

        EmojiOrCustomEmoji_CustomEmoji customEmojiId ->
            SeqSet.member customEmojiId availableCustomEmojis


addRecentlyUsedEmoji : EmojiOrCustomEmoji -> { a | emojiConfig : EmojiConfig } -> { a | emojiConfig : EmojiConfig }
addRecentlyUsedEmoji emoji user =
    let
        emojiConfig =
            user.emojiConfig

        count =
            Array.length emojiConfig.lastUsedEmojis
    in
    { user
        | emojiConfig =
            { emojiConfig
                | lastUsedEmojis =
                    if count > 50 then
                        Array.push emoji (Array.slice (count - 20) count emojiConfig.lastUsedEmojis)

                    else
                        Array.push emoji emojiConfig.lastUsedEmojis
            }
    }


addRecentlyUsedEmojis : List EmojiOrCustomEmoji -> { a | emojiConfig : EmojiConfig } -> { a | emojiConfig : EmojiConfig }
addRecentlyUsedEmojis emojis user =
    List.foldl addRecentlyUsedEmoji user emojis


accountDeletionDelayInWeeks : number
accountDeletionDelayInWeeks =
    2


setEmailNotifications : EmailNotifications -> { a | emailNotifications : EmailNotifications } -> { a | emailNotifications : EmailNotifications }
setEmailNotifications emailNotifications user =
    { user | emailNotifications = emailNotifications }


setDeletedMessageVisibility : DeletedMessageVisibility -> { a | deletedMessageVisibility : DeletedMessageVisibility } -> { a | deletedMessageVisibility : DeletedMessageVisibility }
setDeletedMessageVisibility deletedMessageVisibility user =
    { user | deletedMessageVisibility = deletedMessageVisibility }


setEmbedVisibility : EmbedVisibility -> { a | embedVisibility : EmbedVisibility } -> { a | embedVisibility : EmbedVisibility }
setEmbedVisibility embedVisibility user =
    { user | embedVisibility = embedVisibility }


setEmojiSkinTone : Maybe SkinTone -> { a | emojiConfig : EmojiConfig } -> { a | emojiConfig : EmojiConfig }
setEmojiSkinTone skinTone user =
    let
        emojiConfig =
            user.emojiConfig
    in
    { user | emojiConfig = { emojiConfig | skinTone = skinTone } }


setDomainWhitelist : Bool -> Domain -> { a | domainWhitelist : SeqSet Domain } -> { a | domainWhitelist : SeqSet Domain }
setDomainWhitelist enable domain user =
    { user
        | domainWhitelist =
            if enable then
                SeqSet.insert domain user.domainWhitelist

            else
                SeqSet.remove domain user.domainWhitelist
    }


type LastDmViewed
    = DmChannelLastViewed (Id UserId) ThreadRoute
    | DiscordDmChannelLastViewed (Discord.Id Discord.PrivateChannelId)
    | NoLastDmViewed


type alias FrontendCurrentUser =
    { name : PersonName
    , color : UserColor
    , isAdmin : Bool
    , email : EmailAddress
    , recentLoginEmails : List Time.Posix
    , lastLogPageViewed : Id PageId
    , createdAt : Time.Posix
    , emailNotifications : EmailNotifications
    , embedVisibility : EmbedVisibility
    , deletedMessageVisibility : DeletedMessageVisibility
    , lastEmailNotification : Time.Posix
    , lastViewedMessage : SeqDict AnyGuildOrDmId (Id ChannelMessageId)
    , lastViewedThreadMessage : SeqDict ( AnyGuildOrDmId, Id ChannelMessageId ) (Id ThreadMessageId)
    , lastDmViewed : LastDmViewed
    , lastChannelViewed : SeqDict (Id GuildId) ( Id ChannelId, ThreadRoute )
    , lastDiscordChannelViewed : SeqDict (Discord.Id Discord.GuildId) ( Discord.Id Discord.ChannelId, ThreadRoute )
    , lastSlackChannelViewed : SeqDict (Slack.Id Slack.TeamId) ( Slack.Id Slack.ChannelId, ThreadRoute )
    , icon : Maybe FileHash
    , notifyOnAllMessages : SeqSet (Id GuildId)
    , discordNotifyOnAllMessages : SeqSet (Discord.Id Discord.GuildId)
    , slackNotifyOnAllMessages : SeqSet (Slack.Id Slack.TeamId)
    , directMentions : SeqDict (Id GuildId) (NonemptyDict ( Id ChannelId, ThreadRoute ) OneOrGreater)
    , discordDirectMentions : SeqDict (Discord.Id Discord.GuildId) (NonemptyDict ( Discord.Id Discord.ChannelId, ThreadRoute ) OneOrGreater)
    , slackDirectMentions : SeqDict (Slack.Id Slack.TeamId) (NonemptyDict ( Slack.Id Slack.ChannelId, ThreadRoute ) OneOrGreater)
    , lastPushNotification : Maybe Time.Posix
    , linkDiscordAcknowledgementIsChecked : Bool
    , linkSlackAcknowledgementIsChecked : Bool
    , domainWhitelist : SeqSet Domain
    , emojiConfig : EmojiConfig
    , availableStickers : SeqSet (Id StickerId)
    , availableCustomEmojis : SeqSet (Id CustomEmojiId)
    , muteSettings : MuteSettings.Model
    , publicKey : Maybe X25519.PublicKey
    , e2eeRisksAccepted : Bool
    , deleteAccountAt : Maybe Time.Posix
    , -- The order of the guild column. Guilds that aren't listed go after the ones that are.
      guildOrder : List AnyGuildId
    }


redactPrivateKeys : { a | publicKey : Maybe X25519.PublicKey } -> NonemptyString -> NonemptyString
redactPrivateKeys user text =
    case user.publicKey of
        Nothing ->
            text

        Just _ ->
            let
                original : String
                original =
                    String.Nonempty.toString text
            in
            String.words original
                |> List.filter
                    (\word ->
                        String.endsWith "=" word
                            && (case privateKeyForAccount word user of
                                    Ok _ ->
                                        True

                                    Err _ ->
                                        False
                               )
                    )
                |> List.foldl (\word acc -> String.replace word redactedPrivateKey acc) original
                |> String.Nonempty.fromString
                |> Maybe.withDefault text


{-| What a private key gets replaced with. The asterisks are what the message formatting
uses for emphasis, so it stands out in the conversation.
-}
redactedPrivateKey : String
redactedPrivateKey =
    "*don't reveal your private key!*"


{-| Read a private key someone has typed in and check it is the one that goes with this
account's public key.

The key is never stored: it is turned into a shared secret and dropped. That means it has
to be asked for again on another device or after a reload, which is the trade for not
keeping it anywhere a script could read it.

-}
privateKeyForAccount : String -> { a | publicKey : Maybe X25519.PublicKey } -> Result String X25519.PrivateKey
privateKeyForAccount text user =
    case user.publicKey of
        Nothing ->
            Err "This account doesn't have a key pair yet"

        Just publicKey ->
            case X25519.privateKeyFromString (String.trim text) of
                Ok privateKey ->
                    if X25519.toPublicKey privateKey == publicKey then
                        Ok privateKey

                    else
                        Err "That isn't the private key for this account"

                Err error ->
                    Err error


linkDiscordDataCodec : Codec Discord.UserAuth
linkDiscordDataCodec =
    Codec.object Discord.UserAuth
        |> Codec.field "token" .token Codec.string
        |> Codec.field "userAgent" .userAgent Codec.string
        |> Codec.field "xSuperProperties" .xSuperProperties superPropertiesCodec
        |> Codec.buildObject


superPropertiesCodec : Codec SafeJson
superPropertiesCodec =
    Codec.andThen
        (\base64 ->
            case Base64.toString base64 of
                Just text ->
                    case Json.Decode.decodeString SafeJson.decoder text of
                        Ok json ->
                            Codec.succeed json

                        Err _ ->
                            Codec.fail "Invalid json"

                Nothing ->
                    Codec.fail "Invalid base64"
        )
        (\a -> Base64.fromString (SafeJson.toString 0 a) |> Maybe.withDefault "")
        Codec.string


type NotificationLevel
    = NotifyOnEveryMessage
    | NotifyOnMention


init : Time.Posix -> PersonName -> BackendUserStatus -> Bool -> BackendUser
init createdAt name email userIsAdmin =
    { name = name
    , color = RichText.defaultColor
    , isAdmin = userIsAdmin
    , email = email
    , recentLoginEmails = []
    , lastLogPageViewed = Id.fromInt 0
    , createdAt = createdAt
    , emailNotifications = NeverNotifyMe
    , embedVisibility = ShowEmbeds
    , deletedMessageVisibility = HideDeletedMessages
    , lastEmailNotification = createdAt
    , lastViewedMessage = SeqDict.empty
    , lastViewedThreadMessage = SeqDict.empty
    , lastDmViewed = NoLastDmViewed
    , lastChannelViewed = SeqDict.empty
    , lastDiscordChannelViewed = SeqDict.empty
    , lastSlackChannelViewed = SeqDict.empty
    , icon = Nothing
    , notifyOnAllMessages = SeqSet.empty
    , discordNotifyOnAllMessages = SeqSet.empty
    , slackNotifyOnAllMessages = SeqSet.empty
    , directMentions = SeqDict.empty
    , discordDirectMentions = SeqDict.empty
    , slackDirectMentions = SeqDict.empty
    , lastPushNotification = Nothing
    , linkDiscordAcknowledgementIsChecked = False
    , linkSlackAcknowledgementIsChecked = False
    , domainWhitelist = SeqSet.empty
    , emojiConfig = { skinTone = Nothing, lastUsedEmojis = Array.empty }
    , availableStickers = SeqSet.empty
    , availableCustomEmojis = SeqSet.empty
    , muteSettings = MuteSettings.init
    , publicKey = Nothing
    , e2eeRisksAccepted = False
    , deleteAccountAt = Nothing
    , guildOrder = []
    }


addDirectMention :
    Id GuildId
    -> Id ChannelId
    -> ThreadRoute
    -> { a | directMentions : SeqDict (Id GuildId) (NonemptyDict ( Id ChannelId, ThreadRoute ) OneOrGreater) }
    -> { a | directMentions : SeqDict (Id GuildId) (NonemptyDict ( Id ChannelId, ThreadRoute ) OneOrGreater) }
addDirectMention guildId channelId threadRoute user =
    { user | directMentions = addDirectMentionHelper guildId channelId threadRoute user.directMentions }


addNewStickers :
    SeqDict (Id StickerId) StickerData
    -> { a | availableStickers : SeqSet (Id StickerId) }
    -> { a | availableStickers : SeqSet (Id StickerId) }
addNewStickers stickers user =
    { user | availableStickers = SeqDict.keys stickers |> SeqSet.fromList |> SeqSet.union user.availableStickers }


addNewCustomEmojis :
    SeqDict (Id CustomEmojiId) CustomEmojiData
    -> { a | availableCustomEmojis : SeqSet (Id CustomEmojiId) }
    -> { a | availableCustomEmojis : SeqSet (Id CustomEmojiId) }
addNewCustomEmojis customEmojis user =
    { user | availableCustomEmojis = SeqDict.keys customEmojis |> SeqSet.fromList |> SeqSet.union user.availableCustomEmojis }


addDiscordDirectMention :
    Discord.Id Discord.GuildId
    -> Discord.Id Discord.ChannelId
    -> ThreadRoute
    -> { a | discordDirectMentions : SeqDict (Discord.Id Discord.GuildId) (NonemptyDict ( Discord.Id Discord.ChannelId, ThreadRoute ) OneOrGreater) }
    -> { a | discordDirectMentions : SeqDict (Discord.Id Discord.GuildId) (NonemptyDict ( Discord.Id Discord.ChannelId, ThreadRoute ) OneOrGreater) }
addDiscordDirectMention guildId channelId threadRoute user =
    { user | discordDirectMentions = addDirectMentionHelper guildId channelId threadRoute user.discordDirectMentions }


addSlackDirectMention :
    Slack.Id Slack.TeamId
    -> Slack.Id Slack.ChannelId
    -> ThreadRoute
    -> { a | slackDirectMentions : SeqDict (Slack.Id Slack.TeamId) (NonemptyDict ( Slack.Id Slack.ChannelId, ThreadRoute ) OneOrGreater) }
    -> { a | slackDirectMentions : SeqDict (Slack.Id Slack.TeamId) (NonemptyDict ( Slack.Id Slack.ChannelId, ThreadRoute ) OneOrGreater) }
addSlackDirectMention teamId channelId threadRoute user =
    { user | slackDirectMentions = addDirectMentionHelper teamId channelId threadRoute user.slackDirectMentions }


addDirectMentionHelper :
    guildId
    -> channelId
    -> ThreadRoute
    -> SeqDict guildId (NonemptyDict ( channelId, ThreadRoute ) OneOrGreater)
    -> SeqDict guildId (NonemptyDict ( channelId, ThreadRoute ) OneOrGreater)
addDirectMentionHelper guildId channelId threadRoute =
    SeqDict.update
        guildId
        (\maybeDict ->
            case maybeDict of
                Just dict ->
                    NonemptyDict.updateOrInsert
                        ( channelId, threadRoute )
                        (\maybeCount ->
                            case maybeCount of
                                Just count ->
                                    OneOrGreater.increment count

                                Nothing ->
                                    OneOrGreater.one
                        )
                        dict
                        |> Just

                Nothing ->
                    NonemptyDict.singleton ( channelId, threadRoute ) OneOrGreater.one |> Just
        )


setGuildNotificationLevel :
    Id GuildId
    -> NotificationLevel
    -> { a | notifyOnAllMessages : SeqSet (Id GuildId) }
    -> { a | notifyOnAllMessages : SeqSet (Id GuildId) }
setGuildNotificationLevel guildId notificationLevel user =
    { user
        | notifyOnAllMessages =
            case notificationLevel of
                NotifyOnEveryMessage ->
                    SeqSet.insert guildId user.notifyOnAllMessages

                NotifyOnMention ->
                    SeqSet.remove guildId user.notifyOnAllMessages
    }


setDiscordGuildNotificationLevel :
    Discord.Id Discord.GuildId
    -> NotificationLevel
    -> { a | discordNotifyOnAllMessages : SeqSet (Discord.Id Discord.GuildId) }
    -> { a | discordNotifyOnAllMessages : SeqSet (Discord.Id Discord.GuildId) }
setDiscordGuildNotificationLevel guildId notificationLevel user =
    { user
        | discordNotifyOnAllMessages =
            case notificationLevel of
                NotifyOnEveryMessage ->
                    SeqSet.insert guildId user.discordNotifyOnAllMessages

                NotifyOnMention ->
                    SeqSet.remove guildId user.discordNotifyOnAllMessages
    }


setSlackWorkspaceNotificationLevel :
    Slack.Id Slack.TeamId
    -> NotificationLevel
    -> { a | slackNotifyOnAllMessages : SeqSet (Slack.Id Slack.TeamId) }
    -> { a | slackNotifyOnAllMessages : SeqSet (Slack.Id Slack.TeamId) }
setSlackWorkspaceNotificationLevel teamId notificationLevel user =
    { user
        | slackNotifyOnAllMessages =
            case notificationLevel of
                NotifyOnEveryMessage ->
                    SeqSet.insert teamId user.slackNotifyOnAllMessages

                NotifyOnMention ->
                    SeqSet.remove teamId user.slackNotifyOnAllMessages
    }


setLastChannelViewed :
    Viewing_ChannelId
    -> ThreadRouteWithMaybeMessage
    ->
        { a
            | lastChannelViewed : SeqDict (Id GuildId) ( Id ChannelId, ThreadRoute )
            , directMentions : SeqDict (Id GuildId) (NonemptyDict ( Id ChannelId, ThreadRoute ) OneOrGreater)
            , lastViewedMessage : SeqDict AnyGuildOrDmId (Id ChannelMessageId)
            , lastViewedThreadMessage : SeqDict ( AnyGuildOrDmId, Id ChannelMessageId ) (Id ThreadMessageId)
        }
    ->
        { a
            | lastChannelViewed : SeqDict (Id GuildId) ( Id ChannelId, ThreadRoute )
            , directMentions : SeqDict (Id GuildId) (NonemptyDict ( Id ChannelId, ThreadRoute ) OneOrGreater)
            , lastViewedMessage : SeqDict AnyGuildOrDmId (Id ChannelMessageId)
            , lastViewedThreadMessage : SeqDict ( AnyGuildOrDmId, Id ChannelMessageId ) (Id ThreadMessageId)
        }
setLastChannelViewed id threadRoute user =
    let
        threadRouteNoMessage : ThreadRoute
        threadRouteNoMessage =
            case threadRoute of
                ViewThreadWithMaybeMessage threadId _ ->
                    ViewThread threadId

                NoThreadWithMaybeMessage _ ->
                    NoThread

        user2 =
            { user
                | lastChannelViewed = SeqDict.insert id.guildId ( id.channelId, threadRouteNoMessage ) user.lastChannelViewed
                , directMentions =
                    SeqDict.update
                        id.guildId
                        (\maybeDict ->
                            case maybeDict of
                                Just dict ->
                                    NonemptyDict.toSeqDict dict
                                        |> SeqDict.remove ( id.channelId, threadRouteNoMessage )
                                        |> NonemptyDict.fromSeqDict

                                Nothing ->
                                    Nothing
                        )
                        user.directMentions
            }
    in
    case threadRoute of
        ViewThreadWithMaybeMessage threadId (Just messageId) ->
            { user2
                | lastViewedThreadMessage =
                    SeqDict.insert
                        ( GuildOrDmId (GuildOrDmId_Guild id), threadId )
                        messageId
                        user2.lastViewedThreadMessage
            }

        ViewThreadWithMaybeMessage _ Nothing ->
            user2

        NoThreadWithMaybeMessage (Just messageId) ->
            { user2
                | lastViewedMessage =
                    SeqDict.insert (GuildOrDmId (GuildOrDmId_Guild id)) messageId user2.lastViewedMessage
            }

        NoThreadWithMaybeMessage Nothing ->
            user2


setLastDiscordChannelViewed :
    Viewing_DiscordChannelId
    -> ThreadRouteWithMaybeMessage
    ->
        { a
            | lastDiscordChannelViewed : SeqDict (Discord.Id Discord.GuildId) ( Discord.Id Discord.ChannelId, ThreadRoute )
            , discordDirectMentions : SeqDict (Discord.Id Discord.GuildId) (NonemptyDict ( Discord.Id Discord.ChannelId, ThreadRoute ) OneOrGreater)
            , lastViewedMessage : SeqDict AnyGuildOrDmId (Id ChannelMessageId)
            , lastViewedThreadMessage : SeqDict ( AnyGuildOrDmId, Id ChannelMessageId ) (Id ThreadMessageId)
        }
    ->
        { a
            | lastDiscordChannelViewed : SeqDict (Discord.Id Discord.GuildId) ( Discord.Id Discord.ChannelId, ThreadRoute )
            , discordDirectMentions : SeqDict (Discord.Id Discord.GuildId) (NonemptyDict ( Discord.Id Discord.ChannelId, ThreadRoute ) OneOrGreater)
            , lastViewedMessage : SeqDict AnyGuildOrDmId (Id ChannelMessageId)
            , lastViewedThreadMessage : SeqDict ( AnyGuildOrDmId, Id ChannelMessageId ) (Id ThreadMessageId)
        }
setLastDiscordChannelViewed id threadRoute user =
    let
        threadRouteNoMessage : ThreadRoute
        threadRouteNoMessage =
            case threadRoute of
                ViewThreadWithMaybeMessage threadId _ ->
                    ViewThread threadId

                NoThreadWithMaybeMessage _ ->
                    NoThread

        user2 =
            { user
                | lastDiscordChannelViewed =
                    SeqDict.insert id.guildId ( id.channelId, threadRouteNoMessage ) user.lastDiscordChannelViewed
                , discordDirectMentions =
                    SeqDict.update
                        id.guildId
                        (\maybeDict ->
                            case maybeDict of
                                Just dict ->
                                    NonemptyDict.toSeqDict dict
                                        |> SeqDict.remove ( id.channelId, threadRouteNoMessage )
                                        |> NonemptyDict.fromSeqDict

                                Nothing ->
                                    Nothing
                        )
                        user.discordDirectMentions
            }
    in
    case threadRoute of
        ViewThreadWithMaybeMessage threadId (Just messageId) ->
            { user2
                | lastViewedThreadMessage =
                    SeqDict.insert
                        ( DiscordGuildOrDmId (DiscordGuildOrDmId_Guild id), threadId )
                        messageId
                        user2.lastViewedThreadMessage
            }

        ViewThreadWithMaybeMessage _ Nothing ->
            user2

        NoThreadWithMaybeMessage (Just messageId) ->
            { user2
                | lastViewedMessage =
                    SeqDict.insert
                        (DiscordGuildOrDmId (DiscordGuildOrDmId_Guild id))
                        messageId
                        user2.lastViewedMessage
            }

        NoThreadWithMaybeMessage Nothing ->
            user2


setLastSlackChannelViewed :
    Viewing_SlackChannelId
    -> ThreadRouteWithMaybeMessage
    ->
        { a
            | lastSlackChannelViewed : SeqDict (Slack.Id Slack.TeamId) ( Slack.Id Slack.ChannelId, ThreadRoute )
            , slackDirectMentions : SeqDict (Slack.Id Slack.TeamId) (NonemptyDict ( Slack.Id Slack.ChannelId, ThreadRoute ) OneOrGreater)
            , lastViewedMessage : SeqDict AnyGuildOrDmId (Id ChannelMessageId)
            , lastViewedThreadMessage : SeqDict ( AnyGuildOrDmId, Id ChannelMessageId ) (Id ThreadMessageId)
        }
    ->
        { a
            | lastSlackChannelViewed : SeqDict (Slack.Id Slack.TeamId) ( Slack.Id Slack.ChannelId, ThreadRoute )
            , slackDirectMentions : SeqDict (Slack.Id Slack.TeamId) (NonemptyDict ( Slack.Id Slack.ChannelId, ThreadRoute ) OneOrGreater)
            , lastViewedMessage : SeqDict AnyGuildOrDmId (Id ChannelMessageId)
            , lastViewedThreadMessage : SeqDict ( AnyGuildOrDmId, Id ChannelMessageId ) (Id ThreadMessageId)
        }
setLastSlackChannelViewed id threadRoute user =
    let
        threadRouteNoMessage : ThreadRoute
        threadRouteNoMessage =
            case threadRoute of
                ViewThreadWithMaybeMessage threadId _ ->
                    ViewThread threadId

                NoThreadWithMaybeMessage _ ->
                    NoThread

        user2 =
            { user
                | lastSlackChannelViewed =
                    SeqDict.insert id.teamId ( id.channelId, threadRouteNoMessage ) user.lastSlackChannelViewed
                , slackDirectMentions =
                    SeqDict.update
                        id.teamId
                        (Maybe.andThen
                            (\dict ->
                                NonemptyDict.toSeqDict dict
                                    |> SeqDict.remove ( id.channelId, threadRouteNoMessage )
                                    |> NonemptyDict.fromSeqDict
                            )
                        )
                        user.slackDirectMentions
            }
    in
    case threadRoute of
        ViewThreadWithMaybeMessage threadId (Just messageId) ->
            { user2
                | lastViewedThreadMessage =
                    SeqDict.insert
                        ( SlackGuildOrDmId (SlackGuildOrDmId_Workspace id), threadId )
                        messageId
                        user2.lastViewedThreadMessage
            }

        ViewThreadWithMaybeMessage _ Nothing ->
            user2

        NoThreadWithMaybeMessage (Just messageId) ->
            { user2
                | lastViewedMessage =
                    SeqDict.insert
                        (SlackGuildOrDmId (SlackGuildOrDmId_Workspace id))
                        messageId
                        user2.lastViewedMessage
            }

        NoThreadWithMaybeMessage Nothing ->
            user2


setLastDmViewed :
    Viewing_DmId
    -> ThreadRouteWithMaybeMessage
    ->
        { a
            | lastDmViewed : LastDmViewed
            , lastViewedMessage : SeqDict AnyGuildOrDmId (Id ChannelMessageId)
            , lastViewedThreadMessage : SeqDict ( AnyGuildOrDmId, Id ChannelMessageId ) (Id ThreadMessageId)
        }
    ->
        { a
            | lastDmViewed : LastDmViewed
            , lastViewedMessage : SeqDict AnyGuildOrDmId (Id ChannelMessageId)
            , lastViewedThreadMessage : SeqDict ( AnyGuildOrDmId, Id ChannelMessageId ) (Id ThreadMessageId)
        }
setLastDmViewed id threadRoute user =
    let
        user2 =
            { user
                | lastDmViewed =
                    DmChannelLastViewed
                        id.otherUserId
                        (case threadRoute of
                            ViewThreadWithMaybeMessage threadId _ ->
                                ViewThread threadId

                            NoThreadWithMaybeMessage _ ->
                                NoThread
                        )
            }
    in
    case threadRoute of
        ViewThreadWithMaybeMessage threadId (Just messageId) ->
            { user2
                | lastViewedThreadMessage =
                    SeqDict.insert
                        ( GuildOrDmId (GuildOrDmId_Dm id), threadId )
                        messageId
                        user2.lastViewedThreadMessage
            }

        ViewThreadWithMaybeMessage _ Nothing ->
            user2

        NoThreadWithMaybeMessage (Just messageId) ->
            { user2
                | lastViewedMessage =
                    SeqDict.insert
                        (GuildOrDmId (GuildOrDmId_Dm id))
                        messageId
                        user2.lastViewedMessage
            }

        NoThreadWithMaybeMessage Nothing ->
            user2


setLastDiscordDmViewed :
    Discord.Id Discord.UserId
    -> Discord.Id Discord.PrivateChannelId
    -> Maybe (Id ChannelMessageId)
    -> { a | lastDmViewed : LastDmViewed, lastViewedMessage : SeqDict AnyGuildOrDmId (Id ChannelMessageId) }
    -> { a | lastDmViewed : LastDmViewed, lastViewedMessage : SeqDict AnyGuildOrDmId (Id ChannelMessageId) }
setLastDiscordDmViewed currentUserId channelId maybeMessageId user =
    case maybeMessageId of
        Just messageId ->
            { user
                | lastDmViewed = DiscordDmChannelLastViewed channelId
                , lastViewedMessage =
                    SeqDict.insert
                        (DiscordGuildOrDmId (DiscordGuildOrDmId_Dm { currentUserId = currentUserId, channelId = channelId }))
                        messageId
                        user.lastViewedMessage
            }

        Nothing ->
            { user | lastDmViewed = DiscordDmChannelLastViewed channelId }


setName : PersonName -> { b | name : PersonName } -> { b | name : PersonName }
setName name user =
    { user | name = name }


setColor : UserColor -> { b | color : UserColor } -> { b | color : UserColor }
setColor color user =
    { user | color = color }


setIcon : Maybe FileHash -> { b | icon : Maybe FileHash } -> { b | icon : Maybe FileHash }
setIcon icon user =
    { user | icon = icon }


getUser : Id UserId -> LocalUser -> Maybe FrontendUser
getUser userId localUser =
    if localUser.session.userId == userId then
        backendToFrontend localUser.user |> Just

    else
        SeqDict.get userId localUser.otherUsers


getDiscordUser : Discord.Id Discord.UserId -> LocalUser -> Maybe DiscordFrontendUser
getDiscordUser userId localUser =
    case LinkedAndOtherDiscordUsers.getLinkedUser userId localUser.discordUsers of
        Just user ->
            LinkedAndOtherDiscordUsers.discordCurrentUserToFrontend user |> Just

        Nothing ->
            LinkedAndOtherDiscordUsers.getOtherUser userId localUser.discordUsers


type EmailNotifications
    = NeverNotifyMe
    | NotifyMeWhenMentioned


type EmbedVisibility
    = ShowEmbeds
    | HideEmbeds


type DeletedMessageVisibility
    = ShowDeletedMessages
    | HideDeletedMessages


{-| User containing only publicly visible data
-}
type alias FrontendUser =
    { name : PersonName
    , color : UserColor
    , icon : Maybe FileHash
    , publicKey : Maybe X25519.PublicKey
    }


discordUserDataToFrontendUser : NonemptyDict (Id UserId) BackendUser -> DiscordUserData -> DiscordFrontendUser
discordUserDataToFrontendUser users discordUserData =
    case discordUserData of
        DiscordUserData.BasicData data ->
            { name = PersonName.fromStringLossy data.user.username
            , icon = data.icon
            , color = RichText.defaultColor
            }

        DiscordUserData.FullData data ->
            { name = PersonName.fromStringLossy data.user.username
            , icon = data.icon
            , color =
                case NonemptyDict.get data.linkedTo users of
                    Just linkedUser ->
                        linkedUser.color

                    Nothing ->
                        RichText.defaultColor
            }

        DiscordUserData.NeedsAuthAgain data ->
            { name = PersonName.fromStringLossy data.user.username
            , icon = data.icon
            , color =
                case NonemptyDict.get data.linkedTo users of
                    Just linkedUser ->
                        linkedUser.color

                    Nothing ->
                        RichText.defaultColor
            }


type alias LocalUser =
    { session : UserSession
    , currentlyViewing : UserSession.Viewing
    , user : FrontendCurrentUser
    , otherUsers : SeqDict (Id UserId) FrontendUser
    , discordUsers : LinkedAndOtherDiscordUsers
    , slackUsers : SeqDict (Slack.Id Slack.UserId) SlackFrontendUser
    , linkedSlackUsers : SeqDict (Slack.Id Slack.UserId) (Slack.Id Slack.TeamId)
    , slackUsersNeedingAuth : SeqSet (Slack.Id Slack.UserId)
    , -- This data is redundant as it already exists in FrontendLoading and FrontendLoaded. We need it here anyway to reduce the number of parameters passed into messageView so lazy rendering is possible.
      timezone : Time.Zone
    , userAgent : UserAgent
    , devicePixelRatio : Float
    , safeAreaInsetTop : Int
    , safeAreaInsetBottom : Int
    , stickers : SeqDict (Id StickerId) StickerData
    , customEmojis : SeqDict (Id CustomEmojiId) CustomEmojiData
    , emojiData : Maybe Emoji.CachedEmojiData
    , decryptedMessages : SeqDict BytesHash (Result () (MessageContent (Id UserId) (Id ChannelId)))
    , -- Frontend only, like decryptedMessages. The view of every message with a peer to peer
      -- file depends on it.
      peerToPeer : PeerToPeer.Model
    }


allUsers : LocalUser -> SeqDict (Id UserId) FrontendUser
allUsers localUser =
    SeqDict.insert
        localUser.session.userId
        (backendToFrontendForUser localUser.user)
        localUser.otherUsers


discordFullDataUserToFrontendCurrentUser :
    NonemptyDict (Id UserId) BackendUser
    -> Bool
    -> { a | user : Discord.User, icon : Maybe FileHash, linkedAt : Time.Posix, linkedTo : Id UserId }
    -> DiscordUserLoadingData
    -> DiscordFrontendCurrentUser
discordFullDataUserToFrontendCurrentUser users needsAuthAgain data isLoadingData =
    { name = PersonName.fromStringLossy data.user.username
    , icon = data.icon
    , color =
        case NonemptyDict.get data.linkedTo users of
            Just linkedUser ->
                linkedUser.color

            Nothing ->
                RichText.defaultColor
    , email =
        case data.user.email of
            Included maybeText ->
                case maybeText of
                    Just text ->
                        EmailAddress.fromString text

                    Nothing ->
                        Nothing

            Missing ->
                Nothing
    , needsAuthAgain = needsAuthAgain
    , linkedAt = data.linkedAt
    , isLoadingData = isLoadingData
    }


backendToFrontendCurrent : EmailAddress -> BackendUser -> FrontendCurrentUser
backendToFrontendCurrent email user =
    { name = user.name
    , color = user.color
    , isAdmin = user.isAdmin
    , email = email
    , recentLoginEmails = user.recentLoginEmails
    , lastLogPageViewed = user.lastLogPageViewed
    , createdAt = user.createdAt
    , emailNotifications = user.emailNotifications
    , embedVisibility = user.embedVisibility
    , deletedMessageVisibility = user.deletedMessageVisibility
    , lastEmailNotification = user.lastEmailNotification
    , lastViewedMessage = user.lastViewedMessage
    , lastViewedThreadMessage = user.lastViewedThreadMessage
    , lastDmViewed = user.lastDmViewed
    , lastChannelViewed = user.lastChannelViewed
    , lastDiscordChannelViewed = user.lastDiscordChannelViewed
    , lastSlackChannelViewed = user.lastSlackChannelViewed
    , icon = user.icon
    , notifyOnAllMessages = user.notifyOnAllMessages
    , discordNotifyOnAllMessages = user.discordNotifyOnAllMessages
    , slackNotifyOnAllMessages = user.slackNotifyOnAllMessages
    , directMentions = user.directMentions
    , discordDirectMentions = user.discordDirectMentions
    , slackDirectMentions = user.slackDirectMentions
    , lastPushNotification = user.lastPushNotification
    , linkDiscordAcknowledgementIsChecked = user.linkDiscordAcknowledgementIsChecked
    , linkSlackAcknowledgementIsChecked = user.linkSlackAcknowledgementIsChecked
    , domainWhitelist = user.domainWhitelist
    , emojiConfig = user.emojiConfig
    , availableStickers = user.availableStickers
    , availableCustomEmojis = user.availableCustomEmojis
    , muteSettings = user.muteSettings
    , publicKey = user.publicKey
    , e2eeRisksAccepted = user.e2eeRisksAccepted
    , deleteAccountAt = user.deleteAccountAt
    , guildOrder = user.guildOrder
    }


{-| Convert a BackendUser to a FrontendUser without any permission checks
-}
backendToFrontend : FrontendCurrentUser -> FrontendUser
backendToFrontend user =
    { name = user.name
    , color = user.color
    , icon = user.icon
    , publicKey = user.publicKey
    }


{-| Convert a BackendUser to a FrontendUser while only including data the current user has permission to see
-}
backendToFrontendForUser :
    { a | name : PersonName, color : UserColor, icon : Maybe FileHash, publicKey : Maybe X25519.PublicKey }
    -> FrontendUser
backendToFrontendForUser user =
    { name = user.name
    , color = user.color
    , icon = user.icon
    , publicKey = user.publicKey
    }


toString : userId -> SeqDict userId { a | name : PersonName } -> String
toString userId allUsers2 =
    case SeqDict.get userId allUsers2 of
        Just user ->
            PersonName.toString user.name

        Nothing ->
            missingName


toColoredString : userId -> SeqDict userId { a | name : PersonName, color : UserColor } -> Element msg
toColoredString userId allUsers2 =
    case SeqDict.get userId allUsers2 of
        Just user ->
            PersonName.toString user.name
                |> Ui.text
                |> Ui.el [ Ui.Font.bold, Ui.Font.color (UserColor.toColor user.color), Ui.clipWithEllipsis ]

        Nothing ->
            Ui.el [ Ui.clipWithEllipsis ] (Ui.text missingName)


toStringAlt : Id UserId -> LocalUser -> String
toStringAlt userId local =
    if local.session.userId == userId then
        PersonName.toString local.user.name

    else
        case SeqDict.get userId local.otherUsers of
            Just user ->
                PersonName.toString user.name

            Nothing ->
                missingName


profileImageSize : number
profileImageSize =
    40


smallProfileImageSize : number
smallProfileImageSize =
    25


profileImageRounding : Int
profileImageRounding =
    8


smallProfileImageRounding : Int
smallProfileImageRounding =
    4


userColor : LocalUser -> Id UserId -> UserColor
userColor localUser userId =
    case getUser userId localUser of
        Just user ->
            user.color

        Nothing ->
            RichText.defaultColor


discordUserColor : LocalUser -> Discord.Id Discord.UserId -> UserColor
discordUserColor localUser userId =
    case getDiscordUser userId localUser of
        Just user ->
            user.color

        Nothing ->
            RichText.defaultColor


slackUserColor : LocalUser -> Slack.Id Slack.UserId -> UserColor
slackUserColor localUser userId =
    case SeqDict.get userId localUser.slackUsers of
        Just user ->
            user.color

        Nothing ->
            RichText.defaultColor


profileOutlineColor : UserColor -> String
profileOutlineColor userColor2 =
    UserColor.toColor userColor2
        |> MyUi.colorWithAlpha 0.5
        |> MyUi.colorToStyle


profileImage : Maybe { a | color : UserColor, icon : Maybe FileHash } -> Element msg
profileImage user =
    profileImageHtml user |> Ui.html


smallProfileImage : Bool -> Maybe { a | color : UserColor, icon : Maybe FileHash } -> Element msg
smallProfileImage roundLeftOnly user =
    let
        rounding =
            Ui.roundedWith
                { topLeft = smallProfileImageRounding
                , bottomLeft = smallProfileImageRounding
                , topRight =
                    if roundLeftOnly then
                        0

                    else
                        smallProfileImageRounding
                , bottomRight =
                    if roundLeftOnly then
                        0

                    else
                        smallProfileImageRounding
                }
    in
    case user of
        Just user2 ->
            case user2.icon of
                Just fileHash ->
                    Ui.imageLazy
                        [ Ui.width (Ui.px (smallProfileImageSize + 4))
                        , Ui.height (Ui.px (smallProfileImageSize + 4))
                        , Ui.move { x = -2, y = -2, z = 0 }
                        ]
                        { source = FileStatus.fileUrl FileStatus.pngContent fileHash
                        , description = ""
                        , onLoad = Nothing
                        }
                        |> Ui.el
                            [ Ui.width (Ui.px smallProfileImageSize)
                            , Ui.height (Ui.px smallProfileImageSize)
                            , Ui.clip
                            , rounding
                            , MyUi.htmlStyle "outline" ("solid 1px " ++ profileOutlineColor user2.color)
                            , MyUi.htmlStyle "outline-offset" "-1px"
                            , MyUi.noPointerEvents
                            ]

                Nothing ->
                    GuildIcon.defaultUser smallProfileImageSize rounding user2.color

        Nothing ->
            GuildIcon.defaultUser smallProfileImageSize rounding RichText.defaultColor


profileImageHtml : Maybe { a | color : UserColor, icon : Maybe FileHash } -> Html msg
profileImageHtml user =
    case user of
        Just user2 ->
            case user2.icon of
                Just fileHash ->
                    profileImgHtml fileHash user2.color

                Nothing ->
                    GuildIcon.defaultUserHtml profileImageSize 8 user2.color

        Nothing ->
            GuildIcon.defaultUserHtml profileImageSize 8 RichText.defaultColor


profileImgHtml : FileHash -> UserColor -> Html msg
profileImgHtml fileHash color =
    Html.img
        [ Html.Attributes.style "border-radius" (String.fromInt profileImageRounding ++ "px")
        , Html.Attributes.style "width" (String.fromInt profileImageSize ++ "px")
        , Html.Attributes.style "height" (String.fromInt profileImageSize ++ "px")
        , Html.Attributes.style "outline" ("solid 1px " ++ profileOutlineColor color)
        , Html.Attributes.style "outline-offset" "-1px"
        , Html.Attributes.style "flex-shrink" "0"
        , Html.Attributes.src (FileStatus.fileUrl FileStatus.pngContent fileHash)
        , MyUi.lazyLoading
        ]
        []


discordProfileImage : UserColor -> Discord.Id Discord.UserId -> Maybe FileHash -> Element msg
discordProfileImage color userId maybeFileHash =
    Ui.imageLazy
        [ Ui.rounded profileImageRounding
        , Ui.width (Ui.px profileImageSize)
        , Ui.height (Ui.px profileImageSize)
        , Ui.clip
        , MyUi.htmlStyle "outline" ("solid 1px " ++ profileOutlineColor color)
        , MyUi.htmlStyle "outline-offset" "-1px"
        ]
        { source =
            case maybeFileHash of
                Just fileHash ->
                    FileStatus.fileUrl FileStatus.pngContent fileHash

                Nothing ->
                    Discord.defaultUserAvatarUrl (Discord.TwoToNthPower 7) userId
        , description = ""
        , onLoad = Nothing
        }


smallDiscordProfileImage : UserColor -> Discord.Id Discord.UserId -> Maybe FileHash -> Element msg
smallDiscordProfileImage color userId maybeFileHash =
    Ui.imageLazy
        [ Ui.rounded smallProfileImageRounding
        , Ui.width (Ui.px smallProfileImageSize)
        , Ui.height (Ui.px smallProfileImageSize)
        , Ui.clip
        , MyUi.htmlStyle "outline" ("solid 1px " ++ profileOutlineColor color)
        , MyUi.htmlStyle "outline-offset" "-1px"
        ]
        { source =
            case maybeFileHash of
                Just fileHash ->
                    FileStatus.fileUrl FileStatus.pngContent fileHash

                Nothing ->
                    Discord.defaultUserAvatarUrl (Discord.TwoToNthPower 7) userId
        , description = ""
        , onLoad = Nothing
        }


profileImageNoRounding : Maybe { a | color : UserColor, icon : Maybe FileHash } -> Element msg
profileImageNoRounding user =
    case user of
        Just user2 ->
            case user2.icon of
                Just fileHash ->
                    Ui.image
                        [ Ui.width (Ui.px profileImageSize)
                        , Ui.height (Ui.px profileImageSize)
                        ]
                        { source = FileStatus.fileUrl FileStatus.pngContent fileHash
                        , description = ""
                        , onLoad = Nothing
                        }

                Nothing ->
                    GuildIcon.defaultUser profileImageSize Ui.noAttr user2.color

        Nothing ->
            GuildIcon.defaultUser profileImageSize Ui.noAttr RichText.defaultColor


multipleProfileImagesY : number
multipleProfileImagesY =
    12


multipleProfileImages : List FrontendUser -> Element msg
multipleProfileImages profileImages =
    case profileImages of
        [] ->
            Ui.none

        [ one ] ->
            Ui.el
                [ Ui.width (Ui.px smallProfileImageSize)
                , Ui.height (Ui.px MyUi.channelHeaderHeight)
                , Ui.inFront (Ui.el [ Ui.centerY ] (smallProfileImage False (Just one)))
                , Ui.alignRight
                ]
                Ui.none

        [ one, two ] ->
            Ui.el
                [ Ui.width (Ui.px 40)
                , Ui.height (Ui.px MyUi.channelHeaderHeight)
                , Ui.inFront (Ui.el [ Ui.move { x = 15, y = multipleProfileImagesY, z = 0 } ] (smallProfileImage False (Just two)))
                , Ui.inFront (smallProfileImage False (Just one))
                , Ui.alignRight
                ]
                Ui.none

        [ one, two, three ] ->
            Ui.el
                [ Ui.width (Ui.px 55)
                , Ui.height (Ui.px MyUi.channelHeaderHeight)
                , Ui.inFront (Ui.el [ Ui.move { x = 30, y = 0, z = 0 } ] (smallProfileImage False (Just three)))
                , Ui.inFront (Ui.el [ Ui.move { x = 15, y = multipleProfileImagesY, z = 0 } ] (smallProfileImage False (Just two)))
                , Ui.inFront (smallProfileImage False (Just one))
                , Ui.alignRight
                ]
                Ui.none

        [ one, two, three, four ] ->
            Ui.el
                [ Ui.width (Ui.px 70)
                , Ui.height (Ui.px MyUi.channelHeaderHeight)
                , Ui.inFront (Ui.el [ Ui.move { x = 45, y = multipleProfileImagesY, z = 0 } ] (smallProfileImage False (Just four)))
                , Ui.inFront (Ui.el [ Ui.move { x = 30, y = 0, z = 0 } ] (smallProfileImage False (Just three)))
                , Ui.inFront (Ui.el [ Ui.move { x = 15, y = multipleProfileImagesY, z = 0 } ] (smallProfileImage False (Just two)))
                , Ui.inFront (smallProfileImage False (Just one))
                , Ui.alignRight
                ]
                Ui.none

        one :: two :: three :: rest ->
            Ui.el
                [ Ui.width (Ui.px 70)
                , Ui.height (Ui.px MyUi.channelHeaderHeight)
                , Ui.inFront (Ui.el [ Ui.move { x = 30, y = 0, z = 0 } ] (smallProfileImage False (Just three)))
                , Ui.inFront (Ui.el [ Ui.move { x = 15, y = multipleProfileImagesY, z = 0 } ] (smallProfileImage False (Just two)))
                , Ui.inFront (smallProfileImage False (Just one))
                , Ui.inFront
                    (Ui.el
                        [ Ui.move { x = 45, y = multipleProfileImagesY, z = 0 }
                        , Ui.background MyUi.background1
                        , Ui.width (Ui.px smallProfileImageSize)
                        , Ui.height (Ui.px smallProfileImageSize)
                        , Ui.Font.center
                        , Ui.Font.bold
                        , Ui.rounded 8
                        , Ui.Font.color MyUi.font3
                        , Ui.Font.size 14
                        , Ui.contentCenterY
                        , MyUi.htmlStyle "white-space" "pre"
                        ]
                        (Ui.text ("+" ++ String.fromInt (List.length rest)))
                    )
                , Ui.alignRight
                ]
                Ui.none


multipleDiscordProfileImages : List ( Discord.Id Discord.UserId, UserColor, Maybe FileHash ) -> Element msg
multipleDiscordProfileImages profileImages =
    case profileImages of
        [] ->
            Ui.none

        [ ( userId, color, single ) ] ->
            discordProfileImage color userId single

        [ one, two ] ->
            Ui.el
                [ Ui.width (Ui.px 40)
                , Ui.height (Ui.px 40)
                , Ui.inFront (Ui.el [ Ui.move { x = 15, y = 15, z = 0 } ] (discordSmallProfileImage two))
                , Ui.inFront (discordSmallProfileImage one)
                ]
                Ui.none

        [ one, two, three ] ->
            Ui.el
                [ Ui.width (Ui.px 55)
                , Ui.height (Ui.px 40)
                , Ui.inFront (Ui.el [ Ui.move { x = 30, y = 0, z = 0 } ] (discordSmallProfileImage three))
                , Ui.inFront (Ui.el [ Ui.move { x = 15, y = 15, z = 0 } ] (discordSmallProfileImage two))
                , Ui.inFront (discordSmallProfileImage one)
                ]
                Ui.none

        [ one, two, three, four ] ->
            Ui.el
                [ Ui.width (Ui.px 70)
                , Ui.height (Ui.px 40)
                , Ui.inFront (Ui.el [ Ui.move { x = 45, y = 15, z = 0 } ] (discordSmallProfileImage four))
                , Ui.inFront (Ui.el [ Ui.move { x = 30, y = 0, z = 0 } ] (discordSmallProfileImage three))
                , Ui.inFront (Ui.el [ Ui.move { x = 15, y = 15, z = 0 } ] (discordSmallProfileImage two))
                , Ui.inFront (discordSmallProfileImage one)
                ]
                Ui.none

        one :: two :: three :: rest ->
            Ui.el
                [ Ui.width (Ui.px 70)
                , Ui.height (Ui.px 40)
                , Ui.inFront (Ui.el [ Ui.move { x = 30, y = 0, z = 0 } ] (discordSmallProfileImage three))
                , Ui.inFront (Ui.el [ Ui.move { x = 15, y = 15, z = 0 } ] (discordSmallProfileImage two))
                , Ui.inFront (discordSmallProfileImage one)
                , Ui.inFront
                    (Ui.el
                        [ Ui.move { x = 45, y = 15, z = 0 }
                        , Ui.background MyUi.background1
                        , Ui.width (Ui.px smallProfileImageSize)
                        , Ui.height (Ui.px smallProfileImageSize)
                        , Ui.Font.center
                        , Ui.Font.bold
                        , Ui.rounded 8
                        , Ui.Font.color MyUi.font3
                        , Ui.Font.size 14
                        , Ui.contentCenterY
                        , MyUi.htmlStyle "white-space" "pre"
                        ]
                        (Ui.text ("+" ++ String.fromInt (List.length rest)))
                    )
                ]
                Ui.none


multipleSlackProfileImages : List SlackFrontendUser -> Element msg
multipleSlackProfileImages profileImages =
    case profileImages of
        [] ->
            Ui.none

        [ single ] ->
            profileImage (Just single)

        [ one, two ] ->
            Ui.el
                [ Ui.width (Ui.px 40)
                , Ui.height (Ui.px 40)
                , Ui.inFront (Ui.el [ Ui.move { x = 15, y = 15, z = 0 } ] (smallProfileImage False (Just two)))
                , Ui.inFront (smallProfileImage False (Just one))
                ]
                Ui.none

        [ one, two, three ] ->
            Ui.el
                [ Ui.width (Ui.px 55)
                , Ui.height (Ui.px 40)
                , Ui.inFront (Ui.el [ Ui.move { x = 30, y = 0, z = 0 } ] (smallProfileImage False (Just three)))
                , Ui.inFront (Ui.el [ Ui.move { x = 15, y = 15, z = 0 } ] (smallProfileImage False (Just two)))
                , Ui.inFront (smallProfileImage False (Just one))
                ]
                Ui.none

        [ one, two, three, four ] ->
            Ui.el
                [ Ui.width (Ui.px 70)
                , Ui.height (Ui.px 40)
                , Ui.inFront (Ui.el [ Ui.move { x = 45, y = 15, z = 0 } ] (smallProfileImage False (Just four)))
                , Ui.inFront (Ui.el [ Ui.move { x = 30, y = 0, z = 0 } ] (smallProfileImage False (Just three)))
                , Ui.inFront (Ui.el [ Ui.move { x = 15, y = 15, z = 0 } ] (smallProfileImage False (Just two)))
                , Ui.inFront (smallProfileImage False (Just one))
                ]
                Ui.none

        one :: two :: three :: rest ->
            Ui.el
                [ Ui.width (Ui.px 70)
                , Ui.height (Ui.px 40)
                , Ui.inFront (Ui.el [ Ui.move { x = 30, y = 0, z = 0 } ] (smallProfileImage False (Just three)))
                , Ui.inFront (Ui.el [ Ui.move { x = 15, y = 15, z = 0 } ] (smallProfileImage False (Just two)))
                , Ui.inFront (smallProfileImage False (Just one))
                , Ui.inFront
                    (Ui.el
                        [ Ui.move { x = 45, y = 15, z = 0 }
                        , Ui.background MyUi.background1
                        , Ui.width (Ui.px smallProfileImageSize)
                        , Ui.height (Ui.px smallProfileImageSize)
                        , Ui.Font.center
                        , Ui.Font.bold
                        , Ui.rounded 8
                        , Ui.Font.color MyUi.font3
                        , Ui.Font.size 14
                        , Ui.contentCenterY
                        , MyUi.htmlStyle "white-space" "pre"
                        ]
                        (Ui.text ("+" ++ String.fromInt (List.length rest)))
                    )
                ]
                Ui.none


discordSmallProfileImage : ( Discord.Id Discord.UserId, UserColor, Maybe FileHash ) -> Element msg
discordSmallProfileImage ( userId, color, maybeFileHash ) =
    Ui.imageLazy
        [ Ui.rounded smallProfileImageRounding
        , Ui.width (Ui.px smallProfileImageSize)
        , Ui.height (Ui.px smallProfileImageSize)
        , Ui.clip
        , MyUi.htmlStyle "outline" ("solid 1px " ++ profileOutlineColor color)
        , MyUi.htmlStyle "outline-offset" "-1px"
        ]
        { source =
            case maybeFileHash of
                Just fileHash ->
                    FileStatus.fileUrl FileStatus.pngContent fileHash

                Nothing ->
                    Discord.defaultUserAvatarUrl (Discord.TwoToNthPower 7) userId
        , description = ""
        , onLoad = Nothing
        }
