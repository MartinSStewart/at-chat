module Evergreen.V427.SafeJson exposing (..)

import Dict
import Evergreen.V427.SafeFloat


type SafeJson
    = JsonString String
    | JsonNumber Evergreen.V427.SafeFloat.SafeFloat
    | JsonBool Bool
    | JsonObject (Dict.Dict String SafeJson)
    | JsonArray (List SafeJson)
    | JsonNull
