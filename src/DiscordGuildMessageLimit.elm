module DiscordGuildMessageLimit exposing (maxMessages, minMessagesPerConversation, trim)

import DiscordMessageArray exposing (DiscordMessageArray)
import DiscordMessageLinks exposing (DiscordMessageLinks)
import Effect.Time as Time
import Id exposing (ChannelMessageId, Id)
import LocalState exposing (DiscordBackendChannel, DiscordBackendGuild)
import Message exposing (Message(..))
import SeqDict exposing (SeqDict)
import SeqSet exposing (SeqSet)
import Thread exposing (DiscordBackendThread)


{-| How many messages a Discord guild keeps, counting every channel and thread together.
Every message in the backend model sits in memory, so without a limit busy guilds slowly
fill up the server's RAM.
-}
maxMessages : Int
maxMessages =
    50000


{-| Every channel and thread keeps at least its newest messages, so a quiet channel isn't
emptied by a busy one. It also keeps the links of its newest messages, which
`DiscordSync.catchUpAfterReady` needs to only fetch what's actually new after a reconnect.
-}
minMessagesPerConversation : Int
minMessagesPerConversation =
    1000


{-| Turns the guild's oldest messages into DeletedMessage until it has at most maxMessages
left, or every channel and thread is down to its minMessagesPerConversation newest. This
only happens on our side, nothing is deleted on Discord.

Messages are trimmed a whole `DiscordMessageArray` chunk at a time, going by the newest message
in each chunk, so that deciding what to trim doesn't decode anything. A chunk is only trimmed
once all of it is older than the newest minMessagesPerConversation of its conversation.

The Discord message ids of trimmed messages are forgotten too, so Discord edits, deletes and
reactions for those messages are ignored. Thread starters keep theirs since that's how new
messages in the thread find it.

-}
trim : DiscordBackendGuild -> DiscordBackendGuild
trim guild =
    let
        counts : { count : Int, trimmable : List { newestCreatedAt : Int, liveCount : Int } }
        counts =
            SeqDict.foldl
                (\_ channel counts2 ->
                    SeqDict.foldl
                        (\_ thread counts3 -> addCounts thread.messages counts3)
                        (addCounts channel.messages counts2)
                        channel.threads
                )
                { count = 0, trimmable = [] }
                guild.channels

        excess : Int
        excess =
            counts.count - maxMessages
    in
    if excess > 0 then
        case findCutoff excess (List.sortBy .newestCreatedAt counts.trimmable) of
            Just cutoff ->
                { guild | channels = SeqDict.map (\_ channel -> trimChannel cutoff channel) guild.channels }

            Nothing ->
                guild

    else
        guild


{-| The creation time of the newest message in the last chunk that needs to go, oldest chunks
first, for at least `excess` messages to be trimmed. If there aren't enough trimmable chunks,
all of them go.
-}
findCutoff : Int -> List { newestCreatedAt : Int, liveCount : Int } -> Maybe Int
findCutoff excess trimmable =
    case trimmable of
        chunk :: rest ->
            if chunk.liveCount >= excess || List.isEmpty rest then
                Just chunk.newestCreatedAt

            else
                findCutoff (excess - chunk.liveCount) rest

        [] ->
            Nothing


addCounts :
    DiscordMessageArray messageId
    -> { count : Int, trimmable : List { newestCreatedAt : Int, liveCount : Int } }
    -> { count : Int, trimmable : List { newestCreatedAt : Int, liveCount : Int } }
addCounts messages counts =
    { count = counts.count + DiscordMessageArray.liveCount messages
    , trimmable =
        List.foldl
            (\( _, chunk ) trimmable ->
                if chunk.liveCount > 0 then
                    { newestCreatedAt = Time.posixToMillis chunk.newestCreatedAt, liveCount = chunk.liveCount }
                        :: trimmable

                else
                    trimmable
            )
            counts.trimmable
            (unprotectedChunks messages)
    }


{-| The chunks that hold none of the newest minMessagesPerConversation messages, along with the
id of each one's first message.
-}
unprotectedChunks : DiscordMessageArray messageId -> List ( Id messageId, DiscordMessageArray.Chunk messageId )
unprotectedChunks messages =
    let
        protectedFrom : Int
        protectedFrom =
            DiscordMessageArray.length messages - minMessagesPerConversation
    in
    List.filter
        (\( firstId, _ ) -> Id.toInt firstId + DiscordMessageArray.chunkSize <= protectedFrom)
        (DiscordMessageArray.chunks messages)


{-| The first message id of every chunk that the cutoff trims.
-}
chunksToTrim : Int -> DiscordMessageArray messageId -> List (Id messageId)
chunksToTrim cutoff messages =
    List.filterMap
        (\( firstId, chunk ) ->
            if chunk.liveCount > 0 && Time.posixToMillis chunk.newestCreatedAt <= cutoff then
                Just firstId

            else
                Nothing
        )
        (unprotectedChunks messages)


trimChannel : Int -> DiscordBackendChannel -> DiscordBackendChannel
trimChannel cutoff channel =
    let
        threads : SeqDict (Id ChannelMessageId) DiscordBackendThread
        threads =
            SeqDict.map (\_ thread -> trimThread cutoff thread) channel.threads
    in
    case chunksToTrim cutoff channel.messages of
        [] ->
            { channel | threads = threads }

        trimmed ->
            { channel
                | messages = List.foldl trimChunk channel.messages trimmed
                , linkedMessageIds =
                    removeLinks
                        (\messageId -> SeqDict.member messageId channel.threads)
                        trimmed
                        channel.linkedMessageIds
                , threads = threads
            }


trimThread : Int -> DiscordBackendThread -> DiscordBackendThread
trimThread cutoff thread =
    case chunksToTrim cutoff thread.messages of
        [] ->
            thread

        trimmed ->
            { thread
                | messages = List.foldl trimChunk thread.messages trimmed
                , linkedMessageIds = removeLinks (\_ -> False) trimmed thread.linkedMessageIds
            }


trimChunk : Id messageId -> DiscordMessageArray messageId -> DiscordMessageArray messageId
trimChunk firstId messages =
    DiscordMessageArray.mapChunk
        firstId
        (\_ message ->
            if Message.isDeleted message then
                message

            else
                DeletedMessage (Message.createdAt message)
        )
        messages


{-| Forgets the Discord message ids of the messages in the trimmed chunks, unless keepLink says
otherwise. Already deleted messages lose theirs too.

Removing a link one at a time is slow on a big `SeqDict`, so a conversation that loses most of
its messages (the first trim of a big guild) rebuilds it from the links it keeps instead.
Rebuilding is slow when only a few are removed though, which is what every hourly trim after
that does.

-}
removeLinks :
    (Id messageId -> Bool)
    -> List (Id messageId)
    -> DiscordMessageLinks messageId
    -> DiscordMessageLinks messageId
removeLinks keepLink trimmedChunks linkedMessageIds =
    let
        toRemove : List (Id messageId)
        toRemove =
            List.concatMap
                (\firstId ->
                    List.range (Id.toInt firstId) (Id.toInt firstId + DiscordMessageArray.chunkSize - 1)
                        |> List.filterMap
                            (\index ->
                                let
                                    messageId : Id messageId
                                    messageId =
                                        Id.fromInt index
                                in
                                if not (keepLink messageId) && DiscordMessageLinks.memberSecond messageId linkedMessageIds then
                                    Just messageId

                                else
                                    Nothing
                            )
                )
                trimmedChunks
    in
    if List.length toRemove * 2 > DiscordMessageLinks.size linkedMessageIds then
        let
            trimmedChunkIndexes : SeqSet Int
            trimmedChunkIndexes =
                List.map (\firstId -> Id.toInt firstId // DiscordMessageArray.chunkSize) trimmedChunks |> SeqSet.fromList
        in
        DiscordMessageLinks.toList linkedMessageIds
            |> List.filter
                (\( _, messageId ) ->
                    keepLink messageId
                        || not (SeqSet.member (Id.toInt messageId // DiscordMessageArray.chunkSize) trimmedChunkIndexes)
                )
            |> DiscordMessageLinks.fromList

    else
        List.foldl DiscordMessageLinks.removeSecond linkedMessageIds toRemove
