module Evergreen.V428.Log exposing (..)

import Effect.Http
import Evergreen.V428.Discord
import Evergreen.V428.EmailAddress
import Evergreen.V428.Emoji
import Evergreen.V428.Id
import Evergreen.V428.Postmark
import Evergreen.V428.Slack
import List.Nonempty


type Log
    = LoginEmail (Result Evergreen.V428.Postmark.SendEmailError ()) Evergreen.V428.EmailAddress.EmailAddress
    | FailedToSendNotificationEmail Evergreen.V428.Postmark.SendEmailError Evergreen.V428.EmailAddress.EmailAddress
    | LoginsRateLimited (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    | ChangedUsers (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    | SendLogErrorEmailFailed Evergreen.V428.Postmark.SendEmailError Evergreen.V428.EmailAddress.EmailAddress
    | PushNotificationError (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Effect.Http.Error
    | FailedToDeleteDiscordGuildMessage (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.Id.ThreadRouteWithMessage (Evergreen.V428.Discord.Id Evergreen.V428.Discord.MessageId) Evergreen.V428.Discord.HttpError
    | FailedToDeleteDiscordDmMessage (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.MessageId) Evergreen.V428.Discord.HttpError
    | FailedToEditDiscordGuildMessage (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.Id.ThreadRouteWithMessage (Evergreen.V428.Discord.Id Evergreen.V428.Discord.MessageId) Evergreen.V428.Discord.HttpError
    | FailedToEditDiscordDmMessage (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.MessageId) Evergreen.V428.Discord.HttpError
    | FailedToAddReactionToDiscordGuildMessage (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.Id.ThreadRouteWithMessage (Evergreen.V428.Discord.Id Evergreen.V428.Discord.MessageId) Evergreen.V428.Emoji.EmojiOrCustomEmoji Evergreen.V428.Discord.HttpError
    | FailedToAddReactionToDiscordDmMessage (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.MessageId) Evergreen.V428.Emoji.EmojiOrCustomEmoji Evergreen.V428.Discord.HttpError
    | FailedToRemoveReactionToDiscordGuildMessage (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.Id.ThreadRouteWithMessage (Evergreen.V428.Discord.Id Evergreen.V428.Discord.MessageId) Evergreen.V428.Emoji.EmojiOrCustomEmoji Evergreen.V428.Discord.HttpError
    | FailedToRemoveReactionToDiscordDmMessage (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.MessageId) Evergreen.V428.Emoji.EmojiOrCustomEmoji Evergreen.V428.Discord.HttpError
    | FailedToLoadDiscordUserData (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) Evergreen.V428.Discord.HttpError
    | FailedToSendDiscordGuildMessage (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.Id.ThreadRouteWithMaybeMessage Evergreen.V428.Discord.HttpError
    | FailedToSendDiscordDmMessage (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.PrivateChannelId) Evergreen.V428.Discord.HttpError
    | FailedToGetDiscordUserAvatars Evergreen.V428.Discord.HttpError
    | FailedToParseDiscordWebsocket (Maybe String) String
    | FailedToGetDataForJoinedOrCreatedDiscordGuild (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) Evergreen.V428.Discord.HttpError
    | FailedToReloadDiscordGuild (Evergreen.V428.Discord.Id Evergreen.V428.Discord.GuildId) Evergreen.V428.Discord.HttpError
    | EmptyDiscordMessage String
    | FailedToLoadDiscordGuildStickers (List.Nonempty.Nonempty ( Evergreen.V428.Id.Id Evergreen.V428.Id.StickerId, Effect.Http.Error )) Int
    | FailedToLoadDiscordStandardStickerPacks Evergreen.V428.Discord.HttpError
    | FailedToLoadDiscordGuildCustomEmojis (List.Nonempty.Nonempty ( Evergreen.V428.Id.Id Evergreen.V428.Id.CustomEmojiId, Effect.Http.Error )) Int
    | FailedToGenerateScheduledBackup Effect.Http.Error Int
    | FailedToRegenerateServerSecret Effect.Http.Error
    | FailedToDeleteOrphanedFiles Effect.Http.Error
    | FailedToLoadSlackConversations (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) Evergreen.V428.Slack.HttpError
    | FailedToLoadSlackCustomEmojis (Evergreen.V428.Slack.Id Evergreen.V428.Slack.TeamId) (List.Nonempty.Nonempty ( Evergreen.V428.Id.Id Evergreen.V428.Id.CustomEmojiId, Effect.Http.Error )) Int
    | FailedToSendSlackMessage Evergreen.V428.Id.SlackGuildOrDmId Evergreen.V428.Slack.HttpError
    | FailedToChangeSlackReaction Evergreen.V428.Id.SlackGuildOrDmId Evergreen.V428.Slack.HttpError
    | FailedToDeleteSlackMessage Evergreen.V428.Id.SlackGuildOrDmId Evergreen.V428.Slack.HttpError
    | FailedToEditSlackMessage Evergreen.V428.Id.SlackGuildOrDmId Evergreen.V428.Slack.HttpError
    | ReceivedTypeThatIsAlwaysInvalid
    | DeletedLog
