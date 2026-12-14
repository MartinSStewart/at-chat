module Evergreen.V428.DmChannel exposing (..)

import Date
import Effect.Time
import Evergreen.V428.Discord
import Evergreen.V428.Drawing
import Evergreen.V428.Game
import Evergreen.V428.Id
import Evergreen.V428.IdArray
import Evergreen.V428.Message
import Evergreen.V428.MessageArray
import Evergreen.V428.NonemptyDict
import Evergreen.V428.OneToOne
import Evergreen.V428.SessionIdHash
import Evergreen.V428.Thread
import Evergreen.V428.VisibleMessages
import SeqDict


type alias E2eeEnabledData =
    { enabledAt : Effect.Time.Posix
    , requestedBy : ( Evergreen.V428.Id.Id Evergreen.V428.Id.UserId, Evergreen.V428.SessionIdHash.SessionIdHash )
    }


type E2eeStatus
    = E2eeDisabled (Maybe ( Evergreen.V428.Id.Id Evergreen.V428.Id.UserId, Effect.Time.Posix ))
    | E2eeRequestedBy ( Evergreen.V428.Id.Id Evergreen.V428.Id.UserId, Evergreen.V428.SessionIdHash.SessionIdHash )
    | E2eeDeclinedBy (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    | E2eeEnabled E2eeEnabledData


type alias FrontendDmChannel =
    { messages : Evergreen.V428.MessageArray.MessageArray Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId)
    , visibleMessages : Evergreen.V428.VisibleMessages.VisibleMessages Evergreen.V428.Id.ChannelMessageId
    , lastTypedAt :
        SeqDict.SeqDict
            (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
            { threadRoute : Evergreen.V428.Id.ThreadRouteWithMaybeMessage
            , time : Effect.Time.Posix
            }
    , threads : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.Thread.FrontendThread
    , games : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.Game.MatchData
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V428.Drawing.Drawing (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId))
    , e2ee : E2eeStatus
    }


type alias DiscordFrontendDmChannel =
    { messages : Evergreen.V428.MessageArray.MessageArray Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId)
    , visibleMessages : Evergreen.V428.VisibleMessages.VisibleMessages Evergreen.V428.Id.ChannelMessageId
    , lastTypedAt :
        SeqDict.SeqDict
            (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
            { time : Effect.Time.Posix
            , messageIndex : Maybe (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId)
            }
    , members :
        Evergreen.V428.NonemptyDict.NonemptyDict
            (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
            { messagesSent : Int
            }
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V428.Drawing.Drawing (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId))
    }


type alias LoadedMessages =
    { messages : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.Message.Message Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId))
    , repliedToMatches : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.Game.LoadedMatch
    }


type alias BackendDmChannel =
    { messages : Evergreen.V428.IdArray.IdArray Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Message.Message Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId))
    , lastTypedAt :
        SeqDict.SeqDict
            (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
            { threadRoute : Evergreen.V428.Id.ThreadRouteWithMaybeMessage
            , time : Effect.Time.Posix
            }
    , threads : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.Thread.BackendThread
    , games : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.Game.BackendGameData
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V428.Drawing.Drawing (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId))
    , e2ee : E2eeStatus
    }


type alias DiscordDmChannel =
    { messages : Evergreen.V428.IdArray.IdArray Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Message.Message Evergreen.V428.Id.ChannelMessageId (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId))
    , lastTypedAt :
        SeqDict.SeqDict
            (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
            { time : Effect.Time.Posix
            , messageIndex : Maybe (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId)
            }
    , linkedMessageIds : Evergreen.V428.OneToOne.OneToOne (Evergreen.V428.Discord.Id Evergreen.V428.Discord.MessageId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId)
    , members :
        Evergreen.V428.NonemptyDict.NonemptyDict
            (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
            { messagesSent : Int
            }
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V428.Drawing.Drawing (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId))
    }
