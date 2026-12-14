module Evergreen.V428.SetViewing exposing (..)

import Evergreen.V428.Discord
import Evergreen.V428.DmChannel
import Evergreen.V428.Id
import Evergreen.V428.Message
import Evergreen.V428.Slack
import Evergreen.V428.UserSession
import SeqDict


type SetViewing
    = ViewDm Evergreen.V428.UserSession.Viewing_DmData (Evergreen.V428.UserSession.ToBeFilledInByBackend Evergreen.V428.DmChannel.LoadedMessages)
    | ViewDmThread Evergreen.V428.UserSession.Viewing_DmThreadData (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ThreadMessageId) (Evergreen.V428.Message.Message Evergreen.V428.Id.ThreadMessageId (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId))))
    | ViewDiscordDm Evergreen.V428.UserSession.Viewing_DiscordDmData (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.Message.Message Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId))))
    | ViewChannel Evergreen.V428.UserSession.Viewing_ChannelData (Evergreen.V428.UserSession.ToBeFilledInByBackend Evergreen.V428.DmChannel.LoadedMessages)
    | ViewChannelThread Evergreen.V428.UserSession.Viewing_ChannelThreadData (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ThreadMessageId) (Evergreen.V428.Message.Message Evergreen.V428.Id.ThreadMessageId (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId))))
    | ViewDiscordChannel Evergreen.V428.UserSession.Viewing_DiscordChannelData (Evergreen.V428.UserSession.ToBeFilledInByBackend (Evergreen.V428.UserSession.ViewDiscordGuildData Evergreen.V428.Id.ChannelMessageId))
    | ViewDiscordChannelThread Evergreen.V428.UserSession.Viewing_DiscordChannelThreadData (Evergreen.V428.UserSession.ToBeFilledInByBackend (Evergreen.V428.UserSession.ViewDiscordGuildData Evergreen.V428.Id.ThreadMessageId))
    | ViewSlackChannel Evergreen.V428.UserSession.Viewing_SlackChannelData (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.Message.Message Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId))))
    | ViewSlackDm Evergreen.V428.UserSession.Viewing_SlackDmData (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.Message.Message Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId))))
    | ViewSlackChannelThread Evergreen.V428.UserSession.Viewing_SlackChannelThreadData (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ThreadMessageId) (Evergreen.V428.Message.Message Evergreen.V428.Id.ThreadMessageId (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId))))
    | ViewSlackDmThread Evergreen.V428.UserSession.Viewing_SlackDmThreadData (Evergreen.V428.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ThreadMessageId) (Evergreen.V428.Message.Message Evergreen.V428.Id.ThreadMessageId (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId))))
    | StopViewingChannel
    | ViewOverview (Evergreen.V428.UserSession.ToBeFilledInByBackend Evergreen.V428.UserSession.UnreadOverviewData)
