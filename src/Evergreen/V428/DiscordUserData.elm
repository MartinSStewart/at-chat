module Evergreen.V428.DiscordUserData exposing (..)

import Effect.Time
import Effect.Websocket
import Evergreen.V428.Discord
import Evergreen.V428.FileStatus
import Evergreen.V428.Id


type DiscordUserLoadingData
    = DiscordUserLoadedSuccessfully
    | DiscordUserLoadingData Effect.Time.Posix
    | DiscordUserLoadingFailed Effect.Time.Posix


type alias DiscordBasicUserData =
    { user : Evergreen.V428.Discord.PartialUser
    , icon : Maybe Evergreen.V428.FileStatus.FileHash
    }


type alias DiscordFullUserData =
    { auth : Evergreen.V428.Discord.UserAuth
    , user : Evergreen.V428.Discord.User
    , connection : Evergreen.V428.Discord.Model Effect.Websocket.Connection
    , linkedTo : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
    , icon : Maybe Evergreen.V428.FileStatus.FileHash
    , linkedAt : Effect.Time.Posix
    , isLoadingData : DiscordUserLoadingData
    , markEverythingAsViewedOnceLoaded : Bool
    }


type alias NeedsAuthAgainData =
    { user : Evergreen.V428.Discord.User
    , linkedTo : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
    , icon : Maybe Evergreen.V428.FileStatus.FileHash
    , linkedAt : Effect.Time.Posix
    }


type DiscordUserData
    = BasicData DiscordBasicUserData
    | FullData DiscordFullUserData
    | NeedsAuthAgain NeedsAuthAgainData
