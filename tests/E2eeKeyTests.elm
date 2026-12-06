module E2eeKeyTests exposing (tests)

import E2eeKey
import Expect
import MlKem
import Test exposing (Test)
import X25519


tests : Test
tests =
    Test.describe "E2eeKey"
        [ Test.test "A key reads back as the same key" <|
            \_ ->
                case E2eeKey.parse (E2eeKey.toString alice) of
                    Ok (E2eeKey.HybridKey parsed) ->
                        E2eeKey.publicKey parsed |> Expect.equal (E2eeKey.publicKey alice)

                    Ok (E2eeKey.LegacyKey _) ->
                        Expect.fail "A key with an ML-KEM half read back as one from before ML-KEM"

                    Err error ->
                        Expect.fail error
        , Test.test "A key from before ML-KEM reads back as one" <|
            \_ ->
                case E2eeKey.parse (X25519.privateKeyToString aliceLegacy) of
                    Ok (E2eeKey.LegacyKey parsed) ->
                        X25519.toPublicKey parsed |> Expect.equal (X25519.toPublicKey aliceLegacy)

                    Ok (E2eeKey.HybridKey _) ->
                        Expect.fail "A key from before ML-KEM read back as a full key"

                    Err error ->
                        Expect.fail error
        , Test.test "Something that isn't a key isn't read as one" <|
            \_ ->
                E2eeKey.parse "aGVsbG8="
                    |> Result.toMaybe
                    |> Expect.equal Nothing
        , Test.test "Adding an ML-KEM half keeps the X25519 half" <|
            \_ ->
                case E2eeKey.addMlKem (List.repeat 8 5) aliceLegacy of
                    Just upgraded ->
                        E2eeKey.x25519PublicKey (E2eeKey.publicKey upgraded)
                            |> Expect.equal (X25519.toPublicKey aliceLegacy)

                    Nothing ->
                        Expect.fail "Eight words is enough for an ML-KEM seed"
        , Test.describe "Checking a typed key against the account's public key"
            [ Test.test "The account's own key matches" <|
                \_ ->
                    E2eeKey.publicKeyMatches (E2eeKey.HybridKey alice) (E2eeKey.publicKey alice)
                        |> Expect.equal True
            , Test.test "Someone else's key doesn't" <|
                \_ ->
                    E2eeKey.publicKeyMatches (E2eeKey.HybridKey bob) (E2eeKey.publicKey alice)
                        |> Expect.equal False
            , Test.test "A key from before ML-KEM matches the account it upgraded to" <|
                \_ ->
                    case E2eeKey.addMlKem (List.repeat 8 5) aliceLegacy of
                        Just upgraded ->
                            E2eeKey.publicKeyMatches (E2eeKey.LegacyKey aliceLegacy) (E2eeKey.publicKey upgraded)
                                |> Expect.equal True

                        Nothing ->
                            Expect.fail "Eight words is enough for an ML-KEM seed"
            , Test.test "An upgraded key matches the account it upgraded from" <|
                \_ ->
                    case E2eeKey.addMlKem (List.repeat 8 5) aliceLegacy of
                        Just upgraded ->
                            E2eeKey.publicKeyMatches
                                (E2eeKey.HybridKey upgraded)
                                (E2eeKey.LegacyPublicKey (X25519.toPublicKey aliceLegacy))
                                |> Expect.equal True

                        Nothing ->
                            Expect.fail "Eight words is enough for an ML-KEM seed"
            , Test.test "A different ML-KEM half with the same X25519 half doesn't match" <|
                \_ ->
                    case ( E2eeKey.addMlKem (List.repeat 8 5) aliceLegacy, E2eeKey.addMlKem (List.repeat 8 6) aliceLegacy ) of
                        ( Just first, Just second ) ->
                            E2eeKey.publicKeyMatches (E2eeKey.HybridKey first) (E2eeKey.publicKey second)
                                |> Expect.equal False

                        _ ->
                            Expect.fail "Eight words is enough for an ML-KEM seed"
            ]
        , Test.test "Both sides of a conversation get the same key, and so does the side that encapsulated on another device" <|
            \_ ->
                case ( exchange 1000, X25519.sharedSecret (E2eeKey.x25519 alice) (E2eeKey.x25519PublicKey (E2eeKey.publicKey bob)) ) of
                    ( Just ( aliceMlKemSecret, ciphertext ), Just x25519Secret ) ->
                        let
                            bobMlKemSecret : MlKem.SharedSecret
                            bobMlKemSecret =
                                MlKem.decapsulate (E2eeKey.decapsulationKey bob) ciphertext

                            aliceAgain : Maybe ( MlKem.SharedSecret, MlKem.Ciphertext )
                            aliceAgain =
                                exchange 1000
                        in
                        Expect.all
                            [ \_ ->
                                MlKem.sharedSecretToList bobMlKemSecret
                                    |> Expect.equal (MlKem.sharedSecretToList aliceMlKemSecret)
                            , \_ ->
                                Maybe.map Tuple.second aliceAgain |> Expect.equal (Just ciphertext)
                            , \_ ->
                                E2eeKey.hybridDmSecret x25519Secret bobMlKemSecret ciphertext
                                    |> Expect.equal (E2eeKey.hybridDmSecret x25519Secret aliceMlKemSecret ciphertext)
                            ]
                            ()

                    _ ->
                        Expect.fail "Couldn't make the exchange"
        , Test.test "Encapsulating again at another time gives a different key" <|
            \_ ->
                Maybe.map Tuple.second (exchange 1000)
                    |> Expect.notEqual (Maybe.map Tuple.second (exchange 2000))
        , Test.test "A fingerprint is grouped hex" <|
            \_ ->
                E2eeKey.fingerprint (E2eeKey.publicKey alice)
                    |> String.filter (\char -> char /= ' ')
                    |> String.all Char.isHexDigit
                    |> Expect.equal True
        ]


exchange : Int -> Maybe ( MlKem.SharedSecret, MlKem.Ciphertext )
exchange encapsulatedAt =
    E2eeKey.encapsulate
        { encapsulatedBy = 1, encapsulatedFor = 2, encapsulatedAt = encapsulatedAt }
        (E2eeKey.encapsulationKey bob)
        alice


alice : E2eeKey.PrivateKey
alice =
    case E2eeKey.fromRandomWords (List.range 1 16) of
        Just key ->
            key

        Nothing ->
            Debug.todo "Sixteen words is enough for a private key"


bob : E2eeKey.PrivateKey
bob =
    case E2eeKey.fromRandomWords (List.range 101 116) of
        Just key ->
            key

        Nothing ->
            Debug.todo "Sixteen words is enough for a private key"


aliceLegacy : X25519.PrivateKey
aliceLegacy =
    E2eeKey.x25519 alice
