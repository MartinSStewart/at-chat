module DiscordGuildMessageLimit exposing (maxMessages, minMessagesPerConversation, trim)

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

The Discord message ids of trimmed messages are forgotten too, so Discord edits, deletes and
reactions for those messages are ignored. Thread starters keep theirs since that's how new
messages in the thread find it.

-}
trim : DiscordBackendGuild -> DiscordBackendGuild
trim guild =
    let
        counts : { count : Int, trimmable : List Int }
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
        case List.sort counts.trimmable |> List.drop (min excess (List.length counts.trimmable) - 1) |> List.head of
            Just cutoff ->
                { guild | channels = SeqDict.map (\_ channel -> trimChannel cutoff channel) guild.channels }

            Nothing ->
                guild

    else
        guild


{-| Counts the messages that aren't deleted, and collects the creation times of the ones that
are allowed to be trimmed.
-}
addCounts :
    IdArray messageId (Message messageId userId channelId)
    -> { count : Int, trimmable : List Int }
    -> { count : Int, trimmable : List Int }
addCounts messages counts =
    { count =
        IdArray.foldl
            (\message count ->
                if Message.isDeleted message then
                    count

                else
                    count + 1
            )
            counts.count
            messages
    , trimmable =
        IdArray.foldl
            (\message trimmable ->
                if Message.isDeleted message then
                    trimmable

                else
                    Time.posixToMillis (Message.createdAt message) :: trimmable
            )
            counts.trimmable
            (unprotectedMessages messages)
    }


{-| Everything but the newest minMessagesPerConversation. Ids stay the same since it starts at 0.
-}
unprotectedMessages : IdArray messageId a -> IdArray messageId a
unprotectedMessages messages =
    IdArray.slice
        (Id.fromInt 0)
        (Id.fromInt (max 0 (IdArray.length messages - minMessagesPerConversation)))
        messages


trimChannel : Int -> DiscordBackendChannel -> DiscordBackendChannel
trimChannel cutoff channel =
    let
        threads : SeqDict (Id ChannelMessageId) DiscordBackendThread
        threads =
            SeqDict.map (\_ thread -> trimThread cutoff thread) channel.threads
    in
    if hasMessagesToTrim cutoff channel.messages then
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
    if hasMessagesToTrim cutoff thread.messages then
        { thread
            | messages = trimMessages cutoff thread.messages
            , linkedMessageIds = removeLinks cutoff (\_ -> False) thread.messages thread.linkedMessageIds
        }

    else
        thread


hasMessagesToTrim : Int -> IdArray messageId (Message messageId userId channelId) -> Bool
hasMessagesToTrim cutoff messages =
    IdArray.foldl
        (\message hasOld ->
            hasOld || (Time.posixToMillis (Message.createdAt message) <= cutoff && not (Message.isDeleted message))
        )
        False
        (unprotectedMessages messages)


trimMessages :
    Int
    -> IdArray messageId (Message messageId userId channelId)
    -> IdArray messageId (Message messageId userId channelId)
trimMessages cutoff messages =
    IdArray.map
        (\messageId message ->
            if isTrimmed cutoff messages messageId message && not (Message.isDeleted message) then
                DeletedMessage (Message.createdAt message)

            else
                message
        )
        messages


{-| Whether a message is old enough to go. Already deleted messages count too, since their
links go along with the trimmed ones.
-}
isTrimmed : Int -> IdArray messageId (Message messageId userId channelId) -> Id messageId -> Message messageId userId channelId -> Bool
isTrimmed cutoff messages messageId message =
    (Id.toInt messageId < IdArray.length messages - minMessagesPerConversation)
        && (Time.posixToMillis (Message.createdAt message) <= cutoff)


{-| Forgets the Discord message ids of trimmed messages, unless keepLink says otherwise.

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
                (unprotectedMessages messages)
    in
    if List.length toRemove * 2 > OneToOne.size linkedMessageIds then
        OneToOne.toList linkedMessageIds
            |> List.filter (\( _, messageId ) -> keepLink messageId || not (isLinkTrimmed cutoff messages messageId))
            |> OneToOne.fromList

    else
        List.foldl OneToOne.removeSecond linkedMessageIds toRemove


isLinkTrimmed : Int -> IdArray messageId (Message messageId userId channelId) -> Id messageId -> Bool
isLinkTrimmed cutoff messages messageId =
    case IdArray.get messageId messages of
        Just message ->
            isTrimmed cutoff messages messageId message

        Nothing ->
            True
