port module Encryption exposing
    ( BytesHash(..)
    , DecryptManyRequestId
    , DecryptRequestId
    , EncryptFileRequestId
    , EncryptManyRequestId
    , EncryptRequestId
    , EncryptedData(..)
    , FromJs(..)
    , KeyVersion(..)
    , KeysOnDevice
    , ToJs(..)
    , UpgradeRequestId
    , addMlKemText
    , declineE2eeText
    , decryptManyMessages
    , decryptMessage
    , disableE2eeText
    , e2eeDeclinedText
    , e2eeSectionTitle
    , enableE2eeText
    , encryptFile
    , encryptManyMessages
    , encryptMessage
    , encryptMessageAndNotification
    , encryptedData
    , enterPrivateKeyText
    , fromJs
    , fromJsCodec
    , hasKey
    , hash
    , info
    , insertKey
    , keyVersion
    , keysOnDevice
    , missingPrivateKeyText
    , notificationText
    , requestAcceptedText
    , storeFileKeys
    , storeSharedSecret
    , toAcceptE2eeText
    , toBase64
    , toBase64WithKeyVersion
    , toJsCodec
    , upgradeMessages
    , waitingForE2eeText
    , youDeclinedE2eeText
    )

{-| The symmetric half of end-to-end encrypted DMs, which lives in the browser rather
than in Elm.

The key agreement is pure Elm (see `X25519`) so that the handshake can be tested end to
end. Everything after it goes through here instead, for two reasons. Encrypting a large
file attachment in Elm would take seconds where the browser's AES does it in
milliseconds, and a `CryptoKey` the browser refuses to export cannot be read back out by
any script on the page, which a key sitting in the Elm model plainly can be.

The shared secret goes over to JS once, when a conversation is first encrypted. From then
on the key lives in IndexedDB and only ever comes back out as a `CryptoKey` handle, so
the plaintext of a message is the only secret that crosses the port after that.

-}

import Array
import Base64
import Bytes exposing (Bytes)
import Bytes.Decode
import Bytes.Encode
import Effect.Browser.Dom as Dom
import Effect.Command as Command exposing (Command, FrontendOnly)
import Effect.Subscription as Subscription exposing (Subscription)
import Effect.Time as Time
import FileStatus
import Html
import Html.Attributes
import Id exposing (Id, UserId, Viewing_DmId)
import RichText
import SeqDict
import SeqSet exposing (SeqSet)
import Serialize
import Sticker exposing (AnimationMode(..))
import String.Nonempty exposing (NonemptyString(..))
import Ui


{-| OpaqueVariants. The key version is which of the conversation's keys this was encrypted
with, so that a conversation can hold some of each while it's being moved to the hybrid
key.
-}
type EncryptedData a
    = EncryptedData KeyVersion Bytes


{-| Which key a conversation's messages are encrypted with. `X25519Only` is the key from
before ML-KEM was added; conversations move off it once both people have an ML-KEM key.
-}
type KeyVersion
    = X25519Only
    | X25519AndMlKem


keyVersion : EncryptedData a -> KeyVersion
keyVersion (EncryptedData version _) =
    version


{-| Which conversations this browser holds each version of key for.
-}
type alias KeysOnDevice =
    { x25519Only : SeqSet (Id UserId)
    , hybrid : SeqSet (Id UserId)
    }


keysOnDevice : { a | e2eeKeys : List (Id UserId), e2eeHybridKeys : List (Id UserId) } -> KeysOnDevice
keysOnDevice startupData =
    { x25519Only = SeqSet.fromList startupData.e2eeKeys
    , hybrid = SeqSet.fromList startupData.e2eeHybridKeys
    }


hasKey : KeyVersion -> Id UserId -> KeysOnDevice -> Bool
hasKey version otherUserId keys =
    case version of
        X25519Only ->
            SeqSet.member otherUserId keys.x25519Only

        X25519AndMlKem ->
            SeqSet.member otherUserId keys.hybrid


insertKey : KeyVersion -> Id UserId -> KeysOnDevice -> KeysOnDevice
insertKey version otherUserId keys =
    case version of
        X25519Only ->
            { keys | x25519Only = SeqSet.insert otherUserId keys.x25519Only }

        X25519AndMlKem ->
            { keys | hybrid = SeqSet.insert otherUserId keys.hybrid }


{-| OpaqueVariants.
-}
type BytesHash
    = BytesHash Int


type EncryptRequestId
    = EncryptRequestId Never


type DecryptRequestId
    = DecryptRequestId Never


type DecryptManyRequestId
    = DecryptManyRequestId Never


type EncryptManyRequestId
    = EncryptManyRequestId Never


type EncryptFileRequestId
    = EncryptFileRequestId Never


type UpgradeRequestId
    = UpgradeRequestId Never


toBase64 : EncryptedData a -> String
toBase64 (EncryptedData _ bytes) =
    Base64.fromBytes bytes |> Maybe.withDefault ""


{-| One byte for the key version (1 or 2, as `keyVersionCodec` numbers them) and then the
ciphertext, for the service worker, which has to pick a key before it can decrypt a push
notification.
-}
toBase64WithKeyVersion : EncryptedData a -> String
toBase64WithKeyVersion (EncryptedData version bytes) =
    Bytes.Encode.sequence
        [ Bytes.Encode.unsignedInt8
            (case version of
                X25519Only ->
                    1

                X25519AndMlKem ->
                    2
            )
        , Bytes.Encode.bytes bytes
        ]
        |> Bytes.Encode.encode
        |> Base64.fromBytes
        |> Maybe.withDefault ""


{-| A very low effort hash of the encrypted data since the data is already randomly distributed.
-}
hash : EncryptedData a -> BytesHash
hash (EncryptedData _ bytes) =
    Bytes.Decode.decode
        (Bytes.Decode.map2
            (\high low -> BytesHash (high * 4294967296 + low))
            (Bytes.Decode.unsignedInt16 Bytes.BE)
            (Bytes.Decode.unsignedInt32 Bytes.BE)
        )
        bytes
        |> Maybe.withDefault (BytesHash 0)


encryptedData : KeyVersion -> Bytes -> EncryptedData a
encryptedData =
    EncryptedData


e2eeSectionTitle : String
e2eeSectionTitle =
    "End-to-end encryption (E2EE)"


enableE2eeText : Maybe ( Id UserId, Time.Posix ) -> String
enableE2eeText disabledBy =
    case disabledBy of
        Just _ ->
            "Re-enable E2EE"

        Nothing ->
            "Enable E2EE"


declineE2eeText : String
declineE2eeText =
    "Decline request"


disableE2eeText : String
disableE2eeText =
    "Disable E2EE"


e2eeDeclinedText : String
e2eeDeclinedText =
    "declined your E2EE request"


youDeclinedE2eeText : String
youDeclinedE2eeText =
    "You declined the request to to enable E2EE."


enterPrivateKeyText : String
enterPrivateKeyText =
    "2. Enter your private key to enable E2EE"


waitingForE2eeText : String
waitingForE2eeText =
    "2. Waiting for "


toAcceptE2eeText : String
toAcceptE2eeText =
    " to accept message encryption."


requestAcceptedText : String
requestAcceptedText =
    "accepted and E2EE is now enabled. Enter your private key here to decrypted messages"


addMlKemText : String
addMlKemText =
    "Enter your private key again to add post-quantum (ML-KEM) encryption to this conversation."


missingPrivateKeyText : String
missingPrivateKeyText =
    "3. Your private key is needed for this device. Without it you can't decrypt existing messages or send encrypted messages. Enter your private key here."


info : msg -> Ui.Element msg
info noOp =
    NonemptyString
        '#'
        (""" End-to-end encryption (E2EE) in at-chat

## Quick summary of E2EE
With E2EE enabled your messages are encrypted when stored on the server. This means, even if a hacker gets access to the at-chat server data, they won't be able to read your conversation.

## How to enable E2EE
Go to a direct message channel (not a Discord direct message channel) and then click the gear icon in the top right. You should see a section titled """
            ++ e2eeSectionTitle
            ++ """. Open it and follow the instructions.

## Limitations
* One of the web's best features is that it's very easy to distribute new versions of a website/webapp. Unfortunately for E2EE this is a disadvantage. Anyone with the power to change what JS code the server sends to a client (either a hacker or malicious admin) can modify the webapp to covertly spy on you since messages are not encrypted once loaded on your webapp.
* Because Browsers can't be relied upon to store data indefinitely, some compromises have been made to user experience. [Forward secrecy](https://en.wikipedia.org/wiki/Forward_secrecy) is not supported and you have to manually store your private key outside of at-chat.
* Browser extensions can also potentially spy on your conversation
* File uploading and downloading might take longer

For these reasons, consider at-chat's E2EE "best effort". It will protect you from a lazy malicious admin (who can't be bothered of going through the trouble of deploying spyware to the client) and from a hacker who gets read-only access to the server.

If privacy is important to you, Signal is probably a better choice.

## What exactly gets encrypted
at-chat encrypts message contents and attached files.

The following is not encrypted:
* Message creation time
* Approximate size of message contents
* Attached file IDs and the approximate size of the files
* Previously uploaded files from before E2EE was enabled
* Who wrote the message
* If the message is a reply to a previous message or part of a thread
* Drawings
* Message edit time
* Emoji reactions
* Games
* Voice chats (E2EE voice chats might be added in the future)
"""
        )
        |> RichText.fromNonemptyString Time.utc SeqDict.empty SeqDict.empty
        |> RichText.view
            (Dom.id "e2ee-info")
            1000
            (\_ -> noOp)
            (\_ -> noOp)
            (\_ -> noOp)
            { domainWhitelist = SeqSet.empty
            , revealedSpoilers = SeqSet.empty
            , users = SeqDict.empty
            , channels = SeqDict.empty
            , attachedFiles = SeqDict.empty
            , stickers = SeqDict.empty
            , customEmojis = SeqDict.empty
            , emojiData = Nothing
            , animationMode = LoopAFewTimesOnLoad
            , timezone = Time.utc
            , time = Time.millisToPosix 0
            , drawings = SeqDict.empty
            , embedDrawings = SeqDict.empty
            , drawingUserColor = \_ -> RichText.defaultColor
            , isSelectingAnchor = False
            , devicePixelRatio = 1
            , isHovered = False
            , noOp = noOp
            , onPressChannelMention = \_ _ -> noOp
            , onPressCopyCode = \_ -> noOp
            , peerToPeerFileState = \_ -> FileStatus.PeerToPeerAvailable
            , onPressPeerToPeerFile = \_ -> noOp
            }
            Array.empty
        |> Html.div [ Html.Attributes.style "white-space" "pre-wrap" ]
        |> Ui.html
        |> Ui.el [ Ui.centerX, Ui.widthMax 1000, Ui.paddingXY 16 32 ]



-- PORTS


type ToJs data
    = ToJs_StoreSharedSecret { otherUserId : Id UserId, keyVersion : KeyVersion, sharedSecret : Bytes }
    | ToJs_EncryptNewMessage { requestId : Id EncryptRequestId, otherUserId : Id UserId, keyVersion : KeyVersion, data : data }
    | ToJs_DecryptNewMessage { requestId : Id DecryptRequestId, otherUserId : Id UserId, data : EncryptedData () }
    | ToJs_DecryptManyMessages { requestId : Id DecryptManyRequestId, otherUserId : Id UserId, data : List (EncryptedData ()) }
    | ToJs_EncryptManyMessages { requestId : Id EncryptManyRequestId, otherUserId : Id UserId, keyVersion : KeyVersion, data : List Bytes }
    | ToJs_EncryptFile { requestId : Id EncryptFileRequestId, contentType : String, data : Bytes }
    | ToJs_StoreFileKeys (List { fileHash : String, key : Bytes })
    | ToJs_UpgradeMessages { requestId : Id UpgradeRequestId, otherUserId : Id UserId, data : List (EncryptedData ()) }


storeSharedSecret : Id UserId -> KeyVersion -> Bytes -> Command FrontendOnly toMsg msg
storeSharedSecret otherUserId version sharedSecret =
    Serialize.encodeToBytes
        (toJsCodec Serialize.unit)
        (ToJs_StoreSharedSecret { otherUserId = otherUserId, keyVersion = version, sharedSecret = sharedSecret })
        |> Command.sendToJsBytes "encryption_to_js" encryption_to_js


encryptMessage :
    Id EncryptRequestId
    -> Viewing_DmId
    -> KeyVersion
    -> Serialize.Codec e a
    -> a
    -> Command FrontendOnly toMsg msg
encryptMessage requestId id version dataCodec data =
    Serialize.encodeToBytes
        (toJsCodec dataCodec)
        (ToJs_EncryptNewMessage { requestId = requestId, otherUserId = id.otherUserId, keyVersion = version, data = data })
        |> Command.sendToJsBytes "encryption_to_js" encryption_to_js


decryptMessage : Id DecryptRequestId -> Viewing_DmId -> EncryptedData a -> Command FrontendOnly toMsg msg
decryptMessage requestId id data =
    Serialize.encodeToBytes
        (toJsCodec Serialize.unit)
        (ToJs_DecryptNewMessage { requestId = requestId, otherUserId = id.otherUserId, data = forgetContent data })
        |> Command.sendToJsBytes "encryption_to_js" encryption_to_js


forgetContent : EncryptedData a -> EncryptedData ()
forgetContent (EncryptedData version bytes) =
    EncryptedData version bytes


encryptManyMessages :
    Id EncryptManyRequestId
    -> Viewing_DmId
    -> KeyVersion
    -> Serialize.Codec e a
    -> List a
    -> Command FrontendOnly toMsg msg
encryptManyMessages requestId id version dataCodec messages =
    Serialize.encodeToBytes
        (toJsCodec Serialize.unit)
        (ToJs_EncryptManyMessages
            { requestId = requestId
            , otherUserId = id.otherUserId
            , keyVersion = version
            , data = List.map (Serialize.encodeToBytesWithoutVersion dataCodec) messages
            }
        )
        |> Command.sendToJsBytes "encryption_to_js" encryption_to_js


{-| Decrypts each message with whichever key it was encrypted with and encrypts it again
with the conversation's hybrid key, without the plain text coming back over the port.
-}
upgradeMessages : Id UpgradeRequestId -> Viewing_DmId -> List (EncryptedData a) -> Command FrontendOnly toMsg msg
upgradeMessages requestId id messages =
    Serialize.encodeToBytes
        (toJsCodec Serialize.unit)
        (ToJs_UpgradeMessages
            { requestId = requestId
            , otherUserId = id.otherUserId
            , data = List.map forgetContent messages
            }
        )
        |> Command.sendToJsBytes "encryption_to_js" encryption_to_js


encryptMessageAndNotification :
    Id EncryptManyRequestId
    -> Viewing_DmId
    -> KeyVersion
    -> Serialize.Codec e a
    -> a
    -> String
    -> Command FrontendOnly toMsg msg
encryptMessageAndNotification requestId id version dataCodec message notification =
    Serialize.encodeToBytes
        (toJsCodec Serialize.unit)
        (ToJs_EncryptManyMessages
            { requestId = requestId
            , otherUserId = id.otherUserId
            , keyVersion = version
            , data =
                [ Serialize.encodeToBytesWithoutVersion dataCodec message
                , Bytes.Encode.encode (Bytes.Encode.string notification)
                ]
            }
        )
        |> Command.sendToJsBytes "encryption_to_js" encryption_to_js


{-| The type parameter says what a ciphertext decrypts to, and the port hands back both
halves of `encryptMessageAndNotification` under whichever one the request was made with.
This puts the right one on the notification half.
-}
notificationText : EncryptedData a -> EncryptedData String
notificationText (EncryptedData version bytes) =
    EncryptedData version bytes


decryptManyMessages : Id DecryptManyRequestId -> Viewing_DmId -> List (EncryptedData a) -> Command FrontendOnly toMsg msg
decryptManyMessages requestId id messages =
    Serialize.encodeToBytes
        (toJsCodec Serialize.unit)
        (ToJs_DecryptManyMessages
            { requestId = requestId
            , otherUserId = id.otherUserId
            , data = List.map forgetContent messages
            }
        )
        |> Command.sendToJsBytes "encryption_to_js" encryption_to_js


{-| A file gets a key of its own rather than the conversation's. The key travels inside
the message the file is attached to, which is itself encrypted, so the server holds the
ciphertext and nothing that opens it.
-}
encryptFile : Id EncryptFileRequestId -> String -> Bytes -> Command FrontendOnly toMsg msg
encryptFile requestId contentType data =
    Serialize.encodeToBytes
        (toJsCodec Serialize.unit)
        (ToJs_EncryptFile { requestId = requestId, contentType = contentType, data = data })
        |> Command.sendToJsBytes "encryption_to_js" encryption_to_js


{-| Attached files are fetched by the browser rather than by Elm, so their keys are left
with the service worker to use rather than being handed over one request at a time.
-}
storeFileKeys : List { fileHash : String, key : Bytes } -> Command FrontendOnly toMsg msg
storeFileKeys keys =
    Serialize.encodeToBytes
        (toJsCodec Serialize.unit)
        (ToJs_StoreFileKeys keys)
        |> Command.sendToJsBytes "encryption_to_js" encryption_to_js


toJsCodec : Serialize.Codec e data -> Serialize.Codec e (ToJs data)
toJsCodec dataCodec =
    Serialize.customType
        (\a b c d e f g h value ->
            case value of
                ToJs_StoreSharedSecret argA ->
                    a argA

                ToJs_EncryptNewMessage argA ->
                    b argA

                ToJs_DecryptNewMessage argA ->
                    c argA

                ToJs_DecryptManyMessages argA ->
                    d argA

                ToJs_EncryptManyMessages argA ->
                    e argA

                ToJs_EncryptFile argA ->
                    f argA

                ToJs_StoreFileKeys argA ->
                    g argA

                ToJs_UpgradeMessages argA ->
                    h argA
        )
        |> Serialize.variant1
            ToJs_StoreSharedSecret
            (Serialize.record
                (\otherUserId version sharedSecret ->
                    { otherUserId = otherUserId, keyVersion = version, sharedSecret = sharedSecret }
                )
                |> Serialize.field .otherUserId Id.codec
                |> Serialize.field .keyVersion keyVersionCodec
                |> Serialize.field .sharedSecret Serialize.bytes
                |> Serialize.finishRecord
            )
        |> Serialize.variant1
            ToJs_EncryptNewMessage
            (Serialize.record
                (\requestId otherUserId version data ->
                    { requestId = requestId, otherUserId = otherUserId, keyVersion = version, data = data }
                )
                |> Serialize.field .requestId Id.codec
                |> Serialize.field .otherUserId Id.codec
                |> Serialize.field .keyVersion keyVersionCodec
                |> Serialize.field .data dataCodec
                |> Serialize.finishRecord
            )
        |> Serialize.variant1
            ToJs_DecryptNewMessage
            (Serialize.record
                (\requestId otherUserId data -> { requestId = requestId, otherUserId = otherUserId, data = data })
                |> Serialize.field .requestId Id.codec
                |> Serialize.field .otherUserId Id.codec
                |> Serialize.field .data encryptedDataCodec
                |> Serialize.finishRecord
            )
        |> Serialize.variant1
            ToJs_DecryptManyMessages
            (Serialize.record
                (\requestId otherUserId data -> { requestId = requestId, otherUserId = otherUserId, data = data })
                |> Serialize.field .requestId Id.codec
                |> Serialize.field .otherUserId Id.codec
                |> Serialize.field .data (Serialize.list encryptedDataCodec)
                |> Serialize.finishRecord
            )
        |> Serialize.variant1
            ToJs_EncryptManyMessages
            (Serialize.record
                (\requestId otherUserId version data ->
                    { requestId = requestId, otherUserId = otherUserId, keyVersion = version, data = data }
                )
                |> Serialize.field .requestId Id.codec
                |> Serialize.field .otherUserId Id.codec
                |> Serialize.field .keyVersion keyVersionCodec
                |> Serialize.field .data (Serialize.list Serialize.bytes)
                |> Serialize.finishRecord
            )
        |> Serialize.variant1
            ToJs_EncryptFile
            (Serialize.record
                (\requestId contentType data ->
                    { requestId = requestId, contentType = contentType, data = data }
                )
                |> Serialize.field .requestId Id.codec
                |> Serialize.field .contentType Serialize.string
                |> Serialize.field .data Serialize.bytes
                |> Serialize.finishRecord
            )
        |> Serialize.variant1
            ToJs_StoreFileKeys
            (Serialize.list
                (Serialize.record (\fileHash key -> { fileHash = fileHash, key = key })
                    |> Serialize.field .fileHash Serialize.string
                    |> Serialize.field .key Serialize.bytes
                    |> Serialize.finishRecord
                )
            )
        |> Serialize.variant1
            ToJs_UpgradeMessages
            (Serialize.record
                (\requestId otherUserId data -> { requestId = requestId, otherUserId = otherUserId, data = data })
                |> Serialize.field .requestId Id.codec
                |> Serialize.field .otherUserId Id.codec
                |> Serialize.field .data (Serialize.list encryptedDataCodec)
                |> Serialize.finishRecord
            )
        |> Serialize.finishCustomType


type FromJs a
    = FromJs_SharedSecretStored (Id UserId) KeyVersion
    | FromJs_SharedSecretFailed (Id UserId) String
    | FromJs_NewMessageEncrypted (Id EncryptRequestId) (EncryptedData a)
    | FromJs_NewMessageEncryptFailed (Id EncryptRequestId) String
    | FromJs_NewMessageDecrypted (Id DecryptRequestId) a
    | FromJs_NewMessageDecryptFailed (Id DecryptRequestId)
    | FromJs_ManyMessagesDecrypted (Id DecryptManyRequestId) (List (Result () a))
    | FromJs_ManyMessagesEncrypted (Id EncryptManyRequestId) (List (EncryptedData a))
    | FromJs_ManyMessagesEncryptFailed (Id EncryptManyRequestId) String
    | FromJs_FileEncrypted
        (Id EncryptFileRequestId)
        { key : Bytes
        , data : Bytes
        , thumbnail : Maybe Bytes
        , measured : Maybe FileStatus.MeasuredFile
        }
    | FromJs_FileEncryptFailed (Id EncryptFileRequestId) String
    | FromJs_MessagesUpgraded (Id UpgradeRequestId) (List (Result () (EncryptedData a)))
    | FromJs_MessagesUpgradeFailed (Id UpgradeRequestId) String


port encryption_to_js : Bytes -> Cmd msg


port encryption_from_js : (Bytes -> msg) -> Sub msg


fromJs : Serialize.Codec e a -> (Result String (FromJs a) -> msg) -> Subscription FrontendOnly msg
fromJs aCodec msg =
    Subscription.fromJsBytes
        "encryption_from_js"
        encryption_from_js
        (\bytes ->
            case Serialize.decodeFromBytes (fromJsCodec aCodec) bytes of
                Ok fromJs_ ->
                    msg (Ok fromJs_)

                Err _ ->
                    msg (Err "The browser sent back something this app can't read")
        )


fromJsCodec : Serialize.Codec e a -> Serialize.Codec e (FromJs a)
fromJsCodec aCodec =
    Serialize.customType
        (\a b c d e f g h i j k l m value ->
            case value of
                FromJs_SharedSecretStored argA argB ->
                    a argA argB

                FromJs_SharedSecretFailed argA argB ->
                    b argA argB

                FromJs_NewMessageEncrypted argA argB ->
                    c argA argB

                FromJs_NewMessageEncryptFailed argA argB ->
                    d argA argB

                FromJs_NewMessageDecrypted argA argB ->
                    e argA argB

                FromJs_NewMessageDecryptFailed argA ->
                    f argA

                FromJs_ManyMessagesDecrypted argA argB ->
                    g argA argB

                FromJs_ManyMessagesEncrypted argA argB ->
                    h argA argB

                FromJs_ManyMessagesEncryptFailed argA argB ->
                    i argA argB

                FromJs_FileEncrypted argA argB ->
                    j argA argB

                FromJs_FileEncryptFailed argA argB ->
                    k argA argB

                FromJs_MessagesUpgraded argA argB ->
                    l argA argB

                FromJs_MessagesUpgradeFailed argA argB ->
                    m argA argB
        )
        |> Serialize.variant2 FromJs_SharedSecretStored Id.codec keyVersionCodec
        |> Serialize.variant2 FromJs_SharedSecretFailed Id.codec Serialize.string
        |> Serialize.variant2 FromJs_NewMessageEncrypted Id.codec encryptedDataCodec
        |> Serialize.variant2 FromJs_NewMessageEncryptFailed Id.codec Serialize.string
        |> Serialize.variant2 FromJs_NewMessageDecrypted Id.codec aCodec
        |> Serialize.variant1 FromJs_NewMessageDecryptFailed Id.codec
        |> Serialize.variant2
            FromJs_ManyMessagesDecrypted
            Id.codec
            (Serialize.list (Serialize.result Serialize.unit aCodec))
        |> Serialize.variant2 FromJs_ManyMessagesEncrypted Id.codec (Serialize.list encryptedDataCodec)
        |> Serialize.variant2 FromJs_ManyMessagesEncryptFailed Id.codec Serialize.string
        |> Serialize.variant2
            FromJs_FileEncrypted
            Id.codec
            (Serialize.record
                (\key data thumbnail measured ->
                    { key = key, data = data, thumbnail = thumbnail, measured = measured }
                )
                |> Serialize.field .key Serialize.bytes
                |> Serialize.field .data Serialize.bytes
                |> Serialize.field .thumbnail (Serialize.maybe Serialize.bytes)
                |> Serialize.field .measured (Serialize.maybe FileStatus.measuredFileSerializeCodec)
                |> Serialize.finishRecord
            )
        |> Serialize.variant2 FromJs_FileEncryptFailed Id.codec Serialize.string
        |> Serialize.variant2
            FromJs_MessagesUpgraded
            Id.codec
            (Serialize.list (Serialize.result Serialize.unit encryptedDataCodec))
        |> Serialize.variant2 FromJs_MessagesUpgradeFailed Id.codec Serialize.string
        |> Serialize.finishCustomType


{-| A key version, then the ciphertext.
-}
encryptedDataCodec : Serialize.Codec e (EncryptedData a)
encryptedDataCodec =
    Serialize.record EncryptedData
        |> Serialize.field keyVersion keyVersionCodec
        |> Serialize.field (\(EncryptedData _ bytes) -> bytes) Serialize.bytes
        |> Serialize.finishRecord


{-| A 32 bit index starting from 1, which is how `Serialize.enum` writes it.
-}
keyVersionCodec : Serialize.Codec e KeyVersion
keyVersionCodec =
    Serialize.enum X25519Only [ X25519Only, X25519AndMlKem ]
