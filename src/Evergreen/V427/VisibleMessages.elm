module Evergreen.V427.VisibleMessages exposing (..)

import Evergreen.V427.Id


type alias VisibleMessages messageId =
    { oldest : Evergreen.V427.Id.Id messageId
    , count : Int
    , loadingMessages : Bool
    }


type PageRequest messageId
    = PageBefore (Evergreen.V427.Id.Id messageId)
    | PageFrom (Evergreen.V427.Id.Id messageId)
