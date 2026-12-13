module Evergreen.V427.PeerToPeer exposing (..)

import Effect.File
import Evergreen.V427.FileName
import Evergreen.V427.FileStatus
import Evergreen.V427.Id
import SeqDict
import SeqSet


type alias SharedFile =
    { guildOrDmId : Evergreen.V427.Id.GuildOrDmId
    , fileName : Evergreen.V427.FileName.FileName
    , fileSize : Int
    }


type Download
    = Requested
    | UploaderOffline


type alias Model =
    { shared :
        SeqDict.SeqDict
            Evergreen.V427.FileStatus.PeerToPeerId
            { file : Effect.File.File
            , sharedFile : SharedFile
            }
    , downloads : SeqDict.SeqDict ( Evergreen.V427.Id.Id Evergreen.V427.Id.UserId, Evergreen.V427.FileStatus.PeerToPeerId ) Download
    , pickedDifferentFile : SeqSet.SeqSet Evergreen.V427.FileStatus.PeerToPeerId
    , sending : SeqDict.SeqDict Evergreen.V427.FileStatus.PeerToPeerId Int
    }
