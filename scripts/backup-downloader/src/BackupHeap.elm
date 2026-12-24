port module BackupHeap exposing (Model, Msg, main)

{-| Decodes a backend export into a `BackendModel` and measures how much of node's heap each
part of it takes, which is what decides whether at-chat fits in the server's memory. The sizes
`backup-diff.js` prints are of the encoding, and a part can take anywhere from a few times to
dozens of times more once it's decoded.

The model is held whole, then its parts are emptied out one at a time. After each step the
host runs a full garbage collection and reads `heapUsed`, so the drop from one step to the next
is what that part was keeping alive.

-}

import Array
import Bytes exposing (Bytes)
import Bytes.Decode
import DiscordMessageArray
import DiscordMessageLinks
import Json.Encode
import LocalState
import MembersAndOwner
import NonemptyDict
import OneToOne
import SeqDict
import SeqSet
import Types exposing (BackendModel)
import WireHelper
import WordSpellingGame


port toJs : Json.Encode.Value -> Cmd msg


port fileFromJs : (Bytes -> msg) -> Sub msg


port measuredFromJs : (() -> msg) -> Sub msg


type Model
    = WaitingForFile
    | Holding BackendModel (List Step)
    | Finished


type Msg
    = GotFile Bytes
    | Measured ()


type alias Step =
    { label : String, apply : BackendModel -> BackendModel }


main : Program () Model Msg
main =
    Platform.worker
        { init = \() -> ( WaitingForFile, send "readFile" [] )
        , update = update
        , subscriptions =
            \model ->
                case model of
                    WaitingForFile ->
                        fileFromJs GotFile

                    Holding _ _ ->
                        measuredFromJs Measured

                    Finished ->
                        Sub.none
        }


send : String -> List ( String, Json.Encode.Value ) -> Cmd msg
send tag fields =
    Json.Encode.object (( "tag", Json.Encode.string tag ) :: fields) |> toJs


measure : String -> Cmd msg
measure label =
    send "measure" [ ( "label", Json.Encode.string label ) ]


update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case ( msg, model ) of
        ( GotFile bytes, WaitingForFile ) ->
            case Bytes.Decode.decode WireHelper.decodeStreamedBackendModel bytes of
                Just backendModel ->
                    ( Holding backendModel steps, measure "whole model" )

                Nothing ->
                    ( Finished
                    , send "finish"
                        [ ( "succeeded", Json.Encode.bool False )
                        , ( "text", Json.Encode.string "The export couldn't be decoded. Either it's corrupt, or this tool was built from a different version of at-chat than the one that wrote it." )
                        ]
                    )

        ( Measured (), Holding backendModel remaining ) ->
            case remaining of
                step :: rest ->
                    ( Holding (step.apply backendModel) rest, measure step.label )

                [] ->
                    ( Finished, send "finish" [ ( "succeeded", Json.Encode.bool True ) ] )

        _ ->
            ( model, Cmd.none )


{-| Each step empties one more part, on top of everything the steps before it emptied. The
Discord guilds come first and in pieces, since they're most of the export.
-}
steps : List Step
steps =
    [ { label = "discordGuilds: linkedMessageIds"
      , apply =
            mapDiscordChannels
                (\channel ->
                    { channel
                        | linkedMessageIds = DiscordMessageLinks.empty
                        , threads = SeqDict.map (\_ thread -> { thread | linkedMessageIds = DiscordMessageLinks.empty }) channel.threads
                    }
                )
      }
    , { label = "discordGuilds: thread messages"
      , apply = mapDiscordChannels (\channel -> { channel | threads = SeqDict.map (\_ thread -> { thread | messages = DiscordMessageArray.empty }) channel.threads })
      }
    , { label = "discordGuilds: channel messages"
      , apply = mapDiscordChannels (\channel -> { channel | messages = DiscordMessageArray.empty })
      }
    , { label = "discordGuilds: members"
      , apply =
            \model ->
                { model
                    | discordGuilds =
                        SeqDict.map
                            (\_ guild -> { guild | membersAndOwner = MembersAndOwner.init SeqDict.empty (MembersAndOwner.owner guild.membersAndOwner) })
                            model.discordGuilds
                }
      }
    , { label = "discordGuilds: everything else", apply = \model -> { model | discordGuilds = SeqDict.empty } }
    , { label = "discordDmChannels", apply = \model -> { model | discordDmChannels = SeqDict.empty } }
    , { label = "guilds", apply = \model -> { model | guilds = SeqDict.empty } }
    , { label = "dmChannels", apply = \model -> { model | dmChannels = SeqDict.empty } }
    , { label = "discordUsers", apply = \model -> { model | discordUsers = SeqDict.empty } }
    , { label = "discordAttachments", apply = \model -> { model | discordAttachments = SeqDict.empty } }
    , { label = "files", apply = \model -> { model | files = SeqDict.empty } }
    , { label = "logs", apply = \model -> { model | logs = Array.empty } }
    , { label = "toBackendLogs and backendMsgLogs", apply = \model -> { model | toBackendLogs = Array.empty, backendMsgLogs = Array.empty } }
    , { label = "websocketCloseEvents", apply = \model -> { model | websocketCloseEvents = Array.empty } }
    , { label = "slackWorkspaces", apply = \model -> { model | slackWorkspaces = SeqDict.empty } }
    , { label = "slackDmChannels", apply = \model -> { model | slackDmChannels = SeqDict.empty } }
    , { label = "slackUsers and slackFiles", apply = \model -> { model | slackUsers = SeqDict.empty, slackFiles = SeqDict.empty } }
    , { label = "customEmojis and discordCustomEmojis", apply = \model -> { model | customEmojis = SeqDict.empty, discordCustomEmojis = OneToOne.empty } }
    , { label = "stickers and discordStickers", apply = \model -> { model | stickers = SeqDict.empty, discordStickers = OneToOne.empty } }
    , { label = "word spelling game word lists"
      , apply = \model -> { model | wordSpellingGameEnglish = WordSpellingGame.WordList_NotLoaded, wordSpellingGameSwedish = WordSpellingGame.WordList_NotLoaded }
      }
    , { label = "sessions and connections", apply = \model -> { model | sessions = SeqDict.empty, connections = SeqDict.empty } }
    , { label = "users (all but one)"
      , apply =
            \model ->
                let
                    ( userId, user ) =
                        NonemptyDict.head model.users
                in
                { model | users = NonemptyDict.singleton userId user }
      }
    , { label = "orphaned sets"
      , apply =
            \model ->
                { model
                    | orphanedFilesLastHour = SeqSet.empty
                    , orphanedDiscordGuildsLastHour = SeqSet.empty
                    , orphanedSlackWorkspacesLastHour = SeqSet.empty
                    , orphanedSlackDmChannelsLastHour = SeqSet.empty
                }
      }
    ]


mapDiscordChannels :
    (LocalState.DiscordBackendChannel -> LocalState.DiscordBackendChannel)
    -> BackendModel
    -> BackendModel
mapDiscordChannels func model =
    { model
        | discordGuilds =
            SeqDict.map
                (\_ guild -> { guild | channels = SeqDict.map (\_ channel -> func channel) guild.channels })
                model.discordGuilds
    }
