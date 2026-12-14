module Evergreen.V428.PeerToPeer exposing (..)

import Effect.File
import Evergreen.V428.FileName
import Evergreen.V428.FileStatus
import Evergreen.V428.Id
import SeqDict
import SeqSet


type alias SharedFile =
    { guildOrDmId : Evergreen.V428.Id.GuildOrDmId
    , fileName : Evergreen.V428.FileName.FileName
    , fileSize : Int
    }


type Download
    = Requested
    | UploaderOffline


type alias Model =
    { shared :
        SeqDict.SeqDict
            Evergreen.V428.FileStatus.PeerToPeerId
            { file : Effect.File.File
            , sharedFile : SharedFile
            }
    , downloads : SeqDict.SeqDict ( Evergreen.V428.Id.Id Evergreen.V428.Id.UserId, Evergreen.V428.FileStatus.PeerToPeerId ) Download
    , pickedDifferentFile : SeqSet.SeqSet Evergreen.V428.FileStatus.PeerToPeerId
    , sending : SeqDict.SeqDict Evergreen.V428.FileStatus.PeerToPeerId Int
    }
