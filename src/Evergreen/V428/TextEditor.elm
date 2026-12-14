module Evergreen.V428.TextEditor exposing (..)

import Array
import Evergreen.V428.Id
import Evergreen.V428.Range
import SeqDict


type Msg
    = TypedText String
    | PressedReset
    | UndoChange
    | RedoChange
    | PressedBack


type EditChange
    = Edit_TypedText Evergreen.V428.Range.Range String


type alias LocalState =
    { undoPoint : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Int
    , history : Array.Array ( Evergreen.V428.Id.Id Evergreen.V428.Id.UserId, EditChange )
    , cursorPosition : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.Range.Range
    }


type LocalChange
    = Local_EditChange EditChange
    | Local_Reset
    | Local_Undo
    | Local_Redo


type ServerChange
    = Server_EditChange (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) EditChange
    | Server_Reset
    | Server_Undo (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    | Server_Redo (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)


type alias Model =
    {}
