module Evergreen.V428.Game exposing (..)

import Array
import Evergreen.V428.Go
import Evergreen.V428.Id
import Evergreen.V428.Message
import Evergreen.V428.SecretId
import Evergreen.V428.SheepGame
import Evergreen.V428.UserSession
import Evergreen.V428.WordSpellingGame
import SeqDict


type Msg
    = GoGameMsg Evergreen.V428.Go.GameMsg
    | GoSetupMsg Evergreen.V428.Go.SetupMsg
    | WordSpellingGameMsg Evergreen.V428.WordSpellingGame.GameMsg
    | WordSpellingSetupMsg Evergreen.V428.WordSpellingGame.SetupMsg
    | SheepGameMsg Evergreen.V428.SheepGame.GameMsg
    | SheepSetupMsg Evergreen.V428.SheepGame.SetupMsg
    | PressedShareMatch (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId)
    | PressedCopyLink String
    | SelectedMatch (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId)
    | PressedReset
    | PressedSelectGame Evergreen.V428.Message.GameType
    | NoOpMsg


type FrontendGameData
    = FrontendGameData_Go Evergreen.V428.Go.ValidatedSetup (Array.Array Evergreen.V428.Go.ActionWithTime) Evergreen.V428.Go.Shared
    | FrontendGameData_WordSpellingGame Evergreen.V428.WordSpellingGame.ValidatedSetup (Array.Array Evergreen.V428.WordSpellingGame.ActionWithTime) Evergreen.V428.WordSpellingGame.Shared
    | FrontendGameData_SheepGame Evergreen.V428.SheepGame.ValidatedSetup (Array.Array Evergreen.V428.SheepGame.ActionWithTime) Evergreen.V428.SheepGame.Shared


type MatchData
    = MatchData
        { data : FrontendGameData
        , publicLink : Maybe (Evergreen.V428.SecretId.SecretId Evergreen.V428.Id.GamePublicId)
        }
    | MatchNotLoaded Evergreen.V428.Message.GameType


type BackendGameData
    = GameData_Go Evergreen.V428.Go.ValidatedSetup (Array.Array Evergreen.V428.Go.ActionWithTime)
    | GameData_WordSpellingGame Evergreen.V428.WordSpellingGame.ValidatedSetup (Array.Array Evergreen.V428.WordSpellingGame.ActionWithTime) Evergreen.V428.WordSpellingGame.Shared
    | GameData_SheepGame Evergreen.V428.SheepGame.ValidatedSetup (Array.Array Evergreen.V428.SheepGame.ActionWithTime) Evergreen.V428.SheepGame.Shared


type alias LoadedMatch =
    { gameData : BackendGameData
    , publicLink : Maybe (Evergreen.V428.SecretId.SecretId Evergreen.V428.Id.GamePublicId)
    }


type LocalChange
    = CreatePublicLink (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.UserSession.ToBeFilledInByBackend (Evergreen.V428.SecretId.SecretId Evergreen.V428.Id.GamePublicId))
    | LoadMatch (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) (Evergreen.V428.UserSession.ToBeFilledInByBackend LoadedMatch)
    | LocalChange_Go (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.Go.LocalChange
    | LocalChange_WordSpellingGame (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.WordSpellingGame.LocalChange
    | LocalChange_SheepGame (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Evergreen.V428.SheepGame.LocalChange


type Game
    = GoModel_Game Evergreen.V428.Go.GameModel
    | WordSpellingGame_Game Evergreen.V428.WordSpellingGame.GameData
    | SheepGame_Game Evergreen.V428.SheepGame.GameData


type Setup
    = GameSelect
    | GoModel_Setup Evergreen.V428.Go.SetupModel
    | WordSpellingGame_Setup Evergreen.V428.WordSpellingGame.SetupModel
    | SheepGame_Setup Evergreen.V428.SheepGame.SetupModel


type alias Model =
    { startedGames : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId) Game
    , setup : Setup
    , sheepGameQuestionsCounter : Int
    , sheepGameSaveCounters : SeqDict.SeqDict ( Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelMessageId, Evergreen.V428.SheepGame.Input ) Int
    }
