module Evergreen.V427.SetViewing exposing (..)

import Evergreen.V427.Discord
import Evergreen.V427.DmChannel
import Evergreen.V427.Id
import Evergreen.V427.Message
import Evergreen.V427.Slack
import Evergreen.V427.UserSession
import SeqDict


type SetViewing
    = ViewDm Evergreen.V427.UserSession.Viewing_DmData (Evergreen.V427.UserSession.ToBeFilledInByBackend Evergreen.V427.DmChannel.LoadedMessages)
    | ViewDmThread Evergreen.V427.UserSession.Viewing_DmThreadData (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ThreadMessageId) (Evergreen.V427.Message.Message Evergreen.V427.Id.ThreadMessageId (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId))))
    | ViewDiscordDm Evergreen.V427.UserSession.Viewing_DiscordDmData (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.Message.Message Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId))))
    | ViewChannel Evergreen.V427.UserSession.Viewing_ChannelData (Evergreen.V427.UserSession.ToBeFilledInByBackend Evergreen.V427.DmChannel.LoadedMessages)
    | ViewChannelThread Evergreen.V427.UserSession.Viewing_ChannelThreadData (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ThreadMessageId) (Evergreen.V427.Message.Message Evergreen.V427.Id.ThreadMessageId (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId))))
    | ViewDiscordChannel Evergreen.V427.UserSession.Viewing_DiscordChannelData (Evergreen.V427.UserSession.ToBeFilledInByBackend (Evergreen.V427.UserSession.ViewDiscordGuildData Evergreen.V427.Id.ChannelMessageId))
    | ViewDiscordChannelThread Evergreen.V427.UserSession.Viewing_DiscordChannelThreadData (Evergreen.V427.UserSession.ToBeFilledInByBackend (Evergreen.V427.UserSession.ViewDiscordGuildData Evergreen.V427.Id.ThreadMessageId))
    | ViewSlackChannel Evergreen.V427.UserSession.Viewing_SlackChannelData (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.Message.Message Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId))))
    | ViewSlackDm Evergreen.V427.UserSession.Viewing_SlackDmData (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.Message.Message Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId))))
    | ViewSlackChannelThread Evergreen.V427.UserSession.Viewing_SlackChannelThreadData (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ThreadMessageId) (Evergreen.V427.Message.Message Evergreen.V427.Id.ThreadMessageId (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId))))
    | ViewSlackDmThread Evergreen.V427.UserSession.Viewing_SlackDmThreadData (Evergreen.V427.UserSession.ToBeFilledInByBackend (SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ThreadMessageId) (Evergreen.V427.Message.Message Evergreen.V427.Id.ThreadMessageId (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId))))
    | StopViewingChannel
    | ViewOverview (Evergreen.V427.UserSession.ToBeFilledInByBackend Evergreen.V427.UserSession.UnreadOverviewData)
