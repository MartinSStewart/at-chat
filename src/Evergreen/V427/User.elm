module Evergreen.V427.User exposing (..)

import Effect.Time
import Evergreen.V427.CustomEmoji
import Evergreen.V427.Discord
import Evergreen.V427.EmailAddress
import Evergreen.V427.Emoji
import Evergreen.V427.Encryption
import Evergreen.V427.FileStatus
import Evergreen.V427.Id
import Evergreen.V427.LinkedAndOtherDiscordUsers
import Evergreen.V427.Message
import Evergreen.V427.MuteSettings
import Evergreen.V427.NonemptyDict
import Evergreen.V427.OneOrGreater
import Evergreen.V427.Pagination
import Evergreen.V427.PeerToPeer
import Evergreen.V427.PersonName
import Evergreen.V427.RichText
import Evergreen.V427.Slack
import Evergreen.V427.Sticker
import Evergreen.V427.UserAgent
import Evergreen.V427.UserColor
import Evergreen.V427.UserSession
import Evergreen.V427.X25519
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
    = DmChannelLastViewed (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.Id.ThreadRoute
    | DiscordDmChannelLastViewed (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId)
    | NoLastDmViewed


type alias FrontendCurrentUser =
    { name : Evergreen.V427.PersonName.PersonName
    , color : Evergreen.V427.UserColor.UserColor
    , isAdmin : Bool
    , email : Evergreen.V427.EmailAddress.EmailAddress
    , recentLoginEmails : List Effect.Time.Posix
    , lastLogPageViewed : Evergreen.V427.Id.Id Evergreen.V427.Pagination.PageId
    , createdAt : Effect.Time.Posix
    , emailNotifications : EmailNotifications
    , embedVisibility : EmbedVisibility
    , deletedMessageVisibility : DeletedMessageVisibility
    , lastEmailNotification : Effect.Time.Posix
    , lastViewedMessage : SeqDict.SeqDict Evergreen.V427.Id.AnyGuildOrDmId (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId)
    , lastViewedThreadMessage : SeqDict.SeqDict ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId ) (Evergreen.V427.Id.Id Evergreen.V427.Id.ThreadMessageId)
    , lastDmViewed : LastDmViewed
    , lastChannelViewed : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) ( Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId, Evergreen.V427.Id.ThreadRoute )
    , lastDiscordChannelViewed : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) ( Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId, Evergreen.V427.Id.ThreadRoute )
    , lastSlackChannelViewed : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) ( Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId, Evergreen.V427.Id.ThreadRoute )
    , icon : Maybe Evergreen.V427.FileStatus.FileHash
    , notifyOnAllMessages : SeqSet.SeqSet (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId)
    , discordNotifyOnAllMessages : SeqSet.SeqSet (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId)
    , slackNotifyOnAllMessages : SeqSet.SeqSet (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId)
    , directMentions : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.NonemptyDict.NonemptyDict ( Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId, Evergreen.V427.Id.ThreadRoute ) Evergreen.V427.OneOrGreater.OneOrGreater)
    , discordDirectMentions : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.NonemptyDict.NonemptyDict ( Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId, Evergreen.V427.Id.ThreadRoute ) Evergreen.V427.OneOrGreater.OneOrGreater)
    , slackDirectMentions : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) (Evergreen.V427.NonemptyDict.NonemptyDict ( Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId, Evergreen.V427.Id.ThreadRoute ) Evergreen.V427.OneOrGreater.OneOrGreater)
    , lastPushNotification : Maybe Effect.Time.Posix
    , linkDiscordAcknowledgementIsChecked : Bool
    , linkSlackAcknowledgementIsChecked : Bool
    , domainWhitelist : SeqSet.SeqSet Evergreen.V427.RichText.Domain
    , emojiConfig : Evergreen.V427.Emoji.EmojiConfig
    , availableStickers : SeqSet.SeqSet (Evergreen.V427.Id.Id Evergreen.V427.Id.StickerId)
    , availableCustomEmojis : SeqSet.SeqSet (Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId)
    , muteSettings : Evergreen.V427.MuteSettings.Model
    , publicKey : Maybe Evergreen.V427.X25519.PublicKey
    , e2eeRisksAccepted : Bool
    , deleteAccountAt : Maybe Effect.Time.Posix
    , guildOrder : List Evergreen.V427.Id.AnyGuildId
    }


type alias FrontendUser =
    { name : Evergreen.V427.PersonName.PersonName
    , color : Evergreen.V427.UserColor.UserColor
    , icon : Maybe Evergreen.V427.FileStatus.FileHash
    , publicKey : Maybe Evergreen.V427.X25519.PublicKey
    }


type BackendUserStatus
    = DeletedUser
    | UserHasEmail Evergreen.V427.EmailAddress.EmailAddress


type alias BackendUser =
    { name : Evergreen.V427.PersonName.PersonName
    , color : Evergreen.V427.UserColor.UserColor
    , isAdmin : Bool
    , email : BackendUserStatus
    , recentLoginEmails : List Effect.Time.Posix
    , lastLogPageViewed : Evergreen.V427.Id.Id Evergreen.V427.Pagination.PageId
    , createdAt : Effect.Time.Posix
    , emailNotifications : EmailNotifications
    , embedVisibility : EmbedVisibility
    , deletedMessageVisibility : DeletedMessageVisibility
    , lastEmailNotification : Effect.Time.Posix
    , lastViewedMessage : SeqDict.SeqDict Evergreen.V427.Id.AnyGuildOrDmId (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId)
    , lastViewedThreadMessage : SeqDict.SeqDict ( Evergreen.V427.Id.AnyGuildOrDmId, Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId ) (Evergreen.V427.Id.Id Evergreen.V427.Id.ThreadMessageId)
    , lastDmViewed : LastDmViewed
    , lastChannelViewed : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) ( Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId, Evergreen.V427.Id.ThreadRoute )
    , lastDiscordChannelViewed : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) ( Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId, Evergreen.V427.Id.ThreadRoute )
    , lastSlackChannelViewed : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) ( Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId, Evergreen.V427.Id.ThreadRoute )
    , icon : Maybe Evergreen.V427.FileStatus.FileHash
    , notifyOnAllMessages : SeqSet.SeqSet (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId)
    , discordNotifyOnAllMessages : SeqSet.SeqSet (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId)
    , slackNotifyOnAllMessages : SeqSet.SeqSet (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId)
    , directMentions : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.NonemptyDict.NonemptyDict ( Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId, Evergreen.V427.Id.ThreadRoute ) Evergreen.V427.OneOrGreater.OneOrGreater)
    , discordDirectMentions : SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.NonemptyDict.NonemptyDict ( Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId, Evergreen.V427.Id.ThreadRoute ) Evergreen.V427.OneOrGreater.OneOrGreater)
    , slackDirectMentions : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) (Evergreen.V427.NonemptyDict.NonemptyDict ( Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId, Evergreen.V427.Id.ThreadRoute ) Evergreen.V427.OneOrGreater.OneOrGreater)
    , lastPushNotification : Maybe Effect.Time.Posix
    , linkDiscordAcknowledgementIsChecked : Bool
    , linkSlackAcknowledgementIsChecked : Bool
    , domainWhitelist : SeqSet.SeqSet Evergreen.V427.RichText.Domain
    , emojiConfig : Evergreen.V427.Emoji.EmojiConfig
    , availableStickers : SeqSet.SeqSet (Evergreen.V427.Id.Id Evergreen.V427.Id.StickerId)
    , availableCustomEmojis : SeqSet.SeqSet (Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId)
    , muteSettings : Evergreen.V427.MuteSettings.Model
    , publicKey : Maybe Evergreen.V427.X25519.PublicKey
    , e2eeRisksAccepted : Bool
    , deleteAccountAt : Maybe Effect.Time.Posix
    , guildOrder : List Evergreen.V427.Id.AnyGuildId
    }


type alias LocalUser =
    { session : Evergreen.V427.UserSession.UserSession
    , currentlyViewing : Evergreen.V427.UserSession.Viewing
    , user : FrontendCurrentUser
    , otherUsers : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) FrontendUser
    , discordUsers : Evergreen.V427.LinkedAndOtherDiscordUsers.LinkedAndOtherDiscordUsers
    , slackUsers : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) Evergreen.V427.UserSession.SlackFrontendUser
    , linkedSlackUsers : SeqDict.SeqDict (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId)
    , slackUsersNeedingAuth : SeqSet.SeqSet (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId)
    , timezone : Effect.Time.Zone
    , userAgent : Evergreen.V427.UserAgent.UserAgent
    , devicePixelRatio : Float
    , safeAreaInsetTop : Int
    , safeAreaInsetBottom : Int
    , stickers : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.StickerId) Evergreen.V427.Sticker.StickerData
    , customEmojis : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId) Evergreen.V427.CustomEmoji.CustomEmojiData
    , emojiData : Maybe Evergreen.V427.Emoji.CachedEmojiData
    , decryptedMessages : SeqDict.SeqDict Evergreen.V427.Encryption.BytesHash (Result () (Evergreen.V427.Message.MessageContent (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId)))
    , peerToPeer : Evergreen.V427.PeerToPeer.Model
    }
