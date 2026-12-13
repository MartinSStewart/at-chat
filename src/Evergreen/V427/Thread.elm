module Evergreen.V427.Thread exposing (..)

import Date
import Effect.Time
import Evergreen.V427.Discord
import Evergreen.V427.Drawing
import Evergreen.V427.Id
import Evergreen.V427.IdArray
import Evergreen.V427.Message
import Evergreen.V427.MessageArray
import Evergreen.V427.OneToOne
import Evergreen.V427.Slack
import Evergreen.V427.VisibleMessages
import SeqDict


type alias FrontendThread =
    { messages : Evergreen.V427.MessageArray.MessageArray Evergreen.V427.Id.ThreadMessageId (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId)
    , visibleMessages : Evergreen.V427.VisibleMessages.VisibleMessages Evergreen.V427.Id.ThreadMessageId
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V427.Drawing.Drawing (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId))
    }


type alias LastTypedAt channelId =
    { channelId : channelId
    , threadRoute : Evergreen.V427.Id.ThreadRouteWithMaybeMessage
    , time : Effect.Time.Posix
    }


type alias DiscordFrontendThread =
    { messages : Evergreen.V427.MessageArray.MessageArray Evergreen.V427.Id.ThreadMessageId (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId)
    , visibleMessages : Evergreen.V427.VisibleMessages.VisibleMessages Evergreen.V427.Id.ThreadMessageId
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V427.Drawing.Drawing (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId))
    }


type alias FrontendGenericThread userId channelId =
    { messages : Evergreen.V427.MessageArray.MessageArray Evergreen.V427.Id.ThreadMessageId userId channelId
    , visibleMessages : Evergreen.V427.VisibleMessages.VisibleMessages Evergreen.V427.Id.ThreadMessageId
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V427.Drawing.Drawing userId)
    }


type alias SlackFrontendThread =
    FrontendGenericThread (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId)


type alias BackendThread =
    { messages : Evergreen.V427.IdArray.IdArray Evergreen.V427.Id.ThreadMessageId (Evergreen.V427.Message.Message Evergreen.V427.Id.ThreadMessageId (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId))
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V427.Drawing.Drawing (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId))
    }


type alias DiscordBackendThread =
    { messages : Evergreen.V427.IdArray.IdArray Evergreen.V427.Id.ThreadMessageId (Evergreen.V427.Message.Message Evergreen.V427.Id.ThreadMessageId (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId))
    , linkedMessageIds : Evergreen.V427.OneToOne.OneToOne (Evergreen.V427.Discord.Id Evergreen.V427.Discord.MessageId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ThreadMessageId)
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V427.Drawing.Drawing (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId))
    }


type alias SlackBackendThread =
    { messages : Evergreen.V427.IdArray.IdArray Evergreen.V427.Id.ThreadMessageId (Evergreen.V427.Message.Message Evergreen.V427.Id.ThreadMessageId (Evergreen.V427.Slack.Id Evergreen.V427.Slack.UserId) (Evergreen.V427.Slack.Id Evergreen.V427.Slack.ChannelId))
    , linkedMessageIds : Evergreen.V427.OneToOne.OneToOne (Evergreen.V427.Slack.Id Evergreen.V427.Slack.MessageId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ThreadMessageId)
    }
