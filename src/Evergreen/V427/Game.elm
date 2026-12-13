module Evergreen.V427.Game exposing (..)

import Array
import Evergreen.V427.Go
import Evergreen.V427.Id
import Evergreen.V427.Message
import Evergreen.V427.SecretId
import Evergreen.V427.SheepGame
import Evergreen.V427.UserSession
import Evergreen.V427.WordSpellingGame
import SeqDict


type Msg
    = GoGameMsg Evergreen.V427.Go.GameMsg
    | GoSetupMsg Evergreen.V427.Go.SetupMsg
    | WordSpellingGameMsg Evergreen.V427.WordSpellingGame.GameMsg
    | WordSpellingSetupMsg Evergreen.V427.WordSpellingGame.SetupMsg
    | SheepGameMsg Evergreen.V427.SheepGame.GameMsg
    | SheepSetupMsg Evergreen.V427.SheepGame.SetupMsg
    | PressedShareMatch (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId)
    | PressedCopyLink String
    | SelectedMatch (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId)
    | PressedReset
    | PressedSelectGame Evergreen.V427.Message.GameType
    | NoOpMsg


type FrontendGameData
    = FrontendGameData_Go Evergreen.V427.Go.ValidatedSetup (Array.Array Evergreen.V427.Go.ActionWithTime) Evergreen.V427.Go.Shared
    | FrontendGameData_WordSpellingGame Evergreen.V427.WordSpellingGame.ValidatedSetup (Array.Array Evergreen.V427.WordSpellingGame.ActionWithTime) Evergreen.V427.WordSpellingGame.Shared
    | FrontendGameData_SheepGame Evergreen.V427.SheepGame.ValidatedSetup (Array.Array Evergreen.V427.SheepGame.ActionWithTime) Evergreen.V427.SheepGame.Shared


type MatchData
    = MatchData
        { data : FrontendGameData
        , publicLink : Maybe (Evergreen.V427.SecretId.SecretId Evergreen.V427.Id.GamePublicId)
        }
    | MatchNotLoaded Evergreen.V427.Message.GameType


type BackendGameData
    = GameData_Go Evergreen.V427.Go.ValidatedSetup (Array.Array Evergreen.V427.Go.ActionWithTime)
    | GameData_WordSpellingGame Evergreen.V427.WordSpellingGame.ValidatedSetup (Array.Array Evergreen.V427.WordSpellingGame.ActionWithTime) Evergreen.V427.WordSpellingGame.Shared
    | GameData_SheepGame Evergreen.V427.SheepGame.ValidatedSetup (Array.Array Evergreen.V427.SheepGame.ActionWithTime) Evergreen.V427.SheepGame.Shared


type alias LoadedMatch =
    { gameData : BackendGameData
    , publicLink : Maybe (Evergreen.V427.SecretId.SecretId Evergreen.V427.Id.GamePublicId)
    }


type LocalChange
    = CreatePublicLink (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.UserSession.ToBeFilledInByBackend (Evergreen.V427.SecretId.SecretId Evergreen.V427.Id.GamePublicId))
    | LoadMatch (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) (Evergreen.V427.UserSession.ToBeFilledInByBackend LoadedMatch)
    | LocalChange_Go (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.Go.LocalChange
    | LocalChange_WordSpellingGame (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.WordSpellingGame.LocalChange
    | LocalChange_SheepGame (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Evergreen.V427.SheepGame.LocalChange


type Game
    = GoModel_Game Evergreen.V427.Go.GameModel
    | WordSpellingGame_Game Evergreen.V427.WordSpellingGame.GameData
    | SheepGame_Game Evergreen.V427.SheepGame.GameData


type Setup
    = GameSelect
    | GoModel_Setup Evergreen.V427.Go.SetupModel
    | WordSpellingGame_Setup Evergreen.V427.WordSpellingGame.SetupModel
    | SheepGame_Setup Evergreen.V427.SheepGame.SetupModel


type alias Model =
    { startedGames : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId) Game
    , setup : Setup
    , sheepGameQuestionsCounter : Int
    , sheepGameSaveCounters : SeqDict.SeqDict ( Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelMessageId, Evergreen.V427.SheepGame.Input ) Int
    }
