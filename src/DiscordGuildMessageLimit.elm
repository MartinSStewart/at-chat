module DiscordGuildMessageLimit exposing (maxMessages, trim)

import Discord
import Effect.Time as Time
import Id exposing (ChannelMessageId, Id)
import IdArray exposing (IdArray)
import LocalState exposing (DiscordBackendChannel, DiscordBackendGuild)
import Message exposing (Message(..))
import OneToOne exposing (OneToOne)
import SeqDict exposing (SeqDict)
import Thread exposing (DiscordBackendThread)


{-| How many messages a Discord guild keeps, counting every channel and thread together.
Every message in the backend model sits in memory, so without a limit busy guilds slowly
fill up the server's RAM.
-}
maxMessages : Int
maxMessages =
    100000


{-| Turns the guild's oldest messages into DeletedMessage until it has at most maxMessages
left. This only happens on our side, nothing is deleted on Discord.

The Discord message ids of everything at or before the cutoff are forgotten too, so
Discord edits, deletes and reactions for those messages are ignored. Thread starters keep
theirs since that's how new messages in the thread find it.

-}
trim : DiscordBackendGuild -> DiscordBackendGuild
trim guild =
    let
        createdAts : List Int
        createdAts =
            SeqDict.foldl
                (\_ channel list ->
                    SeqDict.foldl
                        (\_ thread list2 -> IdArray.foldl addCreatedAt list2 thread.messages)
                        (IdArray.foldl addCreatedAt list channel.messages)
                        channel.threads
                )
                []
                guild.channels

        count : Int
        count =
            List.length createdAts
    in
    if count > maxMessages then
        case List.sort createdAts |> List.drop (count - maxMessages - 1) |> List.head of
            Just cutoff ->
                { guild | channels = SeqDict.map (\_ channel -> trimChannel cutoff channel) guild.channels }

            Nothing ->
                guild

    else
        guild


addCreatedAt : Message messageId userId channelId -> List Int -> List Int
addCreatedAt message list =
    if Message.isDeleted message then
        list

    else
        Time.posixToMillis (Message.createdAt message) :: list


trimChannel : Int -> DiscordBackendChannel -> DiscordBackendChannel
trimChannel cutoff channel =
    let
        threads : SeqDict (Id ChannelMessageId) DiscordBackendThread
        threads =
            SeqDict.map (\_ thread -> trimThread cutoff thread) channel.threads
    in
    if IdArray.foldl (\message hasOld -> hasOld || shouldTrim cutoff message) False channel.messages then
        { channel
            | messages = trimMessages cutoff channel.messages
            , linkedMessageIds =
                removeLinks
                    cutoff
                    (\messageId -> SeqDict.member messageId channel.threads)
                    channel.messages
                    channel.linkedMessageIds
            , threads = threads
        }

    else
        { channel | threads = threads }


trimThread : Int -> DiscordBackendThread -> DiscordBackendThread
trimThread cutoff thread =
    if IdArray.foldl (\message hasOld -> hasOld || shouldTrim cutoff message) False thread.messages then
        { thread
            | messages = trimMessages cutoff thread.messages
            , linkedMessageIds = removeLinks cutoff (\_ -> False) thread.messages thread.linkedMessageIds
        }

    else
        thread


trimMessages :
    Int
    -> IdArray messageId (Message messageId userId channelId)
    -> IdArray messageId (Message messageId userId channelId)
trimMessages cutoff messages =
    IdArray.map
        (\_ message ->
            if shouldTrim cutoff message then
                DeletedMessage (Message.createdAt message)

            else
                message
        )
        messages


shouldTrim : Int -> Message messageId userId channelId -> Bool
shouldTrim cutoff message =
    if Message.isDeleted message then
        False

    else
        Time.posixToMillis (Message.createdAt message) <= cutoff


{-| Forgets the Discord message ids of messages at or before the cutoff, unless keepLink says otherwise.

Removing a link one at a time is slow on a big OneToOne, so a channel that loses most of its
messages (the first trim of a big guild) rebuilds it from the links it keeps instead. Rebuilding
is slow when only a few are removed though, which is what every hourly trim after that does.

-}
removeLinks :
    Int
    -> (Id messageId -> Bool)
    -> IdArray messageId (Message messageId userId channelId)
    -> OneToOne (Discord.Id Discord.MessageId) (Id messageId)
    -> OneToOne (Discord.Id Discord.MessageId) (Id messageId)
removeLinks cutoff keepLink messages linkedMessageIds =
    let
        toRemove : List (Id messageId)
        toRemove =
            IdArray.foldlWithId
                (\messageId message list ->
                    if Time.posixToMillis (Message.createdAt message) <= cutoff && not (keepLink messageId) then
                        messageId :: list

                    else
                        list
                )
                []
                messages
    in
    if List.length toRemove * 2 > OneToOne.size linkedMessageIds then
        OneToOne.toList linkedMessageIds
            |> List.filter (\( _, messageId ) -> keepLink messageId || isNewerThan cutoff messageId messages)
            |> OneToOne.fromList

    else
        List.foldl OneToOne.removeSecond linkedMessageIds toRemove


isNewerThan : Int -> Id messageId -> IdArray messageId (Message messageId userId channelId) -> Bool
isNewerThan cutoff messageId messages =
    case IdArray.get messageId messages of
        Just message ->
            Time.posixToMillis (Message.createdAt message) > cutoff

        Nothing ->
            False
