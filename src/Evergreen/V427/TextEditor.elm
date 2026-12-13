module Evergreen.V427.TextEditor exposing (..)

import Array
import Evergreen.V427.Id
import Evergreen.V427.Range
import SeqDict


type Msg
    = TypedText String
    | PressedReset
    | UndoChange
    | RedoChange
    | PressedBack


type EditChange
    = Edit_TypedText Evergreen.V427.Range.Range String


type alias LocalState =
    { undoPoint : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Int
    , history : Array.Array ( Evergreen.V427.Id.Id Evergreen.V427.Id.UserId, EditChange )
    , cursorPosition : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.Range.Range
    }


type LocalChange
    = Local_EditChange EditChange
    | Local_Reset
    | Local_Undo
    | Local_Redo


type ServerChange
    = Server_EditChange (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) EditChange
    | Server_Reset
    | Server_Undo (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    | Server_Redo (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)


type alias Model =
    {}
