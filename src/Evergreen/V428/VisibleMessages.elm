module Evergreen.V428.VisibleMessages exposing (..)

import Evergreen.V428.Id


type alias VisibleMessages messageId =
    { oldest : Evergreen.V428.Id.Id messageId
    , count : Int
    , loadingMessages : Bool
    }


type PageRequest messageId
    = PageBefore (Evergreen.V428.Id.Id messageId)
    | PageFrom (Evergreen.V428.Id.Id messageId)
