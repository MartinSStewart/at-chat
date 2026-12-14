module Evergreen.V428.SafeJson exposing (..)

import Dict
import Evergreen.V428.SafeFloat


type SafeJson
    = JsonString String
    | JsonNumber Evergreen.V428.SafeFloat.SafeFloat
    | JsonBool Bool
    | JsonObject (Dict.Dict String SafeJson)
    | JsonArray (List SafeJson)
    | JsonNull
