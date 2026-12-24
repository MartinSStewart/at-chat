module DiscordMessageLinks exposing
    ( DiscordMessageLinks
    , empty, singleton, insert, removeFirst, removeSecond
    , memberFirst, memberSecond, first, second, size
    , toList, fromList
    )

{-| Which Discord message each message in a Discord channel or thread is, and the other way
around. It works like a `OneToOne (Discord.Id Discord.MessageId) (Id messageId)`, with the
same function names, but takes well under half the memory.

A message's id is its index in the conversation, so the direction from a message id to a
Discord id is an `Array` indexed by message id rather than a second dictionary. The other
direction is a `Dict` keyed by the three parts of `UInt64.toInt24s`, which takes about half of
what a `SeqDict` keyed by `Discord.Id` does.

@docs DiscordMessageLinks
@docs empty, singleton, insert, removeFirst, removeSecond
@docs memberFirst, memberSecond, first, second, size
@docs toList, fromList

-}

import Array exposing (Array)
import Dict exposing (Dict)
import Discord
import Id exposing (Id)
import UInt64


{-| OpaqueVariants
-}
type DiscordMessageLinks messageId
    = DiscordMessageLinks (Dict DiscordMessageKey (Id messageId)) (Array (Maybe DiscordMessageKey))


type alias DiscordMessageKey =
    ( Int, Int, Int )


toKey : Discord.Id Discord.MessageId -> DiscordMessageKey
toKey discordMessageId =
    Discord.idToUInt64 discordMessageId |> UInt64.toInt24s


fromKey : DiscordMessageKey -> Discord.Id Discord.MessageId
fromKey ( high, mid, low ) =
    UInt64.fromInt24s high mid low |> Discord.idFromUInt64


empty : DiscordMessageLinks messageId
empty =
    DiscordMessageLinks Dict.empty Array.empty


singleton : Discord.Id Discord.MessageId -> Id messageId -> DiscordMessageLinks messageId
singleton discordMessageId messageId =
    insert discordMessageId messageId empty


insert : Discord.Id Discord.MessageId -> Id messageId -> DiscordMessageLinks messageId -> DiscordMessageLinks messageId
insert discordMessageId messageId links =
    let
        (DiscordMessageLinks toMessageId toDiscordId) =
            links |> removeFirst discordMessageId |> removeSecond messageId

        key : DiscordMessageKey
        key =
            toKey discordMessageId
    in
    DiscordMessageLinks
        (Dict.insert key messageId toMessageId)
        (setIndex (Id.toInt messageId) (Just key) toDiscordId)


{-| Writes past the end by filling the gap with Nothing.
-}
setIndex : Int -> Maybe a -> Array (Maybe a) -> Array (Maybe a)
setIndex index value array =
    let
        length : Int
        length =
            Array.length array
    in
    if index < 0 then
        array

    else if index < length then
        Array.set index value array

    else
        Array.append array (Array.repeat (index - length) Nothing) |> Array.push value


removeFirst : Discord.Id Discord.MessageId -> DiscordMessageLinks messageId -> DiscordMessageLinks messageId
removeFirst discordMessageId (DiscordMessageLinks toMessageId toDiscordId) =
    let
        key : DiscordMessageKey
        key =
            toKey discordMessageId
    in
    case Dict.get key toMessageId of
        Just messageId ->
            DiscordMessageLinks
                (Dict.remove key toMessageId)
                (setIndex (Id.toInt messageId) Nothing toDiscordId)

        Nothing ->
            DiscordMessageLinks toMessageId toDiscordId


removeSecond : Id messageId -> DiscordMessageLinks messageId -> DiscordMessageLinks messageId
removeSecond messageId (DiscordMessageLinks toMessageId toDiscordId) =
    case Array.get (Id.toInt messageId) toDiscordId of
        Just (Just key) ->
            DiscordMessageLinks
                (Dict.remove key toMessageId)
                (setIndex (Id.toInt messageId) Nothing toDiscordId)

        Just Nothing ->
            DiscordMessageLinks toMessageId toDiscordId

        Nothing ->
            DiscordMessageLinks toMessageId toDiscordId


memberFirst : Discord.Id Discord.MessageId -> DiscordMessageLinks messageId -> Bool
memberFirst discordMessageId (DiscordMessageLinks toMessageId _) =
    Dict.member (toKey discordMessageId) toMessageId


memberSecond : Id messageId -> DiscordMessageLinks messageId -> Bool
memberSecond messageId links =
    case first messageId links of
        Just _ ->
            True

        Nothing ->
            False


{-| The Discord message a message is.
-}
first : Id messageId -> DiscordMessageLinks messageId -> Maybe (Discord.Id Discord.MessageId)
first messageId (DiscordMessageLinks _ toDiscordId) =
    case Array.get (Id.toInt messageId) toDiscordId of
        Just (Just key) ->
            Just (fromKey key)

        Just Nothing ->
            Nothing

        Nothing ->
            Nothing


{-| The message a Discord message is.
-}
second : Discord.Id Discord.MessageId -> DiscordMessageLinks messageId -> Maybe (Id messageId)
second discordMessageId (DiscordMessageLinks toMessageId _) =
    Dict.get (toKey discordMessageId) toMessageId


size : DiscordMessageLinks messageId -> Int
size (DiscordMessageLinks toMessageId _) =
    Dict.size toMessageId


{-| Sorted by Discord message id.
-}
toList : DiscordMessageLinks messageId -> List ( Discord.Id Discord.MessageId, Id messageId )
toList (DiscordMessageLinks toMessageId _) =
    Dict.foldr (\key messageId list -> ( fromKey key, messageId ) :: list) [] toMessageId


fromList : List ( Discord.Id Discord.MessageId, Id messageId ) -> DiscordMessageLinks messageId
fromList list =
    List.foldl (\( discordMessageId, messageId ) links -> insert discordMessageId messageId links) empty list
