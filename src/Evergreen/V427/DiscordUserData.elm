module Evergreen.V427.DiscordUserData exposing (..)

import Effect.Time
import Effect.Websocket
import Evergreen.V427.Discord
import Evergreen.V427.FileStatus
import Evergreen.V427.Id


type DiscordUserLoadingData
    = DiscordUserLoadedSuccessfully
    | DiscordUserLoadingData Effect.Time.Posix
    | DiscordUserLoadingFailed Effect.Time.Posix


type alias DiscordBasicUserData =
    { user : Evergreen.V427.Discord.PartialUser
    , icon : Maybe Evergreen.V427.FileStatus.FileHash
    }


type alias DiscordFullUserData =
    { auth : Evergreen.V427.Discord.UserAuth
    , user : Evergreen.V427.Discord.User
    , connection : Evergreen.V427.Discord.Model Effect.Websocket.Connection
    , linkedTo : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
    , icon : Maybe Evergreen.V427.FileStatus.FileHash
    , linkedAt : Effect.Time.Posix
    , isLoadingData : DiscordUserLoadingData
    , markEverythingAsViewedOnceLoaded : Bool
    }


type alias NeedsAuthAgainData =
    { user : Evergreen.V427.Discord.User
    , linkedTo : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
    , icon : Maybe Evergreen.V427.FileStatus.FileHash
    , linkedAt : Effect.Time.Posix
    }


type DiscordUserData
    = BasicData DiscordBasicUserData
    | FullData DiscordFullUserData
    | NeedsAuthAgain NeedsAuthAgainData
