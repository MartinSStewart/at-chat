module BackendExtra exposing
    ( addLog
    , addLogWithCmd
    , adminData
    , adminDeletedGuilds
    , adminDiscordDmChannels
    , adminDiscordGuilds
    , adminDiscordUsers
    , adminDmChannels
    , adminGuilds
    , adminSessions
    , adminSlackDmChannels
    , adminSlackWorkspaces
    , asAdmin
    , asDiscordDmUser
    , asDiscordDmUser_AllowUserThatNeedsAuthAgain
    , asDiscordGuildChannelMember
    , asDiscordGuildChannelMember_AllowUserThatNeedsAuthAgain
    , asDiscordGuildMember
    , asDiscordUser
    , asDmUser
    , asDmUserRpc
    , asGuildMember
    , asGuildMemberRpc
    , asGuildOwner
    , asSlackChannelMember
    , asSlackDmUser
    , asSlackWorkspaceMember
    , asUser
    , backendMsgLog
    , callRecording
    , channelDataToDecrypt
    , decryptOldMessages
    , discordDmChannelToFrontend
    , discordGuildToFrontend
    , discordGuildToFrontendForUser
    , discordLinkLimitReached
    , dmChannelsThatNeedEncrypting
    , encryptOldMessages
    , getLinkedDiscordUsersAndOtherUsers
    , getLoginCode
    , getLoginData
    , handleDrawingChange
    , invalidChangeResponse
    , isInCall
    , isSlackChannelVisible
    , isSlackDmChannelVisible
    , linkedSlackUsers
    , loginEmailContent
    , loginEmailSubject
    , loginWithToken
    , notifyAdmins
    , ownMessageIsReadBackend
    , requestedForToGuildOrDmId
    , sendAccountDeletionEmail
    , sendDm
    , sendEncryptedDm
    , sendGuildMessage
    , sendLoginEmail
    , sessionLastActiveAt
    , shouldRateLimit
    , slackDmChannelsToFrontend
    , slackLinkLimitReached
    , slackUserToFrontend
    , slackUsersToFrontend
    , slackWorkspacesToFrontend
    , toBackendLog
    , unreadOverviewData
    , validateAttachedFiles
    , validateStoredAttachments
    , validateStoredFiles
    )

{-| Backend.elm is getting to large and it's slowing down my IDE.
Most of the stuff in there doesn't neatly fit into it's own module so instead I'm just moving lots of functions here instead.
-}

import Array
import BackendMsgLog exposing (BackendMsgLog(..))
import Broadcast
import Bytes.Decode
import Bytes.Encode
import Call exposing (CallId(..))
import Discord
import DiscordMessageArray exposing (DiscordMessageArray)
import DiscordUserData exposing (DiscordFullUserData, DiscordUserData(..), DiscordUserLoadingData(..), NeedsAuthAgainData)
import DmChannel exposing (BackendDmChannel, DiscordDmChannel, DiscordFrontendDmChannel, FrontendDmChannel)
import DmChannelId exposing (DmChannelId, GuildOrFullDmId(..))
import Drawing
import Duration
import Effect.Command as Command exposing (BackendOnly, Command)
import Effect.Lamdera as Lamdera exposing (ClientId, SessionId)
import Effect.Task as Task
import Effect.Time as Time
import Email.Html
import Email.Html.Attributes
import EmailAddress exposing (EmailAddress)
import Emoji exposing (EmojiOrCustomEmoji)
import Encryption exposing (EncryptedData)
import Env
import FileName
import FileStatus exposing (Attachment(..), BackendFileData, FileData, FileHash, FileId, PeerToPeerFile)
import Hex
import Http
import Id exposing (AnyGuildOrDmId(..), ChannelId, ChannelMessageId, DiscordGuildOrDmId(..), GuildId, GuildOrDmId(..), Id, SlackGuildOrDmId(..), ThreadMessageId, ThreadRoute(..), ThreadRouteWithMessage(..), UserId, Viewing_ChannelId, Viewing_DiscordChannelId, Viewing_DiscordDmId, Viewing_DmId, Viewing_SlackChannelId, Viewing_SlackDmId)
import IdArray exposing (IdArray)
import Lamdera.Wire3
import LinkedAndOtherDiscordUsers exposing (DiscordFrontendCurrentUser, LinkedAndOtherDiscordUsers)
import List.Extra
import List.Nonempty exposing (Nonempty(..))
import Local exposing (ChangeId)
import LocalState exposing (BackendGuild, CallStatus(..), ChannelStatus(..), ConnectionData, DiscordBackendChannel, DiscordBackendGuild, DiscordFrontendGuild, DiscordUserData_ForAdmin(..), FrontendGuild, LastRequest(..), SlackFrontendDmChannel, SlackFrontendWorkspace)
import Log exposing (Log)
import LoginForm
import Maybe.Extra
import MembersAndOwner exposing (IsMember(..))
import Message exposing (CallRecording, Message(..), MessageContent, ThreadRouteWithRepliedTo(..))
import MyUi
import NonemptyDict exposing (NonemptyDict)
import NonemptySet
import Pages.Admin exposing (InitAdminData, TypeThatIsAlwaysInvalid(..))
import Pagination exposing (PageId)
import Postmark
import Quantity
import RateLimit
import RichText exposing (RichText)
import SecretId exposing (SecretId, ServerSecret)
import SeqDict exposing (SeqDict)
import SeqDictHelper
import SeqSet exposing (SeqSet)
import SessionIdHash exposing (SessionIdHash)
import Slack
import String.Nonempty exposing (NonemptyString(..))
import Thread
import ToBackendLog exposing (ToBackendLog(..))
import Types exposing (AdminStatusLoginData(..), BackendModel, BackendMsg(..), ChannelDataToDecrypt, ChannelDataToEncrypt, InitialLoadRequest(..), LocalChange(..), LocalMsg(..), LoginData, LoginResult(..), LoginTokenData(..), ServerChange(..), SlackBackendChannel, SlackBackendWorkspace, SlackDmChannel, SlackLinkedUser, SlackUserData(..), ToBackend(..), ToFrontend(..))
import Unsafe
import User exposing (BackendUser, BackendUserStatus(..), FrontendUser)
import UserAgent exposing (UserAgent)
import UserSession exposing (DiscordFrontendUser, SlackFrontendUser, UserSession)
import VisibleMessages
import WordSpellingGame exposing (WordList(..))


callRecording : Call.SharedCallId -> Time.Posix -> BackendModel -> Maybe (CallRecording (Id UserId))
callRecording sharedCallId recordingStartedAt model =
    case sharedCallId of
        Call.SharedDmCall dmChannelId ->
            case SeqDict.get dmChannelId model.dmChannels of
                Just dmChannel ->
                    LocalState.callRecordingBackend recordingStartedAt dmChannel

                Nothing ->
                    Nothing

        Call.SharedGuildCall id ->
            case SeqDict.get id.guildId model.guilds of
                Just guild ->
                    case SeqDict.get id.channelId guild.channels of
                        Just channel ->
                            LocalState.callRecordingBackend recordingStartedAt channel

                        Nothing ->
                            Nothing

                Nothing ->
                    Nothing


isInCall : Id UserId -> Call.SharedCallId -> BackendModel -> Bool
isInCall userId sharedCallId model =
    case Call.fromSharedCallId userId sharedCallId of
        Just callId ->
            SeqDict.foldl
                (\sessionId connections isInCall2 ->
                    case SeqDict.get sessionId model.sessions of
                        Just session ->
                            isInCall2
                                || (session.userId
                                        == userId
                                        && NonemptyDict.any (\_ connection -> connection.call == ConnectedToCall callId) connections
                                   )

                        Nothing ->
                            isInCall2
                )
                False
                model.connections

        Nothing ->
            False


addLogWithCmd :
    Time.Posix
    -> Log
    -> BackendModel
    -> Command BackendOnly ToFrontend BackendMsg
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
addLogWithCmd time log model cmd =
    let
        ( model2, logCmd ) =
            addLog time log model
    in
    ( model2, Command.batch [ logCmd, cmd ] )


addLog : Time.Posix -> Log -> BackendModel -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
addLog time log model =
    let
        model2 : BackendModel
        model2 =
            { model | logs = Array.push { time = time, log = log } model.logs }
    in
    case
        ( Log.shouldNotifyAdmin log
        , Duration.from model2.lastErrorLogEmail time |> Quantity.lessThan (Duration.minutes 30)
        )
    of
        ( Just text, False ) ->
            ( { model2 | lastErrorLogEmail = time }
            , Command.batch
                [ case adminEmailAddress model2 of
                    Just emailAddress ->
                        Postmark.sendEmailTask
                            model2.postmarkApiKey
                            { from = { name = "", email = noReplyEmailAddress }
                            , to = Nonempty { name = "", email = emailAddress } []
                            , subject = NonemptyString 'A' "n error was logged that needs attention"
                            , body =
                                "The following error was logged: "
                                    ++ text
                                    ++ ". Note that any additional errors logged for the next 30 minutes will be ignored to avoid spamming emails."
                                    |> Postmark.BodyText
                            , messageStream = "outbound"
                            }
                            |> Task.attempt (SentLogErrorEmail time emailAddress)

                    Nothing ->
                        Command.none
                , Broadcast.toAdmins model2 (Server_NewLog time log |> ServerChange)
                ]
            )

        _ ->
            ( model2, Broadcast.toAdmins model2 (Server_NewLog time log |> ServerChange) )


noReplyEmailAddress : EmailAddress
noReplyEmailAddress =
    Unsafe.emailAddress "no-reply@at-chat.app"


adminEmailAddress : BackendModel -> Maybe EmailAddress
adminEmailAddress model =
    List.Extra.findMap
        (\( _, user ) ->
            if user.isAdmin then
                case user.email of
                    UserHasEmail email ->
                        Just email

                    DeletedUser ->
                        Nothing

            else
                Nothing
        )
        (NonemptyDict.toList model.users)


getLoginCode :
    Time.Posix
    -> { a | secretCounter : Int, serverSecret : SecretId ServerSecret }
    -> ( { a | secretCounter : Int, serverSecret : SecretId ServerSecret }, Result () Int )
getLoginCode time model =
    let
        ( model2, id ) =
            SecretId.getUniqueId time model
    in
    ( model2
    , case String.left LoginForm.loginCodeLength (SecretId.toString id) |> Hex.fromString of
        Ok int ->
            case String.fromInt int |> String.left LoginForm.loginCodeLength |> String.toInt of
                Just int2 ->
                    Ok int2

                Nothing ->
                    Err ()

        Err _ ->
            Err ()
    )


sendLoginEmail :
    (Result Postmark.SendEmailError () -> backendMsg)
    -> EmailAddress
    -> Int
    -> Postmark.ApiKey
    -> Command BackendOnly toFrontend backendMsg
sendLoginEmail msg emailAddress loginCode postmarkServerToken =
    let
        loginCode2 =
            String.padLeft LoginForm.loginCodeLength '0' (String.fromInt loginCode)

        _ =
            if Env.isProduction then
                loginCode2

            else
                Debug.log "login" loginCode2
    in
    { from = { name = "", email = noReplyEmailAddress }
    , to = List.Nonempty.fromElement { name = "", email = emailAddress }
    , subject = loginEmailSubject
    , body =
        Postmark.BodyBoth
            (loginEmailContent loginCode2)
            ("Here is your code " ++ loginCode2 ++ "\n\nPlease type it in the login page you were previously on.\n\nIf you weren't expecting this email you can safely ignore it.")
    , messageStream = "outbound"
    }
        |> Postmark.sendEmail msg postmarkServerToken


sendAccountDeletionEmail :
    (Result Postmark.SendEmailError () -> backendMsg)
    -> EmailAddress
    -> Time.Posix
    -> Postmark.ApiKey
    -> Command BackendOnly toFrontend backendMsg
sendAccountDeletionEmail msg emailAddress deleteAt postmarkServerToken =
    { from = { name = "", email = noReplyEmailAddress }
    , to = List.Nonempty.fromElement { name = "", email = emailAddress }
    , subject =
        NonemptyString
            'Y'
            ("our at-chat account will be deleted in " ++ String.fromInt User.accountDeletionDelayInWeeks ++ " weeks")
    , body =
        "You have chosen to have your at-chat account and all your messages deleted in "
            ++ String.fromInt User.accountDeletionDelayInWeeks
            ++ " weeks ("
            ++ MyUi.datestamp Time.utc deleteAt
            ++ ").\n\nIf you change your mind, open User settings and press \"Cancel account deletion\"."
            |> Postmark.BodyText
    , messageStream = "outbound"
    }
        |> Postmark.sendEmail msg postmarkServerToken


loginEmailContent : String -> Email.Html.Html
loginEmailContent loginCode =
    Email.Html.div
        [ Email.Html.Attributes.padding "8px" ]
        [ Email.Html.div [] [ Email.Html.text "Here is your code." ]
        , Email.Html.div
            [ Email.Html.Attributes.fontSize "36px"
            , Email.Html.Attributes.fontFamily "monospace"
            ]
            (String.toList loginCode
                |> List.map
                    (\char ->
                        Email.Html.span
                            [ Email.Html.Attributes.padding "0px 3px 0px 4px" ]
                            [ Email.Html.text (String.fromChar char) ]
                    )
                |> (\a ->
                        List.take (LoginForm.loginCodeLength // 2) a
                            ++ [ Email.Html.span
                                    [ Email.Html.Attributes.backgroundColor "black"
                                    , Email.Html.Attributes.padding "0px 4px 0px 5px"
                                    , Email.Html.Attributes.style "vertical-align" "middle"
                                    , Email.Html.Attributes.fontSize "2px"
                                    ]
                                    []
                               ]
                            ++ List.drop (LoginForm.loginCodeLength // 2) a
                   )
            )
        , Email.Html.text "Please type it in the login page you were previously on."
        , Email.Html.br [] []
        , Email.Html.br [] []
        , Email.Html.text "If you weren't expecting this email you can safely ignore it."
        ]


loginEmailSubject : NonemptyString
loginEmailSubject =
    NonemptyString 'L' "ogin code"


isLoginTooOld : { a | loginAttempts : number, creationTime : Time.Posix } -> Time.Posix -> Bool
isLoginTooOld pendingLogin time =
    (pendingLogin.loginAttempts < LoginForm.maxLoginAttempts)
        && (Duration.from pendingLogin.creationTime time |> Quantity.lessThan Duration.hour)


requestedForToGuildOrDmId : Id UserId -> InitialLoadRequest -> UserSession.Viewing
requestedForToGuildOrDmId userId requestMessagesFor =
    case requestMessagesFor of
        InitialLoadRequested_None ->
            UserSession.Viewing_None

        InitialLoadRequested_DiscordGuild discordUserId guildId channelId threadRoute ->
            case threadRoute of
                NoThread ->
                    UserSession.Viewing_DiscordChannel
                        { id = { guildId = guildId, channelId = channelId, currentUserId = discordUserId }
                        , previouslyLastViewedMessage = UserSession.DontCare
                        }

                ViewThread threadId ->
                    UserSession.Viewing_DiscordChannelThread
                        { id =
                            { guildId = guildId
                            , channelId = channelId
                            , currentUserId = discordUserId
                            , threadId = threadId
                            }
                        , previouslyLastViewedMessage = UserSession.DontCare
                        }

        InitialLoadRequested_DiscordDm discordUserId channelId ->
            UserSession.Viewing_DiscordDm
                { id = { currentUserId = discordUserId, channelId = channelId }
                , previouslyLastViewedMessage = UserSession.DontCare
                }

        InitialLoadRequested_Admin _ ->
            UserSession.Viewing_None

        InitialLoadRequested_Guild guildId channelId threadRoute tab ->
            case threadRoute of
                NoThread ->
                    UserSession.Viewing_Channel
                        { id = { guildId = guildId, channelId = channelId }
                        , channelHeaderTab = tab
                        , previouslyLastViewedMessage = UserSession.DontCare
                        }

                ViewThread threadId ->
                    UserSession.Viewing_ChannelThread
                        { id = { guildId = guildId, channelId = channelId, threadId = threadId }
                        , previouslyLastViewedMessage = UserSession.DontCare
                        }

        InitialLoadRequested_Dm dmChannelId threadRoute tab ->
            case DmChannelId.otherUserId userId dmChannelId of
                Just otherUserId ->
                    case threadRoute of
                        NoThread ->
                            UserSession.Viewing_Dm
                                { id = { otherUserId = otherUserId }
                                , channelHeaderTab = tab
                                , previouslyLastViewedMessage = UserSession.DontCare
                                }

                        ViewThread threadId ->
                            UserSession.Viewing_DmThread
                                { id = { otherUserId = otherUserId, threadId = threadId }
                                , previouslyLastViewedMessage = UserSession.DontCare
                                }

                Nothing ->
                    UserSession.Viewing_None


{-| What the unread overview needs: the newest unread messages of every channel and thread
the user hasn't read to the end, plus the Discord users those messages show the names of.

Only channels the user is allowed to see are included.

-}
unreadOverviewData : Id UserId -> BackendUser -> BackendModel -> UserSession.UnreadOverviewData
unreadOverviewData userId user model =
    let
        linkedDiscordUserIds : List (Discord.Id Discord.UserId)
        linkedDiscordUserIds =
            SeqDict.foldr
                (\discordUserId userData list ->
                    case userData of
                        FullData data ->
                            if data.linkedTo == userId then
                                discordUserId :: list

                            else
                                list

                        NeedsAuthAgain data ->
                            if data.linkedTo == userId then
                                discordUserId :: list

                            else
                                list

                        BasicData _ ->
                            list
                )
                []
                model.discordUsers

        discordGuilds :
            { channels :
                SeqDict
                    ( Discord.Id Discord.GuildId, Discord.Id Discord.ChannelId )
                    (SeqDict (Id ChannelMessageId) (Message ChannelMessageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId)))
            , threads :
                SeqDict
                    ( Discord.Id Discord.GuildId, Discord.Id Discord.ChannelId, Id ChannelMessageId )
                    (SeqDict (Id ThreadMessageId) (Message ThreadMessageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId)))
            }
        discordGuilds =
            SeqDict.foldl
                (\guildId guild dict ->
                    -- The frontend shows a Discord guild as whichever of our linked Discord
                    -- users is a member of it, and that's the user the unread state is
                    -- tracked for, so pick the same one here.
                    case
                        List.Extra.find
                            (\discordUserId -> MembersAndOwner.isMember discordUserId guild.membersAndOwner /= IsNotMember)
                            linkedDiscordUserIds
                    of
                        Just discordUserId ->
                            SeqDict.foldl
                                (\channelId channel dict2 ->
                                    let
                                        guildOrDmId : AnyGuildOrDmId
                                        guildOrDmId =
                                            DiscordGuildOrDmId
                                                (DiscordGuildOrDmId_Guild
                                                    { currentUserId = discordUserId, guildId = guildId, channelId = channelId }
                                                )
                                    in
                                    if LocalState.canViewDiscordChannel guildId channel guild discordUserId then
                                        case channel.status of
                                            ChannelActive ->
                                                { channels =
                                                    case
                                                        discordUnreadMessages
                                                            (SeqDict.get guildOrDmId user.lastViewedMessage)
                                                            channel
                                                    of
                                                        Just messages ->
                                                            SeqDict.insert ( guildId, channelId ) messages dict2.channels

                                                        Nothing ->
                                                            dict2.channels
                                                , threads =
                                                    SeqDict.foldl
                                                        (\threadId thread dict3 ->
                                                            case
                                                                discordUnreadMessages
                                                                    (SeqDict.get ( guildOrDmId, threadId ) user.lastViewedThreadMessage)
                                                                    thread
                                                            of
                                                                Just messages ->
                                                                    SeqDict.insert
                                                                        ( guildId, channelId, threadId )
                                                                        messages
                                                                        dict3

                                                                Nothing ->
                                                                    dict3
                                                        )
                                                        dict2.threads
                                                        channel.threads
                                                }

                                            _ ->
                                                dict2

                                    else
                                        dict2
                                )
                                dict
                                guild.channels

                        Nothing ->
                            dict
                )
                { channels = SeqDict.empty, threads = SeqDict.empty }
                model.discordGuilds

        discordDmChannels :
            SeqDict
                (Discord.Id Discord.PrivateChannelId)
                (SeqDict (Id ChannelMessageId) (Message ChannelMessageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId)))
        discordDmChannels =
            SeqDict.foldl
                (\channelId dmChannel dict ->
                    case
                        List.Extra.find
                            (\discordUserId -> NonemptyDict.member discordUserId dmChannel.members)
                            linkedDiscordUserIds
                    of
                        Just currentUserId ->
                            case
                                discordUnreadMessages
                                    (SeqDict.get
                                        (DiscordGuildOrDmId (DiscordGuildOrDmId_Dm { currentUserId = currentUserId, channelId = channelId }))
                                        user.lastViewedMessage
                                    )
                                    dmChannel
                            of
                                Just messages ->
                                    SeqDict.insert channelId messages dict

                                Nothing ->
                                    dict

                        Nothing ->
                            dict
                )
                SeqDict.empty
                model.discordDmChannels

        guilds :
            { channels :
                SeqDict
                    ( Id GuildId, Id ChannelId )
                    (SeqDict (Id ChannelMessageId) (Message ChannelMessageId (Id UserId) (Id ChannelId)))
            , threads :
                SeqDict
                    ( Id GuildId, Id ChannelId, Id ChannelMessageId )
                    (SeqDict (Id ThreadMessageId) (Message ThreadMessageId (Id UserId) (Id ChannelId)))
            }
        guilds =
            SeqDict.foldl
                (\guildId guild dict ->
                    case MembersAndOwner.isMember userId guild.membersAndOwner of
                        IsNotMember ->
                            dict

                        _ ->
                            SeqDict.foldl
                                (\channelId channel dict2 ->
                                    let
                                        guildOrDmId : AnyGuildOrDmId
                                        guildOrDmId =
                                            GuildOrDmId (GuildOrDmId_Guild { guildId = guildId, channelId = channelId })
                                    in
                                    case channel.status of
                                        ChannelActive ->
                                            { channels =
                                                case unreadMessages (SeqDict.get guildOrDmId user.lastViewedMessage) channel of
                                                    Just messages ->
                                                        SeqDict.insert ( guildId, channelId ) messages dict2.channels

                                                    Nothing ->
                                                        dict2.channels
                                            , threads =
                                                SeqDict.foldl
                                                    (\threadId thread dict3 ->
                                                        case
                                                            unreadMessages
                                                                (SeqDict.get ( guildOrDmId, threadId ) user.lastViewedThreadMessage)
                                                                thread
                                                        of
                                                            Just messages ->
                                                                SeqDict.insert ( guildId, channelId, threadId ) messages dict3

                                                            Nothing ->
                                                                dict3
                                                    )
                                                    dict2.threads
                                                    channel.threads
                                            }

                                        _ ->
                                            dict2
                                )
                                dict
                                guild.channels
                )
                { channels = SeqDict.empty, threads = SeqDict.empty }
                model.guilds

        dms :
            { channels : SeqDict (Id UserId) (SeqDict (Id ChannelMessageId) (Message ChannelMessageId (Id UserId) (Id ChannelId)))
            , threads :
                SeqDict
                    ( Id UserId, Id ChannelMessageId )
                    (SeqDict (Id ThreadMessageId) (Message ThreadMessageId (Id UserId) (Id ChannelId)))
            }
        dms =
            SeqDict.foldl
                (\dmChannelId dmChannel dict ->
                    case DmChannelId.otherUserId userId dmChannelId of
                        Just otherUserId ->
                            let
                                guildOrDmId : AnyGuildOrDmId
                                guildOrDmId =
                                    GuildOrDmId (GuildOrDmId_Dm { otherUserId = otherUserId })
                            in
                            { channels =
                                case unreadMessages (SeqDict.get guildOrDmId user.lastViewedMessage) dmChannel of
                                    Just messages ->
                                        SeqDict.insert otherUserId messages dict.channels

                                    Nothing ->
                                        dict.channels
                            , threads =
                                SeqDict.foldl
                                    (\threadId thread dict2 ->
                                        case
                                            unreadMessages
                                                (SeqDict.get ( guildOrDmId, threadId ) user.lastViewedThreadMessage)
                                                thread
                                        of
                                            Just messages ->
                                                SeqDict.insert ( otherUserId, threadId ) messages dict2

                                            Nothing ->
                                                dict2
                                    )
                                    dict.threads
                                    dmChannel.threads
                            }

                        Nothing ->
                            dict
                )
                { channels = SeqDict.empty, threads = SeqDict.empty }
                model.dmChannels

        linkedSlackUsers2 : SeqDict (Slack.Id Slack.UserId) (Slack.Id Slack.TeamId)
        linkedSlackUsers2 =
            linkedSlackUsers userId model.slackUsers

        slackWorkspaces :
            { channels :
                SeqDict
                    ( Slack.Id Slack.TeamId, Slack.Id Slack.ChannelId )
                    (SeqDict (Id ChannelMessageId) (Message ChannelMessageId (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId)))
            , threads :
                SeqDict
                    ( Slack.Id Slack.TeamId, Slack.Id Slack.ChannelId, Id ChannelMessageId )
                    (SeqDict (Id ThreadMessageId) (Message ThreadMessageId (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId)))
            }
        slackWorkspaces =
            SeqDict.foldl
                (\teamId workspace dict ->
                    -- Same choice of linked Slack user as GuildColumn.slackWorkspaceCurrentUserId
                    case SeqDict.filter (\_ linkedTeamId -> linkedTeamId == teamId) linkedSlackUsers2 |> SeqDict.keys |> List.head of
                        Just slackUserId ->
                            SeqDict.foldl
                                (\channelId channel dict2 ->
                                    let
                                        guildOrDmId : AnyGuildOrDmId
                                        guildOrDmId =
                                            SlackGuildOrDmId
                                                (SlackGuildOrDmId_Workspace
                                                    { currentUserId = slackUserId, teamId = teamId, channelId = channelId }
                                                )
                                    in
                                    if SeqSet.member slackUserId channel.linkedMembers then
                                        { channels =
                                            case unreadMessages (SeqDict.get guildOrDmId user.lastViewedMessage) channel of
                                                Just messages ->
                                                    SeqDict.insert ( teamId, channelId ) messages dict2.channels

                                                Nothing ->
                                                    dict2.channels
                                        , threads =
                                            SeqDict.foldl
                                                (\threadId thread dict3 ->
                                                    case
                                                        unreadMessages
                                                            (SeqDict.get ( guildOrDmId, threadId ) user.lastViewedThreadMessage)
                                                            thread
                                                    of
                                                        Just messages ->
                                                            SeqDict.insert ( teamId, channelId, threadId ) messages dict3

                                                        Nothing ->
                                                            dict3
                                                )
                                                dict2.threads
                                                channel.threads
                                        }

                                    else
                                        dict2
                                )
                                dict
                                workspace.channels

                        Nothing ->
                            dict
                )
                { channels = SeqDict.empty, threads = SeqDict.empty }
                model.slackWorkspaces

        slackDms :
            { channels :
                SeqDict
                    (Slack.Id Slack.DmChannelId)
                    (SeqDict (Id ChannelMessageId) (Message ChannelMessageId (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId)))
            , threads :
                SeqDict
                    ( Slack.Id Slack.DmChannelId, Id ChannelMessageId )
                    (SeqDict (Id ThreadMessageId) (Message ThreadMessageId (Slack.Id Slack.UserId) (Slack.Id Slack.ChannelId)))
            }
        slackDms =
            SeqDict.foldl
                (\channelId dmChannel dict ->
                    case
                        List.Extra.find
                            (\slackUserId -> SeqDict.member slackUserId linkedSlackUsers2)
                            (NonemptySet.toList dmChannel.members)
                    of
                        Just currentUserId ->
                            let
                                guildOrDmId : AnyGuildOrDmId
                                guildOrDmId =
                                    SlackGuildOrDmId (SlackGuildOrDmId_Dm { currentUserId = currentUserId, channelId = channelId })
                            in
                            { channels =
                                case unreadMessages (SeqDict.get guildOrDmId user.lastViewedMessage) dmChannel of
                                    Just messages ->
                                        SeqDict.insert channelId messages dict.channels

                                    Nothing ->
                                        dict.channels
                            , threads =
                                SeqDict.foldl
                                    (\threadId thread dict2 ->
                                        case
                                            unreadMessages
                                                (SeqDict.get ( guildOrDmId, threadId ) user.lastViewedThreadMessage)
                                                thread
                                        of
                                            Just messages ->
                                                SeqDict.insert ( channelId, threadId ) messages dict2

                                            Nothing ->
                                                dict2
                                    )
                                    dict.threads
                                    dmChannel.threads
                            }

                        Nothing ->
                            dict
                )
                { channels = SeqDict.empty, threads = SeqDict.empty }
                model.slackDmChannels
    in
    { guildChannels = guilds.channels
    , guildThreads = guilds.threads
    , dmChannels = dms.channels
    , dmThreads = dms.threads
    , discordGuildChannels = discordGuilds.channels
    , discordGuildThreads = discordGuilds.threads
    , discordDmChannels = discordDmChannels
    , discordUsers =
        SeqDict.empty
            |> discordUsersInMessages model (SeqDict.values discordGuilds.channels ++ SeqDict.values discordDmChannels)
            |> discordUsersInMessages model (SeqDict.values discordGuilds.threads)
    , slackChannels = slackWorkspaces.channels
    , slackThreads = slackWorkspaces.threads
    , slackDmChannels = slackDms.channels
    , slackDmThreads = slackDms.threads
    }


{-| The Discord users the given messages show the names of, added to the users found so
far. Channel messages and thread messages are numbered differently, so they can't be put
in one list and are added in two passes instead.
-}
discordUsersInMessages :
    BackendModel
    -> List (SeqDict (Id messageId) (Message messageId (Discord.Id Discord.UserId) (Discord.Id Discord.ChannelId)))
    -> SeqDict (Discord.Id Discord.UserId) DiscordFrontendUser
    -> SeqDict (Discord.Id Discord.UserId) DiscordFrontendUser
discordUsersInMessages model messageDicts foundSoFar =
    List.foldl
        (\messages dict ->
            SeqDict.foldl
                (\_ message dict2 ->
                    List.foldl
                        (\discordUserId dict3 ->
                            case SeqDict.get discordUserId model.discordUsers of
                                Just discordUser ->
                                    SeqDict.insert
                                        discordUserId
                                        (User.discordUserDataToFrontendUser model.users discordUser)
                                        dict3

                                Nothing ->
                                    dict3
                        )
                        dict2
                        (messageUserIds message)
                )
                dict
                messages
        )
        foundSoFar
        messageDicts


{-| The users a message shows the name of: whoever wrote it, plus anyone it mentions.
-}
messageUserIds : Message messageId userId channelId -> List userId
messageUserIds message =
    case message of
        UserTextMessage data ->
            data.createdBy :: SeqSet.toList (RichText.mentionsUser data.content.content)

        EncryptedUserTextMessage data ->
            [ data.createdBy ]

        UserJoinedMessage _ userId _ _ ->
            [ userId ]

        DeletedMessage _ ->
            []

        CallStarted data ->
            [ data.startedBy ]

        GameStarted data ->
            [ data.startedBy ]


{-| The newest unread messages in a channel or thread, at most `unreadOverviewMessageLimit`
of them, keyed by the index they sit at. `Nothing` when the user has read it to the end.
-}
unreadMessages :
    Maybe (Id messageId)
    -> { a | messages : IdArray messageId (Message messageId userId channelId) }
    -> Maybe (SeqDict (Id messageId) (Message messageId userId channelId))
unreadMessages maybeLastViewed channel =
    let
        messageCount : Int
        messageCount =
            IdArray.length channel.messages

        oldestUnread : Int
        oldestUnread =
            case maybeLastViewed of
                Just lastViewed ->
                    Id.toInt lastViewed + 1

                Nothing ->
                    0

        oldestIncluded : Int
        oldestIncluded =
            max oldestUnread (messageCount - UserSession.unreadOverviewMessageLimit)
    in
    if oldestUnread < messageCount then
        IdArray.slice (Id.fromInt oldestIncluded) (Id.fromInt messageCount) channel.messages
            |> IdArray.toList
            |> List.indexedMap (\index message -> ( oldestIncluded + index |> Id.fromInt, message ))
            |> SeqDict.fromList
            |> Thread.withRepliedToMessages channel.messages
            |> Just

    else
        Nothing


discordUnreadMessages :
    Maybe (Id messageId)
    -> { a | messages : DiscordMessageArray messageId }
    -> Maybe (SeqDict (Id messageId) (DiscordMessageArray.DiscordMessage messageId))
discordUnreadMessages maybeLastViewed channel =
    let
        messageCount : Int
        messageCount =
            DiscordMessageArray.length channel.messages

        oldestUnread : Int
        oldestUnread =
            case maybeLastViewed of
                Just lastViewed ->
                    Id.toInt lastViewed + 1

                Nothing ->
                    0

        oldestIncluded : Int
        oldestIncluded =
            max oldestUnread (messageCount - UserSession.unreadOverviewMessageLimit)
    in
    if oldestUnread < messageCount then
        DiscordMessageArray.slice (Id.fromInt oldestIncluded) (Id.fromInt messageCount) channel.messages
            |> SeqDict.fromList
            |> Thread.discordWithRepliedToMessages channel.messages
            |> Just

    else
        Nothing


loginWithToken :
    Time.Posix
    -> SessionId
    -> ClientId
    -> Int
    -> InitialLoadRequest
    -> UserAgent
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
loginWithToken time sessionId clientId loginCode requestMessagesFor userAgent model =
    case SeqDict.get sessionId model.pendingLogins of
        Just (WaitingForLoginToken pendingLogin) ->
            if isLoginTooOld pendingLogin time then
                if loginCode == pendingLogin.loginCode then
                    case
                        ( NonemptyDict.get pendingLogin.userId model.users
                        , SeqDict.get pendingLogin.userId model.twoFactorAuthentication
                        )
                    of
                        ( Just _, Just _ ) ->
                            ( { model
                                | pendingLogins =
                                    SeqDict.insert
                                        sessionId
                                        (WaitingForTwoFactorToken
                                            { creationTime = pendingLogin.creationTime
                                            , userId = pendingLogin.userId
                                            , loginAttempts = 0
                                            }
                                        )
                                        model.pendingLogins
                              }
                            , NeedsTwoFactorToken
                                |> LoginWithTokenResponse
                                |> Lamdera.sendToFrontends sessionId
                            )

                        ( Just user, Nothing ) ->
                            case user.email of
                                UserHasEmail email ->
                                    let
                                        currentlyViewing : UserSession.Viewing
                                        currentlyViewing =
                                            requestedForToGuildOrDmId pendingLogin.userId requestMessagesFor

                                        session : UserSession
                                        session =
                                            UserSession.init time sessionId pendingLogin.userId userAgent
                                                |> UserSession.setLastViewedGuild currentlyViewing
                                    in
                                    ( { model
                                        | sessions = SeqDict.insert sessionId session model.sessions
                                        , pendingLogins = SeqDict.remove sessionId model.pendingLogins
                                      }
                                    , Command.batch
                                        [ getLoginData sessionId clientId currentlyViewing session email user requestMessagesFor model
                                            |> LoginSuccess
                                            |> LoginWithTokenResponse
                                            |> Lamdera.sendToFrontends sessionId
                                        , Broadcast.toUser
                                            (Just clientId)
                                            Nothing
                                            pendingLogin.userId
                                            (Server_NewSession
                                                session.sessionIdHash
                                                { notificationMode = session.notificationMode
                                                , currentlyViewing = SeqDict.singleton clientId currentlyViewing
                                                , userAgent = session.userAgent
                                                , lastActiveAt = time
                                                }
                                                |> ServerChange
                                            )
                                            model
                                        ]
                                    )

                                DeletedUser ->
                                    ( model, LoginWithTokenResponse UserIsDeleted |> Lamdera.sendToFrontend clientId )

                        ( Nothing, _ ) ->
                            ( model
                            , LoginTokenInvalid loginCode
                                |> LoginWithTokenResponse
                                |> Lamdera.sendToFrontend clientId
                            )

                else
                    ( { model
                        | pendingLogins =
                            SeqDict.insert
                                sessionId
                                (WaitingForLoginToken { pendingLogin | loginAttempts = pendingLogin.loginAttempts + 1 })
                                model.pendingLogins
                      }
                    , LoginTokenInvalid loginCode |> LoginWithTokenResponse |> Lamdera.sendToFrontend clientId
                    )

            else
                ( model, LoginTokenInvalid loginCode |> LoginWithTokenResponse |> Lamdera.sendToFrontend clientId )

        Just (WaitingForLoginTokenForSignup pendingLogin) ->
            if isLoginTooOld pendingLogin time then
                if loginCode == pendingLogin.loginCode then
                    ( { model
                        | pendingLogins =
                            SeqDict.insert
                                sessionId
                                (WaitingForUserDataForSignup
                                    { creationTime = pendingLogin.creationTime
                                    , emailAddress = pendingLogin.emailAddress
                                    }
                                )
                                model.pendingLogins
                      }
                    , LoginWithTokenResponse NeedsAccountSetup |> Lamdera.sendToFrontends sessionId
                    )

                else
                    ( { model
                        | pendingLogins =
                            SeqDict.insert
                                sessionId
                                (WaitingForLoginTokenForSignup
                                    { pendingLogin | loginAttempts = pendingLogin.loginAttempts + 1 }
                                )
                                model.pendingLogins
                      }
                    , LoginTokenInvalid loginCode |> LoginWithTokenResponse |> Lamdera.sendToFrontend clientId
                    )

            else
                ( model, LoginTokenInvalid loginCode |> LoginWithTokenResponse |> Lamdera.sendToFrontend clientId )

        _ ->
            ( model, LoginTokenInvalid loginCode |> LoginWithTokenResponse |> Lamdera.sendToFrontend clientId )


sessionLastActiveAt : UserSession -> Maybe (NonemptyDict ClientId ConnectionData) -> Time.Posix
sessionLastActiveAt session connections2 =
    let
        lastActiveWhileDisconnected : Time.Posix
        lastActiveWhileDisconnected =
            case session.lastClientDisconnect of
                Just lastClientDisconnect ->
                    timeMax lastClientDisconnect session.signedInAt

                Nothing ->
                    session.signedInAt
    in
    case connections2 of
        Just connections3 ->
            NonemptyDict.foldl
                (\_ connection lastActiveAt ->
                    case connection.lastRequest of
                        LastRequest lastRequest ->
                            timeMax lastRequest lastActiveAt

                        NoRequestsMade ->
                            lastActiveAt
                )
                lastActiveWhileDisconnected
                connections3

        Nothing ->
            lastActiveWhileDisconnected


timeMax : Time.Posix -> Time.Posix -> Time.Posix
timeMax a b =
    max (Time.posixToMillis a) (Time.posixToMillis b) |> Time.millisToPosix


shouldRateLimit : Time.Posix -> BackendUser -> Bool
shouldRateLimit time user =
    let
        loginsInLast5Minutes : Int
        loginsInLast5Minutes =
            List.Extra.count
                (\loginTime -> Duration.from loginTime time |> Quantity.lessThan (Duration.minutes 5))
                user.recentLoginEmails

        loginsInLast120Minutes : Int
        loginsInLast120Minutes =
            List.Extra.count
                (\loginTime -> Duration.from loginTime time |> Quantity.lessThan (Duration.minutes 120))
                user.recentLoginEmails
    in
    loginsInLast5Minutes > 5 || loginsInLast120Minutes > 10


invalidChangeResponse : ChangeId -> ClientId -> Command BackendOnly ToFrontend backendMsg
invalidChangeResponse changeId clientId =
    LocalChangeResponse changeId Local_Invalid
        |> Lamdera.sendToFrontend clientId


{-| A peer to peer file can't be checked here, since the server never sees it. Whoever
downloads it gets what the uploader's device sends and the size it says.
-}
validateAttachedFiles : SeqDict FileHash BackendFileData -> SeqDict (Id FileId) Attachment -> SeqDict (Id FileId) Attachment
validateAttachedFiles uploadedFiles dict =
    SeqDict.filterMap
        (\id attachment ->
            if Id.toInt id < 1 then
                Nothing

            else
                case attachment of
                    Stored fileData ->
                        validateStoredFile uploadedFiles fileData |> Maybe.map Stored

                    PeerToPeer peerToPeer ->
                        validatePeerToPeerFile peerToPeer |> Maybe.map PeerToPeer
        )
        dict


{-| The frontend could have sent anything here, so the name gets the limits `FileName.fromString` puts
on it and the id gets a length limit.
-}
validatePeerToPeerFile : PeerToPeerFile -> Maybe PeerToPeerFile
validatePeerToPeerFile peerToPeer =
    if
        (peerToPeer.fileSize < 0)
            || (String.length (FileStatus.peerToPeerIdToString peerToPeer.peerToPeerId) > FileStatus.peerToPeerIdMaxLength)
    then
        Nothing

    else
        Just { peerToPeer | fileName = FileName.fromString (FileName.toString peerToPeer.fileName) }


{-| Discord and Slack can only be sent files the server has, and a peer to peer file kept only in
at-chat's copy of the message couldn't be downloaded either, since that copy is rebuilt from theirs.
-}
validateStoredAttachments : SeqDict FileHash BackendFileData -> SeqDict (Id FileId) Attachment -> SeqDict (Id FileId) Attachment
validateStoredAttachments uploadedFiles dict =
    SeqDict.filterMap
        (\id attachment ->
            if Id.toInt id < 1 then
                Nothing

            else
                case attachment of
                    Stored fileData ->
                        validateStoredFile uploadedFiles fileData |> Maybe.map Stored

                    PeerToPeer _ ->
                        Nothing
        )
        dict


validateStoredFiles : SeqDict FileHash BackendFileData -> SeqDict (Id FileId) FileData -> SeqDict (Id FileId) FileData
validateStoredFiles uploadedFiles dict =
    SeqDict.filterMap
        (\id fileData ->
            if Id.toInt id < 1 then
                Nothing

            else
                validateStoredFile uploadedFiles fileData
        )
        dict


validateStoredFile : SeqDict FileHash BackendFileData -> FileData -> Maybe FileData
validateStoredFile uploadedFiles fileData =
    case SeqDict.get fileData.fileHash uploadedFiles of
        Just { fileSize } ->
            Just { fileData | fileSize = fileSize }

        Nothing ->
            Nothing


{-| The Slack accounts an at-chat user has linked, and the workspace each one is in.
-}
linkedSlackUsers : Id UserId -> SeqDict (Slack.Id Slack.UserId) SlackUserData -> SeqDict (Slack.Id Slack.UserId) (Slack.Id Slack.TeamId)
linkedSlackUsers userId slackUsers =
    SeqDict.foldl
        (\slackUserId userData dict ->
            case userData of
                SlackFullData linked ->
                    if linked.linkedTo == userId then
                        SeqDict.insert slackUserId linked.user.teamId dict

                    else
                        dict

                SlackBasicData _ ->
                    dict
        )
        SeqDict.empty
        slackUsers


getLoginData :
    SessionId
    -> ClientId
    -> UserSession.Viewing
    -> UserSession
    -> EmailAddress
    -> BackendUser
    -> InitialLoadRequest
    -> BackendModel
    -> LoginData
getLoginData sessionId clientId currentlyViewing session email user requestMessagesFor model =
    let
        linkedAndOtherDiscordUsers =
            getLinkedDiscordUsersAndOtherUsers session.userId currentlyViewing model

        linkedSlackUsers2 : SeqDict (Slack.Id Slack.UserId) (Slack.Id Slack.TeamId)
        linkedSlackUsers2 =
            linkedSlackUsers session.userId model.slackUsers

        guilds : SeqDict (Id GuildId) FrontendGuild
        guilds =
            SeqDict.filterMap
                (\guildId guild ->
                    LocalState.guildToFrontendForUser
                        guildId
                        (case requestMessagesFor of
                            InitialLoadRequested_Guild guildIdB channelId threadRoute channelHeaderTab ->
                                if guildId == guildIdB then
                                    Just ( channelId, ( threadRoute, channelHeaderTab ) )

                                else
                                    Nothing

                            _ ->
                                Nothing
                        )
                        session.userId
                        model.goMatchPublicIds
                        guild
                )
                model.guilds

        dmChannels : SeqDict (Id UserId) FrontendDmChannel
        dmChannels =
            SeqDict.foldl
                (\dmChannelId dmChannel dict ->
                    case DmChannelId.otherUserId session.userId dmChannelId of
                        Just otherUserId ->
                            SeqDict.insert otherUserId
                                (DmChannel.toFrontend
                                    (case requestMessagesFor of
                                        InitialLoadRequested_Dm dmChannelIdB threadRoute channelHeaderTab ->
                                            if dmChannelId == dmChannelIdB then
                                                Just ( threadRoute, channelHeaderTab )

                                            else
                                                Nothing

                                        _ ->
                                            Nothing
                                    )
                                    dmChannelId
                                    model.goMatchPublicIds
                                    dmChannel
                                )
                                dict

                        Nothing ->
                            dict
                )
                SeqDict.empty
                model.dmChannels
    in
    { session = session
    , currentlyViewing = currentlyViewing
    , adminData =
        if user.isAdmin then
            case requestMessagesFor of
                InitialLoadRequested_Admin logPage ->
                    IsAdminLoginData (adminData model (Maybe.withDefault user.lastLogPageViewed logPage))

                InitialLoadRequested_None ->
                    IsAdminButNoData

                InitialLoadRequested_Guild _ _ _ _ ->
                    IsAdminButNoData

                InitialLoadRequested_Dm _ _ _ ->
                    IsAdminButNoData

                InitialLoadRequested_DiscordGuild _ _ _ _ ->
                    IsAdminButNoData

                InitialLoadRequested_DiscordDm _ _ ->
                    IsAdminButNoData

        else
            IsNotAdminLoginData
    , twoFactorAuthenticationEnabled =
        SeqDict.get session.userId model.twoFactorAuthentication |> Maybe.map .finishedAt
    , guilds = guilds
    , discordGuilds =
        SeqDict.filterMap
            (\guildId guild ->
                discordGuildToFrontendForUser
                    (case requestMessagesFor of
                        InitialLoadRequested_DiscordGuild _ requestedGuildId requestChannelId threadRoute ->
                            if requestedGuildId == guildId then
                                Just ( requestChannelId, threadRoute )

                            else
                                Nothing

                        _ ->
                            Nothing
                    )
                    guildId
                    guild
                    (LinkedAndOtherDiscordUsers.linkedUsers linkedAndOtherDiscordUsers)
            )
            model.discordGuilds
    , discordDmChannels =
        SeqDict.filterMap
            (\dmChannelId dmChannel ->
                discordDmChannelToFrontend
                    (case requestMessagesFor of
                        InitialLoadRequested_DiscordDm _ requestedChannelId ->
                            dmChannelId == requestedChannelId

                        _ ->
                            False
                    )
                    dmChannel
                    (LinkedAndOtherDiscordUsers.linkedUsers linkedAndOtherDiscordUsers)
            )
            model.discordDmChannels
    , slackWorkspaces = slackWorkspacesToFrontend linkedSlackUsers2 model.slackWorkspaces
    , slackDmChannels = slackDmChannelsToFrontend linkedSlackUsers2 model.slackDmChannels
    , slackUsers = slackUsersToFrontend model.users linkedSlackUsers2 model.slackUsers
    , linkedSlackUsers = linkedSlackUsers2
    , slackUsersNeedingAuth =
        SeqDict.foldl
            (\slackUserId userData set ->
                case userData of
                    SlackFullData linked ->
                        if linked.linkedTo == session.userId && linked.needsAuthAgain then
                            SeqSet.insert slackUserId set

                        else
                            set

                    SlackBasicData _ ->
                        set
            )
            SeqSet.empty
            model.slackUsers
    , dmChannels = dmChannels
    , user = User.backendToFrontendCurrent email user
    , otherUsers = visibleUsers session.userId guilds dmChannels model.users
    , discordUsers = linkedAndOtherDiscordUsers
    , otherSessions =
        SeqDict.remove sessionId model.sessions
            |> SeqDict.toList
            |> List.filterMap
                (\( otherSessionId, otherSession ) ->
                    let
                        connections : Maybe (NonemptyDict ClientId ConnectionData)
                        connections =
                            SeqDict.get otherSessionId model.connections
                    in
                    if session.userId == otherSession.userId then
                        ( otherSession.sessionIdHash
                        , { notificationMode = otherSession.notificationMode
                          , currentlyViewing =
                                case connections of
                                    Just connections2 ->
                                        SeqDict.map
                                            (\_ connection2 -> connection2.currentlyViewing)
                                            (NonemptyDict.toSeqDict connections2)

                                    Nothing ->
                                        SeqDict.empty
                          , userAgent = otherSession.userAgent
                          , lastActiveAt = sessionLastActiveAt otherSession connections
                          }
                        )
                            |> Just

                    else
                        Nothing
                )
            |> SeqDict.fromList
    , publicVapidKey = model.publicVapidKey
    , textEditor = model.textEditor
    , stickers = model.stickers
    , customEmojis = model.customEmojis
    , voiceChatPeers = getVoiceChatData clientId session model
    , callRecordings = getCallRecordings session.userId model
    }


{-| Everyone in the workspaces the at-chat user has linked a Slack account in.
-}
slackUsersToFrontend :
    NonemptyDict (Id UserId) BackendUser
    -> SeqDict (Slack.Id Slack.UserId) (Slack.Id Slack.TeamId)
    -> SeqDict (Slack.Id Slack.UserId) SlackUserData
    -> SeqDict (Slack.Id Slack.UserId) SlackFrontendUser
slackUsersToFrontend users linked slackUsers =
    let
        teams : List (Slack.Id Slack.TeamId)
        teams =
            SeqDict.values linked
    in
    SeqDict.filterMap
        (\_ userData ->
            if
                List.member
                    (case userData of
                        SlackBasicData { user } ->
                            user.teamId

                        SlackFullData linkedUser ->
                            linkedUser.user.teamId
                    )
                    teams
            then
                Just (slackUserToFrontend users userData)

            else
                Nothing
        )
        slackUsers


slackUserToFrontend : NonemptyDict (Id UserId) BackendUser -> SlackUserData -> SlackFrontendUser
slackUserToFrontend users userData =
    case userData of
        SlackBasicData { user, icon } ->
            UserSession.slackBasicUserToFrontend user icon

        SlackFullData linkedUser ->
            { name = UserSession.slackUserName linkedUser.user
            , icon = linkedUser.icon
            , color =
                case NonemptyDict.get linkedUser.linkedTo users of
                    Just user ->
                        user.color

                    Nothing ->
                        RichText.defaultColor
            , teamId = linkedUser.user.teamId
            }


slackDmChannelsToFrontend :
    SeqDict (Slack.Id Slack.UserId) a
    -> SeqDict (Slack.Id Slack.DmChannelId) SlackDmChannel
    -> SeqDict (Slack.Id Slack.DmChannelId) SlackFrontendDmChannel
slackDmChannelsToFrontend linked dmChannels =
    SeqDict.filterMap
        (\_ dmChannel ->
            if isSlackDmChannelVisible linked dmChannel then
                { teamId = dmChannel.teamId
                , members = dmChannel.members
                , messages = DmChannel.loadThreadStarters dmChannel.threads dmChannel.messages (Thread.loadMessages False dmChannel.messages)
                , visibleMessages = VisibleMessages.init False (IdArray.length dmChannel.messages)
                , threads = SeqDict.map (\_ thread -> Thread.slackToFrontend False thread) dmChannel.threads
                }
                    |> Just

            else
                Nothing
        )
        dmChannels


slackWorkspacesToFrontend :
    SeqDict (Slack.Id Slack.UserId) (Slack.Id Slack.TeamId)
    -> SeqDict (Slack.Id Slack.TeamId) SlackBackendWorkspace
    -> SeqDict (Slack.Id Slack.TeamId) SlackFrontendWorkspace
slackWorkspacesToFrontend linked workspaces =
    SeqDict.filterMap
        (\teamId workspace ->
            if List.member teamId (SeqDict.values linked) then
                { name = workspace.name
                , icon = workspace.icon
                , channels =
                    SeqDict.filterMap
                        (\_ channel ->
                            if isSlackChannelVisible linked channel then
                                { name = channel.name
                                , isPrivate = channel.isPrivate
                                , messages = DmChannel.loadThreadStarters channel.threads channel.messages (Thread.loadMessages False channel.messages)
                                , visibleMessages = VisibleMessages.init False (IdArray.length channel.messages)
                                , threads = SeqDict.map (\_ thread -> Thread.slackToFrontend False thread) channel.threads
                                }
                                    |> Just

                            else
                                Nothing
                        )
                        workspace.channels
                , customEmojis = SeqDict.values workspace.customEmojis |> SeqSet.fromList
                }
                    |> Just

            else
                Nothing
        )
        workspaces


isSlackChannelVisible : SeqDict (Slack.Id Slack.UserId) a -> SlackBackendChannel -> Bool
isSlackChannelVisible linked channel =
    List.any (\slackUserId -> SeqSet.member slackUserId channel.linkedMembers) (SeqDict.keys linked)


isSlackDmChannelVisible : SeqDict (Slack.Id Slack.UserId) a -> SlackDmChannel -> Bool
isSlackDmChannelVisible linked dmChannel =
    List.any (\slackUserId -> NonemptySet.member slackUserId dmChannel.members) (SeqDict.keys linked)


{-| Only send the users this user is able to see, that is, the members of the guilds they
belong to and the people they have DMs with. Otherwise every account on the server would
be handed out to anyone who logs in.

If the frontend does encounter a user it hasn't heard of (someone who left a guild but
whose messages are still there, for example) then it gets told about them separately. See
`addMessageSender` in FrontendExtra.

-}
visibleUsers :
    Id UserId
    -> SeqDict (Id GuildId) FrontendGuild
    -> SeqDict (Id UserId) FrontendDmChannel
    -> NonemptyDict (Id UserId) BackendUser
    -> SeqDict (Id UserId) FrontendUser
visibleUsers userId guilds dmChannels users =
    let
        addUser : Id UserId -> SeqDict (Id UserId) FrontendUser -> SeqDict (Id UserId) FrontendUser
        addUser otherUserId dict =
            if otherUserId == userId then
                dict

            else
                case NonemptyDict.get otherUserId users of
                    Just otherUser ->
                        SeqDict.insert otherUserId (User.backendToFrontendForUser otherUser) dict

                    Nothing ->
                        dict
    in
    SeqDict.foldl
        (\_ guild dict ->
            List.foldl
                addUser
                dict
                (guild.createdBy
                    :: MembersAndOwner.membersAndOwner guild.membersAndOwner
                    ++ List.map .createdBy (SeqDict.values guild.invites)
                )
        )
        (SeqDict.foldl (\otherUserId _ dict -> addUser otherUserId dict) SeqDict.empty dmChannels)
        guilds


getVoiceChatDataHelper :
    CallId
    -> UserSession
    -> UserSession
    -> ClientId
    -> Call.RemoteCallData
    -> SeqDict CallId (NonemptyDict ( Id UserId, ClientId ) Call.RemoteCallData)
    -> SeqDict CallId (NonemptyDict ( Id UserId, ClientId ) Call.RemoteCallData)
getVoiceChatDataHelper roomId session otherSession otherClientId remoteCallData dict2 =
    case roomId of
        DmRoomId dmingWith ->
            let
                dmChannelId : DmChannelId
                dmChannelId =
                    DmChannelId.fromUserIds otherSession.userId dmingWith.otherUserId
            in
            case DmChannelId.otherUserId session.userId dmChannelId of
                Just otherUserId ->
                    SeqDict.update
                        (DmRoomId { otherUserId = otherUserId })
                        (\maybe ->
                            case maybe of
                                Just nonempty ->
                                    NonemptyDict.insert ( otherSession.userId, otherClientId ) remoteCallData nonempty |> Just

                                Nothing ->
                                    NonemptyDict.singleton ( otherSession.userId, otherClientId ) remoteCallData |> Just
                        )
                        dict2

                Nothing ->
                    dict2

        GuildRoomId id ->
            SeqDict.update
                (GuildRoomId id)
                (\maybe ->
                    case maybe of
                        Just nonempty ->
                            NonemptyDict.insert ( otherSession.userId, otherClientId ) remoteCallData nonempty |> Just

                        Nothing ->
                            NonemptyDict.singleton ( otherSession.userId, otherClientId ) remoteCallData |> Just
                )
                dict2


getCallRecordings : Id UserId -> BackendModel -> SeqDict CallId Call.RecordingStatus
getCallRecordings userId model =
    SeqDict.foldl
        (\sharedCallId status dict ->
            case sharedCallId of
                Call.SharedDmCall _ ->
                    case Call.fromSharedCallId userId sharedCallId of
                        Just callId ->
                            SeqDict.insert callId status dict

                        Nothing ->
                            dict

                Call.SharedGuildCall id ->
                    case SeqDict.get id.guildId model.guilds of
                        Just guild ->
                            case MembersAndOwner.isMember userId guild.membersAndOwner of
                                IsMember ->
                                    SeqDict.insert (GuildRoomId id) status dict

                                IsOwner ->
                                    SeqDict.insert (GuildRoomId id) status dict

                                IsNotMember ->
                                    dict

                        Nothing ->
                            dict
        )
        SeqDict.empty
        model.callRecordings


getVoiceChatData : ClientId -> UserSession -> BackendModel -> SeqDict CallId (NonemptyDict ( Id UserId, ClientId ) Call.RemoteCallData)
getVoiceChatData clientId session model =
    SeqDict.foldl
        (\otherSessionId connections dict ->
            case SeqDict.get otherSessionId model.sessions of
                Just otherSession ->
                    NonemptyDict.foldl
                        (\otherClientId data dict2 ->
                            case ( data.call, otherClientId == clientId ) of
                                ( ConnectedToCall roomId, False ) ->
                                    getVoiceChatDataHelper roomId session otherSession otherClientId data.remoteCallData dict2

                                _ ->
                                    dict2
                        )
                        dict
                        connections

                Nothing ->
                    dict
        )
        SeqDict.empty
        model.connections


discordGuildToFrontendForUser :
    Maybe ( Discord.Id Discord.ChannelId, ThreadRoute )
    -> Discord.Id Discord.GuildId
    -> DiscordBackendGuild
    -> SeqDict (Discord.Id Discord.UserId) DiscordFrontendCurrentUser
    -> Maybe DiscordFrontendGuild
discordGuildToFrontendForUser requestMessagesFor guildId guild linkedDiscordUsers =
    if LocalState.canViewDiscordGuild linkedDiscordUsers guild.membersAndOwner then
        discordGuildToFrontend requestMessagesFor linkedDiscordUsers guildId guild |> Just

    else
        Nothing


discordGuildToFrontend :
    Maybe ( Discord.Id Discord.ChannelId, ThreadRoute )
    -> SeqDict (Discord.Id Discord.UserId) a
    -> Discord.Id Discord.GuildId
    -> DiscordBackendGuild
    -> DiscordFrontendGuild
discordGuildToFrontend requestMessagesFor linkedDiscordUsers guildId guild =
    let
        channels : SeqDict (Discord.Id Discord.ChannelId) LocalState.DiscordFrontendChannel
        channels =
            SeqDict.filterMap
                (\channelId channel ->
                    LocalState.discordChannelToFrontend
                        guildId
                        guild
                        linkedDiscordUsers
                        (case requestMessagesFor of
                            Just ( channelIdB, threadRoute ) ->
                                if channelId == channelIdB then
                                    Just threadRoute

                                else
                                    Nothing

                            _ ->
                                Nothing
                        )
                        channel
                )
                guild.channels
    in
    { name = guild.name
    , icon = guild.icon
    , channels = channels
    , categories = LocalState.discordCategoriesInUse channels guild.categories
    , membersAndOwner = guild.membersAndOwner
    , stickers = guild.stickers
    , customEmojis = guild.customEmojis
    , roles = guild.roles
    , lastTypedAt = SeqDict.filter (\_ typing -> SeqDict.member typing.channelId channels) guild.lastTypedAt
    }


discordDmChannelToFrontend :
    Bool
    -> DiscordDmChannel
    -> SeqDict (Discord.Id Discord.UserId) DiscordFrontendCurrentUser
    -> Maybe DiscordFrontendDmChannel
discordDmChannelToFrontend preloadMessages dmChannel linkedDiscordUsers =
    if List.any (\( linkedId, _ ) -> NonemptyDict.member linkedId dmChannel.members) (SeqDict.toList linkedDiscordUsers) then
        { messages = DmChannel.toDiscordFrontendHelper preloadMessages { messages = dmChannel.messages, threads = SeqDict.empty }
        , visibleMessages = VisibleMessages.init preloadMessages (DiscordMessageArray.length dmChannel.messages)
        , lastTypedAt = dmChannel.lastTypedAt
        , members = dmChannel.members
        , dateDividerDrawings = dmChannel.dateDividerDrawings
        }
            |> Just

    else
        Nothing


getLinkedDiscordUsersAndOtherUsers : Id UserId -> UserSession.Viewing -> BackendModel -> LinkedAndOtherDiscordUsers
getLinkedDiscordUsersAndOtherUsers userId currentlyViewing model =
    let
        linkedUsers : SeqDict (Discord.Id Discord.UserId) DiscordFrontendCurrentUser
        linkedUsers =
            SeqDict.foldl
                (\discordUserId userData linkedDiscordUsers2 ->
                    case userData of
                        FullData data ->
                            if data.linkedTo == userId then
                                SeqDict.insert
                                    discordUserId
                                    (User.discordFullDataUserToFrontendCurrentUser model.users False data data.isLoadingData)
                                    linkedDiscordUsers2

                            else
                                linkedDiscordUsers2

                        BasicData _ ->
                            linkedDiscordUsers2

                        NeedsAuthAgain data ->
                            if data.linkedTo == userId then
                                SeqDict.insert
                                    discordUserId
                                    (User.discordFullDataUserToFrontendCurrentUser model.users True data DiscordUserLoadedSuccessfully)
                                    linkedDiscordUsers2

                            else
                                linkedDiscordUsers2
                )
                SeqDict.empty
                model.discordUsers

        linkedUserIds =
            SeqDict.keys linkedUsers

        isDmMember : DiscordDmChannel -> Bool
        isDmMember dmChannel =
            List.any (\linkedUserId -> NonemptyDict.member linkedUserId dmChannel.members) linkedUserIds

        isGuildMember : DiscordBackendGuild -> Bool
        isGuildMember guild =
            List.any
                (\linkedUserId ->
                    case MembersAndOwner.isMember linkedUserId guild.membersAndOwner of
                        IsNotMember ->
                            False

                        IsMember ->
                            True

                        IsOwner ->
                            True
                )
                linkedUserIds

        visibleDmUsers : SeqDict (Discord.Id Discord.UserId) DiscordFrontendUser
        visibleDmUsers =
            SeqDict.foldl
                (\_ dmChannel dict ->
                    if isDmMember dmChannel then
                        NonemptyDict.foldl
                            (\memberId _ dict2 ->
                                case SeqDict.get memberId model.discordUsers of
                                    Just discordUser ->
                                        SeqDict.insert
                                            memberId
                                            (User.discordUserDataToFrontendUser model.users discordUser)
                                            dict2

                                    Nothing ->
                                        dict2
                            )
                            dict
                            dmChannel.members

                    else
                        dict
                )
                SeqDict.empty
                model.discordDmChannels

        getDiscordGuild guildId =
            case SeqDict.get guildId model.discordGuilds of
                Just guild ->
                    if isGuildMember guild then
                        List.foldl
                            (\memberId dict2 ->
                                case SeqDict.get memberId model.discordUsers of
                                    Just discordUser ->
                                        SeqDict.insert
                                            memberId
                                            (User.discordUserDataToFrontendUser model.users discordUser)
                                            dict2

                                    Nothing ->
                                        dict2
                            )
                            visibleDmUsers
                            (MembersAndOwner.membersAndOwner guild.membersAndOwner)

                    else
                        visibleDmUsers

                Nothing ->
                    visibleDmUsers
    in
    LinkedAndOtherDiscordUsers.init
        (case currentlyViewing of
            UserSession.Viewing_Dm _ ->
                visibleDmUsers

            UserSession.Viewing_Channel _ ->
                visibleDmUsers

            UserSession.Viewing_DmThread _ ->
                visibleDmUsers

            UserSession.Viewing_ChannelThread _ ->
                visibleDmUsers

            UserSession.Viewing_DiscordChannel data ->
                getDiscordGuild data.id.guildId

            UserSession.Viewing_DiscordChannelThread data ->
                getDiscordGuild data.id.guildId

            UserSession.Viewing_DiscordDm _ ->
                visibleDmUsers

            UserSession.Viewing_SlackChannel _ ->
                visibleDmUsers

            UserSession.Viewing_SlackDm _ ->
                visibleDmUsers

            UserSession.Viewing_SlackChannelThread _ ->
                visibleDmUsers

            UserSession.Viewing_SlackDmThread _ ->
                visibleDmUsers

            UserSession.Viewing_None ->
                visibleDmUsers

            UserSession.Viewing_Overview ->
                -- The Discord users the overview needs are sent along with the overview
                -- itself (see `unreadOverviewData`), since which guilds they come from
                -- depends on which channels have unread messages.
                visibleDmUsers
        )
        linkedUsers


{-| Relinking a Slack user that's already linked doesn't add to the count, so it's always allowed.
-}
slackLinkLimitReached : Slack.Id Slack.UserId -> BackendModel -> Bool
slackLinkLimitReached slackUserId model =
    case model.slackLinkLimit of
        Just limit ->
            case SeqDict.get slackUserId model.slackUsers of
                Just (SlackFullData _) ->
                    False

                Just (SlackBasicData _) ->
                    linkedSlackUserCount model >= limit

                Nothing ->
                    linkedSlackUserCount model >= limit

        Nothing ->
            False


linkedSlackUserCount : BackendModel -> Int
linkedSlackUserCount model =
    SeqDict.foldl
        (\_ slackUser count ->
            case slackUser of
                SlackFullData _ ->
                    count + 1

                SlackBasicData _ ->
                    count
        )
        0
        model.slackUsers


{-| Relinking a Discord user that's already linked (for example one that needs to be authenticated again) doesn't add to the count, so it's always allowed.
-}
discordLinkLimitReached : Discord.Id Discord.UserId -> BackendModel -> Bool
discordLinkLimitReached discordUserId model =
    case model.discordLinkLimit of
        Just limit ->
            case SeqDict.get discordUserId model.discordUsers of
                Just (FullData _) ->
                    False

                Just (NeedsAuthAgain _) ->
                    False

                _ ->
                    SeqDict.foldl
                        (\_ discordUser count ->
                            case discordUser of
                                FullData _ ->
                                    count + 1

                                NeedsAuthAgain _ ->
                                    count + 1

                                BasicData _ ->
                                    count
                        )
                        0
                        model.discordUsers
                        >= limit

        Nothing ->
            False


adminData : BackendModel -> Id PageId -> InitAdminData
adminData model lastLogPageViewed =
    { emailNotificationsEnabled = model.emailNotificationsEnabled
    , signupsEnabled = model.signupsEnabled
    , discordLinkingEnabled = model.discordLinkingEnabled
    , discordLinkLimit = model.discordLinkLimit
    , slackLinkingEnabled = model.slackLinkingEnabled
    , slackLinkLimit = model.slackLinkLimit
    , twoFactorAuthentication = SeqDict.map (\_ a -> a.finishedAt) model.twoFactorAuthentication
    , privateVapidKey = model.privateVapidKey
    , openRouterKey = model.openRouterKey
    , notifyAdminsToken = model.notifyAdminsToken
    , notifyAdminsBotUserId = model.notifyAdminsBotUserId
    , postmarkApiKey = model.postmarkApiKey
    , loadingDiscordChannels =
        SeqDict.map
            (\_ channel ->
                LocalState.loadingDiscordChannelMap LocalState.discordChannelReloadAttachmentCount channel
            )
            model.loadingDiscordChannels
    , logs = Pagination.init lastLogPageViewed model.logs
    , connections =
        List.map
            (\( sessionId, clients ) ->
                ( case SeqDict.get sessionId model.sessions of
                    Just session ->
                        session.sessionIdHash

                    Nothing ->
                        SessionIdHash.fromString "Session not found"
                , clients
                )
            )
            (SeqDict.toList model.connections)
    , filesCount = SeqDict.size model.files
    , vulnerabilityChecks =
        case
            Bytes.Encode.sequence [ Bytes.Encode.unsignedInt8 255, Lamdera.Wire3.encodeFloat64 (0 / 0) ]
                |> Bytes.Encode.encode
                |> Bytes.Decode.decode Lamdera.Wire3.decodeInt
        of
            Just int ->
                "decodeInt not patched! " ++ String.fromInt int

            Nothing ->
                case
                    Bytes.Encode.sequence [ Bytes.Encode.unsignedInt8 255, Lamdera.Wire3.encodeFloat64 (1 / 0) ]
                        |> Bytes.Encode.encode
                        |> Bytes.Decode.decode Lamdera.Wire3.decodeInt
                of
                    Just int ->
                        "decodeInt not patched! " ++ String.fromInt int

                    Nothing ->
                        case
                            Bytes.Encode.sequence [ Bytes.Encode.unsignedInt8 255, Lamdera.Wire3.encodeFloat64 (-1 / 0) ]
                                |> Bytes.Encode.encode
                                |> Bytes.Decode.decode Lamdera.Wire3.decodeInt
                        of
                            Just int ->
                                "decodeInt not patched! " ++ String.fromInt int

                            Nothing ->
                                ""
    , checkToFrontendValidation = TypeThatIsAlwaysInvalid
    , serverSecretRegeneratedAt = model.serverSecretRegeneratedAt
    , lastBackup = Maybe.map .backup model.lastBackup
    , wordSpellingGameEnglish = wordListStatus model.wordSpellingGameEnglish
    , wordSpellingGameSwedish = wordListStatus model.wordSpellingGameSwedish
    , seqDictWorks = SeqDict.empty |> SeqDict.insert "698" 1 |> SeqDict.insert "237607" 2 |> SeqDict.insert "698" 3 |> SeqDict.toList
    }


wordListStatus : WordList -> LocalState.WordSpellingGameStatus
wordListStatus wordList =
    case wordList of
        WordList_NotLoaded ->
            LocalState.WordSpellingGameStatus_NotLoaded

        WordList_Loading ->
            LocalState.WordSpellingGameStatus_Loading

        WordList_Error error ->
            LocalState.WordSpellingGameStatus_Error error

        WordList_Loaded _ ->
            LocalState.WordSpellingGameStatus_Loaded


{-| The parts of the admin page that aren't sent when it loads. Each is built when the admin
opens a section that shows it, so the size of what the backend has stored doesn't decide how
long the admin page takes to open.
-}
adminGuilds : BackendModel -> SeqDict (Id GuildId) LocalState.AdminData_Guild
adminGuilds model =
    SeqDict.map
        (\_ guild ->
            { name = guild.name
            , channels =
                SeqDict.map
                    (\_ channel ->
                        { name = channel.name
                        , messageCount = IdArray.length channel.messages
                        }
                    )
                    guild.channels
            , memberCount = SeqDict.size (MembersAndOwner.members guild.membersAndOwner)
            , owner = MembersAndOwner.owner guild.membersAndOwner
            }
        )
        model.guilds


adminDeletedGuilds : BackendModel -> SeqDict (Id GuildId) LocalState.AdminData_DeletedGuild
adminDeletedGuilds model =
    SeqDict.map
        (\_ deletedGuild ->
            { name = deletedGuild.guild.name
            , owner = MembersAndOwner.owner deletedGuild.guild.membersAndOwner
            , memberCount = SeqDict.size (MembersAndOwner.members deletedGuild.guild.membersAndOwner)
            , deletedAt = deletedGuild.deletedAt
            }
        )
        model.deletedGuilds


adminDmChannels : BackendModel -> SeqDict DmChannelId LocalState.AdminData_DmChannel
adminDmChannels model =
    SeqDict.map
        (\_ channel ->
            { messageCount = IdArray.length channel.messages
            , threadCount = SeqDict.size channel.threads
            }
        )
        model.dmChannels


adminDiscordGuilds : BackendModel -> SeqDict (Discord.Id Discord.GuildId) LocalState.AdminData_DiscordGuild
adminDiscordGuilds model =
    SeqDict.map
        (\_ guild ->
            { name = guild.name
            , channels =
                SeqDict.map
                    (\_ channel ->
                        { name = channel.name
                        , messageCount = DiscordMessageArray.length channel.messages
                        , threadCount = SeqDict.size channel.threads
                        , threadMessageCount =
                            SeqDict.foldl (\_ thread total -> total + DiscordMessageArray.length thread.messages) 0 channel.threads
                        , firstMessage = DiscordMessageArray.get (Id.fromInt 0) channel.messages
                        , permissionOverwrites = channel.permissionOverwrites
                        }
                    )
                    guild.channels
            , membersAndOwner = guild.membersAndOwner
            , roles = guild.roles
            }
        )
        model.discordGuilds


adminSlackDmChannels : BackendModel -> SeqDict (Slack.Id Slack.DmChannelId) LocalState.AdminData_SlackDmChannel
adminSlackDmChannels model =
    SeqDict.map
        (\_ dmChannel ->
            { teamId = dmChannel.teamId
            , members =
                List.map
                    (\slackUserId ->
                        { id = slackUserId
                        , name =
                            case SeqDict.get slackUserId model.slackUsers of
                                Just (SlackFullData linkedUser) ->
                                    linkedUser.user.name

                                Just (SlackBasicData { user }) ->
                                    user.name

                                Nothing ->
                                    Slack.idToString slackUserId
                        }
                    )
                    (NonemptySet.toList dmChannel.members)
            , messageCount = IdArray.length dmChannel.messages
            , firstMessage = IdArray.get (Id.fromInt 0) dmChannel.messages
            }
        )
        model.slackDmChannels


adminSlackWorkspaces : BackendModel -> SeqDict (Slack.Id Slack.TeamId) LocalState.AdminData_SlackWorkspace
adminSlackWorkspaces model =
    SeqDict.map
        (\teamId workspace ->
            { name = workspace.name
            , domain = workspace.domain
            , channels =
                SeqDict.map
                    (\_ channel ->
                        { name = channel.name
                        , isPrivate = channel.isPrivate
                        , linkedMembers = channel.linkedMembers
                        , messageCount = IdArray.length channel.messages
                        , firstMessage = IdArray.get (Id.fromInt 0) channel.messages
                        }
                    )
                    workspace.channels
            , linkedUsers =
                SeqDict.filterMap
                    (\_ slackUser ->
                        case slackUser of
                            SlackFullData linkedUser ->
                                if linkedUser.user.teamId == teamId then
                                    Just { name = linkedUser.user.name, linkedTo = linkedUser.linkedTo }

                                else
                                    Nothing

                            SlackBasicData _ ->
                                Nothing
                    )
                    model.slackUsers
            , userCount =
                SeqDict.foldl
                    (\_ slackUser count ->
                        case slackUser of
                            SlackFullData linkedUser ->
                                if linkedUser.user.teamId == teamId then
                                    count + 1

                                else
                                    count

                            SlackBasicData { user } ->
                                if user.teamId == teamId then
                                    count + 1

                                else
                                    count
                    )
                    0
                    model.slackUsers
            }
        )
        model.slackWorkspaces


adminDiscordDmChannels :
    BackendModel
    -> SeqDict (Discord.Id Discord.PrivateChannelId) LocalState.AdminData_DiscordDmChannel
adminDiscordDmChannels model =
    SeqDict.map
        (\_ channel ->
            { members = channel.members
            , messageCount = DiscordMessageArray.length channel.messages
            , firstMessage = DiscordMessageArray.get (Id.fromInt 0) channel.messages
            }
        )
        model.discordDmChannels


adminDiscordUsers : BackendModel -> SeqDict (Discord.Id Discord.UserId) DiscordUserData_ForAdmin
adminDiscordUsers model =
    SeqDict.map
        (\_ discordUser ->
            case discordUser of
                FullData data ->
                    FullData_ForAdmin
                        { user = data.user
                        , linkedTo = data.linkedTo
                        , icon = data.icon
                        , linkedAt = data.linkedAt
                        , isLoadingData = data.isLoadingData
                        , gateway =
                            { websocketIsOpen = Maybe.Extra.isJust data.connection.websocketHandle
                            , failedReconnectAttempts = data.connection.reconnect.failedAttempts
                            }
                        }

                BasicData data ->
                    BasicData_ForAdmin data

                NeedsAuthAgain data ->
                    NeedsAuthAgain_ForAdmin data
        )
        model.discordUsers


adminSessions : BackendModel -> SeqDict SessionIdHash UserSession
adminSessions model =
    SeqDict.values model.sessions
        |> List.map (\session -> ( session.sessionIdHash, session ))
        |> SeqDict.fromList


sendGuildMessage :
    BackendModel
    -> Time.Posix
    -> Time.Zone
    -> ClientId
    -> ChangeId
    -> Viewing_ChannelId
    -> ThreadRouteWithRepliedTo
    -> NonemptyString
    -> SeqDict (Id FileId) Attachment
    -> List EmojiOrCustomEmoji
    -> UserSession
    -> BackendUser
    -> BackendGuild
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
sendGuildMessage model time timezone clientId changeId id threadRouteWithMaybeReplyTo text attachedFiles emojis session user guild =
    case ( SeqDict.get id.channelId guild.channels, RateLimit.checkAndUpdateRateLimit time session.userId model.sendMessageRateLimits ) of
        ( Just channel, Ok sendMessageRateLimits ) ->
            let
                guildMembers : SeqDict (Id UserId) BackendUser
                guildMembers =
                    List.foldl
                        (\memberId dict ->
                            case NonemptyDict.get memberId model.users of
                                Just member ->
                                    SeqDict.insert memberId member dict

                                Nothing ->
                                    dict
                        )
                        SeqDict.empty
                        (MembersAndOwner.membersAndOwner guild.membersAndOwner)

                richText : Nonempty (RichText (Id UserId) (Id ChannelId))
                richText =
                    RichText.fromNonemptyString timezone guildMembers (LocalState.guildChannelNames timezone guildMembers guild.channels) text

                threadRouteNoReply : ThreadRoute
                threadRouteNoReply =
                    case threadRouteWithMaybeReplyTo of
                        ViewThreadWithRepliedTo threadId _ ->
                            ViewThread threadId

                        NoThreadWithRepliedTo _ ->
                            NoThread

                ( ( usersMentioned, ( sessions, notificationCmds ), channel2 ), embedCmds, stickers ) =
                    case threadRouteWithMaybeReplyTo of
                        ViewThreadWithRepliedTo threadId maybeReplyTo ->
                            let
                                ( message2, cmds, stickers2 ) =
                                    Message.userTextMessageBackend
                                        model.serverSecret
                                        time
                                        session.userId
                                        richText
                                        (Message.maybeToReply maybeReplyTo)
                                        attachedFiles
                                        model.stickers

                                ( messageId, channel3 ) =
                                    LocalState.createThreadMessageBackend threadId (UserTextMessage message2) channel

                                usersMentioned2 : SeqSet (Id UserId)
                                usersMentioned2 =
                                    LocalState.usersMentionedOrRepliedToBackend
                                        (Message.toThreadRouteWithMaybeMessage threadRouteWithMaybeReplyTo)
                                        richText
                                        (MembersAndOwner.membersAndOwner guild.membersAndOwner)
                                        channel3

                                messageNotification =
                                    Broadcast.messageNotification
                                        usersMentioned2
                                        time
                                        session.userId
                                        id
                                        threadRouteNoReply
                                        message2
                                        (MembersAndOwner.membersAndOwner guild.membersAndOwner)
                                        model
                            in
                            ( ( usersMentioned2, messageNotification, channel3 )
                            , Command.map
                                identity
                                (GotGuildMessageEmbed id.guildId id.channelId (ViewThreadWithMessage threadId messageId))
                                cmds
                            , stickers2
                            )

                        NoThreadWithRepliedTo repliedTo ->
                            let
                                ( message2, cmds, stickers2 ) =
                                    Message.userTextMessageBackend
                                        model.serverSecret
                                        time
                                        session.userId
                                        richText
                                        repliedTo
                                        attachedFiles
                                        model.stickers

                                ( messageId, channel3 ) =
                                    LocalState.createChannelMessageBackend (UserTextMessage message2) channel

                                usersMentioned2 : SeqSet (Id UserId)
                                usersMentioned2 =
                                    LocalState.usersMentionedOrRepliedToBackend
                                        (Message.toThreadRouteWithMaybeMessage threadRouteWithMaybeReplyTo)
                                        richText
                                        (MembersAndOwner.membersAndOwner guild.membersAndOwner)
                                        channel3

                                messageNotification =
                                    Broadcast.messageNotification
                                        usersMentioned2
                                        time
                                        session.userId
                                        id
                                        threadRouteNoReply
                                        message2
                                        (MembersAndOwner.membersAndOwner guild.membersAndOwner)
                                        model
                            in
                            ( ( usersMentioned2, messageNotification, channel3 )
                            , Command.map
                                identity
                                (GotGuildMessageEmbed id.guildId id.channelId (NoThreadWithMessage messageId))
                                cmds
                            , stickers2
                            )

                guildOrDmId : GuildOrDmId
                guildOrDmId =
                    GuildOrDmId_Guild id

                newMessage : ThreadRouteWithMessage
                newMessage =
                    case threadRouteWithMaybeReplyTo of
                        ViewThreadWithRepliedTo threadId _ ->
                            SeqDict.get threadId channel2.threads
                                |> Maybe.withDefault Thread.backendInit
                                |> DmChannel.latestThreadMessageId
                                |> ViewThreadWithMessage threadId

                        NoThreadWithRepliedTo _ ->
                            DmChannel.latestMessageId channel2 |> NoThreadWithMessage

                viewers : SeqSet (Id UserId)
                viewers =
                    Broadcast.usersViewing (GuildOrDmId guildOrDmId) threadRouteNoReply model

                users2 : NonemptyDict (Id UserId) BackendUser
                users2 =
                    SeqSet.foldl
                        (\userId2 users ->
                            NonemptyDict.updateIfExists
                                userId2
                                (LocalState.incrementLastViewedMessageBackend
                                    (GuildOrDmId guildOrDmId)
                                    newMessage
                                )
                                users
                        )
                        model.users
                        viewers
                        |> (\users ->
                                SeqSet.foldl
                                    (\userId2 users3 ->
                                        if SeqSet.member userId2 viewers then
                                            users3

                                        else
                                            NonemptyDict.updateIfExists
                                                userId2
                                                (User.addDirectMention id.guildId id.channelId threadRouteNoReply)
                                                users3
                                    )
                                    users
                                    usersMentioned
                           )
            in
            ( { model
                | guilds =
                    SeqDict.insert
                        id.guildId
                        (LocalState.memberPosted
                            session.userId
                            time
                            { guild | channels = SeqDict.insert id.channelId channel2 guild.channels }
                        )
                        model.guilds
                , users =
                    NonemptyDict.insert
                        session.userId
                        ((case threadRouteWithMaybeReplyTo of
                            ViewThreadWithRepliedTo threadMessageIndex _ ->
                                { user
                                    | lastViewedThreadMessage =
                                        SeqDict.insert
                                            ( GuildOrDmId guildOrDmId, threadMessageIndex )
                                            (SeqDict.get threadMessageIndex channel2.threads
                                                |> Maybe.withDefault Thread.backendInit
                                                |> DmChannel.latestThreadMessageId
                                            )
                                            user.lastViewedThreadMessage
                                }

                            NoThreadWithRepliedTo _ ->
                                { user
                                    | lastViewedMessage =
                                        SeqDict.insert
                                            (GuildOrDmId guildOrDmId)
                                            (DmChannel.latestMessageId channel2)
                                            user.lastViewedMessage
                                }
                         )
                            |> User.addRecentlyUsedEmojis emojis
                        )
                        users2
                , sendMessageRateLimits = sendMessageRateLimits
                , sessions = sessions
              }
            , Command.batch
                [ LocalChangeResponse
                    changeId
                    (Local_SendMessage time timezone guildOrDmId text threadRouteWithMaybeReplyTo attachedFiles emojis)
                    |> Lamdera.sendToFrontend clientId
                , Broadcast.toGuildExcludingOne
                    clientId
                    id.guildId
                    (Server_SendMessage
                        { senderId = session.userId
                        , sender = User.backendToFrontendForUser user
                        , sentAt = time
                        , guildOrDmId = guildOrDmId
                        , content = richText
                        , threadRoute = threadRouteWithMaybeReplyTo
                        , attachedFiles = attachedFiles
                        , stickers = stickers
                        , repliedToData =
                            Broadcast.repliedToData
                                (GuildOrFullDmId_Guild id.guildId id.channelId)
                                model.goMatchPublicIds
                                channel2
                                threadRouteWithMaybeReplyTo
                        }
                        |> ServerChange
                    )
                    model
                , Command.batch notificationCmds
                , embedCmds
                ]
            )

        _ ->
            ( model, invalidChangeResponse changeId clientId )


{-| The card a call or a game leaves behind in a conversation is read the moment it exists
for the person who started it, the same as a message they wrote themselves.
-}
ownMessageIsReadBackend :
    Id UserId
    -> AnyGuildOrDmId
    -> Id ChannelMessageId
    -> NonemptyDict (Id UserId) BackendUser
    -> NonemptyDict (Id UserId) BackendUser
ownMessageIsReadBackend userId guildOrDmId messageId users =
    NonemptyDict.updateIfExists
        userId
        (User.setLastViewedMessage guildOrDmId (NoThreadWithMessage messageId))
        users


{-| The person on the other end of a DM keeps up with a message that arrives while they are
looking at the conversation. They know the DM by who they are talking to, which is the
sender, so that is the id their last viewed message is stored under.
-}
readerIsViewingDm :
    Id UserId
    -> Id UserId
    -> ThreadRouteWithMessage
    -> BackendModel
    -> NonemptyDict (Id UserId) BackendUser
readerIsViewingDm readerId senderId threadRoute model =
    let
        guildOrDmId : AnyGuildOrDmId
        guildOrDmId =
            GuildOrDmId (GuildOrDmId_Dm { otherUserId = senderId })
    in
    if
        SeqSet.member
            readerId
            (Broadcast.usersViewing guildOrDmId (Id.threadRouteWithoutMessage threadRoute) model)
    then
        NonemptyDict.updateIfExists
            readerId
            (LocalState.incrementLastViewedMessageBackend guildOrDmId threadRoute)
            model.users

    else
        model.users


dmChannelsThatNeedEncrypting : UserSession -> SeqDict DmChannelId BackendDmChannel -> SeqDict Viewing_DmId ChannelDataToEncrypt
dmChannelsThatNeedEncrypting session dmChannels =
    SeqDict.foldl
        (\dmChannelId dmChannel dict ->
            case
                ( DmChannelId.otherUserId session.userId dmChannelId
                , dmChannel.e2ee
                )
            of
                ( Just otherUserId, DmChannel.E2eeEnabled _ ) ->
                    let
                        conversation : ChannelDataToEncrypt
                        conversation =
                            { channel = plainTextMessages dmChannel.messages
                            , threads =
                                SeqDict.foldl
                                    (\threadId thread threads ->
                                        let
                                            plainText : SeqDict (Id ThreadMessageId) (MessageContent (Id UserId) (Id ChannelId))
                                            plainText =
                                                plainTextMessages thread.messages
                                        in
                                        if SeqDict.isEmpty plainText then
                                            threads

                                        else
                                            SeqDict.insert threadId plainText threads
                                    )
                                    SeqDict.empty
                                    dmChannel.threads
                            }
                    in
                    if SeqDict.isEmpty conversation.channel && SeqDict.isEmpty conversation.threads then
                        dict

                    else
                        SeqDict.insert { otherUserId = otherUserId } conversation dict

                _ ->
                    dict
        )
        SeqDict.empty
        dmChannels


channelDataToDecrypt : BackendDmChannel -> ChannelDataToDecrypt
channelDataToDecrypt dmChannel =
    { channel = cipherTextMessages dmChannel.messages
    , threads =
        SeqDict.foldl
            (\threadId thread threads ->
                case NonemptyDict.fromSeqDict (cipherTextMessages thread.messages) of
                    Just nonempty ->
                        SeqDict.insert threadId nonempty threads

                    Nothing ->
                        threads
            )
            SeqDict.empty
            dmChannel.threads
    }


cipherTextMessages :
    IdArray messageId (Message messageId (Id UserId) (Id ChannelId))
    -> SeqDict (Id messageId) (EncryptedData (MessageContent (Id UserId) (Id ChannelId)))
cipherTextMessages messages =
    IdArray.foldlWithId
        (\messageId message dict ->
            case message of
                EncryptedUserTextMessage data ->
                    SeqDict.insert messageId data.content dict

                UserTextMessage _ ->
                    dict

                UserJoinedMessage _ _ _ _ ->
                    dict

                DeletedMessage _ ->
                    dict

                CallStarted _ ->
                    dict

                GameStarted _ ->
                    dict
        )
        SeqDict.empty
        messages


plainTextMessages :
    IdArray messageId (Message messageId (Id UserId) (Id ChannelId))
    -> SeqDict (Id messageId) (MessageContent (Id UserId) (Id ChannelId))
plainTextMessages messages =
    IdArray.foldlWithId
        (\messageId message dict ->
            case message of
                UserTextMessage data ->
                    SeqDict.insert messageId data.content dict

                EncryptedUserTextMessage _ ->
                    dict

                UserJoinedMessage _ _ _ _ ->
                    dict

                DeletedMessage _ ->
                    dict

                CallStarted _ ->
                    dict

                GameStarted _ ->
                    dict
        )
        SeqDict.empty
        messages


sendEncryptedDm :
    Time.Posix
    -> ClientId
    -> ChangeId
    -> Viewing_DmId
    -> SeqSet FileHash
    -> EncryptedData (MessageContent (Id UserId) (Id ChannelId))
    -> EncryptedData String
    -> ThreadRouteWithRepliedTo
    -> UserSession
    -> BackendUser
    -> DmChannelId
    -> BackendDmChannel
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
sendEncryptedDm time clientId changeId id fileHashes contentAndEmbeds notification threadRouteWithReplyTo session user dmChannelId dmChannel model =
    case RateLimit.checkAndUpdateRateLimit time session.userId model.sendMessageRateLimits of
        Ok sendMessageRateLimits ->
            let
                ( threadRouteWithMessage, dmChannel2 ) =
                    case threadRouteWithReplyTo of
                        ViewThreadWithRepliedTo threadId repliedTo ->
                            LocalState.createThreadMessageBackend
                                threadId
                                (Message.encryptedUserTextMessageFrontend time session.userId fileHashes contentAndEmbeds (Message.maybeToReply repliedTo))
                                { dmChannel | lastTypedAt = SeqDict.remove session.userId dmChannel.lastTypedAt }
                                |> Tuple.mapFirst (ViewThreadWithMessage threadId)

                        NoThreadWithRepliedTo repliedTo ->
                            LocalState.createChannelMessageBackend
                                (Message.encryptedUserTextMessageFrontend time session.userId fileHashes contentAndEmbeds repliedTo)
                                { dmChannel | lastTypedAt = SeqDict.remove session.userId dmChannel.lastTypedAt }
                                |> Tuple.mapFirst NoThreadWithMessage

                ( sessions, notificationCmd ) =
                    Broadcast.encryptedDmNotification time session.userId id notification model
            in
            ( { model
                | dmChannels = SeqDict.insert dmChannelId dmChannel2 model.dmChannels
                , users =
                    NonemptyDict.insert
                        session.userId
                        (User.setLastViewedMessage
                            (GuildOrDmId (GuildOrDmId_Dm id))
                            threadRouteWithMessage
                            user
                        )
                        (readerIsViewingDm id.otherUserId session.userId threadRouteWithMessage model)
                , sendMessageRateLimits = sendMessageRateLimits
                , sessions = sessions
              }
            , Command.batch
                [ Local_SendEncryptedMessage time id fileHashes contentAndEmbeds notification threadRouteWithReplyTo
                    |> LocalChangeResponse changeId
                    |> Lamdera.sendToFrontend clientId
                , Broadcast.toDmChannelExcludingOne
                    clientId
                    session.userId
                    id
                    (\id2 ->
                        Server_SendEncryptedMessage
                            { senderId = session.userId
                            , sender = User.backendToFrontendForUser user
                            , sentAt = time
                            , id = id2
                            , fileHashes = fileHashes
                            , content = contentAndEmbeds
                            , threadRoute = threadRouteWithReplyTo
                            , repliedToData =
                                Broadcast.repliedToData
                                    (GuildOrFullDmId_Dm dmChannelId)
                                    model.goMatchPublicIds
                                    dmChannel2
                                    threadRouteWithReplyTo
                            }
                    )
                    model
                , notificationCmd
                ]
            )

        Err () ->
            ( model, invalidChangeResponse changeId clientId )


sendDm :
    BackendModel
    -> Time.Posix
    -> Time.Zone
    -> ClientId
    -> ChangeId
    -> Id UserId
    -> ThreadRouteWithRepliedTo
    -> NonemptyString
    -> SeqDict (Id FileId) Attachment
    -> List EmojiOrCustomEmoji
    -> UserSession
    -> BackendUser
    -> BackendUser
    -> DmChannelId
    -> BackendDmChannel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
sendDm model time timezone clientId changeId otherUserId threadRouteWithReplyTo text attachedFiles emojis session user otherUser dmChannelId dmChannel =
    let
        richText : Nonempty (RichText (Id UserId) (Id ChannelId))
        richText =
            RichText.fromNonemptyString
                timezone
                (SeqDict.fromList [ ( session.userId, user ), ( otherUserId, otherUser ) ])
                SeqDict.empty
                text
    in
    case ( threadRouteWithReplyTo, RateLimit.checkAndUpdateRateLimit time session.userId model.sendMessageRateLimits ) of
        ( ViewThreadWithRepliedTo threadId repliedTo, Ok sendMessageRateLimits ) ->
            let
                ( message, embedCmds, stickers ) =
                    Message.userTextMessageBackend
                        model.serverSecret
                        time
                        session.userId
                        richText
                        (Message.maybeToReply repliedTo)
                        attachedFiles
                        model.stickers

                ( messageId, dmChannel2 ) =
                    LocalState.createThreadMessageBackend threadId (UserTextMessage message) { dmChannel | lastTypedAt = SeqDict.remove session.userId dmChannel.lastTypedAt }

                ( sessions, notificationCmds ) =
                    Broadcast.broadcastDm
                        changeId
                        time
                        timezone
                        clientId
                        session.userId
                        (User.backendToFrontendForUser user)
                        otherUserId
                        text
                        message
                        threadRouteWithReplyTo
                        attachedFiles
                        emojis
                        stickers
                        model
            in
            ( { model
                | dmChannels = SeqDict.insert dmChannelId dmChannel2 model.dmChannels
                , users =
                    NonemptyDict.insert
                        session.userId
                        ({ user
                            | lastViewedThreadMessage =
                                SeqDict.insert
                                    ( GuildOrDmId (GuildOrDmId_Dm { otherUserId = otherUserId }), threadId )
                                    messageId
                                    user.lastViewedThreadMessage
                         }
                            |> User.addRecentlyUsedEmojis emojis
                        )
                        (readerIsViewingDm otherUserId session.userId (ViewThreadWithMessage threadId messageId) model)
                , sendMessageRateLimits = sendMessageRateLimits
                , sessions = sessions
              }
            , Command.batch
                [ notificationCmds
                , Command.map identity (GotDmMessageEmbed dmChannelId (ViewThreadWithMessage threadId messageId)) embedCmds
                ]
            )

        ( NoThreadWithRepliedTo repliedTo, Ok sendMessageRateLimits ) ->
            let
                ( message, embedCmds, stickers ) =
                    Message.userTextMessageBackend
                        model.serverSecret
                        time
                        session.userId
                        richText
                        repliedTo
                        attachedFiles
                        model.stickers

                ( messageId, dmChannel2 ) =
                    LocalState.createChannelMessageBackend (Message.UserTextMessage message) { dmChannel | lastTypedAt = SeqDict.remove session.userId dmChannel.lastTypedAt }

                ( sessions, notificationCmds ) =
                    Broadcast.broadcastDm
                        changeId
                        time
                        timezone
                        clientId
                        session.userId
                        (User.backendToFrontendForUser user)
                        otherUserId
                        text
                        message
                        threadRouteWithReplyTo
                        attachedFiles
                        emojis
                        stickers
                        model
            in
            ( { model
                | dmChannels = SeqDict.insert dmChannelId dmChannel2 model.dmChannels
                , users =
                    NonemptyDict.insert
                        session.userId
                        ({ user
                            | lastViewedMessage =
                                SeqDict.insert (GuildOrDmId (GuildOrDmId_Dm { otherUserId = otherUserId })) messageId user.lastViewedMessage
                         }
                            |> User.addRecentlyUsedEmojis emojis
                        )
                        (readerIsViewingDm otherUserId session.userId (NoThreadWithMessage messageId) model)
                , sendMessageRateLimits = sendMessageRateLimits
                , sessions = sessions
              }
            , Command.batch
                [ notificationCmds
                , Command.map identity (GotDmMessageEmbed dmChannelId (NoThreadWithMessage messageId)) embedCmds
                ]
            )

        _ ->
            ( model, invalidChangeResponse changeId clientId )


{-| DMs every admin from `botUserId`, for things like a Claude thread that is waiting on an answer.
-}
notifyAdmins : Time.Posix -> Id UserId -> NonemptyString -> BackendModel -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
notifyAdmins time botUserId text model =
    case RateLimit.checkAndUpdateRateLimit time botUserId model.sendMessageRateLimits of
        Ok sendMessageRateLimits ->
            List.foldl
                (\( adminId, admin ) ( model2, cmds ) ->
                    if admin.isAdmin && adminId /= botUserId then
                        let
                            ( model3, cmd ) =
                                sendBackendDm time botUserId adminId text model2
                        in
                        ( model3, cmd :: cmds )

                    else
                        ( model2, cmds )
                )
                ( { model | sendMessageRateLimits = sendMessageRateLimits }, [] )
                (NonemptyDict.toList model.users)
                |> Tuple.mapSecond Command.batch

        Err () ->
            ( model, Command.none )


sendBackendDm : Time.Posix -> Id UserId -> Id UserId -> NonemptyString -> BackendModel -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
sendBackendDm time senderId otherUserId text model =
    case ( NonemptyDict.get senderId model.users, NonemptyDict.get otherUserId model.users ) of
        ( Just sender, Just otherUser ) ->
            let
                dmChannelId : DmChannelId
                dmChannelId =
                    DmChannelId.fromUserIds senderId otherUserId

                dmChannel : BackendDmChannel
                dmChannel =
                    case SeqDict.get dmChannelId model.dmChannels of
                        Just dmChannel2 ->
                            dmChannel2

                        Nothing ->
                            DmChannel.backendInit

                richText : Nonempty (RichText (Id UserId) (Id ChannelId))
                richText =
                    RichText.fromNonemptyString
                        Time.utc
                        (SeqDict.fromList [ ( senderId, sender ), ( otherUserId, otherUser ) ])
                        SeqDict.empty
                        text

                ( message, embedCmds, stickers ) =
                    Message.userTextMessageBackend
                        model.serverSecret
                        time
                        senderId
                        richText
                        Message.NoReply
                        SeqDict.empty
                        model.stickers

                ( messageId, dmChannel3 ) =
                    LocalState.createChannelMessageBackend (Message.UserTextMessage message) dmChannel

                ( sessions, notificationCmds ) =
                    Broadcast.backendSentDm time senderId sender otherUserId text message stickers model
            in
            ( { model
                | dmChannels = SeqDict.insert dmChannelId dmChannel3 model.dmChannels
                , users =
                    NonemptyDict.insert
                        senderId
                        { sender
                            | lastViewedMessage =
                                SeqDict.insert (GuildOrDmId (GuildOrDmId_Dm { otherUserId = otherUserId })) messageId sender.lastViewedMessage
                        }
                        (readerIsViewingDm otherUserId senderId (NoThreadWithMessage messageId) model)
                , sessions = sessions
              }
            , Command.batch
                [ notificationCmds
                , Command.map identity (GotDmMessageEmbed dmChannelId (NoThreadWithMessage messageId)) embedCmds
                ]
            )

        _ ->
            ( model, Command.none )


handleDrawingChange :
    SessionId
    -> ClientId
    -> ChangeId
    -> AnyGuildOrDmId
    -> Drawing.AnchorType
    -> Drawing.LocalChange
    -> BackendModel
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
handleDrawingChange sessionId clientId changeId guildOrDmId anchor change model =
    let
        localMsg : LocalChange
        localMsg =
            Local_Drawing guildOrDmId anchor change
    in
    case guildOrDmId of
        GuildOrDmId (GuildOrDmId_Guild { guildId, channelId }) ->
            asGuildMember
                model
                sessionId
                guildId
                (\{ userId } _ guild ->
                    case SeqDict.get channelId guild.channels of
                        Just channel ->
                            ( { model
                                | guilds =
                                    SeqDict.insert
                                        guildId
                                        { guild
                                            | channels =
                                                SeqDict.insert
                                                    channelId
                                                    (case anchor of
                                                        Drawing.MessageAnchor threadRoute anchor2 ->
                                                            LocalState.drawingHandleChangeHelperBackend
                                                                userId
                                                                change
                                                                threadRoute
                                                                anchor2
                                                                channel

                                                        Drawing.DateDividerAnchor threadRoute date ->
                                                            LocalState.drawingHandleDateDivider
                                                                threadRoute
                                                                date
                                                                userId
                                                                change
                                                                channel
                                                    )
                                                    guild.channels
                                        }
                                        model.guilds
                              }
                            , Command.batch
                                [ LocalChangeResponse changeId localMsg
                                    |> Lamdera.sendToFrontend clientId
                                , Broadcast.toGuildExcludingOne
                                    clientId
                                    guildId
                                    (Server_Drawing userId guildOrDmId anchor change |> ServerChange)
                                    model
                                ]
                            )

                        Nothing ->
                            ( model, invalidChangeResponse changeId clientId )
                )

        GuildOrDmId (GuildOrDmId_Dm { otherUserId }) ->
            asDmUser
                model
                sessionId
                { otherUserId = otherUserId }
                (\session _ _ dmChannelId dmChannel ->
                    ( { model
                        | dmChannels =
                            SeqDict.insert dmChannelId
                                (case anchor of
                                    Drawing.MessageAnchor threadRoute anchor2 ->
                                        LocalState.drawingHandleChangeHelperBackend
                                            session.userId
                                            change
                                            threadRoute
                                            anchor2
                                            dmChannel

                                    Drawing.DateDividerAnchor threadRoute date ->
                                        LocalState.drawingHandleDateDivider
                                            threadRoute
                                            date
                                            session.userId
                                            change
                                            dmChannel
                                )
                                model.dmChannels
                      }
                    , Command.batch
                        [ LocalChangeResponse changeId localMsg
                            |> Lamdera.sendToFrontend clientId
                        , Broadcast.toDmChannelExcludingOne
                            clientId
                            session.userId
                            { otherUserId = otherUserId }
                            (\otherUserId2 ->
                                Server_Drawing session.userId (GuildOrDmId (GuildOrDmId_Dm otherUserId2)) anchor change
                            )
                            model
                        ]
                    )
                )

        DiscordGuildOrDmId (DiscordGuildOrDmId_Guild { currentUserId, guildId, channelId }) ->
            asDiscordGuildChannelMember
                model
                sessionId
                { guildId = guildId, channelId = channelId, currentUserId = currentUserId }
                (\session _ _ guild channel ->
                    ( { model
                        | discordGuilds =
                            SeqDict.insert
                                guildId
                                { guild
                                    | channels =
                                        SeqDict.insert
                                            channelId
                                            (case anchor of
                                                Drawing.MessageAnchor threadRoute anchor2 ->
                                                    LocalState.discordDrawingHandleChangeHelperBackend
                                                        currentUserId
                                                        change
                                                        threadRoute
                                                        anchor2
                                                        channel

                                                Drawing.DateDividerAnchor threadRoute date ->
                                                    LocalState.drawingHandleDateDivider
                                                        threadRoute
                                                        date
                                                        currentUserId
                                                        change
                                                        channel
                                            )
                                            guild.channels
                                }
                                model.discordGuilds
                      }
                    , Command.batch
                        [ LocalChangeResponse changeId localMsg
                            |> Lamdera.sendToFrontend clientId
                        , Broadcast.toDiscordGuildChannelExcludingOne
                            clientId
                            guildId
                            channelId
                            (Server_Drawing session.userId guildOrDmId anchor change |> ServerChange)
                            model
                        ]
                    )
                )

        DiscordGuildOrDmId (DiscordGuildOrDmId_Dm data) ->
            asDiscordDmUser
                model
                sessionId
                data
                (\session _ _ dmChannel ->
                    ( { model
                        | discordDmChannels =
                            SeqDict.insert
                                data.channelId
                                (case anchor of
                                    Drawing.MessageAnchor (NoThreadWithMessage messageId) anchor2 ->
                                        LocalState.discordDrawingHandleChangeNoThreadBackend
                                            data.currentUserId
                                            anchor2
                                            change
                                            messageId
                                            dmChannel

                                    Drawing.DateDividerAnchor NoThread date ->
                                        { dmChannel
                                            | dateDividerDrawings =
                                                SeqDictHelper.updateOrInsert
                                                    date
                                                    (\maybe ->
                                                        Maybe.withDefault Drawing.emptyDrawing maybe
                                                            |> Drawing.handleLocalChange data.currentUserId change
                                                    )
                                                    dmChannel.dateDividerDrawings
                                        }

                                    _ ->
                                        dmChannel
                                )
                                model.discordDmChannels
                      }
                    , Command.batch
                        [ LocalChangeResponse changeId localMsg
                            |> Lamdera.sendToFrontend clientId
                        , Broadcast.toDiscordDmChannelExcludingOne
                            clientId
                            data.channelId
                            (Server_Drawing session.userId guildOrDmId anchor change |> ServerChange)
                            model
                        ]
                    )
                )

        SlackGuildOrDmId _ ->
            ( model, invalidChangeResponse changeId clientId )


{-| The admin page groups BackendMsg updates by their variant name, so each message is
boiled down to the variant it was built with before it's stored.
-}
backendMsgLog : BackendMsg -> BackendMsgLog
backendMsgLog msg =
    case msg of
        SentLoginEmail _ _ _ ->
            BackendMsgLog_SentLoginEmail

        UserConnected _ _ ->
            BackendMsgLog_UserConnected

        UserDisconnected _ _ ->
            BackendMsgLog_UserDisconnected

        UserDisconnectedWithTime _ _ _ ->
            BackendMsgLog_UserDisconnectedWithTime

        RecordingRequestTick _ ->
            BackendMsgLog_RecordingRequestTick

        BackendGotTime _ _ _ _ ->
            BackendMsgLog_BackendGotTime

        SentLogErrorEmail _ _ _ ->
            BackendMsgLog_SentLogErrorEmail

        SentNotificationEmail _ _ _ ->
            BackendMsgLog_SentNotificationEmail

        DiscordUserWebsocketMsg _ _ ->
            BackendMsgLog_DiscordUserWebsocketMsg

        SentDiscordGuildMessage _ _ _ _ _ _ _ _ _ ->
            BackendMsgLog_SentDiscordGuildMessage

        SentDiscordDmMessage _ _ _ _ _ _ _ ->
            BackendMsgLog_SentDiscordDmMessage

        DeletedDiscordGuildMessage _ _ _ _ _ _ ->
            BackendMsgLog_DeletedDiscordGuildMessage

        DeletedDiscordDmMessage _ _ _ _ _ ->
            BackendMsgLog_DeletedDiscordDmMessage

        EditedDiscordGuildMessage _ _ _ _ _ _ ->
            BackendMsgLog_EditedDiscordGuildMessage

        EditedDiscordDmMessage _ _ _ _ _ ->
            BackendMsgLog_EditedDiscordDmMessage

        DiscordAddedReactionToGuildMessage _ _ _ _ _ _ _ ->
            BackendMsgLog_DiscordAddedReactionToGuildMessage

        DiscordAddedReactionToDmMessage _ _ _ _ _ _ ->
            BackendMsgLog_DiscordAddedReactionToDmMessage

        DiscordRemovedReactionToGuildMessage _ _ _ _ _ _ _ ->
            BackendMsgLog_DiscordRemovedReactionToGuildMessage

        DiscordRemovedReactionToDmMessage _ _ _ _ _ _ ->
            BackendMsgLog_DiscordRemovedReactionToDmMessage

        DiscordTypingIndicatorSent ->
            BackendMsgLog_DiscordTypingIndicatorSent

        AiChatBackendMsg _ ->
            BackendMsgLog_AiChatBackendMsg

        GotDiscordUserAvatars _ _ ->
            BackendMsgLog_GotDiscordUserAvatars

        SentNotification _ _ _ _ _ ->
            BackendMsgLog_SentNotification

        GotVapidKeys _ ->
            BackendMsgLog_GotVapidKeys

        LinkDiscordUserStep1 _ _ _ _ _ ->
            BackendMsgLog_LinkDiscordUserStep1

        GotSlackUser _ _ ->
            BackendMsgLog_GotSlackUser

        GotChangedSlackUser _ _ ->
            BackendMsgLog_GotChangedSlackUser

        SlackChangedReaction _ _ _ ->
            BackendMsgLog_SlackChangedReaction

        SlackDeletedMessage _ _ _ ->
            BackendMsgLog_SlackDeletedMessage

        SlackEditedMessage _ _ _ ->
            BackendMsgLog_SlackEditedMessage

        SlackMessageFilesUploaded _ _ _ ->
            BackendMsgLog_SlackMessageFilesUploaded

        LinkSlackUserStep1 _ _ _ _ _ ->
            BackendMsgLog_LinkSlackUserStep1

        LinkSlackUserStep2 _ _ _ _ ->
            BackendMsgLog_LinkSlackUserStep2

        CaughtUpSlackMessages _ _ ->
            BackendMsgLog_CaughtUpSlackMessages

        CheckedSlackAuth _ _ ->
            BackendMsgLog_CheckedSlackAuth

        SlackGotMessageEmbed _ _ _ ->
            BackendMsgLog_SlackGotMessageEmbed

        RefreshedSlackConversations _ _ ->
            BackendMsgLog_RefreshedSlackConversations

        ReloadDiscordUserStep1 _ _ _ _ _ ->
            BackendMsgLog_ReloadDiscordUserStep1

        HandleReadyDataStep2 _ _ _ ->
            BackendMsgLog_HandleReadyDataStep2

        WebsocketCreatedHandleForUser _ _ ->
            BackendMsgLog_WebsocketCreatedHandleForUser

        WebsocketClosedByBackendForUser _ _ _ ->
            BackendMsgLog_WebsocketClosedByBackendForUser

        GatewayReconnectTick ->
            BackendMsgLog_GatewayReconnectTick

        WebsocketSentDataForUser _ _ ->
            BackendMsgLog_WebsocketSentDataForUser

        DiscordMessageCreate_AttachmentsUploaded _ _ ->
            BackendMsgLog_DiscordMessageCreate_AttachmentsUploaded

        DiscordMessageUpdate_AttachmentsUploaded _ _ ->
            BackendMsgLog_DiscordMessageUpdate_AttachmentsUploaded

        ReloadedDiscordGuildChannel _ _ _ _ ->
            BackendMsgLog_ReloadedDiscordGuildChannel

        ReloadedDiscordDmChannel _ _ _ ->
            BackendMsgLog_ReloadedDiscordDmChannel

        ExportBackendStep _ ->
            BackendMsgLog_ExportBackendStep

        DownloadBackupChunkStep ->
            BackendMsgLog_DownloadBackupChunkStep

        ScheduledExportBackendStep _ ->
            BackendMsgLog_ScheduledExportBackendStep

        GotDiscordGuildChannelMessages _ _ _ _ _ ->
            BackendMsgLog_GotDiscordGuildChannelMessages

        GotDiscordDmChannelMessages _ _ _ _ ->
            BackendMsgLog_GotDiscordDmChannelMessages

        GotTimeForFailedToParseDiscordWebsocket _ _ _ ->
            BackendMsgLog_GotTimeForFailedToParseDiscordWebsocket

        GotTimeForDiscordForumPostRenamed _ _ ->
            BackendMsgLog_GotTimeForDiscordForumPostRenamed

        GotTimeForDiscordGuildBan _ _ ->
            BackendMsgLog_GotTimeForDiscordGuildBan

        GotGuildMessageEmbed _ _ _ _ ->
            BackendMsgLog_GotGuildMessageEmbed

        GotDmMessageEmbed _ _ _ ->
            BackendMsgLog_GotDmMessageEmbed

        DiscordGotGuildMessageEmbed _ _ _ _ ->
            BackendMsgLog_DiscordGotGuildMessageEmbed

        DiscordGotDmMessageEmbed _ _ _ ->
            BackendMsgLog_DiscordGotDmMessageEmbed

        DiscordGotDataForJoinedOrCreatedGuild _ _ _ _ ->
            BackendMsgLog_DiscordGotDataForJoinedOrCreatedGuild

        DiscordGotGuildIcon _ _ ->
            BackendMsgLog_DiscordGotGuildIcon

        ToBackendCompleted _ _ _ ->
            BackendMsgLog_ToBackendCompleted

        GotDiscordReadyDataStickers _ _ _ ->
            BackendMsgLog_GotDiscordReadyDataStickers

        GotDiscordCatchUpMessages _ _ ->
            BackendMsgLog_GotDiscordCatchUpMessages

        GotDiscordMessageStickers _ _ _ ->
            BackendMsgLog_GotDiscordMessageStickers

        GotDiscordReadyDataCustomEmojis _ _ _ ->
            BackendMsgLog_GotDiscordReadyDataCustomEmojis

        GotSlackCustomEmojis _ _ _ ->
            BackendMsgLog_GotSlackCustomEmojis

        GotDiscordMessageCustomEmojis _ _ _ ->
            BackendMsgLog_GotDiscordMessageCustomEmojis

        HourlyUpdate _ ->
            BackendMsgLog_HourlyUpdate

        GotDiscordStandardStickerPacks _ _ ->
            BackendMsgLog_GotDiscordStandardStickerPacks

        ScheduledExportUploadResult _ _ _ ->
            BackendMsgLog_ScheduledExportUploadResult

        RegeneratedServerSecret _ _ _ _ ->
            BackendMsgLog_RegeneratedServerSecret

        DeletedOrphanedFiles _ _ _ _ _ ->
            BackendMsgLog_DeletedOrphanedFiles

        HourlyDeletedOrphanedFiles _ _ _ ->
            BackendMsgLog_HourlyDeletedOrphanedFiles

        ReloadedDiscordGuildForAdmin _ _ _ _ _ _ ->
            BackendMsgLog_ReloadedDiscordGuildForAdmin

        GotTimeForWebsocketListenClose _ _ _ _ ->
            BackendMsgLog_GotTimeForWebsocketListenClose

        Rpc_GotFileUpload _ _ _ ->
            BackendMsgLog_Rpc_GotFileUpload

        GotEnglishWordList _ ->
            BackendMsgLog_GotEnglishWordList

        GotSwedishWordList _ ->
            BackendMsgLog_GotSwedishWordList

        Rpc_UserJoinedCall _ _ _ _ _ ->
            BackendMsgLog_Rpc_UserJoinedCall

        Rpc_NotifyAdmins _ _ _ ->
            BackendMsgLog_Rpc_NotifyAdmins

        Rpc_RecordingUploadProgress _ _ _ ->
            BackendMsgLog_Rpc_RecordingUploadProgress

        Rpc_RecordingUploadFinished _ _ _ ->
            BackendMsgLog_Rpc_RecordingUploadFinished

        Rpc_RecordingZipBuilt _ _ _ ->
            BackendMsgLog_Rpc_RecordingZipBuilt

        GotTimeForBackendMsg _ _ ->
            BackendMsgLog_GotTimeForBackendMsg

        BackendMsgCompleted _ _ ->
            BackendMsgLog_BackendMsgCompleted

        SentSlackMessage _ _ _ _ _ _ _ _ _ _ ->
            BackendMsgLog_SentSlackMessage

        SlackWebsocketCreatedHandle _ _ ->
            BackendMsgLog_SlackWebsocketCreatedHandle

        SlackWebsocketClosedByBackend ->
            BackendMsgLog_SlackWebsocketClosedByBackend

        SlackWebsocketMsg _ _ ->
            BackendMsgLog_SlackWebsocketMsg

        SlackWebsocketSentData _ _ ->
            BackendMsgLog_SlackWebsocketSentData

        SlackWebsocketReconnectTick ->
            BackendMsgLog_SlackWebsocketReconnectTick


toBackendLog : ToBackend -> ToBackendLog
toBackendLog toBackend =
    case toBackend of
        CheckLoginRequest _ ->
            ToBackendLog_CheckLoginRequest

        LoginWithTokenRequest _ _ _ ->
            ToBackendLog_LoginWithTokenRequest

        LoginWithTwoFactorRequest _ _ _ ->
            ToBackendLog_LoginWithTwoFactorRequest

        LoginWithRecoveryPasswordRequest _ _ _ ->
            ToBackendLog_LoginWithRecoveryPasswordRequest

        GetLoginTokenRequest _ ->
            ToBackendLog_GetLoginTokenRequest

        AdminToBackend _ ->
            ToBackendLog_AdminToBackend

        LogOutRequest _ ->
            ToBackendLog_LogOutRequest

        LocalModelChangeRequest _ localChange ->
            case localChange of
                Local_Invalid ->
                    ToBackendLog_Local_Invalid

                Local_Admin _ ->
                    ToBackendLog_Local_Admin

                Local_SendMessage _ _ _ _ _ _ _ ->
                    ToBackendLog_Local_SendMessage

                Local_Discord_SendMessage _ _ _ _ _ _ ->
                    ToBackendLog_Local_Discord_SendMessage

                Local_NewChannel _ _ _ _ ->
                    ToBackendLog_Local_NewChannel

                Local_EditChannel _ _ _ _ ->
                    ToBackendLog_Local_EditChannel

                Local_DeleteChannel _ _ ->
                    ToBackendLog_Local_DeleteChannel

                Local_EditGuildName _ _ ->
                    ToBackendLog_Local_EditGuildName

                Local_DeleteGuild _ ->
                    ToBackendLog_Local_DeleteGuild

                Local_LeaveGuild _ ->
                    ToBackendLog_Local_LeaveGuild

                Local_NewInviteLink _ _ _ ->
                    ToBackendLog_Local_NewInviteLink

                Local_DeleteInviteLink _ _ ->
                    ToBackendLog_Local_DeleteInviteLink

                Local_BanMember _ _ ->
                    ToBackendLog_Local_BanMember

                Local_NewGuild _ _ _ ->
                    ToBackendLog_Local_NewGuild

                Local_MemberTyping _ _ ->
                    ToBackendLog_Local_MemberTyping

                Local_AddReactionEmoji _ _ _ ->
                    ToBackendLog_Local_AddReactionEmoji

                Local_RemoveReactionEmoji _ _ _ ->
                    ToBackendLog_Local_RemoveReactionEmoji

                Local_SendEditMessage _ _ _ _ _ _ ->
                    ToBackendLog_Local_SendEditMessage

                Local_Discord_SendEditGuildMessage _ _ _ _ _ _ _ ->
                    ToBackendLog_Local_Discord_SendEditGuildMessage

                Local_Discord_SendEditDmMessage _ _ _ _ _ ->
                    ToBackendLog_Local_Discord_SendEditDmMessage

                Local_MemberEditTyping _ _ _ ->
                    ToBackendLog_Local_MemberEditTyping

                Local_SetLastViewed _ _ ->
                    ToBackendLog_Local_SetLastViewed

                Local_DeleteMessage _ _ ->
                    ToBackendLog_Local_DeleteMessage

                Local_CurrentlyViewing _ _ ->
                    ToBackendLog_Local_CurrentlyViewing

                Local_SetName _ ->
                    ToBackendLog_Local_SetName

                Local_LoadChannelMessages _ _ _ ->
                    ToBackendLog_Local_LoadChannelMessages

                Local_LoadThreadMessages _ _ _ _ ->
                    ToBackendLog_Local_LoadThreadMessages

                Local_Discord_LoadChannelMessages _ _ _ ->
                    ToBackendLog_Local_Discord_LoadChannelMessages

                Local_Discord_LoadThreadMessages _ _ _ _ ->
                    ToBackendLog_Local_Discord_LoadThreadMessages

                Local_SetGuildNotificationLevel _ _ ->
                    ToBackendLog_Local_SetGuildNotificationLevel

                Local_SetDiscordGuildNotificationLevel _ _ _ ->
                    ToBackendLog_Local_SetDiscordGuildNotificationLevel

                Local_SetNotificationMode _ ->
                    ToBackendLog_Local_SetNotificationMode

                Local_ExpandUserOptionSection _ _ ->
                    ToBackendLog_Local_ExpandUserOptionSection

                Local_SetSheepGameQuestions _ ->
                    ToBackendLog_Local_SetSheepGameQuestions

                Local_CollapseUserOptionSection _ ->
                    ToBackendLog_Local_CollapseUserOptionSection

                Local_SetEmailNotifications _ ->
                    ToBackendLog_Local_SetEmailNotifications

                Local_SetEmbedVisibility _ ->
                    ToBackendLog_Local_SetEmbedVisibility

                Local_SetDeletedMessageVisibility _ ->
                    ToBackendLog_Local_SetDeletedMessageVisibility

                Local_ScheduleAccountDeletion _ ->
                    ToBackendLog_Local_ScheduleAccountDeletion

                Local_CancelAccountDeletion ->
                    ToBackendLog_Local_CancelAccountDeletion

                Local_RegisterPushSubscription _ _ ->
                    ToBackendLog_Local_RegisterPushSubscription

                Local_TextEditor _ ->
                    ToBackendLog_Local_TextEditor

                Local_UnlinkDiscordUser _ ->
                    ToBackendLog_Local_UnlinkDiscordUser

                Local_StartReloadingDiscordUser _ _ ->
                    ToBackendLog_Local_StartReloadingDiscordUser

                Local_LinkDiscordAcknowledgementIsChecked _ ->
                    ToBackendLog_Local_LinkDiscordAcknowledgementIsChecked

                Local_LinkSlackAcknowledgementIsChecked _ ->
                    ToBackendLog_Local_LinkSlackAcknowledgementIsChecked

                Local_SetDomainWhitelist _ _ ->
                    ToBackendLog_Local_SetDomainWhitelist

                Local_SetEmojiSkinTone _ ->
                    ToBackendLog_Local_SetEmojiSkinTone

                Local_SetUserColor _ ->
                    ToBackendLog_Local_SetUserColor

                Local_AddCustomEmojisAndStickersToUser _ _ ->
                    ToBackendLog_Local_AddCustomEmojisAndStickersToUser

                Local_VoiceChatChange _ ->
                    ToBackendLog_Local_VoiceChatChange

                Local_Game _ _ ->
                    ToBackendLog_Local_Game

                Local_Drawing _ _ _ ->
                    ToBackendLog_Local_Drawing

                Local_SetMuteChannel _ _ _ ->
                    ToBackendLog_Local_SetMuteChannel

                Local_SetMuteThread _ _ _ _ ->
                    ToBackendLog_Local_SetMuteThread

                Local_SetMuteDiscordChannel _ _ _ _ ->
                    ToBackendLog_Local_SetMuteDiscordChannel

                Local_SetMuteDiscordThread _ _ _ _ _ ->
                    ToBackendLog_Local_SetMuteDiscordThread

                Local_SetMuteGuild _ _ ->
                    ToBackendLog_Local_SetMuteGuild

                Local_SetMuteDiscordGuild _ _ _ ->
                    ToBackendLog_Local_SetMuteDiscordGuild

                Local_SetSlackWorkspaceNotificationLevel _ _ _ ->
                    ToBackendLog_Local_SetSlackWorkspaceNotificationLevel

                Local_SetMuteSlackWorkspace _ _ _ ->
                    ToBackendLog_Local_SetMuteSlackWorkspace

                Local_SetMuteSlackChannel _ _ _ _ ->
                    ToBackendLog_Local_SetMuteSlackChannel

                Local_SetMuteSlackThread _ _ _ _ _ ->
                    ToBackendLog_Local_SetMuteSlackThread

                Local_SetMuteDiscordDm _ _ _ ->
                    ToBackendLog_Local_SetMuteDiscordDm

                Local_SetMuteSlackDm _ _ _ ->
                    ToBackendLog_Local_SetMuteSlackDm

                Local_SetMuteSlackDmThread _ _ _ _ ->
                    ToBackendLog_Local_SetMuteSlackDmThread

                Local_RequestE2ee _ ->
                    ToBackendLog_Local_RequestE2ee

                Local_DeclineE2eeRequestAsInitiator _ ->
                    ToBackendLog_Local_CancelE2eeRequest

                Local_DeclineE2eeRequest _ ->
                    ToBackendLog_Local_DeclineE2eeRequest

                Local_SetPublicKey _ _ ->
                    ToBackendLog_Local_SetPublicKey

                Local_EncryptOldMessages _ _ ->
                    ToBackendLog_Local_EncryptOldMessages

                Local_DisableE2ee _ _ ->
                    ToBackendLog_Local_DisableE2ee

                Local_DecryptOldMessages _ _ _ ->
                    ToBackendLog_Local_DecryptOldMessages

                Local_SetE2eeRisksAccepted _ ->
                    ToBackendLog_Local_SetE2eeRisksAccepted

                Local_SetGuildOrder _ ->
                    ToBackendLog_Local_SetGuildOrder

                Local_AcceptE2ee _ _ _ ->
                    ToBackendLog_Local_AcceptE2ee

                Local_SendEncryptedMessage _ _ _ _ _ _ ->
                    ToBackendLog_Local_SendEncryptedMessage

                Local_SendEncryptedEditMessage _ _ _ _ _ ->
                    ToBackendLog_Local_SendEncryptedEditMessage

                Local_Slack_SendMessage _ _ _ _ _ _ ->
                    ToBackendLog_Local_Slack_SendMessage

                Local_Slack_SendEditMessage _ _ _ _ _ ->
                    ToBackendLog_Local_Slack_SendEditMessage

                Local_Slack_UnlinkUser _ ->
                    ToBackendLog_Local_Slack_UnlinkUser

                Local_Slack_ReloadUser _ ->
                    ToBackendLog_Local_Slack_ReloadUser

                Local_Slack_LoadChannelMessages _ _ _ ->
                    ToBackendLog_Local_Slack_LoadChannelMessages

                Local_Slack_LoadThreadMessages _ _ _ _ ->
                    ToBackendLog_Local_Slack_LoadThreadMessages

        TwoFactorToBackend _ ->
            ToBackendLog_TwoFactorToBackend

        JoinGuildByInviteRequest _ _ ->
            ToBackendLog_JoinGuildByInviteRequest

        FinishUserCreationRequest _ _ _ ->
            ToBackendLog_FinishUserCreationRequest

        AiChatToBackend _ ->
            ToBackendLog_AiChatToBackend

        ReloadDataRequest _ ->
            ToBackendLog_ReloadDataRequest

        LinkDiscordRequest _ ->
            ToBackendLog_LinkDiscordRequest

        LinkSlackRequest _ ->
            ToBackendLog_LinkSlackRequest

        ProfilePictureEditorToBackend _ ->
            ToBackendLog_ProfilePictureEditorToBackend

        AdminDataRequest _ ->
            ToBackendLog_AdminDataRequest

        GetPublicGoMatchRequest _ ->
            ToBackendLog_GetPublicGoMatchRequest

        ExportChannelRequest _ ->
            ToBackendLog_ExportChannelRequest

        ImportChannelRequest _ _ ->
            ToBackendLog_ImportChannelRequest

        SharePeerToPeerFileRequest _ _ ->
            ToBackendLog_SharePeerToPeerFileRequest

        PeerToPeerDownloadRequest _ _ _ _ ->
            ToBackendLog_PeerToPeerDownloadRequest


asGuildMember :
    BackendModel
    -> SessionId
    -> Id GuildId
    -> (UserSession -> BackendUser -> BackendGuild -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg ))
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
asGuildMember model sessionId guildId func =
    case SeqDict.get sessionId model.sessions of
        Just session ->
            case ( NonemptyDict.get session.userId model.users, SeqDict.get guildId model.guilds ) of
                ( Just user, Just guild ) ->
                    case MembersAndOwner.isMember session.userId guild.membersAndOwner of
                        IsNotMember ->
                            ( model, Command.none )

                        IsMember ->
                            func session user guild

                        IsOwner ->
                            func session user guild

                _ ->
                    ( model, Command.none )

        Nothing ->
            ( model, Command.none )


asGuildMemberRpc :
    BackendModel
    -> SessionId
    -> ClientId
    -> Id GuildId
    -> (UserSession -> BackendUser -> BackendGuild -> ( Result Http.Error String, BackendModel, Cmd BackendMsg ))
    -> ( Result Http.Error String, BackendModel, Cmd BackendMsg )
asGuildMemberRpc model sessionId clientId guildId func =
    case ( SeqDict.get sessionId model.sessions, SeqDict.get sessionId model.connections ) of
        ( Just session, Just connections ) ->
            if NonemptyDict.member clientId connections then
                case ( NonemptyDict.get session.userId model.users, SeqDict.get guildId model.guilds ) of
                    ( Just user, Just guild ) ->
                        case MembersAndOwner.isMember session.userId guild.membersAndOwner of
                            IsNotMember ->
                                rpcInvalidRequest model

                            IsMember ->
                                func session user guild

                            IsOwner ->
                                func session user guild

                    _ ->
                        rpcInvalidRequest model

            else
                rpcInvalidRequest model

        _ ->
            rpcInvalidRequest model


rpcInvalidRequest : BackendModel -> ( Result Http.Error value, BackendModel, Cmd BackendMsg )
rpcInvalidRequest model =
    ( Err (Http.BadBody "Invalid request"), model, Cmd.none )


asDiscordGuildChannelMember :
    BackendModel
    -> SessionId
    -> Viewing_DiscordChannelId
    ->
        (UserSession
         -> DiscordFullUserData
         -> BackendUser
         -> DiscordBackendGuild
         -> DiscordBackendChannel
         ->
            ( BackendModel
            , Command BackendOnly ToFrontend BackendMsg
            )
        )
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
asDiscordGuildChannelMember model sessionId id func =
    case SeqDict.get sessionId model.sessions of
        Just session ->
            case
                ( NonemptyDict.get session.userId model.users
                , SeqDict.get id.guildId model.discordGuilds
                , SeqDict.get id.currentUserId model.discordUsers
                )
            of
                ( Just user, Just guild, Just (FullData discordUser) ) ->
                    case SeqDict.get id.channelId guild.channels of
                        Just channel ->
                            if
                                LocalState.canViewDiscordChannel id.guildId channel guild id.currentUserId
                                    && (discordUser.linkedTo == session.userId)
                            then
                                case MembersAndOwner.isMember id.currentUserId guild.membersAndOwner of
                                    IsNotMember ->
                                        ( model, Command.none )

                                    IsMember ->
                                        func session discordUser user guild channel

                                    IsOwner ->
                                        func session discordUser user guild channel

                            else
                                ( model, Command.none )

                        Nothing ->
                            ( model, Command.none )

                _ ->
                    ( model, Command.none )

        Nothing ->
            ( model, Command.none )


asDiscordGuildMember :
    BackendModel
    -> SessionId
    -> Discord.Id Discord.GuildId
    -> Discord.Id Discord.UserId
    ->
        (UserSession
         -> DiscordFullUserData
         -> BackendUser
         -> DiscordBackendGuild
         ->
            ( BackendModel
            , Command BackendOnly ToFrontend BackendMsg
            )
        )
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
asDiscordGuildMember model sessionId guildId discordUserId func =
    case SeqDict.get sessionId model.sessions of
        Just session ->
            case
                ( NonemptyDict.get session.userId model.users
                , SeqDict.get guildId model.discordGuilds
                , SeqDict.get discordUserId model.discordUsers
                )
            of
                ( Just user, Just guild, Just (FullData discordUser) ) ->
                    if discordUser.linkedTo == session.userId then
                        case MembersAndOwner.isMember discordUserId guild.membersAndOwner of
                            IsNotMember ->
                                ( model, Command.none )

                            IsMember ->
                                func session discordUser user guild

                            IsOwner ->
                                func session discordUser user guild

                    else
                        ( model, Command.none )

                _ ->
                    ( model, Command.none )

        Nothing ->
            ( model, Command.none )


asDiscordGuildChannelMember_AllowUserThatNeedsAuthAgain :
    BackendModel
    -> SessionId
    -> ClientId
    -> Viewing_DiscordChannelId
    ->
        (UserSession
         -> ConnectionData
         -> NeedsAuthAgainData
         -> BackendUser
         -> DiscordBackendGuild
         -> DiscordBackendChannel
         ->
            ( BackendModel
            , Command BackendOnly ToFrontend BackendMsg
            )
        )
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
asDiscordGuildChannelMember_AllowUserThatNeedsAuthAgain model sessionId clientId { guildId, channelId, currentUserId } func =
    case
        ( SeqDict.get sessionId model.sessions
        , SeqDict.get sessionId model.connections |> Maybe.andThen (NonemptyDict.get clientId)
        )
    of
        ( Just session, Just connection ) ->
            case
                ( NonemptyDict.get session.userId model.users
                , SeqDict.get guildId model.discordGuilds
                )
            of
                ( Just user, Just guild ) ->
                    case ( SeqDict.get channelId guild.channels, SeqDict.get currentUserId model.discordUsers ) of
                        ( Just channel, Just (FullData discordUser) ) ->
                            if
                                LocalState.canViewDiscordChannel guildId channel guild currentUserId
                                    && (discordUser.linkedTo == session.userId)
                            then
                                case MembersAndOwner.isMember currentUserId guild.membersAndOwner of
                                    IsNotMember ->
                                        ( model, Command.none )

                                    IsMember ->
                                        func
                                            session
                                            connection
                                            { user = discordUser.user
                                            , linkedTo = discordUser.linkedTo
                                            , icon = discordUser.icon
                                            , linkedAt = discordUser.linkedAt
                                            }
                                            user
                                            guild
                                            channel

                                    IsOwner ->
                                        func
                                            session
                                            connection
                                            { user = discordUser.user
                                            , linkedTo = discordUser.linkedTo
                                            , icon = discordUser.icon
                                            , linkedAt = discordUser.linkedAt
                                            }
                                            user
                                            guild
                                            channel

                            else
                                ( model, Command.none )

                        ( Just channel, Just (NeedsAuthAgain discordUser) ) ->
                            if
                                LocalState.canViewDiscordChannel guildId channel guild currentUserId
                                    && (discordUser.linkedTo == session.userId)
                            then
                                case MembersAndOwner.isMember currentUserId guild.membersAndOwner of
                                    IsNotMember ->
                                        ( model, Command.none )

                                    IsMember ->
                                        func session connection discordUser user guild channel

                                    IsOwner ->
                                        func session connection discordUser user guild channel

                            else
                                ( model, Command.none )

                        _ ->
                            ( model, Command.none )

                _ ->
                    ( model, Command.none )

        _ ->
            ( model, Command.none )


asGuildOwner :
    BackendModel
    -> SessionId
    -> Id GuildId
    -> (Id UserId -> BackendUser -> BackendGuild -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg ))
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
asGuildOwner model sessionId guildId func =
    asGuildMember model
        sessionId
        guildId
        (\session user guild ->
            case MembersAndOwner.isMember session.userId guild.membersAndOwner of
                IsOwner ->
                    func session.userId user guild

                IsMember ->
                    ( model, Command.none )

                IsNotMember ->
                    ( model, Command.none )
        )


asAdmin :
    BackendModel
    -> SessionId
    -> (Id UserId -> BackendUser -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg ))
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
asAdmin model sessionId func =
    asUser
        model
        sessionId
        (\{ userId } user ->
            if user.isAdmin then
                func userId user

            else
                ( model, Command.none )
        )


asUser :
    BackendModel
    -> SessionId
    -> (UserSession -> BackendUser -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg ))
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
asUser model sessionId func =
    case SeqDict.get sessionId model.sessions of
        Just session ->
            case NonemptyDict.get session.userId model.users of
                Just user ->
                    func session user

                Nothing ->
                    ( model, Command.none )

        Nothing ->
            ( model, Command.none )


asDmUser :
    BackendModel
    -> SessionId
    -> Viewing_DmId
    -> (UserSession -> BackendUser -> BackendUser -> DmChannelId -> BackendDmChannel -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg ))
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
asDmUser model sessionId { otherUserId } func =
    case SeqDict.get sessionId model.sessions of
        Just session ->
            let
                dmChannelId =
                    DmChannelId.fromUserIds session.userId otherUserId
            in
            case
                ( NonemptyDict.get session.userId model.users
                , NonemptyDict.get otherUserId model.users
                , SeqDict.get dmChannelId model.dmChannels
                )
            of
                ( Just user, Just otherUser, Just dmChannel ) ->
                    func session user otherUser dmChannelId dmChannel

                ( Just user, Just otherUser, Nothing ) ->
                    if usersHaveSharedGuilds session.userId otherUserId model then
                        func session user otherUser dmChannelId DmChannel.backendInit

                    else
                        ( model, Command.none )

                _ ->
                    ( model, Command.none )

        Nothing ->
            ( model, Command.none )


asDmUserRpc :
    BackendModel
    -> SessionId
    -> ClientId
    -> Viewing_DmId
    -> (UserSession -> BackendUser -> BackendUser -> DmChannelId -> BackendDmChannel -> ( Result Http.Error String, BackendModel, Cmd BackendMsg ))
    -> ( Result Http.Error String, BackendModel, Cmd BackendMsg )
asDmUserRpc model sessionId clientId { otherUserId } func =
    case ( SeqDict.get sessionId model.sessions, SeqDict.get sessionId model.connections ) of
        ( Just session, Just connections ) ->
            if NonemptyDict.member clientId connections then
                let
                    dmChannelId =
                        DmChannelId.fromUserIds session.userId otherUserId
                in
                case
                    ( NonemptyDict.get session.userId model.users
                    , NonemptyDict.get otherUserId model.users
                    , SeqDict.get dmChannelId model.dmChannels
                    )
                of
                    ( Just user, Just otherUser, Just dmChannel ) ->
                        func session user otherUser dmChannelId dmChannel

                    ( Just user, Just otherUser, Nothing ) ->
                        if usersHaveSharedGuilds session.userId otherUserId model then
                            func session user otherUser dmChannelId DmChannel.backendInit

                        else
                            rpcInvalidRequest model

                    _ ->
                        rpcInvalidRequest model

            else
                rpcInvalidRequest model

        _ ->
            rpcInvalidRequest model


usersHaveSharedGuilds : Id UserId -> Id UserId -> BackendModel -> Bool
usersHaveSharedGuilds userIdA userIdB model =
    SeqDict.foldl
        (\_ guild haveShared ->
            haveShared
                || (MembersAndOwner.isMember userIdA guild.membersAndOwner /= IsNotMember)
                && (MembersAndOwner.isMember userIdB guild.membersAndOwner /= IsNotMember)
        )
        False
        model.guilds


asDiscordUser :
    BackendModel
    -> SessionId
    -> Discord.Id Discord.UserId
    ->
        (UserSession
         -> DiscordFullUserData
         -> BackendUser
         -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
        )
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
asDiscordUser model sessionId discordUserId func =
    case SeqDict.get sessionId model.sessions of
        Just session ->
            case ( NonemptyDict.get session.userId model.users, SeqDict.get discordUserId model.discordUsers ) of
                ( Just user, Just (FullData discordUser) ) ->
                    if discordUser.linkedTo == session.userId then
                        func session discordUser user

                    else
                        ( model, Command.none )

                _ ->
                    ( model, Command.none )

        Nothing ->
            ( model, Command.none )


asDiscordDmUser :
    BackendModel
    -> SessionId
    -> Viewing_DiscordDmId
    ->
        (UserSession
         -> DiscordFullUserData
         -> BackendUser
         -> DiscordDmChannel
         -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
        )
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
asDiscordDmUser model sessionId { currentUserId, channelId } func =
    case SeqDict.get sessionId model.sessions of
        Just session ->
            case
                ( NonemptyDict.get session.userId model.users
                , SeqDict.get currentUserId model.discordUsers
                , SeqDict.get channelId model.discordDmChannels
                )
            of
                ( Just user, Just (FullData discordUser), Just dmChannel ) ->
                    if discordUser.linkedTo == session.userId && NonemptyDict.member currentUserId dmChannel.members then
                        func session discordUser user dmChannel

                    else
                        ( model, Command.none )

                _ ->
                    ( model, Command.none )

        Nothing ->
            ( model, Command.none )


asSlackChannelMember :
    BackendModel
    -> SessionId
    -> Viewing_SlackChannelId
    ->
        (UserSession
         -> SlackLinkedUser
         -> SlackBackendWorkspace
         -> SlackBackendChannel
         -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
        )
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
asSlackChannelMember model sessionId { teamId, channelId, currentUserId } func =
    case
        ( SeqDict.get sessionId model.sessions
        , SeqDict.get currentUserId model.slackUsers
        , LocalState.getSlackWorkspaceAndChannel teamId channelId model
        )
    of
        ( Just session, Just (SlackFullData slackUser), Just ( workspace, channel ) ) ->
            if slackUser.linkedTo == session.userId && SeqSet.member currentUserId channel.linkedMembers then
                func session slackUser workspace channel

            else
                ( model, Command.none )

        _ ->
            ( model, Command.none )


asSlackWorkspaceMember :
    BackendModel
    -> SessionId
    -> Slack.Id Slack.TeamId
    -> Slack.Id Slack.UserId
    ->
        (UserSession
         -> SlackLinkedUser
         -> BackendUser
         -> SlackBackendWorkspace
         -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
        )
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
asSlackWorkspaceMember model sessionId teamId currentUserId func =
    case SeqDict.get sessionId model.sessions of
        Just session ->
            case
                ( NonemptyDict.get session.userId model.users
                , SeqDict.get currentUserId model.slackUsers
                , SeqDict.get teamId model.slackWorkspaces
                )
            of
                ( Just user, Just (SlackFullData slackUser), Just workspace ) ->
                    if slackUser.linkedTo == session.userId && slackUser.user.teamId == teamId then
                        func session slackUser user workspace

                    else
                        ( model, Command.none )

                _ ->
                    ( model, Command.none )

        Nothing ->
            ( model, Command.none )


asSlackDmUser :
    BackendModel
    -> SessionId
    -> Viewing_SlackDmId
    ->
        (UserSession
         -> SlackLinkedUser
         -> SlackDmChannel
         -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
        )
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
asSlackDmUser model sessionId { currentUserId, channelId } func =
    case
        ( SeqDict.get sessionId model.sessions
        , SeqDict.get currentUserId model.slackUsers
        , SeqDict.get channelId model.slackDmChannels
        )
    of
        ( Just session, Just (SlackFullData slackUser), Just dmChannel ) ->
            if slackUser.linkedTo == session.userId && NonemptySet.member currentUserId dmChannel.members then
                func session slackUser dmChannel

            else
                ( model, Command.none )

        _ ->
            ( model, Command.none )


asDiscordDmUser_AllowUserThatNeedsAuthAgain :
    BackendModel
    -> SessionId
    -> Viewing_DiscordDmId
    ->
        (UserSession
         -> NeedsAuthAgainData
         -> BackendUser
         -> DiscordDmChannel
         -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
        )
    -> ( BackendModel, Command BackendOnly ToFrontend BackendMsg )
asDiscordDmUser_AllowUserThatNeedsAuthAgain model sessionId { currentUserId, channelId } func =
    case SeqDict.get sessionId model.sessions of
        Just session ->
            case
                ( NonemptyDict.get session.userId model.users
                , SeqDict.get currentUserId model.discordUsers
                , SeqDict.get channelId model.discordDmChannels
                )
            of
                ( Just user, Just (FullData discordUser), Just dmChannel ) ->
                    if discordUser.linkedTo == session.userId && NonemptyDict.member currentUserId dmChannel.members then
                        func
                            session
                            { user = discordUser.user
                            , linkedTo = discordUser.linkedTo
                            , icon = discordUser.icon
                            , linkedAt = discordUser.linkedAt
                            }
                            user
                            dmChannel

                    else
                        ( model, Command.none )

                ( Just user, Just (NeedsAuthAgain discordUser), Just dmChannel ) ->
                    if discordUser.linkedTo == session.userId && NonemptyDict.member currentUserId dmChannel.members then
                        func session discordUser user dmChannel

                    else
                        ( model, Command.none )

                _ ->
                    ( model, Command.none )

        Nothing ->
            ( model, Command.none )


decryptOldMessages :
    Time.Posix
    -> ClientId
    -> ChangeId
    -> LocalChange
    -> BackendModel
    -> List ( ThreadRouteWithMessage, MessageContent (Id UserId) (Id ChannelId) )
    -> UserSession
    -> DmChannelId
    -> BackendDmChannel
    -> ( BackendModel, Command BackendOnly ToFrontend backendMsg )
decryptOldMessages time clientId changeId localMsg model messages session dmChannelId dmChannel =
    case dmChannel.e2ee of
        DmChannel.E2eeEnabled _ ->
            let
                dmChannel2 : BackendDmChannel
                dmChannel2 =
                    List.foldl
                        (\( threadRoute, content ) channel ->
                            case threadRoute of
                                NoThreadWithMessage messageId ->
                                    { channel
                                        | messages =
                                            DmChannel.updateArray
                                                messageId
                                                (Message.toDecrypted content)
                                                channel.messages
                                    }

                                ViewThreadWithMessage threadId messageId ->
                                    { channel
                                        | threads =
                                            SeqDict.updateIfExists
                                                threadId
                                                (\thread ->
                                                    { thread
                                                        | messages =
                                                            DmChannel.updateArray
                                                                messageId
                                                                (Message.toDecrypted content)
                                                                thread.messages
                                                    }
                                                )
                                                channel.threads
                                    }
                        )
                        dmChannel
                        messages
            in
            if channelDataToDecrypt dmChannel2 == { channel = SeqDict.empty, threads = SeqDict.empty } then
                ( { model
                    | dmChannels =
                        SeqDict.insert
                            dmChannelId
                            { dmChannel2 | e2ee = DmChannel.E2eeDisabled (Just ( session.userId, time )) }
                            model.dmChannels
                  }
                , LocalChangeResponse changeId localMsg |> Lamdera.sendToFrontend clientId
                )

            else
                ( model, invalidChangeResponse changeId clientId )

        DmChannel.E2eeDisabled _ ->
            ( model, invalidChangeResponse changeId clientId )

        DmChannel.E2eeRequestedBy _ ->
            ( model, invalidChangeResponse changeId clientId )

        DmChannel.E2eeDeclinedBy _ ->
            ( model, invalidChangeResponse changeId clientId )


encryptOldMessages :
    ClientId
    -> ChangeId
    -> LocalChange
    -> BackendModel
    -> List ( ThreadRouteWithMessage, SeqSet FileHash, EncryptedData (MessageContent (Id UserId) (Id ChannelId)) )
    -> DmChannelId
    -> BackendDmChannel
    -> ( BackendModel, Command BackendOnly ToFrontend backendMsg )
encryptOldMessages clientId changeId localMsg model messages dmChannelId dmChannel =
    case dmChannel.e2ee of
        DmChannel.E2eeEnabled _ ->
            ( { model
                | dmChannels =
                    SeqDict.insert
                        dmChannelId
                        (List.foldl
                            (\( threadRoute, fileHashes, encryptedData ) channel ->
                                case threadRoute of
                                    NoThreadWithMessage messageId ->
                                        { channel
                                            | messages =
                                                DmChannel.updateArray
                                                    messageId
                                                    (Message.toEncrypted fileHashes encryptedData)
                                                    channel.messages
                                        }

                                    ViewThreadWithMessage threadId messageId ->
                                        { channel
                                            | threads =
                                                SeqDict.updateIfExists
                                                    threadId
                                                    (\thread ->
                                                        { thread
                                                            | messages =
                                                                DmChannel.updateArray
                                                                    messageId
                                                                    (Message.toEncrypted fileHashes encryptedData)
                                                                    thread.messages
                                                        }
                                                    )
                                                    channel.threads
                                        }
                            )
                            dmChannel
                            messages
                        )
                        model.dmChannels
              }
            , LocalChangeResponse changeId localMsg |> Lamdera.sendToFrontend clientId
            )

        _ ->
            ( model, invalidChangeResponse changeId clientId )
