module Evergreen.V427.LinkedAndOtherDiscordUsers exposing (..)

import Effect.Time
import Evergreen.V427.Discord
import Evergreen.V427.DiscordUserData
import Evergreen.V427.EmailAddress
import Evergreen.V427.FileStatus
import Evergreen.V427.PersonName
import Evergreen.V427.UserColor
import Evergreen.V427.UserSession
import SeqDict


type alias DiscordFrontendCurrentUser =
    { name : Evergreen.V427.PersonName.PersonName
    , color : Evergreen.V427.UserColor.UserColor
    , icon : Maybe Evergreen.V427.FileStatus.FileHash
    , email : Maybe Evergreen.V427.EmailAddress.EmailAddress
    , needsAuthAgain : Bool
    , linkedAt : Effect.Time.Posix
    , isLoadingData : Evergreen.V427.DiscordUserData.DiscordUserLoadingData
    }


type LinkedAndOtherDiscordUsers
    = LinkedAndOtherDiscordUsers (SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) Evergreen.V427.UserSession.DiscordFrontendUser) (SeqDict.SeqDict (Evergreen.V427.Discord.Id Evergreen.V427.Discord.UserId) DiscordFrontendCurrentUser)
