module Evergreen.V428.User exposing (..)

import Effect.Time
import Evergreen.V428.CustomEmoji
import Evergreen.V428.Discord
import Evergreen.V428.EmailAddress
import Evergreen.V428.Emoji
import Evergreen.V428.Encryption
import Evergreen.V428.FileStatus
import Evergreen.V428.Id
import Evergreen.V428.LinkedAndOtherDiscordUsers
import Evergreen.V428.Message
import Evergreen.V428.MuteSettings
import Evergreen.V428.NonemptyDict
import Evergreen.V428.OneOrGreater
import Evergreen.V428.Pagination
import Evergreen.V428.PeerToPeer
import Evergreen.V428.PersonName
import Evergreen.V428.RichText
import Evergreen.V428.Slack
import Evergreen.V428.Sticker
import Evergreen.V428.UserAgent
import Evergreen.V428.UserColor
import Evergreen.V428.UserSession
import Evergreen.V428.X25519
import SeqDict
import SeqSet


type EmailNotifications
    = NeverNotifyMe
    | NotifyMeWhenMentioned


type EmbedVisibility
    = ShowEmbeds
    | HideEmbeds


type DeletedMessageVisibility
    = ShowDeletedMessages
    | HideDeletedMessages


type NotificationLevel
    = NotifyOnEveryMessage
    | NotifyOnMention


type LastDmViewed
    = DmChannelLastViewed (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.Id.ThreadRoute
    | DiscordDmChannelLastViewed (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId)
    | NoLastDmViewed


type alias FrontendCurrentUser =
    { name : Evergreen.V428.PersonName.PersonName
    , color : Evergreen.V428.UserColor.UserColor
    , isAdmin : Bool
    , email : Evergreen.V428.EmailAddress.EmailAddress
    , recentLoginEmails : List Effect.Time.Posix
    , lastLogPageViewed : Evergreen.V428.Id.Id Evergreen.V428.Pagination.PageId
    , createdAt : Effect.Time.Posix
    , emailNotifications : EmailNotifications
    , embedVisibility : EmbedVisibility
    , deletedMessageVisibility : DeletedMessageVisibility
    , lastEmailNotification : Effect.Time.Posix
    , lastViewedMessage : SeqDict.SeqDict Evergreen.V428.Id.AnyGuildOrDmId (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId)
    , lastViewedThreadMessage : SeqDict.SeqDict ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId ) (Evergreen.V428.Id.Id Evergreen.V428.Id.ThreadMessageId)
    , lastDmViewed : LastDmViewed
    , lastChannelViewed : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) ( Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId, Evergreen.V428.Id.ThreadRoute )
    , lastDiscordChannelViewed : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) ( Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId, Evergreen.V428.Id.ThreadRoute )
    , lastSlackChannelViewed : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) ( Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId, Evergreen.V428.Id.ThreadRoute )
    , icon : Maybe Evergreen.V428.FileStatus.FileHash
    , notifyOnAllMessages : SeqSet.SeqSet (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId)
    , discordNotifyOnAllMessages : SeqSet.SeqSet (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId)
    , slackNotifyOnAllMessages : SeqSet.SeqSet (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId)
    , directMentions : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.NonemptyDict.NonemptyDict ( Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId, Evergreen.V428.Id.ThreadRoute ) Evergreen.V428.OneOrGreater.OneOrGreater)
    , discordDirectMentions : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.NonemptyDict.NonemptyDict ( Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId, Evergreen.V428.Id.ThreadRoute ) Evergreen.V428.OneOrGreater.OneOrGreater)
    , slackDirectMentions : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) (Evergreen.V428.NonemptyDict.NonemptyDict ( Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId, Evergreen.V428.Id.ThreadRoute ) Evergreen.V428.OneOrGreater.OneOrGreater)
    , lastPushNotification : Maybe Effect.Time.Posix
    , linkDiscordAcknowledgementIsChecked : Bool
    , linkSlackAcknowledgementIsChecked : Bool
    , domainWhitelist : SeqSet.SeqSet Evergreen.V428.RichText.Domain
    , emojiConfig : Evergreen.V428.Emoji.EmojiConfig
    , availableStickers : SeqSet.SeqSet (Evergreen.V428.Id.Id Evergreen.V428.Id.StickerId)
    , availableCustomEmojis : SeqSet.SeqSet (Evergreen.V428.Id.Id Evergreen.V428.Id.CustomEmojiId)
    , muteSettings : Evergreen.V428.MuteSettings.Model
    , publicKey : Maybe Evergreen.V428.X25519.PublicKey
    , e2eeRisksAccepted : Bool
    , deleteAccountAt : Maybe Effect.Time.Posix
    , guildOrder : List Evergreen.V428.Id.AnyGuildId
    }


type alias FrontendUser =
    { name : Evergreen.V428.PersonName.PersonName
    , color : Evergreen.V428.UserColor.UserColor
    , icon : Maybe Evergreen.V428.FileStatus.FileHash
    , publicKey : Maybe Evergreen.V428.X25519.PublicKey
    }


type BackendUserStatus
    = DeletedUser
    | UserHasEmail Evergreen.V428.EmailAddress.EmailAddress


type alias BackendUser =
    { name : Evergreen.V428.PersonName.PersonName
    , color : Evergreen.V428.UserColor.UserColor
    , isAdmin : Bool
    , email : BackendUserStatus
    , recentLoginEmails : List Effect.Time.Posix
    , lastLogPageViewed : Evergreen.V428.Id.Id Evergreen.V428.Pagination.PageId
    , createdAt : Effect.Time.Posix
    , emailNotifications : EmailNotifications
    , embedVisibility : EmbedVisibility
    , deletedMessageVisibility : DeletedMessageVisibility
    , lastEmailNotification : Effect.Time.Posix
    , lastViewedMessage : SeqDict.SeqDict Evergreen.V428.Id.AnyGuildOrDmId (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId)
    , lastViewedThreadMessage : SeqDict.SeqDict ( Evergreen.V428.Id.AnyGuildOrDmId, Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId ) (Evergreen.V428.Id.Id Evergreen.V428.Id.ThreadMessageId)
    , lastDmViewed : LastDmViewed
    , lastChannelViewed : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) ( Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId, Evergreen.V428.Id.ThreadRoute )
    , lastDiscordChannelViewed : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) ( Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId, Evergreen.V428.Id.ThreadRoute )
    , lastSlackChannelViewed : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) ( Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId, Evergreen.V428.Id.ThreadRoute )
    , icon : Maybe Evergreen.V428.FileStatus.FileHash
    , notifyOnAllMessages : SeqSet.SeqSet (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId)
    , discordNotifyOnAllMessages : SeqSet.SeqSet (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId)
    , slackNotifyOnAllMessages : SeqSet.SeqSet (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId)
    , directMentions : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.NonemptyDict.NonemptyDict ( Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId, Evergreen.V428.Id.ThreadRoute ) Evergreen.V428.OneOrGreater.OneOrGreater)
    , discordDirectMentions : SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.NonemptyDict.NonemptyDict ( Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId, Evergreen.V428.Id.ThreadRoute ) Evergreen.V428.OneOrGreater.OneOrGreater)
    , slackDirectMentions : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) (Evergreen.V428.NonemptyDict.NonemptyDict ( Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId, Evergreen.V428.Id.ThreadRoute ) Evergreen.V428.OneOrGreater.OneOrGreater)
    , lastPushNotification : Maybe Effect.Time.Posix
    , linkDiscordAcknowledgementIsChecked : Bool
    , linkSlackAcknowledgementIsChecked : Bool
    , domainWhitelist : SeqSet.SeqSet Evergreen.V428.RichText.Domain
    , emojiConfig : Evergreen.V428.Emoji.EmojiConfig
    , availableStickers : SeqSet.SeqSet (Evergreen.V428.Id.Id Evergreen.V428.Id.StickerId)
    , availableCustomEmojis : SeqSet.SeqSet (Evergreen.V428.Id.Id Evergreen.V428.Id.CustomEmojiId)
    , muteSettings : Evergreen.V428.MuteSettings.Model
    , publicKey : Maybe Evergreen.V428.X25519.PublicKey
    , e2eeRisksAccepted : Bool
    , deleteAccountAt : Maybe Effect.Time.Posix
    , guildOrder : List Evergreen.V428.Id.AnyGuildId
    }


type alias LocalUser =
    { session : Evergreen.V428.UserSession.UserSession
    , currentlyViewing : Evergreen.V428.UserSession.Viewing
    , user : FrontendCurrentUser
    , otherUsers : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) FrontendUser
    , discordUsers : Evergreen.V428.LinkedAndOtherDiscordUsers.LinkedAndOtherDiscordUsers
    , slackUsers : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) Evergreen.V428.UserSession.SlackFrontendUser
    , linkedSlackUsers : SeqDict.SeqDict (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId)
    , slackUsersNeedingAuth : SeqSet.SeqSet (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId)
    , timezone : Effect.Time.Zone
    , userAgent : Evergreen.V428.UserAgent.UserAgent
    , devicePixelRatio : Float
    , safeAreaInsetTop : Int
    , safeAreaInsetBottom : Int
    , stickers : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.StickerId) Evergreen.V428.Sticker.StickerData
    , customEmojis : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.CustomEmojiId) Evergreen.V428.CustomEmoji.CustomEmojiData
    , emojiData : Maybe Evergreen.V428.Emoji.CachedEmojiData
    , decryptedMessages : SeqDict.SeqDict Evergreen.V428.Encryption.BytesHash (Result () (Evergreen.V428.Message.MessageContent (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId)))
    , peerToPeer : Evergreen.V428.PeerToPeer.Model
    }
