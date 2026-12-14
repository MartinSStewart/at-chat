module Evergreen.V428.MessageView exposing (..)

import Date
import Duration
import Evergreen.V428.Coord
import Evergreen.V428.CssPixels
import Evergreen.V428.Discord
import Evergreen.V428.Emoji
import Evergreen.V428.FileStatus
import Evergreen.V428.Id
import Evergreen.V428.NonemptyDict
import Evergreen.V428.Point2d
import Evergreen.V428.RichText
import Evergreen.V428.Touch
import Url


type MessageViewMsg
    = MessageView_PressedSpoiler Int
    | MessageView_PressedNonWhitelistLink Url.Url
    | MessageView_PressedImage Evergreen.V428.RichText.PressedImageData
    | MessageView_MouseEnteredMessage
    | MessageView_MouseExitedMessage
    | MessageView_TouchStart Duration.Duration Bool (Maybe String) (Maybe String) (Maybe Int) (Evergreen.V428.NonemptyDict.NonemptyDict Int Evergreen.V428.Touch.Touch)
    | MessageView_AltPressedMessage Bool (Maybe String) (Maybe String) (Maybe Int) (Evergreen.V428.Coord.Coord Evergreen.V428.CssPixels.CssPixels)
    | MessageView_PressedReactionEmoji_Remove Evergreen.V428.Emoji.EmojiOrCustomEmoji
    | MessageView_PressedReactionEmoji_Add Evergreen.V428.Emoji.EmojiOrCustomEmoji
    | MessageView_PressedReplyLink
    | MessageViewMsg_PressedShowReactionEmojiSelector
    | MessageViewMsg_PressedEditMessage
    | MessageViewMsg_PressedReply
    | MessageViewMsg_PressedShowFullMenu Bool (Evergreen.V428.Coord.Coord Evergreen.V428.CssPixels.CssPixels)
    | MessageView_PressedViewThreadLink
    | MessageView_NoOp
    | MessageViewMsg_PressedReactionEmoji Evergreen.V428.Emoji.EmojiOrCustomEmoji
    | MessageViewMsg_PressedCallStartedCard
    | MessageViewMsg_PressedGameStartedCard
    | MessageView_PressedUserIconAnchor (Evergreen.V428.Point2d.Point2d Evergreen.V428.CssPixels.CssPixels Evergreen.V428.Touch.ScreenCoordinate) ( Float, Float )
    | MessageView_PressedTimestamp (Evergreen.V428.Point2d.Point2d Evergreen.V428.CssPixels.CssPixels Evergreen.V428.Touch.ScreenCoordinate) ( Float, Float )
    | MessageView_PressedDateDivider Date.Date (Evergreen.V428.Point2d.Point2d Evergreen.V428.CssPixels.CssPixels Evergreen.V428.Touch.ScreenCoordinate) ( Float, Float )
    | MessageView_PressedCardAnchor (Evergreen.V428.Point2d.Point2d Evergreen.V428.CssPixels.CssPixels Evergreen.V428.Touch.ScreenCoordinate) ( Float, Float )
    | MessageView_PressedUserIconButton (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    | MessageView_PressedDiscordUserIconButton (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId)
    | MessageView_PressedChannelMention (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId) Evergreen.V428.Id.ThreadRoute
    | MessageView_PressedDiscordChannelMention (Evergreen.V428.Discord.Id Evergreen.V428.Discord.ChannelId) Evergreen.V428.Id.ThreadRoute
    | MessageView_PressedCopyCode String
    | MessageView_PressedPeerToPeerFile (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) Evergreen.V428.FileStatus.PeerToPeerFile
