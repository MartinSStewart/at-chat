module Evergreen.V428.CustomEmoji exposing (..)

import Evergreen.V428.Coord
import Evergreen.V428.CssPixels
import Evergreen.V428.FileStatus


type CustomEmojiUrl
    = CustomEmojiInternal Evergreen.V428.FileStatus.FileHash (Maybe (Evergreen.V428.Coord.Coord Evergreen.V428.CssPixels.CssPixels))
    | CustomEmojiLoading


type EmojiName
    = EmojiName String


type alias CustomEmojiData =
    { url : CustomEmojiUrl
    , name : EmojiName
    , isAnimated : Bool
    }
