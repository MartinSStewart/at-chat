module Evergreen.V427.Touch exposing (..)

import Effect.Time
import Evergreen.V427.CssPixels
import Evergreen.V427.NonemptyDict
import Evergreen.V427.Point2d


type ScreenCoordinate
    = ScreenCoordinate Never


type alias Touch =
    { client : Evergreen.V427.Point2d.Point2d Evergreen.V427.CssPixels.CssPixels ScreenCoordinate
    , targetIsTextInput : Bool
    }


type DragTarget
    = Drag_Channel
    | Drag_CallThumbnail
    | Drag_Game


type Drag
    = NoDrag
    | DragStart Effect.Time.Posix (Evergreen.V427.NonemptyDict.NonemptyDict Int Touch)
    | Dragging
        { horizontalStart : Bool
        , touches : Evergreen.V427.NonemptyDict.NonemptyDict Int Touch
        , target : DragTarget
        }
