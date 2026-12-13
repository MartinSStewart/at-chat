module Evergreen.V427.Sticker exposing (..)

import Evergreen.V427.Coord
import Evergreen.V427.CssPixels
import Evergreen.V427.Discord
import Evergreen.V427.FileStatus


type StickerUrl
    = StickerInternal Evergreen.V427.FileStatus.FileHash (Maybe (Evergreen.V427.Coord.Coord Evergreen.V427.CssPixels.CssPixels))
    | DiscordStandardSticker (Evergreen.V427.Discord.Id Evergreen.V427.Discord.StickerId)
    | StickerLoading


type alias StickerData =
    { url : StickerUrl
    , name : String
    , format : Evergreen.V427.Discord.StickerFormatType
    }
