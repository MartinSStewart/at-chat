module TypedBytes exposing (TypedBytes, decode, decodePart, encode)

{-| Bytes that are known to hold an encoding of an `a`.

The type parameter isn't needed to read or write the bytes, it's there so that changing `a`
changes the type of whatever holds a `TypedBytes a`. Evergreen then asks for a migration,
instead of old bytes silently failing to decode with the new codec.

-}

import Bytes exposing (Bytes)
import Bytes.Decode
import Bytes.Encode


type TypedBytes a
    = TypedBytes Bytes


encode : (a -> Bytes.Encode.Encoder) -> a -> TypedBytes a
encode encoder value =
    Bytes.Encode.encode (encoder value) |> TypedBytes


decode : Bytes.Decode.Decoder a -> TypedBytes a -> Maybe a
decode decoder (TypedBytes bytes) =
    Bytes.Decode.decode decoder bytes


{-| Reads only part of the `a`, such as one element of a list, for encodings that make that
possible without decoding the rest.
-}
decodePart : Bytes.Decode.Decoder b -> TypedBytes a -> Maybe b
decodePart decoder (TypedBytes bytes) =
    Bytes.Decode.decode decoder bytes
