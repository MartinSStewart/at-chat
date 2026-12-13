module Evergreen.V427.MessageView exposing (..)

import Date
import Duration
import Evergreen.V427.Coord
import Evergreen.V427.CssPixels
import Evergreen.V427.Discord
import Evergreen.V427.Emoji
import Evergreen.V427.FileStatus
import Evergreen.V427.Id
import Evergreen.V427.NonemptyDict
import Evergreen.V427.Point2d
import Evergreen.V427.RichText
import Evergreen.V427.Touch
import Url


type MessageViewMsg
    = MessageView_PressedSpoiler Int
    | MessageView_PressedNonWhitelistLink Url.Url
    | MessageView_PressedImage Evergreen.V427.RichText.PressedImageData
    | MessageView_MouseEnteredMessage
    | MessageView_MouseExitedMessage
    | MessageView_TouchStart Duration.Duration Bool (Maybe String) (Maybe String) (Maybe Int) (Evergreen.V427.NonemptyDict.NonemptyDict Int Evergreen.V427.Touch.Touch)
    | MessageView_AltPressedMessage Bool (Maybe String) (Maybe String) (Maybe Int) (Evergreen.V427.Coord.Coord Evergreen.V427.CssPixels.CssPixels)
    | MessageView_PressedReactionEmoji_Remove Evergreen.V427.Emoji.EmojiOrCustomEmoji
    | MessageView_PressedReactionEmoji_Add Evergreen.V427.Emoji.EmojiOrCustomEmoji
    | MessageView_PressedReplyLink
    | MessageViewMsg_PressedShowReactionEmojiSelector
    | MessageViewMsg_PressedEditMessage
    | MessageViewMsg_PressedReply
    | MessageViewMsg_PressedShowFullMenu Bool (Evergreen.V427.Coord.Coord Evergreen.V427.CssPixels.CssPixels)
    | MessageView_PressedViewThreadLink
    | MessageView_NoOp
    | MessageViewMsg_PressedReactionEmoji Evergreen.V427.Emoji.EmojiOrCustomEmoji
    | MessageViewMsg_PressedCallStartedCard
    | MessageViewMsg_PressedGameStartedCard
    | MessageView_PressedUserIconAnchor (Evergreen.V427.Point2d.Point2d Evergreen.V427.CssPixels.CssPixels Evergreen.V427.Touch.ScreenCoordinate) ( Float, Float )
    | MessageView_PressedTimestamp (Evergreen.V427.Point2d.Point2d Evergreen.V427.CssPixels.CssPixels Evergreen.V427.Touch.ScreenCoordinate) ( Float, Float )
    | MessageView_PressedDateDivider Date.Date (Evergreen.V427.Point2d.Point2d Evergreen.V427.CssPixels.CssPixels Evergreen.V427.Touch.ScreenCoordinate) ( Float, Float )
    | MessageView_PressedCardAnchor (Evergreen.V427.Point2d.Point2d Evergreen.V427.CssPixels.CssPixels Evergreen.V427.Touch.ScreenCoordinate) ( Float, Float )
    | MessageView_PressedUserIconButton (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)
    | MessageView_PressedDiscordUserIconButton (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId)
    | MessageView_PressedChannelMention (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId) Evergreen.V427.Id.ThreadRoute
    | MessageView_PressedDiscordChannelMention (Evergreen.V427.Discord.Id Evergreen.V427.Discord.ChannelId) Evergreen.V427.Id.ThreadRoute
    | MessageView_PressedCopyCode String
    | MessageView_PressedPeerToPeerFile (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) Evergreen.V427.FileStatus.PeerToPeerFile
