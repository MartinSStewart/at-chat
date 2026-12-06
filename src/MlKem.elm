module MlKem exposing
    ( Ciphertext
    , DecapsulationKey
    , EncapsulationKey
    , SharedSecret
    , ciphertextFromList
    , ciphertextToList
    , decapsulate
    , decapsulationKeyFromList
    , decapsulationKeyToList
    , encapsulate
    , encapsulationKeyFromList
    , encapsulationKeyToList
    , keyPairFromSeed
    , sharedSecretToList
    )

{-| ML-KEM-768 (FIPS 203), in pure Elm.

This is the post-quantum half of the hybrid key agreement for encrypted DMs, written in
Elm for the same reason `X25519` is: so the real handshake runs inside `lamdera/program-test`
instead of a mock.

Like `X25519`, this does not generate randomness. `keyPairFromSeed` takes the 64 bytes
FIPS 203 calls d and z, and `encapsulate` takes the 32 byte m, so the caller has to get
those from `crypto.getRandomValues`. Those are exactly the "internal" functions FIPS 203
section 6 describes, which is also what NIST's test vectors exercise.

Nothing here is constant time either. Decapsulation compares ciphertexts with `==`, and
the JavaScript engine makes no timing promises about any of it, so treat side channel
resistance as best effort.

Bytes are lists of ints in [0, 256) throughout, which is also how `Sha3` works.

-}

import Array exposing (Array)
import List.Extra
import Sha3


{-| OpaqueVariants. 1184 bytes, which have passed the modulus check from FIPS 203
section 7.2.
-}
type EncapsulationKey
    = EncapsulationKey (List Int)


{-| OpaqueVariants. 2400 bytes, which have passed the hash check from FIPS 203 section 7.3.
-}
type DecapsulationKey
    = DecapsulationKey (List Int)


{-| OpaqueVariants. 1088 bytes.
-}
type Ciphertext
    = Ciphertext (List Int)


{-| OpaqueVariants. 32 bytes.
-}
type SharedSecret
    = SharedSecret (List Int)


k : Int
k =
    3


q : Int
q =
    3329


encapsulationKeyLength : Int
encapsulationKeyLength =
    384 * k + 32


decapsulationKeyLength : Int
decapsulationKeyLength =
    768 * k + 96


ciphertextLength : Int
ciphertextLength =
    32 * (du * k + dv)


du : Int
du =
    10


dv : Int
dv =
    4



-- PUBLIC API


{-| ML-KEM.KeyGen\_internal. `d` and `z` are 32 random bytes each.
-}
keyPairFromSeed : { d : List Int, z : List Int } -> Maybe ( EncapsulationKey, DecapsulationKey )
keyPairFromSeed { d, z } =
    if isBytes 32 d && isBytes 32 z then
        let
            pke : { encryptionKey : List Int, decryptionKey : List Int }
            pke =
                pkeKeyGen d
        in
        Just
            ( EncapsulationKey pke.encryptionKey
            , DecapsulationKey
                (pke.decryptionKey ++ pke.encryptionKey ++ Sha3.hash256 pke.encryptionKey ++ z)
            )

    else
        Nothing


{-| ML-KEM.Encaps\_internal. `m` is 32 random bytes.
-}
encapsulate : List Int -> EncapsulationKey -> Maybe ( SharedSecret, Ciphertext )
encapsulate m (EncapsulationKey encapsulationKey) =
    if isBytes 32 m then
        let
            ( sharedSecret, r ) =
                Sha3.hash512 (m ++ Sha3.hash256 encapsulationKey) |> List.Extra.splitAt 32
        in
        Just ( SharedSecret sharedSecret, Ciphertext (pkeEncrypt encapsulationKey m r) )

    else
        Nothing


{-| ML-KEM.Decaps\_internal. A ciphertext that doesn't decrypt to what it was made from
gives a key derived from z and the ciphertext instead of an error ("implicit rejection"),
so that someone sending tampered ciphertexts learns nothing from what comes back.
-}
decapsulate : DecapsulationKey -> Ciphertext -> SharedSecret
decapsulate (DecapsulationKey decapsulationKey) (Ciphertext ciphertext) =
    let
        ( decryptionKey, rest ) =
            List.Extra.splitAt (384 * k) decapsulationKey

        ( encapsulationKey, rest2 ) =
            List.Extra.splitAt encapsulationKeyLength rest

        ( h, z ) =
            List.Extra.splitAt 32 rest2

        m : List Int
        m =
            pkeDecrypt decryptionKey ciphertext

        ( sharedSecret, r ) =
            Sha3.hash512 (m ++ h) |> List.Extra.splitAt 32
    in
    if pkeEncrypt encapsulationKey m r == ciphertext then
        SharedSecret sharedSecret

    else
        SharedSecret (Sha3.shake256 32 (z ++ ciphertext))


{-| Checks the length, and that every coefficient is already reduced mod q (FIPS 203
section 7.2).
-}
encapsulationKeyFromList : List Int -> Maybe EncapsulationKey
encapsulationKeyFromList bytes =
    if isBytes encapsulationKeyLength bytes then
        let
            encodedT : List Int
            encodedT =
                List.take (384 * k) bytes
        in
        if (byteDecode 12 encodedT |> List.map (modBy q) |> byteEncode 12) == encodedT then
            Just (EncapsulationKey bytes)

        else
            Nothing

    else
        Nothing


encapsulationKeyToList : EncapsulationKey -> List Int
encapsulationKeyToList (EncapsulationKey bytes) =
    bytes


{-| Checks the length, and that the hash of the encapsulation key inside it is right
(FIPS 203 section 7.3).
-}
decapsulationKeyFromList : List Int -> Maybe DecapsulationKey
decapsulationKeyFromList bytes =
    if isBytes decapsulationKeyLength bytes then
        let
            encapsulationKey : List Int
            encapsulationKey =
                List.drop (384 * k) bytes |> List.take encapsulationKeyLength

            h : List Int
            h =
                List.drop (768 * k + 32) bytes |> List.take 32
        in
        if Sha3.hash256 encapsulationKey == h then
            Just (DecapsulationKey bytes)

        else
            Nothing

    else
        Nothing


decapsulationKeyToList : DecapsulationKey -> List Int
decapsulationKeyToList (DecapsulationKey bytes) =
    bytes


ciphertextFromList : List Int -> Maybe Ciphertext
ciphertextFromList bytes =
    if isBytes ciphertextLength bytes then
        Just (Ciphertext bytes)

    else
        Nothing


ciphertextToList : Ciphertext -> List Int
ciphertextToList (Ciphertext bytes) =
    bytes


sharedSecretToList : SharedSecret -> List Int
sharedSecretToList (SharedSecret bytes) =
    bytes


isBytes : Int -> List Int -> Bool
isBytes length bytes =
    List.length bytes == length && List.all (\byte -> byte >= 0 && byte < 256) bytes



-- K-PKE


{-| K-PKE.KeyGen (FIPS 203 algorithm 13).
-}
pkeKeyGen : List Int -> { encryptionKey : List Int, decryptionKey : List Int }
pkeKeyGen d =
    let
        ( rho, sigma ) =
            Sha3.hash512 (d ++ [ k ]) |> List.Extra.splitAt 32

        sHat : List (List Int)
        sHat =
            List.range 0 (k - 1) |> List.map (\n -> samplePolyCbd (prf sigma n) |> ntt)

        eHat : List (List Int)
        eHat =
            List.range k (2 * k - 1) |> List.map (\n -> samplePolyCbd (prf sigma n) |> ntt)

        tHat : List (List Int)
        tHat =
            List.map2
                (\row e -> polyAdd (dotNtt row sHat) e)
                (matrix rho)
                eHat
    in
    { encryptionKey = List.concatMap (byteEncode 12) tHat ++ rho
    , decryptionKey = List.concatMap (byteEncode 12) sHat
    }


{-| K-PKE.Encrypt (FIPS 203 algorithm 14). The encryption key has been checked by
`encapsulationKeyFromList` already.
-}
pkeEncrypt : List Int -> List Int -> List Int -> List Int
pkeEncrypt encryptionKey m r =
    let
        ( encodedT, rho ) =
            List.Extra.splitAt (384 * k) encryptionKey

        tHat : List (List Int)
        tHat =
            List.Extra.greedyGroupsOf 384 encodedT |> List.map (byteDecode 12)

        yHat : List (List Int)
        yHat =
            List.range 0 (k - 1) |> List.map (\n -> samplePolyCbd (prf r n) |> ntt)

        e1 : List (List Int)
        e1 =
            List.range k (2 * k - 1) |> List.map (\n -> samplePolyCbd (prf r n))

        e2 : List Int
        e2 =
            samplePolyCbd (prf r (2 * k))

        u : List (List Int)
        u =
            List.map2
                (\row e -> polyAdd (inverseNtt (dotNtt row yHat)) e)
                (transposedMatrix rho)
                e1

        mu : List Int
        mu =
            byteDecode 1 m |> List.map (decompress 1)

        v : List Int
        v =
            polyAdd (polyAdd (inverseNtt (dotNtt tHat yHat)) e2) mu
    in
    List.concatMap (\poly -> List.map (compress du) poly |> byteEncode du) u
        ++ byteEncode dv (List.map (compress dv) v)


{-| K-PKE.Decrypt (FIPS 203 algorithm 15).
-}
pkeDecrypt : List Int -> List Int -> List Int
pkeDecrypt decryptionKey ciphertext =
    let
        ( c1, c2 ) =
            List.Extra.splitAt (32 * du * k) ciphertext

        u : List (List Int)
        u =
            List.Extra.greedyGroupsOf (32 * du) c1
                |> List.map (\bytes -> byteDecode du bytes |> List.map (decompress du))

        v : List Int
        v =
            byteDecode dv c2 |> List.map (decompress dv)

        sHat : List (List Int)
        sHat =
            List.Extra.greedyGroupsOf 384 decryptionKey |> List.map (\bytes -> byteDecode 12 bytes |> List.map (modBy q))

        w : List Int
        w =
            polySub v (inverseNtt (dotNtt sHat (List.map ntt u)))
    in
    List.map (compress 1) w |> byteEncode 1


{-| Row i holds Â[i][j] for each j.
-}
matrix : List Int -> List (List (List Int))
matrix rho =
    List.range 0 (k - 1)
        |> List.map (\i -> List.range 0 (k - 1) |> List.map (\j -> sampleNtt (rho ++ [ j, i ])))


{-| Row i holds Â[j][i] for each j.
-}
transposedMatrix : List Int -> List (List (List Int))
transposedMatrix rho =
    List.range 0 (k - 1)
        |> List.map (\i -> List.range 0 (k - 1) |> List.map (\j -> sampleNtt (rho ++ [ i, j ])))


dotNtt : List (List Int) -> List (List Int) -> List Int
dotNtt row vector =
    List.map2 multiplyNtts row vector
        |> List.foldl polyAdd (List.repeat 256 0)


{-| PRF with η = 2 (FIPS 203 section 4.1).
-}
prf : List Int -> Int -> List Int
prf seed n =
    Sha3.shake256 128 (seed ++ [ n ])



-- SAMPLING


{-| SampleNTT (FIPS 203 algorithm 7). Rejection sampling almost never needs more than
five SHAKE128 blocks, but in case it does this tries again with twice as many.
-}
sampleNtt : List Int -> List Int
sampleNtt seed =
    sampleNttWithLength (168 * 5) seed


sampleNttWithLength : Int -> List Int -> List Int
sampleNttWithLength length seed =
    case sampleNttHelp 0 [] (Sha3.shake128 length seed) of
        Just poly ->
            poly

        Nothing ->
            sampleNttWithLength (length * 2) seed


sampleNttHelp : Int -> List Int -> List Int -> Maybe (List Int)
sampleNttHelp count output bytes =
    if count >= 256 then
        Just (List.reverse output)

    else
        case bytes of
            c0 :: c1 :: c2 :: rest ->
                let
                    d1 : Int
                    d1 =
                        c0 + 256 * modBy 16 c1

                    d2 : Int
                    d2 =
                        c1 // 16 + 16 * c2

                    ( count2, output2 ) =
                        if d1 < q then
                            ( count + 1, d1 :: output )

                        else
                            ( count, output )
                in
                if d2 < q && count2 < 256 then
                    sampleNttHelp (count2 + 1) (d2 :: output2) rest

                else
                    sampleNttHelp count2 output2 rest

            _ ->
                Nothing


{-| SamplePolyCBD with η = 2 (FIPS 203 algorithm 8). Each byte gives two coefficients, low
four bits first, and each coefficient is the first two of its bits added up minus the
other two.
-}
samplePolyCbd : List Int -> List Int
samplePolyCbd bytes =
    List.concatMap
        (\byte ->
            [ centeredBinomial (modBy 16 byte)
            , centeredBinomial (byte // 16)
            ]
        )
        bytes


centeredBinomial : Int -> Int
centeredBinomial nibble =
    modBy q
        (modBy 2 nibble
            + modBy 2 (nibble // 2)
            - modBy 2 (nibble // 4)
            - modBy 2 (nibble // 8)
        )



-- POLYNOMIALS


polyAdd : List Int -> List Int -> List Int
polyAdd a b =
    List.map2 (\x y -> modBy q (x + y)) a b


polySub : List Int -> List Int -> List Int
polySub a b =
    List.map2 (\x y -> modBy q (x - y)) a b


{-| NTT (FIPS 203 algorithm 9). Each layer splits the polynomial into blocks of twice the
layer's length, and the zetas for a layer's blocks are consecutive entries of `zetas`.
-}
ntt : List Int -> List Int
ntt poly =
    List.foldl
        (\length acc ->
            List.map2
                (\zeta block ->
                    let
                        ( a, b ) =
                            List.Extra.splitAt length block

                        t : List Int
                        t =
                            List.map (\x -> modBy q (zeta * x)) b
                    in
                    polyAdd a t ++ polySub a t
                )
                (zetasFrom (128 // length) (128 // length))
                (List.Extra.greedyGroupsOf (2 * length) acc)
                |> List.concat
        )
        poly
        [ 128, 64, 32, 16, 8, 4, 2 ]


{-| NTT⁻¹ (FIPS 203 algorithm 10), which walks the zetas backwards.
-}
inverseNtt : List Int -> List Int
inverseNtt poly =
    List.foldl
        (\length acc ->
            List.map2
                (\zeta block ->
                    let
                        ( a, b ) =
                            List.Extra.splitAt length block
                    in
                    polyAdd a b ++ List.map (\x -> modBy q (zeta * x)) (polySub b a)
                )
                (zetasFrom (128 // length) (128 // length) |> List.reverse)
                (List.Extra.greedyGroupsOf (2 * length) acc)
                |> List.concat
        )
        poly
        [ 2, 4, 8, 16, 32, 64, 128 ]
        |> List.map (\x -> modBy q (x * 3303))


zetasFrom : Int -> Int -> List Int
zetasFrom start count =
    List.range start (start + count - 1)
        |> List.map (\index -> Array.get index zetas |> Maybe.withDefault 0)


{-| MultiplyNTTs (FIPS 203 algorithm 11), as 128 products of degree one polynomials.
-}
multiplyNtts : List Int -> List Int -> List Int
multiplyNtts f g =
    multiplyNttsHelp [] gammas f g


multiplyNttsHelp : List Int -> List Int -> List Int -> List Int -> List Int
multiplyNttsHelp output gammasLeft f g =
    case ( gammasLeft, f, g ) of
        ( gamma :: gammasRest, a0 :: a1 :: fRest, b0 :: b1 :: gRest ) ->
            multiplyNttsHelp
                (modBy q (a0 * b1 + a1 * b0) :: modBy q (a0 * b0 + modBy q (a1 * b1) * gamma) :: output)
                gammasRest
                fRest
                gRest

        _ ->
            List.reverse output


{-| ζ^BitRev7(i) mod q for i from 0 to 127, where ζ = 17.
-}
zetas : Array Int
zetas =
    List.range 0 127 |> List.map (\i -> powModQ 17 (bitReverse7 i)) |> Array.fromList


{-| ζ^(2·BitRev7(i) + 1) mod q for i from 0 to 127.
-}
gammas : List Int
gammas =
    List.range 0 127 |> List.map (\i -> powModQ 17 (2 * bitReverse7 i + 1))


bitReverse7 : Int -> Int
bitReverse7 value =
    List.range 0 6
        |> List.foldl (\bit acc -> acc * 2 + modBy 2 (value // (2 ^ bit))) 0


powModQ : Int -> Int -> Int
powModQ base exponent =
    List.foldl (\_ acc -> modBy q (acc * base)) 1 (List.range 1 exponent)



-- ENCODING


{-| ByteEncode (FIPS 203 algorithm 5): each value takes `d` bits, least significant first,
packed into bytes least significant bit first.
-}
byteEncode : Int -> List Int -> List Int
byteEncode d values =
    byteEncodeHelp d values 0 0 []


byteEncodeHelp : Int -> List Int -> Int -> Int -> List Int -> List Int
byteEncodeHelp d values acc accBits output =
    if accBits >= 8 then
        byteEncodeHelp d values (acc // 256) (accBits - 8) (modBy 256 acc :: output)

    else
        case values of
            value :: rest ->
                byteEncodeHelp d rest (acc + value * 2 ^ accBits) (accBits + d) output

            [] ->
                List.reverse output


{-| ByteDecode (FIPS 203 algorithm 6), without the reduction mod q that d = 12 calls for,
which is left to the caller.
-}
byteDecode : Int -> List Int -> List Int
byteDecode d bytes =
    byteDecodeHelp d bytes 0 0 []


byteDecodeHelp : Int -> List Int -> Int -> Int -> List Int -> List Int
byteDecodeHelp d bytes acc accBits output =
    if accBits >= d then
        byteDecodeHelp d bytes (acc // 2 ^ d) (accBits - d) (modBy (2 ^ d) acc :: output)

    else
        case bytes of
            byte :: rest ->
                byteDecodeHelp d rest (acc + byte * 2 ^ accBits) (accBits + 8) output

            [] ->
                List.reverse output


{-| Compress (FIPS 203 equation 4.7): round(2^d / q · x) mod 2^d, in integers.
-}
compress : Int -> Int -> Int
compress d x =
    modBy (2 ^ d) ((x * 2 ^ (d + 1) + q) // (2 * q))


{-| Decompress (FIPS 203 equation 4.8): round(q / 2^d · y), in integers.
-}
decompress : Int -> Int -> Int
decompress d y =
    (y * q * 2 + 2 ^ d) // 2 ^ (d + 1)
