module Evergreen.V427.Log exposing (..)

import Effect.Http
import Evergreen.V427.Discord
import Evergreen.V427.EmailAddress
import Evergreen.V427.Emoji
import Evergreen.V427.Id
import Evergreen.V427.Postmark
import Evergreen.V427.Slack
import List.Nonempty


type Log
    = LoginEmail (Result Evergreen.V427.Postmark.SendEmailError ()) Evergreen.V427.EmailAddress.EmailAddress
    | FailedToSendNotificationEmail Evergreen.V427.Postmark.SendEmailError Evergreen.V427.EmailAddress.EmailAddress
    | LoginsRateLimited (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    | ChangedUsers (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    | SendLogErrorEmailFailed Evergreen.V427.Postmark.SendEmailError Evergreen.V427.EmailAddress.EmailAddress
    | PushNotificationError (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Effect.Http.Error
    | FailedToDeleteDiscordGuildMessage (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.Id.ThreadRouteWithMessage (Evergreen.V427.Discord.Id Evergreen.V427.Discord.MessageId) Evergreen.V427.Discord.HttpError
    | FailedToDeleteDiscordDmMessage (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.MessageId) Evergreen.V427.Discord.HttpError
    | FailedToEditDiscordGuildMessage (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.Id.ThreadRouteWithMessage (Evergreen.V427.Discord.Id Evergreen.V427.Discord.MessageId) Evergreen.V427.Discord.HttpError
    | FailedToEditDiscordDmMessage (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.MessageId) Evergreen.V427.Discord.HttpError
    | FailedToAddReactionToDiscordGuildMessage (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.Id.ThreadRouteWithMessage (Evergreen.V427.Discord.Id Evergreen.V427.Discord.MessageId) Evergreen.V427.Emoji.EmojiOrCustomEmoji Evergreen.V427.Discord.HttpError
    | FailedToAddReactionToDiscordDmMessage (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.MessageId) Evergreen.V427.Emoji.EmojiOrCustomEmoji Evergreen.V427.Discord.HttpError
    | FailedToRemoveReactionToDiscordGuildMessage (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.Id.ThreadRouteWithMessage (Evergreen.V427.Discord.Id Evergreen.V427.Discord.MessageId) Evergreen.V427.Emoji.EmojiOrCustomEmoji Evergreen.V427.Discord.HttpError
    | FailedToRemoveReactionToDiscordDmMessage (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.MessageId) Evergreen.V427.Emoji.EmojiOrCustomEmoji Evergreen.V427.Discord.HttpError
    | FailedToLoadDiscordUserData (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) Evergreen.V427.Discord.HttpError
    | FailedToSendDiscordGuildMessage (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.Id.ThreadRouteWithMaybeMessage Evergreen.V427.Discord.HttpError
    | FailedToSendDiscordDmMessage (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.PrivateChannelId) Evergreen.V427.Discord.HttpError
    | FailedToGetDiscordUserAvatars Evergreen.V427.Discord.HttpError
    | FailedToParseDiscordWebsocket (Maybe String) String
    | FailedToGetDataForJoinedOrCreatedDiscordGuild (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) Evergreen.V427.Discord.HttpError
    | FailedToReloadDiscordGuild (Evergreen.V427.Discord.Id Evergreen.V427.Discord.GuildId) Evergreen.V427.Discord.HttpError
    | EmptyDiscordMessage String
    | FailedToLoadDiscordGuildStickers (List.Nonempty.Nonempty ( Evergreen.V427.Id.Id Evergreen.V427.Id.StickerId, Effect.Http.Error )) Int
    | FailedToLoadDiscordStandardStickerPacks Evergreen.V427.Discord.HttpError
    | FailedToLoadDiscordGuildCustomEmojis (List.Nonempty.Nonempty ( Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId, Effect.Http.Error )) Int
    | FailedToGenerateScheduledBackup Effect.Http.Error Int
    | FailedToRegenerateServerSecret Effect.Http.Error
    | FailedToDeleteOrphanedFiles Effect.Http.Error
    | FailedToLoadSlackConversations (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) Evergreen.V427.Slack.HttpError
    | FailedToLoadSlackCustomEmojis (Evergreen.V427.Slack.Id Evergreen.V427.Slack.TeamId) (List.Nonempty.Nonempty ( Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId, Effect.Http.Error )) Int
    | FailedToSendSlackMessage Evergreen.V427.Id.SlackGuildOrDmId Evergreen.V427.Slack.HttpError
    | FailedToChangeSlackReaction Evergreen.V427.Id.SlackGuildOrDmId Evergreen.V427.Slack.HttpError
    | FailedToDeleteSlackMessage Evergreen.V427.Id.SlackGuildOrDmId Evergreen.V427.Slack.HttpError
    | FailedToEditSlackMessage Evergreen.V427.Id.SlackGuildOrDmId Evergreen.V427.Slack.HttpError
    | ReceivedTypeThatIsAlwaysInvalid
    | DeletedLog
