module Evergreen.V428.Encryption exposing (..)

import Bytes
import Evergreen.V428.FileStatus
import Evergreen.V428.Id


type EncryptRequestId
    = EncryptRequestId Never


type EncryptedData a
    = EncryptedData Bytes.Bytes


type DecryptRequestId
    = DecryptRequestId Never


type DecryptManyRequestId
    = DecryptManyRequestId Never


type EncryptManyRequestId
    = EncryptManyRequestId Never


type EncryptFileRequestId
    = EncryptFileRequestId Never


type FromJs a
    = FromJs_SharedSecretStored (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)
    | FromJs_SharedSecretFailed (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) String
    | FromJs_NewMessageEncrypted (Evergreen.V428.Id.Id EncryptRequestId) (EncryptedData a)
    | FromJs_NewMessageEncryptFailed (Evergreen.V428.Id.Id EncryptRequestId) String
    | FromJs_NewMessageDecrypted (Evergreen.V428.Id.Id DecryptRequestId) a
    | FromJs_NewMessageDecryptFailed (Evergreen.V428.Id.Id DecryptRequestId)
    | FromJs_ManyMessagesDecrypted (Evergreen.V428.Id.Id DecryptManyRequestId) (List (Result () a))
    | FromJs_ManyMessagesEncrypted (Evergreen.V428.Id.Id EncryptManyRequestId) (List (EncryptedData a))
    | FromJs_ManyMessagesEncryptFailed (Evergreen.V428.Id.Id EncryptManyRequestId) String
    | FromJs_FileEncrypted
        (Evergreen.V428.Id.Id EncryptFileRequestId)
        { key : Bytes.Bytes
        , data : Bytes.Bytes
        , thumbnail : Maybe Bytes.Bytes
        , measured : Maybe Evergreen.V428.FileStatus.MeasuredFile
        }
    | FromJs_FileEncryptFailed (Evergreen.V428.Id.Id EncryptFileRequestId) String


type BytesHash
    = BytesHash Int
