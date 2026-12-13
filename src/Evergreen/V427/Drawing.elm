module Evergreen.V427.Drawing exposing (..)

import Date
import Evergreen.V427.CssPixels
import Evergreen.V427.FileStatus
import Evergreen.V427.Id
import Evergreen.V427.Point2d
import Evergreen.V427.SafeFloat
import Evergreen.V427.Touch
import List.Nonempty
import SeqDict


type Msg
    = PointerDown Float Float
    | PointerMoved Float Float
    | PointerUp
    | PressedUndo
    | PressedRedo
    | PressedZoom
    | GotZoomContainer
        (Maybe
            { x : Float
            , y : Float
            , width : Float
            , height : Float
            }
        )
    | PressedDone


type alias Stroke =
    { points : List.Nonempty.Nonempty ( Evergreen.V427.SafeFloat.SafeFloat, Evergreen.V427.SafeFloat.SafeFloat )
    }


type alias Drawing userId =
    { finished :
        List
            { createdBy : userId
            , points : List.Nonempty.Nonempty ( Evergreen.V427.SafeFloat.SafeFloat, Evergreen.V427.SafeFloat.SafeFloat )
            }
    , inProgress : SeqDict.SeqDict userId Stroke
    , undone : SeqDict.SeqDict userId (List Stroke)
    }


type MessageAnchor
    = UserIconAnchor
    | TimestampAnchor
    | ImageAttachmentAnchor (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId)
    | EmbedImageAnchor Int
    | CardAnchor


type AnchorType
    = MessageAnchor Evergreen.V427.Id.ThreadRouteWithMessage MessageAnchor
    | DateDividerAnchor Evergreen.V427.Id.ThreadRoute Date.Date


type LocalChange
    = StartStroke ( Evergreen.V427.SafeFloat.SafeFloat, Evergreen.V427.SafeFloat.SafeFloat )
    | ContinueStroke (List.Nonempty.Nonempty ( Evergreen.V427.SafeFloat.SafeFloat, Evergreen.V427.SafeFloat.SafeFloat ))
    | EndStroke (List ( Evergreen.V427.SafeFloat.SafeFloat, Evergreen.V427.SafeFloat.SafeFloat ))
    | UndoStroke
    | RedoStroke


type alias ActiveStroke =
    { unsent : List ( Evergreen.V427.SafeFloat.SafeFloat, Evergreen.V427.SafeFloat.SafeFloat )
    }


type alias SelectedAnchorData =
    { guildOrDmId : Evergreen.V427.Id.AnyGuildOrDmId
    , anchorType : AnchorType
    , position : Evergreen.V427.Point2d.Point2d Evergreen.V427.CssPixels.CssPixels Evergreen.V427.Touch.ScreenCoordinate
    , pointScale : Float
    , stroke : Maybe ActiveStroke
    , anchorHalfSize : ( Float, Float )
    , zoom : Float
    , zoomContainer :
        Maybe
            { x : Float
            , y : Float
            , width : Float
            , height : Float
            }
    }


type Model
    = NoSelectedAnchor
    | SelectedAnchor SelectedAnchorData
