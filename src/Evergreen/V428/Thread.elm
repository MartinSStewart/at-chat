module Evergreen.V428.Thread exposing (..)

import Date
import Effect.Time
import Evergreen.V428.Discord
import Evergreen.V428.Drawing
import Evergreen.V428.Id
import Evergreen.V428.IdArray
import Evergreen.V428.Message
import Evergreen.V428.MessageArray
import Evergreen.V428.OneToOne
import Evergreen.V428.Slack
import Evergreen.V428.VisibleMessages
import SeqDict


type alias FrontendThread =
    { messages : Evergreen.V428.MessageArray.MessageArray Evergreen.V428.Id.ThreadMessageId (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId)
    , visibleMessages : Evergreen.V428.VisibleMessages.VisibleMessages Evergreen.V428.Id.ThreadMessageId
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V428.Drawing.Drawing (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId))
    }


type alias LastTypedAt channelId =
    { channelId : channelId
    , threadRoute : Evergreen.V428.Id.ThreadRouteWithMaybeMessage
    , time : Effect.Time.Posix
    }


type alias DiscordFrontendThread =
    { messages : Evergreen.V428.MessageArray.MessageArray Evergreen.V428.Id.ThreadMessageId (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId)
    , visibleMessages : Evergreen.V428.VisibleMessages.VisibleMessages Evergreen.V428.Id.ThreadMessageId
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V428.Drawing.Drawing (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId))
    }


type alias FrontendGenericThread userId channelId =
    { messages : Evergreen.V428.MessageArray.MessageArray Evergreen.V428.Id.ThreadMessageId userId channelId
    , visibleMessages : Evergreen.V428.VisibleMessages.VisibleMessages Evergreen.V428.Id.ThreadMessageId
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V428.Drawing.Drawing userId)
    }


type alias SlackFrontendThread =
    FrontendGenericThread (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId)


type alias BackendThread =
    { messages : Evergreen.V428.IdArray.IdArray Evergreen.V428.Id.ThreadMessageId (Evergreen.V428.Message.Message Evergreen.V428.Id.ThreadMessageId (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId))
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V428.Drawing.Drawing (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId))
    }


type alias DiscordBackendThread =
    { messages : Evergreen.V428.IdArray.IdArray Evergreen.V428.Id.ThreadMessageId (Evergreen.V428.Message.Message Evergreen.V428.Id.ThreadMessageId (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId))
    , linkedMessageIds : Evergreen.V428.OneToOne.OneToOne (Evergreen.V428.Discord.Id Evergreen.V428.Discord.MessageId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ThreadMessageId)
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V428.Drawing.Drawing (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId))
    }


type alias SlackBackendThread =
    { messages : Evergreen.V428.IdArray.IdArray Evergreen.V428.Id.ThreadMessageId (Evergreen.V428.Message.Message Evergreen.V428.Id.ThreadMessageId (Evergreen.V428.Slack.Id Evergreen.V428.Slack.UserId) (Evergreen.V428.Slack.Id Evergreen.V428.Slack.ChannelId))
    , linkedMessageIds : Evergreen.V428.OneToOne.OneToOne (Evergreen.V428.Slack.Id Evergreen.V428.Slack.MessageId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ThreadMessageId)
    }
