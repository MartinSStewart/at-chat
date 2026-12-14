module Evergreen.V428.Sticker exposing (..)

import Evergreen.V428.Coord
import Evergreen.V428.CssPixels
import Evergreen.V428.Discord
import Evergreen.V428.FileStatus


type StickerUrl
    = StickerInternal Evergreen.V428.FileStatus.FileHash (Maybe (Evergreen.V428.Coord.Coord Evergreen.V428.CssPixels.CssPixels))
    | DiscordStandardSticker (Evergreen.V428.Discord.Id Evergreen.V428.Discord.StickerId)
    | StickerLoading


type alias StickerData =
    { url : StickerUrl
    , name : String
    , format : Evergreen.V428.Discord.StickerFormatType
    }
