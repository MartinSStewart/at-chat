module Evergreen.V427.Internal.Model2 exposing (..)

import Evergreen.V427.Internal.Teleport
import Set
import Time


type Msg
    = Tick Time.Posix
    | Teleported Evergreen.V427.Internal.Teleport.Trigger Evergreen.V427.Internal.Teleport.Event


type State
    = State
        { added : Set.Set String
        , rules : List String
        , keyframes : List String
        }
