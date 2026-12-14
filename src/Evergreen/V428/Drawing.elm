module Evergreen.V428.Drawing exposing (..)

import Date
import Evergreen.V428.CssPixels
import Evergreen.V428.FileStatus
import Evergreen.V428.Id
import Evergreen.V428.Point2d
import Evergreen.V428.SafeFloat
import Evergreen.V428.Touch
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
    { points : List.Nonempty.Nonempty ( Evergreen.V428.SafeFloat.SafeFloat, Evergreen.V428.SafeFloat.SafeFloat )
    }


type alias Drawing userId =
    { finished :
        List
            { createdBy : userId
            , points : List.Nonempty.Nonempty ( Evergreen.V428.SafeFloat.SafeFloat, Evergreen.V428.SafeFloat.SafeFloat )
            }
    , inProgress : SeqDict.SeqDict userId Stroke
    , undone : SeqDict.SeqDict userId (List Stroke)
    }


type MessageAnchor
    = UserIconAnchor
    | TimestampAnchor
    | ImageAttachmentAnchor (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId)
    | EmbedImageAnchor Int
    | CardAnchor


type AnchorType
    = MessageAnchor Evergreen.V428.Id.ThreadRouteWithMessage MessageAnchor
    | DateDividerAnchor Evergreen.V428.Id.ThreadRoute Date.Date


type LocalChange
    = StartStroke ( Evergreen.V428.SafeFloat.SafeFloat, Evergreen.V428.SafeFloat.SafeFloat )
    | ContinueStroke (List.Nonempty.Nonempty ( Evergreen.V428.SafeFloat.SafeFloat, Evergreen.V428.SafeFloat.SafeFloat ))
    | EndStroke (List ( Evergreen.V428.SafeFloat.SafeFloat, Evergreen.V428.SafeFloat.SafeFloat ))
    | UndoStroke
    | RedoStroke


type alias ActiveStroke =
    { unsent : List ( Evergreen.V428.SafeFloat.SafeFloat, Evergreen.V428.SafeFloat.SafeFloat )
    }


type alias SelectedAnchorData =
    { guildOrDmId : Evergreen.V428.Id.AnyGuildOrDmId
    , anchorType : AnchorType
    , position : Evergreen.V428.Point2d.Point2d Evergreen.V428.CssPixels.CssPixels Evergreen.V428.Touch.ScreenCoordinate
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
