module DiscordMessageArray exposing
    ( Chunk
    , DiscordMessage
    , DiscordMessageArray
    , chunkSize
    , chunks
    , empty
    , fileHashes
    , foldl
    , foldlWithId
    , fromList
    , get
    , isEmpty
    , last
    , length
    , liveCount
    , mapChunk
    , nextId
    , push
    , set
    , slice
    , toList
    , update
    )

{-| The messages of a Discord channel or thread. It works like an `IdArray`, but keeps all but
its newest messages encoded in chunks of `chunkSize`, since a decoded message takes over ten
times the memory its encoding does.

Nearly all reads and writes land on the newest messages, which stay decoded. Anything that
touches an older one decodes its chunk, and a change to it encodes the chunk again.

-}

import Array exposing (Array)
import Bytes exposing (Bytes)
import Bytes.Decode
import Bytes.Encode
import Discord
import Effect.Time as Time
import FileStatus exposing (FileHash)
import Id exposing (Id)
import Lamdera.Wire3
import Message exposing (Message)
import TypedBytes exposing (TypedBytes)


type alias DiscordMessage messageId =
    Message messageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId)


{-| OpaqueVariants

`tail` holds the messages after the last chunk, decoded. Message n is in chunk
`n // chunkSize` if there is one, otherwise in `tail`.

-}
type DiscordMessageArray messageId
    = DiscordMessageArray (Array (Chunk messageId)) (Array (DiscordMessage messageId))


{-| `newestCreatedAt` and `liveCount` say enough about a chunk for the guild message limit to
decide whether to trim it without decoding it, and `fileHashes` lets the hourly search for unused
files skip decoding it.
-}
type alias Chunk messageId =
    { messages : TypedBytes (Array (DiscordMessage messageId))
    , newestCreatedAt : Time.Posix
    , liveCount : Int
    , fileHashes : List FileHash
    }


chunkSize : Int
chunkSize =
    64


{-| How many messages the tail holds before its oldest `chunkSize` are encoded into a chunk.
-}
maxTailLength : Int
maxTailLength =
    3 * chunkSize


empty : DiscordMessageArray messageId
empty =
    DiscordMessageArray Array.empty Array.empty


fromList : List (DiscordMessage messageId) -> DiscordMessageArray messageId
fromList list =
    List.foldl push empty list


toList : DiscordMessageArray messageId -> List (DiscordMessage messageId)
toList array =
    foldl (::) [] array |> List.reverse


chunkedLength : Array (Chunk messageId) -> Int
chunkedLength chunks2 =
    Array.length chunks2 * chunkSize


length : DiscordMessageArray messageId -> Int
length (DiscordMessageArray chunks2 tail) =
    chunkedLength chunks2 + Array.length tail


isEmpty : DiscordMessageArray messageId -> Bool
isEmpty array =
    length array == 0


nextId : DiscordMessageArray messageId -> Id messageId
nextId array =
    Id.fromInt (length array)


get : Id messageId -> DiscordMessageArray messageId -> Maybe (DiscordMessage messageId)
get messageId (DiscordMessageArray chunks2 tail) =
    let
        index : Int
        index =
            Id.toInt messageId
    in
    if index < 0 then
        Nothing

    else if index < chunkedLength chunks2 then
        case Array.get (index // chunkSize) chunks2 of
            Just chunk ->
                TypedBytes.decodePart (decodeOneMessage (modBy chunkSize index)) chunk.messages

            Nothing ->
                Nothing

    else
        Array.get (index - chunkedLength chunks2) tail


last : DiscordMessageArray messageId -> Maybe (DiscordMessage messageId)
last array =
    get (Id.fromInt (length array - 1)) array


set : Id messageId -> DiscordMessage messageId -> DiscordMessageArray messageId -> DiscordMessageArray messageId
set messageId message array =
    update messageId (\_ -> message) array


update :
    Id messageId
    -> (DiscordMessage messageId -> DiscordMessage messageId)
    -> DiscordMessageArray messageId
    -> DiscordMessageArray messageId
update messageId func (DiscordMessageArray chunks2 tail) =
    let
        index : Int
        index =
            Id.toInt messageId
    in
    if index < 0 then
        DiscordMessageArray chunks2 tail

    else if index < chunkedLength chunks2 then
        DiscordMessageArray
            (updateArray
                (index // chunkSize)
                (\chunk ->
                    case decodeChunk chunk of
                        Just messages ->
                            encodeChunk (updateArray (modBy chunkSize index) func messages)

                        Nothing ->
                            chunk
                )
                chunks2
            )
            tail

    else
        DiscordMessageArray chunks2 (updateArray (index - chunkedLength chunks2) func tail)


updateArray : Int -> (a -> a) -> Array a -> Array a
updateArray index func array =
    case Array.get index array of
        Just value ->
            Array.set index (func value) array

        Nothing ->
            array


push : DiscordMessage messageId -> DiscordMessageArray messageId -> DiscordMessageArray messageId
push message (DiscordMessageArray chunks2 tail) =
    let
        tail2 : Array (DiscordMessage messageId)
        tail2 =
            Array.push message tail
    in
    if Array.length tail2 >= maxTailLength then
        DiscordMessageArray
            (Array.push (encodeChunk (Array.slice 0 chunkSize tail2)) chunks2)
            (Array.slice chunkSize (Array.length tail2) tail2)

    else
        DiscordMessageArray chunks2 tail2


foldl : (DiscordMessage messageId -> b -> b) -> b -> DiscordMessageArray messageId -> b
foldl func initial (DiscordMessageArray chunks2 tail) =
    Array.foldl func
        (Array.foldl
            (\chunk state ->
                case decodeChunk chunk of
                    Just messages ->
                        Array.foldl func state messages

                    Nothing ->
                        state
            )
            initial
            chunks2
        )
        tail


foldlWithId : (Id messageId -> DiscordMessage messageId -> b -> b) -> b -> DiscordMessageArray messageId -> b
foldlWithId func initial array =
    foldl
        (\message ( index, state ) -> ( index + 1, func (Id.fromInt index) message state ))
        ( 0, initial )
        array
        |> Tuple.second


{-| The messages from `start` up to but not including `end`, along with their ids. Only the
chunks in that range are decoded.
-}
slice : Id messageId -> Id messageId -> DiscordMessageArray messageId -> List ( Id messageId, DiscordMessage messageId )
slice start end (DiscordMessageArray chunks2 tail) =
    let
        startIndex : Int
        startIndex =
            max 0 (Id.toInt start)

        endIndex : Int
        endIndex =
            min (Id.toInt end) (chunkedLength chunks2 + Array.length tail)

        fromChunks : List ( Id messageId, DiscordMessage messageId )
        fromChunks =
            List.range (startIndex // chunkSize) ((min endIndex (chunkedLength chunks2) - 1) // chunkSize)
                |> List.concatMap
                    (\chunkIndex ->
                        case Array.get chunkIndex chunks2 |> Maybe.andThen decodeChunk of
                            Just messages ->
                                Array.toIndexedList messages
                                    |> List.filterMap
                                        (\( offset, message ) ->
                                            let
                                                index : Int
                                                index =
                                                    chunkIndex * chunkSize + offset
                                            in
                                            if index >= startIndex && index < endIndex then
                                                Just ( Id.fromInt index, message )

                                            else
                                                Nothing
                                        )

                            Nothing ->
                                []
                    )

        tailStart : Int
        tailStart =
            chunkedLength chunks2

        fromTail : List ( Id messageId, DiscordMessage messageId )
        fromTail =
            Array.slice (max 0 (startIndex - tailStart)) (max 0 (endIndex - tailStart)) tail
                |> Array.toIndexedList
                |> List.map (\( offset, message ) -> ( Id.fromInt (max startIndex tailStart + offset), message ))
    in
    if startIndex >= endIndex then
        []

    else if startIndex < tailStart then
        fromChunks ++ fromTail

    else
        fromTail


{-| How many messages aren't deleted. Only the tail is looked at, the chunks already know.
-}
liveCount : DiscordMessageArray messageId -> Int
liveCount (DiscordMessageArray chunks2 tail) =
    Array.foldl
        (\message count ->
            if Message.isDeleted message then
                count

            else
                count + 1
        )
        (Array.foldl (\chunk count -> count + chunk.liveCount) 0 chunks2)
        tail


{-| The files every message holds on to. Chunks keep a list of theirs, so nothing is decoded.
-}
fileHashes : DiscordMessageArray messageId -> List FileHash
fileHashes (DiscordMessageArray chunks2 tail) =
    Array.foldl
        (\message list -> Message.storedFileHashes message ++ list)
        (Array.foldl (\chunk list -> chunk.fileHashes ++ list) [] chunks2)
        tail


{-| The encoded chunks, oldest first, with the id of each one's first message.
-}
chunks : DiscordMessageArray messageId -> List ( Id messageId, Chunk messageId )
chunks (DiscordMessageArray chunks2 _) =
    Array.toIndexedList chunks2 |> List.map (\( index, chunk ) -> ( Id.fromInt (index * chunkSize), chunk ))


{-| Changes every message in the chunk that starts at the given id. The function is given each
message's id.
-}
mapChunk :
    Id messageId
    -> (Id messageId -> DiscordMessage messageId -> DiscordMessage messageId)
    -> DiscordMessageArray messageId
    -> DiscordMessageArray messageId
mapChunk firstId func (DiscordMessageArray chunks2 tail) =
    let
        chunkIndex : Int
        chunkIndex =
            Id.toInt firstId // chunkSize
    in
    DiscordMessageArray
        (updateArray
            chunkIndex
            (\chunk ->
                case decodeChunk chunk of
                    Just messages ->
                        Array.indexedMap (\offset message -> func (Id.fromInt (chunkIndex * chunkSize + offset)) message) messages
                            |> encodeChunk

                    Nothing ->
                        chunk
            )
            chunks2
        )
        tail


{-| A chunk starts with how many messages it holds, then where each message starts (counted from
the end of that table), so that one message can be read without decoding the ones before it.
-}
encodeChunk : Array (DiscordMessage messageId) -> Chunk messageId
encodeChunk messages =
    { messages = TypedBytes.encode encodeMessages messages
    , newestCreatedAt =
        Array.foldl (\message newest -> max newest (Time.posixToMillis (Message.createdAt message))) 0 messages
            |> Time.millisToPosix
    , liveCount =
        Array.foldl
            (\message count ->
                if Message.isDeleted message then
                    count

                else
                    count + 1
            )
            0
            messages
    , fileHashes = Array.foldl (\message list -> Message.storedFileHashes message ++ list) [] messages
    }


encodeMessages : Array (DiscordMessage messageId) -> Bytes.Encode.Encoder
encodeMessages messages =
    let
        encoded : List Bytes
        encoded =
            Array.foldr (\message list -> Bytes.Encode.encode (encodeMessage message) :: list) [] messages

        offsets : List Int
        offsets =
            List.foldl
                (\bytes ( offset, list ) -> ( offset + Bytes.width bytes, offset :: list ))
                ( 0, [] )
                encoded
                |> Tuple.second
                |> List.reverse
    in
    Bytes.Encode.sequence
        (Bytes.Encode.unsignedInt32 Bytes.BE (Array.length messages)
            :: List.map (Bytes.Encode.unsignedInt32 Bytes.BE) offsets
            ++ List.map Bytes.Encode.bytes encoded
        )


decodeChunk : Chunk messageId -> Maybe (Array (DiscordMessage messageId))
decodeChunk chunk =
    TypedBytes.decode decodeMessages chunk.messages


decodeMessages : Bytes.Decode.Decoder (Array (DiscordMessage messageId))
decodeMessages =
    Bytes.Decode.unsignedInt32 Bytes.BE
        |> Bytes.Decode.andThen
            (\count ->
                Bytes.Decode.bytes (4 * count)
                    |> Bytes.Decode.andThen
                        (\_ ->
                            Bytes.Decode.loop
                                ( count, Array.empty )
                                (\( remaining, messages ) ->
                                    if remaining <= 0 then
                                        Bytes.Decode.succeed (Bytes.Decode.Done messages)

                                    else
                                        Bytes.Decode.map
                                            (\message -> Bytes.Decode.Loop ( remaining - 1, Array.push message messages ))
                                            decodeMessage
                                )
                        )
            )


decodeOneMessage : Int -> Bytes.Decode.Decoder (DiscordMessage messageId)
decodeOneMessage index =
    Bytes.Decode.unsignedInt32 Bytes.BE
        |> Bytes.Decode.andThen
            (\count ->
                if index < count then
                    Bytes.Decode.bytes (4 * index)
                        |> Bytes.Decode.andThen (\_ -> Bytes.Decode.unsignedInt32 Bytes.BE)
                        |> Bytes.Decode.andThen (\offset -> Bytes.Decode.bytes (4 * (count - index - 1) + offset))
                        |> Bytes.Decode.andThen (\_ -> decodeMessage)

                else
                    Bytes.Decode.fail
            )


{-| The message id type parameter is a phantom type inside `Message`, so its codec is never
called.
-}
encodeMessage : DiscordMessage messageId -> Bytes.Encode.Encoder
encodeMessage =
    Message.w3_encode_Message
        Lamdera.Wire3.failEncode
        (Discord.w3_encode_Id Lamdera.Wire3.failEncode)
        (Discord.w3_encode_Id Lamdera.Wire3.failEncode)


decodeMessage : Bytes.Decode.Decoder (DiscordMessage messageId)
decodeMessage =
    Message.w3_decode_Message
        Lamdera.Wire3.failDecode
        (Discord.w3_decode_Id Lamdera.Wire3.failDecode)
        (Discord.w3_decode_Id Lamdera.Wire3.failDecode)
