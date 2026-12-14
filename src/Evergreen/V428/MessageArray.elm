module Evergreen.V428.MessageArray exposing (..)

import Array
import Evergreen.V428.Message


type alias Run messageId userId channelId =
    { start : Int
    , values : Array.Array (Evergreen.V428.Message.Message messageId userId channelId)
    }


type MessageArray messageId userId channelId
    = MessageArray
        { start : Int
        , end : Int
        , runs : Array.Array (Run messageId userId channelId)
        }
