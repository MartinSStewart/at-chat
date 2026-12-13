module Evergreen.V427.DmChannel exposing (..)

import Date
import Effect.Time
import Evergreen.V427.Discord
import Evergreen.V427.Drawing
import Evergreen.V427.Game
import Evergreen.V427.Id
import Evergreen.V427.IdArray
import Evergreen.V427.Message
import Evergreen.V427.MessageArray
import Evergreen.V427.NonemptyDict
import Evergreen.V427.OneToOne
import Evergreen.V427.SessionIdHash
import Evergreen.V427.Thread
import Evergreen.V427.VisibleMessages
import SeqDict


type alias E2eeEnabledData =
    { enabledAt : Effect.Time.Posix
    , requestedBy : ( Evergreen.V427.Id.Id Evergreen.V427.Id.UserId, Evergreen.V427.SessionIdHash.SessionIdHash )
    }


type E2eeStatus
    = E2eeDisabled (Maybe ( Evergreen.V427.Id.Id Evergreen.V427.Id.UserId, Effect.Time.Posix ))
    | E2eeRequestedBy ( Evergreen.V427.Id.Id Evergreen.V427.Id.UserId, Evergreen.V427.SessionIdHash.SessionIdHash )
    | E2eeDeclinedBy (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    | E2eeEnabled E2eeEnabledData


type alias FrontendDmChannel =
    { messages : Evergreen.V427.MessageArray.MessageArray Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId)
    , visibleMessages : Evergreen.V427.VisibleMessages.VisibleMessages Evergreen.V427.Id.ChannelMessageId
    , lastTypedAt :
        SeqDict.SeqDict
            (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
            { threadRoute : Evergreen.V427.Id.ThreadRouteWithMaybeMessage
            , time : Effect.Time.Posix
            }
    , threads : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.Thread.FrontendThread
    , games : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.Game.MatchData
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V427.Drawing.Drawing (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId))
    , e2ee : E2eeStatus
    }


type alias DiscordFrontendDmChannel =
    { messages : Evergreen.V427.MessageArray.MessageArray Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId)
    , visibleMessages : Evergreen.V427.VisibleMessages.VisibleMessages Evergreen.V427.Id.ChannelMessageId
    , lastTypedAt :
        SeqDict.SeqDict
            (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
            { time : Effect.Time.Posix
            , messageIndex : Maybe (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId)
            }
    , members :
        Evergreen.V427.NonemptyDict.NonemptyDict
            (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
            { messagesSent : Int
            }
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V427.Drawing.Drawing (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId))
    }


type alias LoadedMessages =
    { messages : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.Message.Message Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId))
    , repliedToMatches : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.Game.LoadedMatch
    }


type alias BackendDmChannel =
    { messages : Evergreen.V427.IdArray.IdArray Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Message.Message Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId))
    , lastTypedAt :
        SeqDict.SeqDict
            (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
            { threadRoute : Evergreen.V427.Id.ThreadRouteWithMaybeMessage
            , time : Effect.Time.Posix
            }
    , threads : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.Thread.BackendThread
    , games : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.Game.BackendGameData
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V427.Drawing.Drawing (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId))
    , e2ee : E2eeStatus
    }


type alias DiscordDmChannel =
    { messages : Evergreen.V427.IdArray.IdArray Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Message.Message Evergreen.V427.Id.ChannelMessageId (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId))
    , lastTypedAt :
        SeqDict.SeqDict
            (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
            { time : Effect.Time.Posix
            , messageIndex : Maybe (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId)
            }
    , linkedMessageIds : Evergreen.V427.OneToOne.OneToOne (Evergreen.V427.Discord.Id Evergreen.V427.Discord.MessageId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId)
    , members :
        Evergreen.V427.NonemptyDict.NonemptyDict
            (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
            { messagesSent : Int
            }
    , dateDividerDrawings : SeqDict.SeqDict Date.Date (Evergreen.V427.Drawing.Drawing (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId))
    }
