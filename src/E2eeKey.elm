module E2eeKey exposing
    ( ParsedKey(..)
    , PrivateKey
    , PublicKey(..)
    , addMlKem
    , decapsulationKey
    , encapsulate
    , encapsulationKey
    , fingerprint
    , fromRandomWords
    , hybridDmSecret
    , mlKemPublicKey
    , parse
    , publicKey
    , publicKeyMatches
    , toString
    , x25519
    , x25519PublicKey
    )

{-| A user's private key for encrypted DMs: an X25519 key and an ML-KEM-768 seed, saved
together as one base64 string.

A DM's key comes from both, so it stays secret as long as either X25519 or ML-KEM does.
Accounts made before ML-KEM was added have a 32 byte X25519 key on its own, which `parse`
reads as a `LegacyKey`; `addMlKem` turns one of those into a full key, keeping the X25519
half so existing conversations can still be read.

-}

import Base64
import Bytes exposing (Bytes)
import Bytes.Decode
import Bytes.Encode
import List.Extra
import MlKem
import Sha3
import X25519


{-| OpaqueVariants. The ML-KEM key pair is worked out once when the key is made, since it
takes a few milliseconds, rather than every time it's needed.
-}
type PrivateKey
    = PrivateKey
        { x25519 : X25519.PrivateKey
        , mlKemSeed : List Int
        , encapsulationKey : MlKem.EncapsulationKey
        , decapsulationKey : MlKem.DecapsulationKey
        }


type ParsedKey
    = LegacyKey X25519.PrivateKey
    | HybridKey PrivateKey


{-| What an account publishes. Accounts that made their key before ML-KEM was added only
have the X25519 half until they add one with `addMlKem`.
-}
type PublicKey
    = LegacyPublicKey X25519.PublicKey
    | HybridPublicKey X25519.PublicKey MlKem.EncapsulationKey


publicKey : PrivateKey -> PublicKey
publicKey (PrivateKey key) =
    HybridPublicKey (X25519.toPublicKey key.x25519) key.encapsulationKey


x25519PublicKey : PublicKey -> X25519.PublicKey
x25519PublicKey key =
    case key of
        LegacyPublicKey x25519Key ->
            x25519Key

        HybridPublicKey x25519Key _ ->
            x25519Key


mlKemPublicKey : PublicKey -> Maybe MlKem.EncapsulationKey
mlKemPublicKey key =
    case key of
        LegacyPublicKey _ ->
            Nothing

        HybridPublicKey _ encapsulationKey2 ->
            Just encapsulationKey2


{-| Whether a typed in key belongs to an account with this public key. Only the X25519
halves are compared when either side lacks an ML-KEM half: an old key still belongs to an
account that has since added one, which is how someone with the old key saved can be told
they need the new one rather than that theirs is wrong, and a new key belongs to an account
whose server never heard about the ML-KEM half, so it can be sent again.
-}
publicKeyMatches : ParsedKey -> PublicKey -> Bool
publicKeyMatches parsed accountKey =
    case ( parsed, accountKey ) of
        ( HybridKey key, HybridPublicKey _ _ ) ->
            publicKey key == accountKey

        ( HybridKey key, LegacyPublicKey x25519Key ) ->
            X25519.toPublicKey (x25519 key) == x25519Key

        ( LegacyKey x25519Key, _ ) ->
            X25519.toPublicKey x25519Key == x25519PublicKey accountKey


{-| A short hash of the whole public key, for showing to people. The full key is over a
kilobyte once it has an ML-KEM half.
-}
fingerprint : PublicKey -> String
fingerprint key =
    (case key of
        LegacyPublicKey x25519Key ->
            labelBytes "at-chat public key v1" ++ x25519Bytes x25519Key

        HybridPublicKey x25519Key encapsulationKey2 ->
            labelBytes "at-chat public key v2"
                ++ x25519Bytes x25519Key
                ++ MlKem.encapsulationKeyToList encapsulationKey2
    )
        |> Sha3.hash256
        |> List.take 16
        |> List.map (\byte -> String.fromList [ hexDigit (byte // 16), hexDigit (modBy 16 byte) ])
        |> List.Extra.groupsOf 2
        |> List.map String.concat
        |> String.join " "


x25519Bytes : X25519.PublicKey -> List Int
x25519Bytes key =
    X25519.publicKeyToBytes key |> bytesToList |> Maybe.withDefault []


hexDigit : Int -> Char
hexDigit value =
    String.toList "0123456789abcdef" |> List.drop value |> List.head |> Maybe.withDefault '0'


{-| Sixteen words from `crypto.getRandomValues`: the first eight become the X25519 key and
the next eight the ML-KEM seed.
-}
fromRandomWords : List Int -> Maybe PrivateKey
fromRandomWords words =
    case X25519.privateKeyFromListInt words of
        Just x25519Key ->
            addMlKem (List.drop 8 words) x25519Key

        Nothing ->
            Nothing


{-| Gives an X25519 key an ML-KEM half, from eight words of `crypto.getRandomValues`.
-}
addMlKem : List Int -> X25519.PrivateKey -> Maybe PrivateKey
addMlKem words x25519Key =
    let
        seed : List Int
        seed =
            List.take 8 words |> List.concatMap (\word -> wordToBytes (modBy 4294967296 word))
    in
    if List.length seed == 32 then
        fromParts x25519Key seed

    else
        Nothing


fromParts : X25519.PrivateKey -> List Int -> Maybe PrivateKey
fromParts x25519Key seed =
    let
        expanded : List Int
        expanded =
            Sha3.hash512 (labelBytes "at-chat ml-kem key" ++ seed)
    in
    case MlKem.keyPairFromSeed { d = List.take 32 expanded, z = List.drop 32 expanded } of
        Just ( encapsulationKey2, decapsulationKey2 ) ->
            PrivateKey
                { x25519 = x25519Key
                , mlKemSeed = seed
                , encapsulationKey = encapsulationKey2
                , decapsulationKey = decapsulationKey2
                }
                |> Just

        Nothing ->
            Nothing


{-| Base64 of the 32 byte X25519 key followed by the 32 byte ML-KEM seed.
-}
toString : PrivateKey -> String
toString (PrivateKey key) =
    Bytes.Encode.sequence
        [ Bytes.Encode.bytes (X25519.privateKeyToBytes key.x25519)
        , List.map Bytes.Encode.unsignedInt8 key.mlKemSeed |> Bytes.Encode.sequence
        ]
        |> Bytes.Encode.encode
        |> Base64.fromBytes
        |> Maybe.withDefault ""


parse : String -> Result String ParsedKey
parse text =
    case Base64.toBytes (String.trim text) of
        Just bytes ->
            case Bytes.width bytes of
                32 ->
                    case X25519.privateKeyFromBytes bytes of
                        Just x25519Key ->
                            Ok (LegacyKey x25519Key)

                        Nothing ->
                            Err "Invalid private key"

                64 ->
                    case bytesToList bytes of
                        Just list ->
                            case fromPartsFromList list of
                                Just key ->
                                    Ok (HybridKey key)

                                Nothing ->
                                    Err "Invalid private key"

                        Nothing ->
                            Err "Invalid private key"

                _ ->
                    Err "Invalid private key"

        Nothing ->
            Err "Invalid base64 string"


fromPartsFromList : List Int -> Maybe PrivateKey
fromPartsFromList list =
    case List.take 32 list |> listToBytes |> X25519.privateKeyFromBytes of
        Just x25519Key ->
            fromParts x25519Key (List.drop 32 list)

        Nothing ->
            Nothing


x25519 : PrivateKey -> X25519.PrivateKey
x25519 (PrivateKey key) =
    key.x25519


encapsulationKey : PrivateKey -> MlKem.EncapsulationKey
encapsulationKey (PrivateKey key) =
    key.encapsulationKey


decapsulationKey : PrivateKey -> MlKem.DecapsulationKey
decapsulationKey (PrivateKey key) =
    key.decapsulationKey


{-| Encapsulates to someone else's ML-KEM key, with the randomness worked out from this
key's own seed, their key and the context rather than taken fresh. That way whoever
encapsulated can get the same shared secret back on another device from their private key,
which they otherwise couldn't, since only the other side can decapsulate. The seed is
secret, so the randomness still is too. The context differs each time the same two
people encapsulate (`encapsulatedAt` is a time in milliseconds), so turning encryption off
and on again gives a new key.
-}
encapsulate :
    { encapsulatedBy : Int, encapsulatedFor : Int, encapsulatedAt : Int }
    -> MlKem.EncapsulationKey
    -> PrivateKey
    -> Maybe ( MlKem.SharedSecret, MlKem.Ciphertext )
encapsulate context theirKey (PrivateKey key) =
    MlKem.encapsulate
        (Sha3.hash256
            (labelBytes "at-chat ml-kem encapsulation"
                ++ key.mlKemSeed
                ++ MlKem.encapsulationKeyToList theirKey
                ++ labelBytes
                    (String.fromInt context.encapsulatedBy
                        ++ ":"
                        ++ String.fromInt context.encapsulatedFor
                        ++ ":"
                        ++ String.fromInt context.encapsulatedAt
                    )
            )
        )
        theirKey


{-| What goes to the browser to become the DM's AES key. Hashing the ciphertext in as well
follows X-Wing (draft-connolly-cfrg-xwing-kem), which binds the result to the exact
ciphertext so a modified one can't lead to the same key.
-}
hybridDmSecret : X25519.SharedSecret -> MlKem.SharedSecret -> MlKem.Ciphertext -> Bytes
hybridDmSecret x25519Secret mlKemSecret ciphertext =
    Sha3.hash256
        (labelBytes "at-chat dm e2ee v2"
            ++ MlKem.sharedSecretToList mlKemSecret
            ++ (X25519.sharedSecretToBytes x25519Secret |> bytesToList |> Maybe.withDefault [])
            ++ MlKem.ciphertextToList ciphertext
        )
        |> listToBytes


labelBytes : String -> List Int
labelBytes label =
    Bytes.Encode.string label |> Bytes.Encode.encode |> bytesToList |> Maybe.withDefault []


wordToBytes : Int -> List Int
wordToBytes word =
    [ modBy 256 word, modBy 256 (word // 256), modBy 256 (word // 65536), word // 16777216 ]


bytesToList : Bytes -> Maybe (List Int)
bytesToList bytes =
    Bytes.Decode.decode
        (Bytes.Decode.loop
            ( Bytes.width bytes, [] )
            (\( remaining, acc ) ->
                if remaining <= 0 then
                    Bytes.Decode.succeed (Bytes.Decode.Done (List.reverse acc))

                else
                    Bytes.Decode.map (\byte -> Bytes.Decode.Loop ( remaining - 1, byte :: acc )) Bytes.Decode.unsignedInt8
            )
        )
        bytes


listToBytes : List Int -> Bytes
listToBytes list =
    List.map Bytes.Encode.unsignedInt8 list |> Bytes.Encode.sequence |> Bytes.Encode.encode
