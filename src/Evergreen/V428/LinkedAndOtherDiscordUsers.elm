module Evergreen.V428.LinkedAndOtherDiscordUsers exposing (..)

import Effect.Time
import Evergreen.V428.Discord
import Evergreen.V428.DiscordUserData
import Evergreen.V428.EmailAddress
import Evergreen.V428.FileStatus
import Evergreen.V428.PersonName
import Evergreen.V428.UserColor
import Evergreen.V428.UserSession
import SeqDict


type alias DiscordFrontendCurrentUser =
    { name : Evergreen.V428.PersonName.PersonName
    , color : Evergreen.V428.UserColor.UserColor
    , icon : Maybe Evergreen.V428.FileStatus.FileHash
    , email : Maybe Evergreen.V428.EmailAddress.EmailAddress
    , needsAuthAgain : Bool
    , linkedAt : Effect.Time.Posix
    , isLoadingData : Evergreen.V428.DiscordUserData.DiscordUserLoadingData
    }


type LinkedAndOtherDiscordUsers
    = LinkedAndOtherDiscordUsers (SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) Evergreen.V428.UserSession.DiscordFrontendUser) (SeqDict.SeqDict (Evergreen.V428.Discord.Id Evergreen.V428.Discord.UserId) DiscordFrontendCurrentUser)
