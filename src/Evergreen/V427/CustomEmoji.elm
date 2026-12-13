module Evergreen.V427.CustomEmoji exposing (..)

import Evergreen.V427.Coord
import Evergreen.V427.CssPixels
import Evergreen.V427.FileStatus


type CustomEmojiUrl
    = CustomEmojiInternal Evergreen.V427.FileStatus.FileHash (Maybe (Evergreen.V427.Coord.Coord Evergreen.V427.CssPixels.CssPixels))
    | CustomEmojiLoading


type EmojiName
    = EmojiName String


type alias CustomEmojiData =
    { url : CustomEmojiUrl
    , name : EmojiName
    , isAnimated : Bool
    }
