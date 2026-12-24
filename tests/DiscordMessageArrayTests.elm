module DiscordMessageArrayTests exposing (tests)

import Discord
import DiscordMessageArray exposing (DiscordMessage, DiscordMessageArray)
import DiscordMessageLinks exposing (DiscordMessageLinks)
import Expect
import Id exposing (ChannelMessageId, Id)
import List.Extra
import List.Nonempty exposing (Nonempty(..))
import Message exposing (Message(..), RepliedTo(..))
import RichText exposing (RichText(..))
import SeqDict
import Test exposing (Test, describe, test)
import Time
import UInt64


tests : Test
tests =
    describe "Discord messages"
        [ describe "DiscordMessageArray"
            [ test "toList gives back what fromList was given" <|
                \_ ->
                    List.map
                        (\count -> messages count |> DiscordMessageArray.fromList |> DiscordMessageArray.toList)
                        sizes
                        |> Expect.equal (List.map messages sizes)
            , test "length counts chunked and decoded messages" <|
                \_ ->
                    List.map (\count -> messages count |> DiscordMessageArray.fromList |> DiscordMessageArray.length) sizes
                        |> Expect.equal sizes
            , test "get finds every message by its id" <|
                \_ ->
                    let
                        array : DiscordMessageArray ChannelMessageId
                        array =
                            DiscordMessageArray.fromList (messages 500)
                    in
                    List.range -1 500
                        |> List.map (\index -> DiscordMessageArray.get (Id.fromInt index) array)
                        |> Expect.equal (Nothing :: List.map Just (messages 500) ++ [ Nothing ])
            , test "set changes only that message, in a chunk and in the tail" <|
                \_ ->
                    let
                        array : DiscordMessageArray ChannelMessageId
                        array =
                            DiscordMessageArray.fromList (messages 500)
                                |> DiscordMessageArray.set (Id.fromInt 3) (DeletedMessage (Time.millisToPosix 3))
                                |> DiscordMessageArray.set (Id.fromInt 499) (DeletedMessage (Time.millisToPosix 499))
                    in
                    DiscordMessageArray.toList array
                        |> Expect.equal
                            (messages 500
                                |> List.Extra.setAt 3 (DeletedMessage (Time.millisToPosix 3))
                                |> List.Extra.setAt 499 (DeletedMessage (Time.millisToPosix 499))
                            )
            , test "set past the end does nothing" <|
                \_ ->
                    let
                        array : DiscordMessageArray ChannelMessageId
                        array =
                            DiscordMessageArray.fromList (messages 300)
                    in
                    DiscordMessageArray.set (Id.fromInt 300) (DeletedMessage (Time.millisToPosix 0)) array
                        |> Expect.equal array
            , test "slice gives the messages in range with their ids" <|
                \_ ->
                    let
                        array : DiscordMessageArray ChannelMessageId
                        array =
                            DiscordMessageArray.fromList (messages 500)

                        expected : Int -> Int -> List ( Id ChannelMessageId, DiscordMessage ChannelMessageId )
                        expected start end =
                            List.indexedMap (\index message2 -> ( Id.fromInt index, message2 )) (messages 500)
                                |> List.drop (max 0 start)
                                |> List.take (min end 500 - max 0 start)
                    in
                    List.map
                        (\( start, end ) -> DiscordMessageArray.slice (Id.fromInt start) (Id.fromInt end) array)
                        ranges
                        |> Expect.equal (List.map (\( start, end ) -> expected start end) ranges)
            , test "liveCount leaves out deleted messages in chunks and the tail" <|
                \_ ->
                    DiscordMessageArray.fromList (messages 500)
                        |> DiscordMessageArray.set (Id.fromInt 10) (DeletedMessage (Time.millisToPosix 10))
                        |> DiscordMessageArray.set (Id.fromInt 450) (DeletedMessage (Time.millisToPosix 450))
                        |> DiscordMessageArray.liveCount
                        |> Expect.equal 498
            , test "Chunks know their newest message and how many aren't deleted" <|
                \_ ->
                    DiscordMessageArray.fromList (messages 300)
                        |> DiscordMessageArray.set (Id.fromInt 70) (DeletedMessage (Time.millisToPosix 70))
                        |> DiscordMessageArray.chunks
                        |> List.map (\( firstId, chunk ) -> ( Id.toInt firstId, Time.posixToMillis chunk.newestCreatedAt, chunk.liveCount ))
                        |> Expect.equal [ ( 0, 63, 64 ), ( 64, 127, 63 ) ]
            , test "mapChunk changes every message in one chunk" <|
                \_ ->
                    DiscordMessageArray.fromList (messages 300)
                        |> DiscordMessageArray.mapChunk (Id.fromInt 64) (\id _ -> DeletedMessage (Time.millisToPosix (Id.toInt id)))
                        |> DiscordMessageArray.toList
                        |> Expect.equal
                            (List.indexedMap
                                (\index message2 ->
                                    if index >= 64 && index < 128 then
                                        DeletedMessage (Time.millisToPosix index)

                                    else
                                        message2
                                )
                                (messages 300)
                            )
            , test "foldlWithId goes through every message oldest first" <|
                \_ ->
                    DiscordMessageArray.fromList (messages 300)
                        |> DiscordMessageArray.foldlWithId (\id message2 list -> ( Id.toInt id, message2 ) :: list) []
                        |> List.reverse
                        |> Expect.equal (List.indexedMap Tuple.pair (messages 300))
            ]
        , describe "DiscordMessageLinks"
            [ test "Links can be looked up both ways" <|
                \_ ->
                    let
                        links : DiscordMessageLinks ChannelMessageId
                        links =
                            DiscordMessageLinks.empty
                                |> DiscordMessageLinks.insert (discordId 100) (Id.fromInt 0)
                                |> DiscordMessageLinks.insert (discordId 105) (Id.fromInt 5)
                    in
                    Expect.equal
                        ( ( DiscordMessageLinks.second (discordId 105) links, DiscordMessageLinks.first (Id.fromInt 5) links )
                        , ( DiscordMessageLinks.first (Id.fromInt 3) links, DiscordMessageLinks.size links )
                        )
                        ( ( Just (Id.fromInt 5), Just (discordId 105) ), ( Nothing, 2 ) )
            , test "Inserting a Discord id again moves it" <|
                \_ ->
                    DiscordMessageLinks.empty
                        |> DiscordMessageLinks.insert (discordId 100) (Id.fromInt 0)
                        |> DiscordMessageLinks.insert (discordId 100) (Id.fromInt 2)
                        |> (\links -> ( DiscordMessageLinks.toList links, DiscordMessageLinks.memberSecond (Id.fromInt 0) links ))
                        |> Expect.equal ( [ ( discordId 100, Id.fromInt 2 ) ], False )
            , test "Inserting a message id again replaces its Discord id" <|
                \_ ->
                    DiscordMessageLinks.empty
                        |> DiscordMessageLinks.insert (discordId 100) (Id.fromInt 0)
                        |> DiscordMessageLinks.insert (discordId 101) (Id.fromInt 0)
                        |> (\links -> ( DiscordMessageLinks.toList links, DiscordMessageLinks.memberFirst (discordId 100) links ))
                        |> Expect.equal ( [ ( discordId 101, Id.fromInt 0 ) ], False )
            , test "Removing either side removes the link" <|
                \_ ->
                    DiscordMessageLinks.fromList [ ( discordId 100, Id.fromInt 0 ), ( discordId 101, Id.fromInt 1 ), ( discordId 102, Id.fromInt 2 ) ]
                        |> DiscordMessageLinks.removeFirst (discordId 100)
                        |> DiscordMessageLinks.removeSecond (Id.fromInt 2)
                        |> DiscordMessageLinks.toList
                        |> Expect.equal [ ( discordId 101, Id.fromInt 1 ) ]
            , test "fromList and toList agree" <|
                \_ ->
                    let
                        list : List ( Discord.Id Discord.MessageId, Id ChannelMessageId )
                        list =
                            List.range 0 300 |> List.map (\index -> ( discordId (1000 + index), Id.fromInt (index * 2) ))
                    in
                    DiscordMessageLinks.fromList list
                        |> DiscordMessageLinks.toList
                        |> Expect.equal list
            ]
        ]


sizes : List Int
sizes =
    [ 0, 1, 63, 64, 191, 192, 193, 255, 256, 1000 ]


ranges : List ( Int, Int )
ranges =
    [ ( 0, 500 ), ( 0, 0 ), ( 10, 20 ), ( 60, 70 ), ( 100, 450 ), ( 400, 600 ), ( -5, 3 ), ( 300, 200 ), ( 499, 500 ) ]


messages : Int -> List (DiscordMessage messageId)
messages count =
    List.range 0 (count - 1) |> List.map message


message : Int -> DiscordMessage messageId
message index =
    Message.userTextMessageNoEmbeds
        (Time.millisToPosix index)
        (discordId (modBy 3 index))
        (Nonempty (NormalText 'h' ("i " ++ String.fromInt index)) [ UserMention (discordId 5) ])
        SeqDict.empty
        (if index > 0 then
            RepliedToMessage (Id.fromInt (index - 1))

         else
            NoReply
        )
        SeqDict.empty
        |> UserTextMessage


discordId : Int -> Discord.Id a
discordId id =
    Discord.idFromUInt64 (UInt64.fromInt id)
