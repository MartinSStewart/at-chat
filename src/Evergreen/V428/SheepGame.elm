module Evergreen.V428.SheepGame exposing (..)

import Effect.File
import Effect.Http
import Effect.Time
import Evergreen.V428.Emoji
import Evergreen.V428.FileStatus
import Evergreen.V428.Id
import Evergreen.V428.IdArray
import Evergreen.V428.MessageInput
import Evergreen.V428.MessageView
import Evergreen.V428.NonemptySet
import Evergreen.V428.RichText
import Evergreen.V428.Scroll
import List.Nonempty
import SeqDict


type ReactionTarget
    = AnswerReaction (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId)
    | NotesReaction (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId)


type GameMsg
    = TypedAnswer (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId) Evergreen.V428.MessageInput.Msg
    | GotAnswerFiles (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId) (List.Nonempty.Nonempty Effect.File.File)
    | GotAnswerFileUpload (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId) (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId) (Result Effect.Http.Error Evergreen.V428.FileStatus.UploadResponse)
    | PressedDeleteAnswerFile (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId) (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId)
    | PressedViewAnswerFileInfo (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId) (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId)
    | PressedToggleAnswerFileSpoiler
        (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId)
        { fileId : Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId
        , removeSpoiler : Bool
        }
    | PressedLockAnswers
    | PressedUnlockAnswers
    | TypedGroup (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId) String
    | TypedNotes (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId) Evergreen.V428.MessageInput.Msg
    | GotNotesFiles (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId) (List.Nonempty.Nonempty Effect.File.File)
    | GotNotesFileUpload (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId) (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId) (Result Effect.Http.Error Evergreen.V428.FileStatus.UploadResponse)
    | PressedDeleteNotesFile (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId) (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId)
    | PressedViewNotesFileInfo (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId) (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId)
    | PressedToggleNotesFileSpoiler
        (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId)
        { fileId : Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId
        , removeSpoiler : Bool
        }
    | PressedRevealScores
    | PressedShowNextQuestion
    | PressedHidePreviousQuestion
    | HoveredQuestion (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId)
    | ExitedQuestion (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId)
    | HoveredResultsGrid ( Evergreen.V428.Id.Id Evergreen.V428.Id.UserId, Evergreen.V428.Id.Id Evergreen.V428.Id.UserId )
    | ExitedResultsGrid ( Evergreen.V428.Id.Id Evergreen.V428.Id.UserId, Evergreen.V428.Id.Id Evergreen.V428.Id.UserId )
    | UserScrolledResults Evergreen.V428.Scroll.ScrollPosition
    | ReactionMsg ReactionTarget Evergreen.V428.MessageView.MessageViewMsg
    | PressedImage Evergreen.V428.RichText.PressedImageData
    | PressedCopyCode String
    | PressedNewQuestionRevealed
    | NoOp


type SetupMsg
    = TypedQuestion (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId) Evergreen.V428.MessageInput.Msg
    | PressedAddQuestion
    | PressedRemoveQuestion (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId)
    | PressedStartGame
    | PressedCancel
    | GotFilesToAttach (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId) (List.Nonempty.Nonempty Effect.File.File)
    | GotAttachedFileUpload (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId) (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId) (Result Effect.Http.Error Evergreen.V428.FileStatus.UploadResponse)
    | PressedDeleteAttachedFile (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId) (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId)
    | PressedViewAttachedFileInfo (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId) (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId)
    | PressedToggleAttachedFileSpoiler
        (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId)
        { fileId : Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId
        , removeSpoiler : Bool
        }


type Input
    = QuestionInput (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId)
    | AnswerInput (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId)
    | NotesInput (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId)


type alias Reactions =
    SeqDict.SeqDict Evergreen.V428.Emoji.EmojiOrCustomEmoji (Evergreen.V428.NonemptySet.NonemptySet (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId))


type alias ValidatedInput =
    { text : List.Nonempty.Nonempty (Evergreen.V428.RichText.RichText (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId))
    , attachedFiles : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId) Evergreen.V428.FileStatus.FileData
    , reactions : Reactions
    }


type alias ValidatedSetup =
    { questions : List.Nonempty.Nonempty ValidatedInput
    , createdBy : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
    }


type Action
    = SubmittedAnswer (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId) (Maybe ValidatedInput)
    | LockedAnswers
    | UnlockedAnswers
    | ChangedGroup (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId) String
    | ChangedNotes (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId) (Maybe ValidatedInput)
    | FinishedGrouping
    | ChangedQuestionsRevealed (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId)
    | AddedReaction ReactionTarget Evergreen.V428.Emoji.EmojiOrCustomEmoji
    | RemovedReaction ReactionTarget Evergreen.V428.Emoji.EmojiOrCustomEmoji


type alias ActionWithTime =
    { userId : Evergreen.V428.Id.Id Evergreen.V428.Id.UserId
    , time : Effect.Time.Posix
    , change : Action
    }


type Phase
    = Answering
    | Grouping
    | Revealing


type alias Shared =
    { phase : Phase
    , answers : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.IdArray.IdArray Evergreen.V428.Id.QuestionId (Maybe ValidatedInput))
    , groups : SeqDict.SeqDict ( Evergreen.V428.Id.Id Evergreen.V428.Id.UserId, Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId ) String
    , notes : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId) (Maybe ValidatedInput)
    , questionsRevealed : Int
    }


type LocalChange
    = StartMatch Effect.Time.Posix ValidatedSetup
    | Action ActionWithTime


type alias UnvalidatedInput =
    { text : String
    , attachedFiles : SeqDict.SeqDict (Evergreen.V428.Id.Id Evergreen.V428.FileStatus.FileId) Evergreen.V428.FileStatus.FileStatus
    }


type alias GameData =
    { answerDrafts : Evergreen.V428.IdArray.IdArray Evergreen.V428.Id.QuestionId UnvalidatedInput
    , noteDrafts : Evergreen.V428.IdArray.IdArray Evergreen.V428.Id.QuestionId UnvalidatedInput
    , gridHovered : Maybe ( Evergreen.V428.Id.Id Evergreen.V428.Id.UserId, Evergreen.V428.Id.Id Evergreen.V428.Id.UserId )
    , scrollPosition : Evergreen.V428.Scroll.ScrollPosition
    , questionsRevealedSeen : Int
    , newQuestionRevealed : Bool
    , hoveredResult : Maybe ReactionTarget
    , hoveredQuestion : Maybe (Evergreen.V428.Id.Id Evergreen.V428.Id.QuestionId)
    }


type alias SetupModel =
    { questions : Evergreen.V428.IdArray.IdArray Evergreen.V428.Id.QuestionId UnvalidatedInput
    , error : Maybe String
    , pressedSubmit : Bool
    }
