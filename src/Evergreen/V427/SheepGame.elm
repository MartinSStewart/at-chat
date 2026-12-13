module Evergreen.V427.SheepGame exposing (..)

import Effect.File
import Effect.Http
import Effect.Time
import Evergreen.V427.Emoji
import Evergreen.V427.FileStatus
import Evergreen.V427.Id
import Evergreen.V427.IdArray
import Evergreen.V427.MessageInput
import Evergreen.V427.MessageView
import Evergreen.V427.NonemptySet
import Evergreen.V427.RichText
import Evergreen.V427.Scroll
import List.Nonempty
import SeqDict


type ReactionTarget
    = AnswerReaction (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId)
    | NotesReaction (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId)


type GameMsg
    = TypedAnswer (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId) Evergreen.V427.MessageInput.Msg
    | GotAnswerFiles (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId) (List.Nonempty.Nonempty Effect.File.File)
    | GotAnswerFileUpload (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId) (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId) (Result Effect.Http.Error Evergreen.V427.FileStatus.UploadResponse)
    | PressedDeleteAnswerFile (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId) (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId)
    | PressedViewAnswerFileInfo (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId) (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId)
    | PressedToggleAnswerFileSpoiler
        (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId)
        { fileId : Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId
        , removeSpoiler : Bool
        }
    | PressedLockAnswers
    | PressedUnlockAnswers
    | TypedGroup (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId) String
    | TypedNotes (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId) Evergreen.V427.MessageInput.Msg
    | GotNotesFiles (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId) (List.Nonempty.Nonempty Effect.File.File)
    | GotNotesFileUpload (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId) (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId) (Result Effect.Http.Error Evergreen.V427.FileStatus.UploadResponse)
    | PressedDeleteNotesFile (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId) (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId)
    | PressedViewNotesFileInfo (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId) (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId)
    | PressedToggleNotesFileSpoiler
        (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId)
        { fileId : Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId
        , removeSpoiler : Bool
        }
    | PressedRevealScores
    | PressedShowNextQuestion
    | PressedHidePreviousQuestion
    | HoveredQuestion (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId)
    | ExitedQuestion (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId)
    | HoveredResultsGrid ( Evergreen.V427.Id.Id Evergreen.V427.Id.UserId, Evergreen.V427.Id.Id Evergreen.V427.Id.UserId )
    | ExitedResultsGrid ( Evergreen.V427.Id.Id Evergreen.V427.Id.UserId, Evergreen.V427.Id.Id Evergreen.V427.Id.UserId )
    | UserScrolledResults Evergreen.V427.Scroll.ScrollPosition
    | ReactionMsg ReactionTarget Evergreen.V427.MessageView.MessageViewMsg
    | PressedImage Evergreen.V427.RichText.PressedImageData
    | PressedCopyCode String
    | PressedNewQuestionRevealed
    | NoOp


type SetupMsg
    = TypedQuestion (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId) Evergreen.V427.MessageInput.Msg
    | PressedAddQuestion
    | PressedRemoveQuestion (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId)
    | PressedStartGame
    | PressedCancel
    | GotFilesToAttach (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId) (List.Nonempty.Nonempty Effect.File.File)
    | GotAttachedFileUpload (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId) (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId) (Result Effect.Http.Error Evergreen.V427.FileStatus.UploadResponse)
    | PressedDeleteAttachedFile (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId) (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId)
    | PressedViewAttachedFileInfo (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId) (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId)
    | PressedToggleAttachedFileSpoiler
        (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId)
        { fileId : Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId
        , removeSpoiler : Bool
        }


type Input
    = QuestionInput (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId)
    | AnswerInput (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId)
    | NotesInput (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId)


type alias Reactions =
    SeqDict.SeqDict Evergreen.V427.Emoji.EmojiOrCustomEmoji (Evergreen.V427.NonemptySet.NonemptySet (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId))


type alias ValidatedInput =
    { text : List.Nonempty.Nonempty (Evergreen.V427.RichText.RichText (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId))
    , attachedFiles : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId) Evergreen.V427.FileStatus.FileData
    , reactions : Reactions
    }


type alias ValidatedSetup =
    { questions : List.Nonempty.Nonempty ValidatedInput
    , createdBy : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
    }


type Action
    = SubmittedAnswer (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId) (Maybe ValidatedInput)
    | LockedAnswers
    | UnlockedAnswers
    | ChangedGroup (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId) String
    | ChangedNotes (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId) (Maybe ValidatedInput)
    | FinishedGrouping
    | ChangedQuestionsRevealed (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId)
    | AddedReaction ReactionTarget Evergreen.V427.Emoji.EmojiOrCustomEmoji
    | RemovedReaction ReactionTarget Evergreen.V427.Emoji.EmojiOrCustomEmoji


type alias ActionWithTime =
    { userId : Evergreen.V427.Id.Id Evergreen.V427.Id.UserId
    , time : Effect.Time.Posix
    , change : Action
    }


type Phase
    = Answering
    | Grouping
    | Revealing


type alias Shared =
    { phase : Phase
    , answers : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.IdArray.IdArray Evergreen.V427.Id.QuestionId (Maybe ValidatedInput))
    , groups : SeqDict.SeqDict ( Evergreen.V427.Id.Id Evergreen.V427.Id.UserId, Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId ) String
    , notes : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId) (Maybe ValidatedInput)
    , questionsRevealed : Int
    }


type LocalChange
    = StartMatch Effect.Time.Posix ValidatedSetup
    | Action ActionWithTime


type alias UnvalidatedInput =
    { text : String
    , attachedFiles : SeqDict.SeqDict (Evergreen.V427.Id.Id Evergreen.V427.FileStatus.FileId) Evergreen.V427.FileStatus.FileStatus
    }


type alias GameData =
    { answerDrafts : Evergreen.V427.IdArray.IdArray Evergreen.V427.Id.QuestionId UnvalidatedInput
    , noteDrafts : Evergreen.V427.IdArray.IdArray Evergreen.V427.Id.QuestionId UnvalidatedInput
    , gridHovered : Maybe ( Evergreen.V427.Id.Id Evergreen.V427.Id.UserId, Evergreen.V427.Id.Id Evergreen.V427.Id.UserId )
    , scrollPosition : Evergreen.V427.Scroll.ScrollPosition
    , questionsRevealedSeen : Int
    , newQuestionRevealed : Bool
    , hoveredResult : Maybe ReactionTarget
    , hoveredQuestion : Maybe (Evergreen.V427.Id.Id Evergreen.V427.Id.QuestionId)
    }


type alias SetupModel =
    { questions : Evergreen.V427.IdArray.IdArray Evergreen.V427.Id.QuestionId UnvalidatedInput
    , error : Maybe String
    , pressedSubmit : Bool
    }
