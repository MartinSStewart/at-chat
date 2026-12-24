module DiscordGuildMessageLimitTests exposing (tests)

import ChannelDescription
import ChannelName exposing (ChannelName)
import Discord
import DiscordGuildMessageLimit
import DiscordMessageArray exposing (DiscordMessageArray)
import DiscordMessageLinks exposing (DiscordMessageLinks)
import Expect
import GuildName exposing (GuildName)
import Id exposing (ChannelMessageId, Id)
import List.Nonempty exposing (Nonempty(..))
import LocalState exposing (ChannelStatus(..), DiscordBackendChannel, DiscordBackendGuild)
import MembersAndOwner
import Message exposing (Message(..), RepliedTo(..))
import RichText exposing (RichText(..))
import SeqDict
import SeqSet
import Test exposing (Test, describe, test)
import Thread exposing (DiscordBackendThread)
import Time
import UInt64
import Unsafe


tests : Test
tests =
    describe "Discord guild message limit"
        [ test "A guild at the limit is left alone" <|
            \_ ->
                let
                    guild : DiscordBackendGuild
                    guild =
                        guildWith (DiscordGuildMessageLimit.maxMessages - 3) 3 0
                in
                DiscordGuildMessageLimit.trim guild |> Expect.equal guild
        , test "A guild past the limit loses its oldest chunks across channels and threads" <|
            \_ ->
                let
                    -- The thread's messages are the oldest, then channel A and B take turns. The
                    -- thread only has one chunk past its newest minMessagesPerConversation, so
                    -- after that A's first chunk goes, even though the thread's second chunk is older.
                    threadCount : Int
                    threadCount =
                        DiscordGuildMessageLimit.minMessagesPerConversation + DiscordMessageArray.chunkSize

                    guild : DiscordBackendGuild
                    guild =
                        guildWith (DiscordGuildMessageLimit.maxMessages - threadCount - 5 + DiscordMessageArray.chunkSize + 1) 5 threadCount

                    guild2 : DiscordBackendGuild
                    guild2 =
                        DiscordGuildMessageLimit.trim guild

                    channelA : Maybe DiscordBackendChannel
                    channelA =
                        SeqDict.get (discordId 1) guild2.channels
                in
                Expect.all
                    [ \_ ->
                        liveMessageCount guild2
                            |> Expect.equal (DiscordGuildMessageLimit.maxMessages + DiscordMessageArray.chunkSize + 1 - 2 * DiscordMessageArray.chunkSize)
                    , \_ ->
                        Maybe.map (\channel -> List.map (isDeletedAt channel.messages) [ 0, 63, 64 ]) channelA
                            |> Expect.equal (Just [ True, True, False ])
                    , \_ ->
                        Maybe.andThen (\channel -> SeqDict.get (Id.fromInt 0) channel.threads) channelA
                            |> Maybe.map
                                (\thread ->
                                    ( List.map (isDeletedAt thread.messages) [ 0, 63, 64, 127 ]
                                    , DiscordMessageLinks.size thread.linkedMessageIds
                                    )
                                )
                            |> Expect.equal (Just ( [ True, True, False, False ], DiscordGuildMessageLimit.minMessagesPerConversation ))
                    , \_ ->
                        Maybe.map
                            (\channel ->
                                [ DiscordMessageLinks.memberSecond (Id.fromInt 0) channel.linkedMessageIds
                                , DiscordMessageLinks.memberSecond (Id.fromInt 1) channel.linkedMessageIds
                                , DiscordMessageLinks.memberSecond (Id.fromInt 63) channel.linkedMessageIds
                                , DiscordMessageLinks.memberSecond (Id.fromInt 64) channel.linkedMessageIds
                                ]
                            )
                            channelA
                            |> Expect.equal (Just [ True, False, False, True ])
                    , \_ ->
                        SeqDict.get (discordId 2) guild2.channels
                            |> Maybe.map (\channel -> ( liveCount channel.messages, DiscordMessageLinks.size channel.linkedMessageIds ))
                            |> Expect.equal (Just ( 5, 5 ))
                    ]
                    ()
        , test "Messages are trimmed a whole chunk at a time" <|
            \_ ->
                let
                    guild : DiscordBackendGuild
                    guild =
                        guildWith DiscordGuildMessageLimit.maxMessages 5 0

                    guild2 : DiscordBackendGuild
                    guild2 =
                        DiscordGuildMessageLimit.trim guild
                in
                Expect.all
                    [ \_ -> liveMessageCount guild2 |> Expect.equal (DiscordGuildMessageLimit.maxMessages + 5 - DiscordMessageArray.chunkSize)
                    , \_ ->
                        SeqDict.get (discordId 1) guild2.channels
                            |> Maybe.map (\channel -> List.map (isDeletedAt channel.messages) [ 0, 63, 64 ])
                            |> Expect.equal (Just [ True, True, False ])
                    , \_ -> DiscordGuildMessageLimit.trim guild2 |> Expect.equal guild2
                    ]
                    ()
        ]


{-| Channel A gets the even timestamps and channel B the odd ones, both after every thread
message. The thread hangs off channel A's first message.
-}
guildWith : Int -> Int -> Int -> DiscordBackendGuild
guildWith channelACount channelBCount threadCount =
    { name = guildName
    , icon = Nothing
    , channels =
        SeqDict.fromList
            [ ( discordId 1
              , channelWith
                    (List.range 0 (channelACount - 1) |> List.map (\index -> 1000000 + index * 2))
                    (SeqDict.fromList [ ( Id.fromInt 0, threadWith (List.range 0 (threadCount - 1)) ) ])
              )
            , ( discordId 2
              , channelWith
                    (List.range 0 (channelBCount - 1) |> List.map (\index -> 1000001 + index * 2))
                    SeqDict.empty
              )
            ]
    , membersAndOwner = MembersAndOwner.init SeqDict.empty (discordId 0)
    , stickers = SeqSet.empty
    , customEmojis = SeqSet.empty
    , roles = SeqDict.empty
    , lastTypedAt = SeqDict.empty
    , categories = SeqDict.empty
    }


channelWith : List Int -> SeqDict.SeqDict (Id ChannelMessageId) DiscordBackendThread -> DiscordBackendChannel
channelWith createdAts threads =
    { name = channelName
    , description = ChannelDescription.empty
    , isForum = False
    , messages = List.map message createdAts |> DiscordMessageArray.fromList
    , status = ChannelActive
    , linkedMessageIds = links createdAts
    , threads = threads
    , dateDividerDrawings = SeqDict.empty
    , permissionOverwrites = []
    , position = 0
    , parentId = Nothing
    }


threadWith : List Int -> DiscordBackendThread
threadWith createdAts =
    { messages = List.map message createdAts |> DiscordMessageArray.fromList
    , linkedMessageIds = links createdAts
    , dateDividerDrawings = SeqDict.empty
    }


links : List Int -> DiscordMessageLinks messageId
links createdAts =
    List.indexedMap (\index createdAt -> ( discordId createdAt, Id.fromInt index )) createdAts |> DiscordMessageLinks.fromList


message : Int -> Message messageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId)
message createdAt =
    Message.userTextMessageNoEmbeds
        (Time.millisToPosix createdAt)
        (discordId 0)
        (Nonempty (NormalText 'h' "i") [])
        SeqDict.empty
        NoReply
        SeqDict.empty
        |> UserTextMessage


isDeletedAt : DiscordMessageArray messageId -> Int -> Bool
isDeletedAt messages index =
    case DiscordMessageArray.get (Id.fromInt index) messages of
        Just message2 ->
            Message.isDeleted message2

        Nothing ->
            False


liveMessageCount : DiscordBackendGuild -> Int
liveMessageCount guild =
    SeqDict.foldl
        (\_ channel count ->
            SeqDict.foldl
                (\_ thread count2 -> count2 + liveCount thread.messages)
                (count + liveCount channel.messages)
                channel.threads
        )
        0
        guild.channels


liveCount : DiscordMessageArray messageId -> Int
liveCount messages =
    DiscordMessageArray.foldl
        (\message2 count ->
            if Message.isDeleted message2 then
                count

            else
                count + 1
        )
        0
        messages


guildName : GuildName
guildName =
    Unsafe.guildName "A Discord guild"


channelName : ChannelName
channelName =
    Unsafe.channelName "channel"


discordId : Int -> Discord.Id a
discordId id =
    Discord.idFromUInt64 (UInt64.fromInt id)
