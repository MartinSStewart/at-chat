module DmChannel exposing
    ( BackendDmChannel
    , DiscordDmChannel
    , DiscordFrontendDmChannel
    , E2eeEnabledData
    , E2eeStatus(..)
    , FrontendDmChannel
    , LoadedMessages
    , MlKemExchange
    , addRepliedToMatches
    , backendInit
    , currentKeyVersion
    , frontendInit
    , gamesToFrontend
    , hasCurrentKey
    , latestFrontendMessageId
    , latestFrontendThreadMessageId
    , latestMessageId
    , latestThreadMessageId
    , loadChannelMessages
    , loadChannelPage
    , loadMessages
    , loadPage
    , loadRepliedToMatch
    , loadThreadStarters
    , loadUnreadMessages
    , loadedMessages
    , toDiscordFrontendHelper
    , toFrontend
    , toFrontendHelper
    , updateArray
    )

import Date exposing (Date)
import Discord
import DmChannelId exposing (DmChannelId, GuildOrFullDmId(..))
import Drawing exposing (Drawing)
import Effect.Time as Time
import Encryption exposing (KeyVersion(..), KeysOnDevice)
import Game exposing (BackendGameData)
import Id exposing (ChannelId, ChannelMessageId, GamePublicId, Id, ThreadMessageId, ThreadRoute(..), ThreadRouteWithMaybeMessage, UserId)
import IdArray exposing (IdArray)
import Message exposing (Message)
import MessageArray exposing (MessageArray)
import MlKem
import NonemptyDict exposing (NonemptyDict)
import OneToOne exposing (OneToOne)
import SecretId exposing (SecretId)
import SeqDict exposing (SeqDict)
import SeqSet exposing (SeqSet)
import SessionIdHash exposing (SessionIdHash)
import Thread exposing (BackendThread, DiscordBackendThread, FrontendThread)
import UserSession exposing (ChannelHeaderTab(..), ToBeFilledInByBackend(..))
import VisibleMessages exposing (PageRequest(..), VisibleMessages)


type alias BackendDmChannel =
    { messages : IdArray ChannelMessageId (Message ChannelMessageId (Id UserId) (Id ChannelId))
    , lastTypedAt : SeqDict (Id UserId) { threadRoute : ThreadRouteWithMaybeMessage, time : Time.Posix }
    , threads : SeqDict (Id ChannelMessageId) BackendThread
    , games : SeqDict (Id ChannelMessageId) BackendGameData
    , dateDividerDrawings : SeqDict Date (Drawing (Id UserId))
    , e2ee : E2eeStatus
    }


type E2eeStatus
    = E2eeDisabled (Maybe ( Id UserId, Time.Posix ))
    | E2eeRequestedBy ( Id UserId, SessionIdHash )
    | E2eeDeclinedBy (Id UserId)
    | E2eeEnabled E2eeEnabledData


type alias E2eeEnabledData =
    { enabledAt : Time.Posix
    , requestedBy : ( Id UserId, SessionIdHash )
    , mlKem : Maybe MlKemExchange
    }


{-| The ML-KEM half of a conversation's hybrid key. One side encapsulates to the other's
ML-KEM key, and the ciphertext is kept here so either side can work the key out again on
another device. Until this is set the conversation uses the X25519 only key.
-}
type alias MlKemExchange =
    { ciphertext : MlKem.Ciphertext
    , encapsulatedBy : Id UserId
    , -- Part of what the encapsulation's randomness is worked out from (see
      -- E2eeKey.encapsulate), so that turning encryption off and on again gives a new key.
      encapsulatedAt : Time.Posix
    }


{-| The key new messages in the conversation are encrypted with.
-}
currentKeyVersion : E2eeEnabledData -> KeyVersion
currentKeyVersion data =
    case data.mlKem of
        Just _ ->
            X25519AndMlKem

        Nothing ->
            X25519Only


{-| Whether a browser holding these keys can send messages in a conversation, and read
the ones already moved onto its current key.
-}
hasCurrentKey : Id UserId -> KeysOnDevice -> E2eeEnabledData -> Bool
hasCurrentKey otherUserId keys data =
    Encryption.hasKey (currentKeyVersion data) otherUserId keys


type alias DiscordDmChannel =
    { messages : IdArray ChannelMessageId (Message ChannelMessageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId))
    , lastTypedAt : SeqDict (Discord.Id Discord.UserId) { time : Time.Posix, messageIndex : Maybe (Id ChannelMessageId) }
    , linkedMessageIds : OneToOne (Discord.Id Discord.MessageId) (Id ChannelMessageId)
    , members : NonemptyDict (Discord.Id Discord.UserId) { messagesSent : Int }
    , dateDividerDrawings : SeqDict Date (Drawing (Discord.Id Discord.UserId))
    }


type alias DiscordFrontendDmChannel =
    { messages : MessageArray ChannelMessageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId)
    , visibleMessages : VisibleMessages ChannelMessageId
    , lastTypedAt : SeqDict (Discord.Id Discord.UserId) { time : Time.Posix, messageIndex : Maybe (Id ChannelMessageId) }
    , members : NonemptyDict (Discord.Id Discord.UserId) { messagesSent : Int }
    , dateDividerDrawings : SeqDict Date (Drawing (Discord.Id Discord.UserId))
    }


type alias FrontendDmChannel =
    { messages : MessageArray ChannelMessageId (Id UserId) (Id ChannelId)
    , visibleMessages : VisibleMessages ChannelMessageId
    , lastTypedAt : SeqDict (Id UserId) { threadRoute : ThreadRouteWithMaybeMessage, time : Time.Posix }
    , threads : SeqDict (Id ChannelMessageId) FrontendThread
    , games : SeqDict (Id ChannelMessageId) Game.MatchData
    , dateDividerDrawings : SeqDict Date (Drawing (Id UserId))
    , e2ee : E2eeStatus
    }


backendInit : BackendDmChannel
backendInit =
    { messages = IdArray.empty
    , lastTypedAt = SeqDict.empty
    , threads = SeqDict.empty
    , games = SeqDict.empty
    , dateDividerDrawings = SeqDict.empty
    , e2ee = E2eeDisabled Nothing
    }


frontendInit : FrontendDmChannel
frontendInit =
    { messages = MessageArray.empty
    , visibleMessages = VisibleMessages.empty
    , lastTypedAt = SeqDict.empty
    , threads = SeqDict.empty
    , games = SeqDict.empty
    , dateDividerDrawings = SeqDict.empty
    , e2ee = E2eeDisabled Nothing
    }


toFrontend :
    Maybe ( ThreadRoute, Maybe ChannelHeaderTab )
    -> DmChannelId
    -> OneToOne (SecretId GamePublicId) ( GuildOrFullDmId, Id ChannelMessageId )
    -> BackendDmChannel
    -> FrontendDmChannel
toFrontend threadRoute dmChannelId goMatchPublicIds dmChannel =
    let
        preloadMessages =
            Just NoThread == Maybe.map Tuple.first threadRoute

        messages : MessageArray ChannelMessageId (Id UserId) (Id ChannelId)
        messages =
            toFrontendHelper preloadMessages dmChannel
    in
    { messages = messages
    , visibleMessages = VisibleMessages.init preloadMessages (IdArray.length dmChannel.messages)
    , lastTypedAt = dmChannel.lastTypedAt
    , threads =
        SeqDict.map
            (\threadId thread ->
                Thread.toFrontend (Just (ViewThread threadId) == Maybe.map Tuple.first threadRoute) thread
            )
            dmChannel.threads
    , games = gamesToFrontend (GuildOrFullDmId_Dm dmChannelId) threadRoute goMatchPublicIds messages dmChannel
    , dateDividerDrawings = dmChannel.dateDividerDrawings
    , e2ee = dmChannel.e2ee
    }


{-| Only the match the route has open and any match a preloaded message replies to are sent
in full. The rest wait until the games tab opens them.
-}
gamesToFrontend :
    GuildOrFullDmId
    -> Maybe ( a, Maybe ChannelHeaderTab )
    -> OneToOne (SecretId GamePublicId) ( GuildOrFullDmId, Id ChannelMessageId )
    -> MessageArray ChannelMessageId userId channelId
    -> { b | games : SeqDict (Id ChannelMessageId) BackendGameData }
    -> SeqDict (Id ChannelMessageId) Game.MatchData
gamesToFrontend guildOrDmId threadRoute goMatchPublicIds messages channel =
    let
        repliedToMatches : SeqSet (Id ChannelMessageId)
        repliedToMatches =
            MessageArray.toList messages
                |> List.filterMap (\( _, message ) -> Message.repliedToMatch message)
                |> SeqSet.fromList

        openMatch : Maybe (Id ChannelMessageId)
        openMatch =
            case threadRoute of
                Just ( _, Just (ChannelHeaderTab_Games (Just matchId) _) ) ->
                    Just matchId

                _ ->
                    Nothing
    in
    SeqDict.map
        (\matchId gameData ->
            if Just matchId == openMatch || SeqSet.member matchId repliedToMatches then
                Game.initMatchData gameData (OneToOne.first ( guildOrDmId, matchId ) goMatchPublicIds)

            else
                Game.matchNotLoaded gameData
        )
        channel.games


{-| A page of a channel's messages, sent along with every match one of them replies to
something inside of. The line drawn above those replies needs the match to say what they
replied to.
-}
type alias LoadedMessages =
    { messages : SeqDict (Id ChannelMessageId) (Message ChannelMessageId (Id UserId) (Id ChannelId))
    , repliedToMatches : SeqDict (Id ChannelMessageId) Game.LoadedMatch
    }


loadedMessages :
    GuildOrFullDmId
    -> OneToOne (SecretId GamePublicId) ( GuildOrFullDmId, Id ChannelMessageId )
    -> { a | games : SeqDict (Id ChannelMessageId) BackendGameData }
    -> SeqDict (Id ChannelMessageId) (Message ChannelMessageId (Id UserId) (Id ChannelId))
    -> LoadedMessages
loadedMessages guildOrDmId goMatchPublicIds channel messages =
    { messages = messages
    , repliedToMatches =
        SeqDict.values messages
            |> List.filterMap Message.repliedToMatch
            |> loadRepliedToMatches guildOrDmId goMatchPublicIds channel
    }


loadRepliedToMatches :
    GuildOrFullDmId
    -> OneToOne (SecretId GamePublicId) ( GuildOrFullDmId, Id ChannelMessageId )
    -> { a | games : SeqDict (Id ChannelMessageId) BackendGameData }
    -> List (Id ChannelMessageId)
    -> SeqDict (Id ChannelMessageId) Game.LoadedMatch
loadRepliedToMatches guildOrDmId goMatchPublicIds channel matchIds =
    List.filterMap
        (\matchId ->
            loadRepliedToMatch guildOrDmId goMatchPublicIds channel matchId
                |> Maybe.map (Tuple.pair matchId)
        )
        matchIds
        |> SeqDict.fromList


loadRepliedToMatch :
    GuildOrFullDmId
    -> OneToOne (SecretId GamePublicId) ( GuildOrFullDmId, Id ChannelMessageId )
    -> { a | games : SeqDict (Id ChannelMessageId) BackendGameData }
    -> Id ChannelMessageId
    -> Maybe Game.LoadedMatch
loadRepliedToMatch guildOrDmId goMatchPublicIds channel matchId =
    case SeqDict.get matchId channel.games of
        Just gameData ->
            Just
                { gameData = gameData
                , publicLink = OneToOne.first ( guildOrDmId, matchId ) goMatchPublicIds
                }

        Nothing ->
            Nothing


updateArray : Id messageId -> (a -> a) -> IdArray messageId a -> IdArray messageId a
updateArray id updateFunc array =
    case IdArray.get id array of
        Just value ->
            IdArray.set id (updateFunc value) array

        Nothing ->
            array


latestMessageId : { a | messages : IdArray ChannelMessageId b } -> Id ChannelMessageId
latestMessageId channel =
    IdArray.length channel.messages - 1 |> Id.fromInt


latestFrontendMessageId : { a | messages : MessageArray ChannelMessageId b c } -> Id ChannelMessageId
latestFrontendMessageId channel =
    MessageArray.length channel.messages - 1 |> Id.fromInt


latestThreadMessageId : { a | messages : IdArray ThreadMessageId b } -> Id ThreadMessageId
latestThreadMessageId thread =
    IdArray.length thread.messages - 1 |> Id.fromInt


latestFrontendThreadMessageId : { a | messages : MessageArray ThreadMessageId b c } -> Id ThreadMessageId
latestFrontendThreadMessageId thread =
    MessageArray.length thread.messages - 1 |> Id.fromInt


toFrontendHelper :
    Bool
    -> { a | messages : IdArray messageId (Message messageId userId channelId), threads : SeqDict (Id messageId) BackendThread }
    -> MessageArray messageId userId channelId
toFrontendHelper preloadMessages channel =
    loadThreadStarters channel.threads channel.messages (Thread.loadMessages preloadMessages channel.messages)


toDiscordFrontendHelper :
    Bool
    -> { a | messages : IdArray messageId (Message messageId userId channelId), threads : SeqDict (Id messageId) DiscordBackendThread }
    -> MessageArray messageId userId channelId
toDiscordFrontendHelper preloadMessages channel =
    loadThreadStarters channel.threads channel.messages (Thread.loadMessages preloadMessages channel.messages)


{-| The message a thread was started from is always loaded, even when the rest of
the channel isn't, so that the thread can be previewed.
-}
loadThreadStarters :
    SeqDict (Id messageId) thread
    -> IdArray messageId (Message messageId userId channelId)
    -> MessageArray messageId userId channelId
    -> MessageArray messageId userId channelId
loadThreadStarters threads backendMessages messages =
    SeqDict.foldl
        (\threadId _ list ->
            case IdArray.get threadId backendMessages of
                Just message ->
                    ( threadId, message ) :: list

                Nothing ->
                    list
        )
        []
        threads
        |> (\threadStarters -> MessageArray.setMany threadStarters messages)


loadPage :
    List (Id messageId)
    -> PageRequest messageId
    -> ToBeFilledInByBackend (SeqDict (Id messageId) (Message messageId userId channelId))
    -> { a | messages : MessageArray messageId userId channelId, visibleMessages : VisibleMessages messageId }
    -> { a | messages : MessageArray messageId userId channelId, visibleMessages : VisibleMessages messageId }
loadPage keep pageRequest messagesLoaded channel =
    case messagesLoaded of
        FilledInByBackend messagesLoaded2 ->
            let
                messages : MessageArray messageId userId channelId
                messages =
                    MessageArray.setMany (SeqDict.toList messagesLoaded2) channel.messages
            in
            { channel
                | messages = messages
                , visibleMessages =
                    case pageRequest of
                        PageBefore previousOldestVisibleMessage ->
                            VisibleMessages.loadOlder previousOldestVisibleMessage channel.visibleMessages

                        PageFrom firstNewMessage ->
                            VisibleMessages.loadNewer (MessageArray.length messages) firstNewMessage channel.visibleMessages
            }
                |> VisibleMessages.unloadHidden keep

        EmptyPlaceholder ->
            { channel | visibleMessages = VisibleMessages.isLoading channel.visibleMessages }


loadChannelPage :
    PageRequest ChannelMessageId
    -> ToBeFilledInByBackend LoadedMessages
    ->
        { a
            | messages : MessageArray ChannelMessageId (Id UserId) (Id ChannelId)
            , visibleMessages : VisibleMessages ChannelMessageId
            , games : SeqDict (Id ChannelMessageId) Game.MatchData
            , threads : SeqDict (Id ChannelMessageId) thread
        }
    ->
        { a
            | messages : MessageArray ChannelMessageId (Id UserId) (Id ChannelId)
            , visibleMessages : VisibleMessages ChannelMessageId
            , games : SeqDict (Id ChannelMessageId) Game.MatchData
            , threads : SeqDict (Id ChannelMessageId) thread
        }
loadChannelPage pageRequest messagesLoaded channel =
    case messagesLoaded of
        FilledInByBackend messagesLoaded2 ->
            loadPage
                (SeqDict.keys channel.threads)
                pageRequest
                (FilledInByBackend messagesLoaded2.messages)
                { channel | games = addRepliedToMatches messagesLoaded2.repliedToMatches channel.games }

        EmptyPlaceholder ->
            loadPage [] pageRequest EmptyPlaceholder channel


addRepliedToMatches :
    SeqDict (Id ChannelMessageId) Game.LoadedMatch
    -> SeqDict (Id ChannelMessageId) Game.MatchData
    -> SeqDict (Id ChannelMessageId) Game.MatchData
addRepliedToMatches repliedToMatches games =
    SeqDict.foldl
        (\matchId loaded games2 ->
            SeqDict.updateIfExists matchId (\_ -> Game.initMatchData loaded.gameData loaded.publicLink) games2
        )
        games
        repliedToMatches


{-| Loads the messages the unread overview shows. Unlike `loadMessages` this leaves
`visibleMessages` alone: these are messages of channels the user hasn't opened, so they
aren't the page of messages the channel view would scroll through.
-}
loadUnreadMessages :
    SeqDict (Id messageId) (Message messageId userId channelId)
    -> { a | messages : MessageArray messageId userId channelId }
    -> { a | messages : MessageArray messageId userId channelId }
loadUnreadMessages messages channel =
    { channel | messages = MessageArray.setMany (SeqDict.toList messages) channel.messages }


loadMessages :
    ToBeFilledInByBackend (SeqDict (Id messageId) (Message messageId userId channelId))
    -> { a | messages : MessageArray messageId userId channelId, visibleMessages : VisibleMessages messageId }
    -> { a | messages : MessageArray messageId userId channelId, visibleMessages : VisibleMessages messageId }
loadMessages messagesLoaded channel =
    case messagesLoaded of
        FilledInByBackend messagesLoaded2 ->
            { channel
                | messages = MessageArray.setMany (SeqDict.toList messagesLoaded2) channel.messages
                , visibleMessages =
                    if channel.visibleMessages.count == 0 then
                        VisibleMessages.firstLoad (MessageArray.length channel.messages)

                    else
                        VisibleMessages.doneLoading channel.visibleMessages
            }

        EmptyPlaceholder ->
            { channel | visibleMessages = VisibleMessages.isLoading channel.visibleMessages }


loadChannelMessages :
    ToBeFilledInByBackend LoadedMessages
    -> { a | messages : MessageArray ChannelMessageId (Id UserId) (Id ChannelId), visibleMessages : VisibleMessages ChannelMessageId, games : SeqDict (Id ChannelMessageId) Game.MatchData }
    -> { a | messages : MessageArray ChannelMessageId (Id UserId) (Id ChannelId), visibleMessages : VisibleMessages ChannelMessageId, games : SeqDict (Id ChannelMessageId) Game.MatchData }
loadChannelMessages messagesLoaded channel =
    case messagesLoaded of
        FilledInByBackend messagesLoaded2 ->
            loadMessages
                (FilledInByBackend messagesLoaded2.messages)
                { channel | games = addRepliedToMatches messagesLoaded2.repliedToMatches channel.games }

        EmptyPlaceholder ->
            loadMessages EmptyPlaceholder channel
