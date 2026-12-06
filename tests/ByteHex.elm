module ByteHex exposing (fromHex, toHex)

{-| Lists of bytes written as lowercase hex, for test vectors.
-}


toHex : List Int -> String
toHex bytes =
    List.map (\byte -> String.fromList [ hexDigit (byte // 16), hexDigit (modBy 16 byte) ]) bytes
        |> String.concat


hexDigit : Int -> Char
hexDigit value =
    String.slice value (value + 1) "0123456789abcdef"
        |> String.toList
        |> List.head
        |> Maybe.withDefault '0'


{-| Anything that isn't a pair of hex digits is skipped, which would make a test fail
rather than pass, since the bytes would come out wrong.
-}
fromHex : String -> List Int
fromHex hex =
    String.toList hex |> fromHexHelp []


fromHexHelp : List Int -> List Char -> List Int
fromHexHelp output chars =
    case chars of
        high :: low :: rest ->
            case ( hexValue high, hexValue low ) of
                ( Just highValue, Just lowValue ) ->
                    fromHexHelp (highValue * 16 + lowValue :: output) rest

                _ ->
                    fromHexHelp output rest

        _ ->
            List.reverse output


hexValue : Char -> Maybe Int
hexValue char =
    case String.indexes (String.fromChar (Char.toLower char)) "0123456789abcdef" of
        [ index ] ->
            Just index

        _ ->
            Nothing
