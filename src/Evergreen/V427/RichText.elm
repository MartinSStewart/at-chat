module Evergreen.V427.RichText exposing (..)

import Evergreen.V427.Coord
import Evergreen.V427.CssPixels
import Evergreen.V427.CustomEmoji
import Evergreen.V427.Discord
import Evergreen.V427.FileStatus
import Evergreen.V427.Id
import Evergreen.V427.Point2d
import Evergreen.V427.TimeInMinutes
import Evergreen.V427.Touch
import List.Nonempty
import String.Nonempty
import Url


type PressedImageId
    = PressedAttachedFileImage (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId)
    | PressedEmbedImage Int


type alias PressedImageData =
    { imageId : PressedImageId
    , fileUrl : String
    , position : Evergreen.V427.Point2d.Point2d Evergreen.V427.CssPixels.CssPixels Evergreen.V427.Touch.ScreenCoordinate
    , imageSize : Evergreen.V427.Coord.Coord Evergreen.V427.CssPixels.CssPixels
    , displayWidth : Float
    }


type HasLeadingLineBreak
    = HasLeadingLineBreak
    | NoLeadingLineBreak


type HeadingLevel
    = H1
    | H2
    | H3
    | Small


type Language
    = Language String.Nonempty.NonemptyString
    | NoLanguage


type EscapedChar
    = EscapedSquareBracket
    | EscapedBackslash
    | EscapedBacktick
    | EscapedAtSymbol
    | EscapedBold
    | EscapedItalic
    | EscapedStrikethrough
    | EscapedSpoilered


type RichText userId channelId
    = UserMention userId
    | ChannelMention channelId (Maybe (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId))
    | NormalText Char String
    | Bold (List.Nonempty.Nonempty (RichText userId channelId))
    | Italic (List.Nonempty.Nonempty (RichText userId channelId))
    | Underline (List.Nonempty.Nonempty (RichText userId channelId))
    | Strikethrough (List.Nonempty.Nonempty (RichText userId channelId))
    | Spoiler (List.Nonempty.Nonempty (RichText userId channelId))
    | BlockQuote HasLeadingLineBreak (List (RichText userId channelId))
    | Heading HeadingLevel HasLeadingLineBreak (List.Nonempty.Nonempty (RichText userId channelId))
    | Hyperlink Url.Url
    | MarkdownLink String.Nonempty.NonemptyString Url.Url
    | InlineCode Char String
    | CodeBlock Language String
    | AttachedFile (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId)
    | EscapedChar EscapedChar
    | Sticker (Evergreen.V427.Id.Id Evergreen.V427.Id.StickerId)
    | CustomEmoji (Evergreen.V427.Id.Id Evergreen.V427.Id.CustomEmojiId)
    | BulletPoint HasLeadingLineBreak (List.Nonempty.Nonempty (List (RichText userId channelId)))
    | Timestamp Evergreen.V427.TimeInMinutes.TimeInMinutes


type Domain
    = Domain String


type alias DiscordCustomEmojiIdAndName =
    { isAnimated : Bool
    , id : Evergreen.V427.Discord.Id Evergreen.V427.Discord.CustomEmojiId
    , name : Evergreen.V427.CustomEmoji.EmojiName
    }
