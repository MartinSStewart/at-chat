module Sha3 exposing (hash256, hash512, shake128, shake256)

{-| SHA-3 and SHAKE (FIPS 202), in pure Elm, for `MlKem`.

Bytes go in and come out as lists of ints in [0, 256), which is the shape `MlKem` works
in throughout.

A Keccak lane is 64 bits and Elm's bitwise functions only work on 32, so each lane is a
pair of 32 bit halves. The words in a lane can come out of `Bitwise` negative, which
doesn't matter because nothing but bitwise functions ever looks at them.

-}

import Bitwise
import List.Extra


{-| SHA3-256.
-}
hash256 : List Int -> List Int
hash256 input =
    sponge 136 0x06 32 input


{-| SHA3-512.
-}
hash512 : List Int -> List Int
hash512 input =
    sponge 72 0x06 64 input


{-| SHAKE128 with `outputLength` bytes of output.
-}
shake128 : Int -> List Int -> List Int
shake128 outputLength input =
    sponge 168 0x1F outputLength input


{-| SHAKE256 with `outputLength` bytes of output.
-}
shake256 : Int -> List Int -> List Int
shake256 outputLength input =
    sponge 136 0x1F outputLength input


{-| `rate` is in bytes, and `suffix` holds the domain separation bits followed by the first
bit of the pad10\*1 padding, so that SHA-3 and SHAKE only differ in which one they pass.
-}
sponge : Int -> Int -> Int -> List Int -> List Int
sponge rate suffix outputLength input =
    List.foldl
        (\block state -> permute (xorLanes (bytesToLanes block) state))
        emptyState
        (List.Extra.greedyGroupsOf rate (input ++ padding rate suffix (List.length input)))
        |> squeeze rate outputLength []


padding : Int -> Int -> Int -> List Int
padding rate suffix inputLength =
    let
        padLength : Int
        padLength =
            rate - modBy rate inputLength
    in
    if padLength == 1 then
        [ Bitwise.or suffix 0x80 ]

    else
        suffix :: List.repeat (padLength - 2) 0 ++ [ 0x80 ]


squeeze : Int -> Int -> List (List Int) -> State -> List Int
squeeze rate outputLength output state =
    let
        block : List Int
        block =
            List.take (rate // 8) (stateToList state) |> List.concatMap laneToBytes
    in
    if outputLength <= rate then
        List.reverse (List.take outputLength block :: output) |> List.concat

    else
        squeeze rate (outputLength - rate) (block :: output) (permute state)



-- LANES


type alias Lane =
    { hi : Int
    , lo : Int
    }


laneZero : Lane
laneZero =
    { hi = 0, lo = 0 }


xor : Lane -> Lane -> Lane
xor a b =
    { hi = Bitwise.xor a.hi b.hi, lo = Bitwise.xor a.lo b.lo }


xor5 : Lane -> Lane -> Lane -> Lane -> Lane -> Lane
xor5 a b c d e =
    { hi = Bitwise.xor a.hi b.hi |> Bitwise.xor c.hi |> Bitwise.xor d.hi |> Bitwise.xor e.hi
    , lo = Bitwise.xor a.lo b.lo |> Bitwise.xor c.lo |> Bitwise.xor d.lo |> Bitwise.xor e.lo
    }


{-| Only ever called with an amount between 1 and 63.
-}
rotateLeft : Int -> Lane -> Lane
rotateLeft amount lane =
    if amount < 32 then
        { hi = Bitwise.or (Bitwise.shiftLeftBy amount lane.hi) (Bitwise.shiftRightZfBy (32 - amount) lane.lo)
        , lo = Bitwise.or (Bitwise.shiftLeftBy amount lane.lo) (Bitwise.shiftRightZfBy (32 - amount) lane.hi)
        }

    else if amount == 32 then
        { hi = lane.lo, lo = lane.hi }

    else
        { hi = Bitwise.or (Bitwise.shiftLeftBy (amount - 32) lane.lo) (Bitwise.shiftRightZfBy (64 - amount) lane.hi)
        , lo = Bitwise.or (Bitwise.shiftLeftBy (amount - 32) lane.hi) (Bitwise.shiftRightZfBy (64 - amount) lane.lo)
        }


chi : Lane -> Lane -> Lane -> Lane
chi a b c =
    { hi = Bitwise.xor a.hi (Bitwise.and (Bitwise.complement b.hi) c.hi)
    , lo = Bitwise.xor a.lo (Bitwise.and (Bitwise.complement b.lo) c.lo)
    }


{-| Lanes are little endian, so the first four bytes are the low half.
-}
bytesToLanes : List Int -> List Lane
bytesToLanes bytes =
    case bytes of
        b0 :: b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: b7 :: rest ->
            { hi = wordFromBytes b4 b5 b6 b7, lo = wordFromBytes b0 b1 b2 b3 } :: bytesToLanes rest

        _ ->
            []


wordFromBytes : Int -> Int -> Int -> Int -> Int
wordFromBytes b0 b1 b2 b3 =
    Bitwise.or
        (Bitwise.or b0 (Bitwise.shiftLeftBy 8 b1))
        (Bitwise.or (Bitwise.shiftLeftBy 16 b2) (Bitwise.shiftLeftBy 24 b3))


laneToBytes : Lane -> List Int
laneToBytes lane =
    wordToBytes lane.lo ++ wordToBytes lane.hi


wordToBytes : Int -> List Int
wordToBytes word =
    [ Bitwise.and 0xFF word
    , Bitwise.and 0xFF (Bitwise.shiftRightZfBy 8 word)
    , Bitwise.and 0xFF (Bitwise.shiftRightZfBy 16 word)
    , Bitwise.shiftRightZfBy 24 word
    ]



-- KECCAK-f[1600]


{-| The 5 by 5 lanes of Keccak's state, where lane (x, y) is `a(x + 5 * y)`.
-}
type alias State =
    { a0 : Lane
    , a1 : Lane
    , a2 : Lane
    , a3 : Lane
    , a4 : Lane
    , a5 : Lane
    , a6 : Lane
    , a7 : Lane
    , a8 : Lane
    , a9 : Lane
    , a10 : Lane
    , a11 : Lane
    , a12 : Lane
    , a13 : Lane
    , a14 : Lane
    , a15 : Lane
    , a16 : Lane
    , a17 : Lane
    , a18 : Lane
    , a19 : Lane
    , a20 : Lane
    , a21 : Lane
    , a22 : Lane
    , a23 : Lane
    , a24 : Lane
    }


emptyState : State
emptyState =
    stateFromList []


stateToList : State -> List Lane
stateToList s =
    [ s.a0, s.a1, s.a2, s.a3, s.a4, s.a5, s.a6, s.a7, s.a8, s.a9, s.a10, s.a11, s.a12 ]
        ++ [ s.a13, s.a14, s.a15, s.a16, s.a17, s.a18, s.a19, s.a20, s.a21, s.a22, s.a23, s.a24 ]


{-| Missing lanes are zero.
-}
stateFromList : List Lane -> State
stateFromList lanes =
    let
        lane : Int -> Lane
        lane index =
            List.Extra.getAt index lanes |> Maybe.withDefault laneZero
    in
    { a0 = lane 0
    , a1 = lane 1
    , a2 = lane 2
    , a3 = lane 3
    , a4 = lane 4
    , a5 = lane 5
    , a6 = lane 6
    , a7 = lane 7
    , a8 = lane 8
    , a9 = lane 9
    , a10 = lane 10
    , a11 = lane 11
    , a12 = lane 12
    , a13 = lane 13
    , a14 = lane 14
    , a15 = lane 15
    , a16 = lane 16
    , a17 = lane 17
    , a18 = lane 18
    , a19 = lane 19
    , a20 = lane 20
    , a21 = lane 21
    , a22 = lane 22
    , a23 = lane 23
    , a24 = lane 24
    }


{-| XORs a block into the first lanes of the state, leaving the rest as they were.
-}
xorLanes : List Lane -> State -> State
xorLanes block state =
    let
        lanes : List Lane
        lanes =
            stateToList state
    in
    List.map2 xor block lanes ++ List.drop (List.length block) lanes |> stateFromList


permute : State -> State
permute state =
    List.foldl keccakRound state roundConstants


{-| One round: theta (the c and d lanes), rho and pi together (the b lanes), then chi and
iota while putting the new state together.
-}
keccakRound : Lane -> State -> State
keccakRound roundConstant s =
    let
        c0 : Lane
        c0 =
            xor5 s.a0 s.a5 s.a10 s.a15 s.a20

        c1 : Lane
        c1 =
            xor5 s.a1 s.a6 s.a11 s.a16 s.a21

        c2 : Lane
        c2 =
            xor5 s.a2 s.a7 s.a12 s.a17 s.a22

        c3 : Lane
        c3 =
            xor5 s.a3 s.a8 s.a13 s.a18 s.a23

        c4 : Lane
        c4 =
            xor5 s.a4 s.a9 s.a14 s.a19 s.a24

        d0 : Lane
        d0 =
            xor c4 (rotateLeft 1 c1)

        d1 : Lane
        d1 =
            xor c0 (rotateLeft 1 c2)

        d2 : Lane
        d2 =
            xor c1 (rotateLeft 1 c3)

        d3 : Lane
        d3 =
            xor c2 (rotateLeft 1 c4)

        d4 : Lane
        d4 =
            xor c3 (rotateLeft 1 c0)

        b0 : Lane
        b0 =
            xor s.a0 d0

        b1 : Lane
        b1 =
            rotateLeft 44 (xor s.a6 d1)

        b2 : Lane
        b2 =
            rotateLeft 43 (xor s.a12 d2)

        b3 : Lane
        b3 =
            rotateLeft 21 (xor s.a18 d3)

        b4 : Lane
        b4 =
            rotateLeft 14 (xor s.a24 d4)

        b5 : Lane
        b5 =
            rotateLeft 28 (xor s.a3 d3)

        b6 : Lane
        b6 =
            rotateLeft 20 (xor s.a9 d4)

        b7 : Lane
        b7 =
            rotateLeft 3 (xor s.a10 d0)

        b8 : Lane
        b8 =
            rotateLeft 45 (xor s.a16 d1)

        b9 : Lane
        b9 =
            rotateLeft 61 (xor s.a22 d2)

        b10 : Lane
        b10 =
            rotateLeft 1 (xor s.a1 d1)

        b11 : Lane
        b11 =
            rotateLeft 6 (xor s.a7 d2)

        b12 : Lane
        b12 =
            rotateLeft 25 (xor s.a13 d3)

        b13 : Lane
        b13 =
            rotateLeft 8 (xor s.a19 d4)

        b14 : Lane
        b14 =
            rotateLeft 18 (xor s.a20 d0)

        b15 : Lane
        b15 =
            rotateLeft 27 (xor s.a4 d4)

        b16 : Lane
        b16 =
            rotateLeft 36 (xor s.a5 d0)

        b17 : Lane
        b17 =
            rotateLeft 10 (xor s.a11 d1)

        b18 : Lane
        b18 =
            rotateLeft 15 (xor s.a17 d2)

        b19 : Lane
        b19 =
            rotateLeft 56 (xor s.a23 d3)

        b20 : Lane
        b20 =
            rotateLeft 62 (xor s.a2 d2)

        b21 : Lane
        b21 =
            rotateLeft 55 (xor s.a8 d3)

        b22 : Lane
        b22 =
            rotateLeft 39 (xor s.a14 d4)

        b23 : Lane
        b23 =
            rotateLeft 41 (xor s.a15 d0)

        b24 : Lane
        b24 =
            rotateLeft 2 (xor s.a21 d1)
    in
    { a0 = xor (chi b0 b1 b2) roundConstant
    , a1 = chi b1 b2 b3
    , a2 = chi b2 b3 b4
    , a3 = chi b3 b4 b0
    , a4 = chi b4 b0 b1
    , a5 = chi b5 b6 b7
    , a6 = chi b6 b7 b8
    , a7 = chi b7 b8 b9
    , a8 = chi b8 b9 b5
    , a9 = chi b9 b5 b6
    , a10 = chi b10 b11 b12
    , a11 = chi b11 b12 b13
    , a12 = chi b12 b13 b14
    , a13 = chi b13 b14 b10
    , a14 = chi b14 b10 b11
    , a15 = chi b15 b16 b17
    , a16 = chi b16 b17 b18
    , a17 = chi b17 b18 b19
    , a18 = chi b18 b19 b15
    , a19 = chi b19 b15 b16
    , a20 = chi b20 b21 b22
    , a21 = chi b21 b22 b23
    , a22 = chi b22 b23 b24
    , a23 = chi b23 b24 b20
    , a24 = chi b24 b20 b21
    }


roundConstants : List Lane
roundConstants =
    [ { hi = 0x00, lo = 0x01 }
    , { hi = 0x00, lo = 0x8082 }
    , { hi = 0x80000000, lo = 0x808A }
    , { hi = 0x80000000, lo = 0x80008000 }
    , { hi = 0x00, lo = 0x808B }
    , { hi = 0x00, lo = 0x80000001 }
    , { hi = 0x80000000, lo = 0x80008081 }
    , { hi = 0x80000000, lo = 0x8009 }
    , { hi = 0x00, lo = 0x8A }
    , { hi = 0x00, lo = 0x88 }
    , { hi = 0x00, lo = 0x80008009 }
    , { hi = 0x00, lo = 0x8000000A }
    , { hi = 0x00, lo = 0x8000808B }
    , { hi = 0x80000000, lo = 0x8B }
    , { hi = 0x80000000, lo = 0x8089 }
    , { hi = 0x80000000, lo = 0x8003 }
    , { hi = 0x80000000, lo = 0x8002 }
    , { hi = 0x80000000, lo = 0x80 }
    , { hi = 0x00, lo = 0x800A }
    , { hi = 0x80000000, lo = 0x8000000A }
    , { hi = 0x80000000, lo = 0x80008081 }
    , { hi = 0x80000000, lo = 0x8080 }
    , { hi = 0x00, lo = 0x80000001 }
    , { hi = 0x80000000, lo = 0x80008008 }
    ]
