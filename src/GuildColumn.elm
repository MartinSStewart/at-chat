module GuildColumn exposing
    ( canChangeUnreadNotificationCount
    , channelOrThreadHasNotifications
    , discordDmCurrentUserId
    , discordDmNotification
    , discordGuildCurrentUserId
    , discordGuildHasNotifications
    , discordGuildRoute
    , dmNotification
    , elLinkButton
    , guildColumnLazy
    , guildRoute
    , newMessageCount
    , rowLinkButton
    , slackDmCurrentUserId
    , slackWorkspaceCurrentUserId
    , slackWorkspaceRoute
    , unreadNotificationCount
    )

import Discord
import DmChannel exposing (DiscordFrontendDmChannel, FrontendDmChannel)
import DmChannelId
import Effect.Browser.Dom as Dom exposing (HtmlId)
import FileStatus exposing (FileHash)
import GuildIcon exposing (ChannelNotificationType(..))
import Html.Attributes
import Id exposing (AnyGuildId(..), AnyGuildOrDmId(..), ChannelId, ChannelMessageId, DiscordGuildOrDmId(..), GuildId, GuildOrDmId(..), Id, SlackGuildOrDmId(..), ThreadMessageId, ThreadRoute(..), ThreadRouteWithMaybeMessage(..), UserId)
import LinkedAndOtherDiscordUsers
import List.Extra
import LocalState exposing (DiscordFrontendGuild, FrontendGuild, LocalState, SlackFrontendDmChannel, SlackFrontendWorkspace)
import MembersAndOwner exposing (IsMember(..))
import MessageArray exposing (MessageArray)
import MuteSettings exposing (IsMuted(..))
import MyUi
import NonemptyDict exposing (NonemptyDict)
import NonemptySet
import OneOrGreater exposing (OneOrGreater)
import RichText
import Route exposing (ChannelRoute(..), ChannelsVisibleOnMobile(..), DiscordChannelRoute(..), Route(..), ShowChannelSettings(..), SlackChannelRoute(..), ThreadRouteWithFriends(..))
import SeqDict exposing (SeqDict)
import SeqSet
import Slack
import Types exposing (FrontendMsg_(..), LoadedFrontend, LocalChange(..))
import Ui exposing (Element)
import Ui.Gradient
import Ui.Lazy
import User exposing (FrontendCurrentUser, LocalUser)


guildColumnLazy : Bool -> LoadedFrontend -> LocalState -> Element FrontendMsg_
guildColumnLazy isMobile model local =
    Ui.Lazy.lazy2
        (case ( MyUi.canScroll isMobile model.drag, isMobile ) of
            ( True, True ) ->
                guildColumnCanScrollMobile

            ( True, False ) ->
                guildColumnCanScrollNotMobile

            ( False, True ) ->
                guildColumnCannotScrollMobile

            ( False, False ) ->
                guildColumnCannotScrollNotMobile
        )
        model.route
        local


guildColumnCanScrollMobile : Route -> LocalState -> Element FrontendMsg_
guildColumnCanScrollMobile route local =
    guildColumn True route local True


guildColumnCanScrollNotMobile : Route -> LocalState -> Element FrontendMsg_
guildColumnCanScrollNotMobile route local =
    guildColumn False route local True


guildColumnCannotScrollMobile : Route -> LocalState -> Element FrontendMsg_
guildColumnCannotScrollMobile route local =
    guildColumn True route local False


guildColumnCannotScrollNotMobile : Route -> LocalState -> Element FrontendMsg_
guildColumnCannotScrollNotMobile route local =
    guildColumn False route local False


guildColumn : Bool -> Route -> LocalState -> Bool -> Element FrontendMsg_
guildColumn isMobile route local canScroll2 =
    Ui.el
        [ Ui.inFront
            (Ui.el
                [ Ui.backgroundGradient
                    [ Ui.Gradient.linear
                        (Ui.radians 0)
                        [ Ui.Gradient.percent 0 (Ui.rgba 0 0 0 0)
                        , Ui.Gradient.percent 100 MyUi.black
                        ]
                    ]
                , MyUi.htmlStyle "height" (String.fromInt (max 6 local.localUser.safeAreaInsetTop) ++ "px")
                ]
                Ui.none
            )
        , Ui.width (Ui.px (MyUi.guildIconFullWidth - 1))
        , Ui.height Ui.fill
        ]
        (Ui.column
            [ Ui.spacing 6
            , Ui.width (Ui.px MyUi.guildIconFullWidth)
            , Ui.height Ui.fill
            , MyUi.scrollable canScroll2
            , MyUi.htmlStyle "overflow-x" "hidden"
            , Ui.htmlAttribute (Html.Attributes.class "disable-scrollbars")
            , Ui.paddingWith { left = 0, right = 0, top = max 6 local.localUser.safeAreaInsetTop, bottom = 4 }
            , MyUi.bounceScroll isMobile
            ]
            (List.map
                (\( otherUserId, dmChannel ) ->
                    Ui.Lazy.lazy4 dmGuildIcon route local.localUser otherUserId dmChannel
                )
                (SeqDict.toList local.dmChannels)
                ++ List.map
                    (\( channelId, dmChannel ) ->
                        Ui.Lazy.lazy4 discordDmGuildIcon route local.localUser channelId dmChannel
                    )
                    (SeqDict.toList local.discordDmChannels)
                ++ List.map
                    (\( channelId, dmChannel ) ->
                        Ui.Lazy.lazy4 slackDmGuildIcon route local.localUser channelId dmChannel
                    )
                    (SeqDict.toList local.slackDmChannels)
                ++ GuildIcon.showFriendsButton (PressedLink (HomePageRoute Nothing))
                :: List.filterMap
                    (\anyGuildId ->
                        case anyGuildId of
                            AnyGuild_Guild guildId ->
                                case SeqDict.get guildId local.guilds of
                                    Just guild ->
                                        Ui.Lazy.lazy4 guildIcon local.localUser route guildId guild |> Just

                                    Nothing ->
                                        Nothing

                            AnyGuild_Slack teamId ->
                                case SeqDict.get teamId local.slackWorkspaces of
                                    Just workspace ->
                                        Ui.Lazy.lazy4 slackWorkspaceIcons route local.localUser teamId workspace |> Just

                                    Nothing ->
                                        Nothing

                            AnyGuild_Discord guildId ->
                                case SeqDict.get guildId local.discordGuilds of
                                    Just guild ->
                                        Ui.Lazy.lazy4 discordGuildIcon local.localUser route guildId guild |> Just

                                    Nothing ->
                                        Nothing
                    )
                    (LocalState.guildOrder local)
                ++ [ GuildIcon.addGuildButton
                        (Dom.id "guild_createGuild")
                        (route == NewGuildRoute)
                        (PressedLink NewGuildRoute)
                   ]
            )
        )


slackWorkspaceIcons : Route -> LocalUser -> Slack.Id Slack.TeamId -> SlackFrontendWorkspace -> Element FrontendMsg_
slackWorkspaceIcons route localUser teamId workspace =
    case slackWorkspaceCurrentUserId localUser teamId of
        Just currentSlackUserId ->
            case slackWorkspaceRoute localUser currentSlackUserId teamId workspace of
                Just workspaceRoute ->
                    elLinkButton
                        (Dom.id ("guild_openSlackWorkspace_" ++ Slack.idToString teamId))
                        workspaceRoute
                        []
                        (GuildIcon.slackView
                            (case route of
                                SlackWorkspaceRoute data ->
                                    if data.teamId == teamId then
                                        GuildIcon.IsSelected

                                    else
                                        GuildIcon.Normal (slackWorkspaceHasNotifications currentSlackUserId localUser.user teamId workspace)

                                _ ->
                                    GuildIcon.Normal (slackWorkspaceHasNotifications currentSlackUserId localUser.user teamId workspace)
                            )
                            workspace.name
                            workspace.icon
                        )

                Nothing ->
                    Ui.none

        Nothing ->
            Ui.none


slackWorkspaceHasNotifications :
    Slack.Id Slack.UserId
    -> FrontendCurrentUser
    -> Slack.Id Slack.TeamId
    -> SlackFrontendWorkspace
    -> ChannelNotificationType
slackWorkspaceHasNotifications currentSlackUserId currentUser teamId workspace =
    if MuteSettings.hidesRedDot (MuteSettings.isSlackWorkspaceSpecificallyMuted currentUser.muteSettings teamId) then
        NoNotification

    else
        case unmutedSlackDirectMentions currentUser teamId (SeqDict.get teamId currentUser.slackDirectMentions) of
            Just count ->
                NewMessageForUser count

            Nothing ->
                case slackWorkspaceNewMessageCount currentSlackUserId currentUser teamId workspace |> OneOrGreater.fromInt of
                    Just count ->
                        NewMessage count

                    Nothing ->
                        NoNotification


{-| Mentions in fully muted Slack channels and threads don't count, the same way their messages
don't.
-}
unmutedSlackDirectMentions :
    FrontendCurrentUser
    -> Slack.Id Slack.TeamId
    -> Maybe (NonemptyDict ( Slack.Id Slack.ChannelId, ThreadRoute ) OneOrGreater)
    -> Maybe OneOrGreater
unmutedSlackDirectMentions currentUser teamId maybeDirectMentions =
    case maybeDirectMentions of
        Just directMentions ->
            SeqDict.foldl
                (\( channelId, threadRoute ) count total ->
                    if MuteSettings.hidesRedDot (MuteSettings.isSlackChannelMuted currentUser.muteSettings teamId channelId threadRoute) then
                        total

                    else
                        case total of
                            Just total2 ->
                                OneOrGreater.plus count total2 |> Just

                            Nothing ->
                                Just count
                )
                Nothing
                (NonemptyDict.toSeqDict directMentions)

        Nothing ->
            Nothing


slackWorkspaceNewMessageCount :
    Slack.Id Slack.UserId
    -> FrontendCurrentUser
    -> Slack.Id Slack.TeamId
    -> SlackFrontendWorkspace
    -> Int
slackWorkspaceNewMessageCount currentSlackUserId currentUser teamId workspace =
    SeqDict.foldl
        (\channelId channel count ->
            let
                guildOrDmId : AnyGuildOrDmId
                guildOrDmId =
                    SlackGuildOrDmId (SlackGuildOrDmId_Workspace { currentUserId = currentSlackUserId, teamId = teamId, channelId = channelId })
            in
            SeqDict.foldl
                (\threadId thread count2 ->
                    if MuteSettings.hidesWhiteDot (MuteSettings.isSlackChannelMuted currentUser.muteSettings teamId channelId (ViewThread threadId)) then
                        count2

                    else
                        count2 + newMessageCount (SeqDict.get ( guildOrDmId, threadId ) currentUser.lastViewedThreadMessage) thread
                )
                (if MuteSettings.hidesWhiteDot (MuteSettings.isSlackChannelMuted currentUser.muteSettings teamId channelId NoThread) then
                    count

                 else
                    count + newMessageCount (SeqDict.get guildOrDmId currentUser.lastViewedMessage) channel
                )
                channel.threads
        )
        0
        workspace.channels


slackDmGuildIcon :
    Route
    -> LocalUser
    -> Slack.Id Slack.DmChannelId
    -> SlackFrontendDmChannel
    -> Element FrontendMsg_
slackDmGuildIcon route localUser channelId dmChannel =
    let
        dmIcon =
            case slackDmHasNotifications localUser channelId dmChannel of
                Just ( currentUserId, count ) ->
                    let
                        otherUserId : Slack.Id Slack.UserId
                        otherUserId =
                            NonemptySet.toList dmChannel.members
                                |> List.Extra.find (\userId -> userId /= currentUserId)
                                |> Maybe.withDefault currentUserId
                    in
                    elLinkButton
                        (Dom.id ("guildsColumn_openSlackDm_" ++ Slack.idToString channelId))
                        (SlackDmRoute
                            { currentSlackUserId = currentUserId
                            , channelId = channelId
                            , threadRoute = NoThreadWithMaybeMessage Nothing
                            , showMembersTab = HideChannelSettings
                            , channelsVisible = ChannelsHiddenOnMobile
                            , overlay = Nothing
                            }
                        )
                        []
                        (GuildIcon.userView
                            (NewMessageForUser count)
                            (SeqDict.get otherUserId localUser.slackUsers |> Maybe.andThen .icon)
                            (User.slackUserColor localUser otherUserId)
                        )

                Nothing ->
                    Ui.none
    in
    case route of
        SlackDmRoute dmRoute ->
            if dmRoute.channelId == channelId then
                Ui.none

            else
                dmIcon

        _ ->
            dmIcon


slackDmHasNotifications :
    LocalUser
    -> Slack.Id Slack.DmChannelId
    -> SlackFrontendDmChannel
    -> Maybe ( Slack.Id Slack.UserId, OneOrGreater )
slackDmHasNotifications localUser channelId dmChannel =
    case slackDmCurrentUserId localUser dmChannel of
        Just currentUserId ->
            case slackDmNotification localUser currentUserId channelId dmChannel of
                NewMessageForUser count ->
                    Just ( currentUserId, count )

                NewMessage _ ->
                    Nothing

                NoNotification ->
                    Nothing

        Nothing ->
            Nothing


{-| Every unread message in a DM is for the user, so it shows as red. Partially muting the DM or
one of its threads turns its messages into a white dot instead, and fully muting it hides them.
-}
slackDmNotification :
    LocalUser
    -> Slack.Id Slack.UserId
    -> Slack.Id Slack.DmChannelId
    -> SlackFrontendDmChannel
    -> ChannelNotificationType
slackDmNotification localUser currentUserId channelId dmChannel =
    let
        guildOrDmId : AnyGuildOrDmId
        guildOrDmId =
            SlackGuildOrDmId (SlackGuildOrDmId_Dm { currentUserId = currentUserId, channelId = channelId })

        muteSettings : MuteSettings.Model
        muteSettings =
            localUser.user.muteSettings
    in
    SeqDict.foldl
        (\threadId thread counts ->
            ( MuteSettings.isSlackDmMuted muteSettings channelId (ViewThread threadId)
            , newMessageCount (SeqDict.get ( guildOrDmId, threadId ) localUser.user.lastViewedThreadMessage) thread
            )
                :: counts
        )
        [ ( MuteSettings.isSlackDmMuted muteSettings channelId NoThread
          , newMessageCount (SeqDict.get guildOrDmId localUser.user.lastViewedMessage) dmChannel
          )
        ]
        dmChannel.threads
        |> dmNotification


dmNotification : List ( IsMuted, Int ) -> ChannelNotificationType
dmNotification counts =
    let
        { red, white } =
            List.foldl
                (\( isMuted, count ) total ->
                    case isMuted of
                        IsNotMuted ->
                            { total | red = total.red + count }

                        IsPartiallyMuted ->
                            { total | white = total.white + count }

                        IsFullyMuted ->
                            total
                )
                { red = 0, white = 0 }
                counts
    in
    case OneOrGreater.fromInt red of
        Just red2 ->
            NewMessageForUser red2

        Nothing ->
            case OneOrGreater.fromInt white of
                Just white2 ->
                    NewMessage white2

                Nothing ->
                    NoNotification


{-| Find the linked Slack user that is a member of this Slack DM channel (i.e. "us").
-}
slackDmCurrentUserId : LocalUser -> SlackFrontendDmChannel -> Maybe (Slack.Id Slack.UserId)
slackDmCurrentUserId localUser dmChannel =
    List.Extra.find (\userId -> SeqDict.member userId localUser.linkedSlackUsers) (NonemptySet.toList dmChannel.members)


slackWorkspaceCurrentUserId : LocalUser -> Slack.Id Slack.TeamId -> Maybe (Slack.Id Slack.UserId)
slackWorkspaceCurrentUserId localUser teamId =
    SeqDict.filter (\_ linkedTeamId -> linkedTeamId == teamId) localUser.linkedSlackUsers |> SeqDict.keys |> List.head


{-| Find the linked Discord user that is a member of this Discord guild (i.e. "us").
-}
discordGuildCurrentUserId : LocalUser -> DiscordFrontendGuild -> Maybe (Discord.Id Discord.UserId)
discordGuildCurrentUserId localUser guild =
    SeqDict.filter
        (\linkedUserId _ ->
            MembersAndOwner.isMember linkedUserId guild.membersAndOwner /= IsNotMember
        )
        (LinkedAndOtherDiscordUsers.linkedUsers localUser.discordUsers)
        |> SeqDict.keys
        |> List.head


discordGuildIcon : LocalUser -> Route -> Discord.Id Discord.GuildId -> DiscordFrontendGuild -> Element FrontendMsg_
discordGuildIcon localUser route guildId guild =
    case discordGuildCurrentUserId localUser guild of
        Just discordUserId ->
            elLinkButton
                (Dom.id ("guild_openDiscordGuild_" ++ Discord.idToString guildId))
                (discordGuildRoute localUser discordUserId guildId guild)
                []
                (GuildIcon.view
                    (case route of
                        DiscordGuildRoute data ->
                            if data.guildId == guildId then
                                GuildIcon.IsSelected

                            else
                                discordGuildHasNotifications discordUserId localUser.user guildId guild
                                    |> GuildIcon.Normal

                        _ ->
                            discordGuildHasNotifications discordUserId localUser.user guildId guild |> GuildIcon.Normal
                    )
                    guild
                )

        Nothing ->
            Ui.none


guildIcon : LocalUser -> Route -> Id GuildId -> FrontendGuild -> Element FrontendMsg_
guildIcon localUser route guildId guild =
    elLinkButton
        (Dom.id ("guild_openGuild_" ++ Id.toString guildId))
        (guildRoute localUser guildId guild)
        []
        (GuildIcon.view
            (case route of
                GuildRoute a _ _ _ ->
                    if a == guildId then
                        GuildIcon.IsSelected

                    else
                        guildHasNotifications localUser.user guildId guild
                            |> GuildIcon.Normal

                _ ->
                    guildHasNotifications localUser.user guildId guild |> GuildIcon.Normal
            )
            guild
        )


guildRoute : LocalUser -> Id GuildId -> FrontendGuild -> Route
guildRoute localUser guildId guild =
    GuildRoute
        guildId
        (case SeqDict.get guildId localUser.user.lastChannelViewed of
            Just ( channelId, threadRoute ) ->
                ChannelRoute
                    channelId
                    (case threadRoute of
                        ViewThread threadId ->
                            ViewThreadWithFriends threadId Nothing HideChannelSettings

                        NoThread ->
                            NoThreadWithFriends Nothing HideChannelSettings
                    )
                    Nothing

            Nothing ->
                ChannelRoute
                    (LocalState.announcementChannel guild)
                    (NoThreadWithFriends Nothing HideChannelSettings)
                    Nothing
        )
        ChannelsVisibleOnMobile
        Nothing


discordGuildRoute : LocalUser -> Discord.Id Discord.UserId -> Discord.Id Discord.GuildId -> DiscordFrontendGuild -> Route
discordGuildRoute localUser discordUserId guildId guild =
    { currentDiscordUserId = discordUserId
    , guildId = guildId
    , channelRoute =
        case SeqDict.get guildId localUser.user.lastDiscordChannelViewed of
            Just ( channelId, threadRoute ) ->
                DiscordChannel_ChannelRoute
                    channelId
                    (case threadRoute of
                        ViewThread threadId ->
                            ViewThreadWithFriends threadId Nothing HideChannelSettings

                        NoThread ->
                            NoThreadWithFriends Nothing HideChannelSettings
                    )
                    Nothing

            Nothing ->
                DiscordChannel_ChannelRoute
                    (LocalState.discordAnnouncementChannel guild)
                    (NoThreadWithFriends Nothing HideChannelSettings)
                    Nothing
    , channelsVisible = ChannelsVisibleOnMobile
    , overlay = Nothing
    }
        |> DiscordGuildRoute


{-| Opens the channel last viewed in the workspace, or its first channel if that one is gone. Nothing
when the workspace has no channels we can see.
-}
slackWorkspaceRoute : LocalUser -> Slack.Id Slack.UserId -> Slack.Id Slack.TeamId -> SlackFrontendWorkspace -> Maybe Route
slackWorkspaceRoute localUser slackUserId teamId workspace =
    let
        lastViewed : Maybe ( Slack.Id Slack.ChannelId, ThreadRouteWithMaybeMessage )
        lastViewed =
            case SeqDict.get teamId localUser.user.lastSlackChannelViewed of
                Just ( channelId, threadRoute ) ->
                    if SeqDict.member channelId workspace.channels then
                        Just
                            ( channelId
                            , case threadRoute of
                                ViewThread threadId ->
                                    ViewThreadWithMaybeMessage threadId Nothing

                                NoThread ->
                                    NoThreadWithMaybeMessage Nothing
                            )

                    else
                        Nothing

                Nothing ->
                    Nothing

        targetChannel : Maybe ( Slack.Id Slack.ChannelId, ThreadRouteWithMaybeMessage )
        targetChannel =
            case lastViewed of
                Just _ ->
                    lastViewed

                Nothing ->
                    LocalState.slackAnnouncementChannel workspace
                        |> Maybe.map (\channelId -> ( channelId, NoThreadWithMaybeMessage Nothing ))
    in
    case targetChannel of
        Just ( channelId, threadRoute ) ->
            { currentSlackUserId = slackUserId
            , teamId = teamId
            , channelRoute = SlackChannel_ChannelRoute channelId threadRoute HideChannelSettings
            , channelsVisible = ChannelsVisibleOnMobile
            , overlay = Nothing
            }
                |> SlackWorkspaceRoute
                |> Just

        Nothing ->
            Nothing


dmGuildIcon : Route -> LocalUser -> Id UserId -> FrontendDmChannel -> Element FrontendMsg_
dmGuildIcon route localUser otherUserId dmChannel =
    let
        dmIcon =
            case dmHasNotifications localUser.user otherUserId dmChannel of
                Just count ->
                    elLinkButton
                        (Dom.id ("guildsColumn_openDm_" ++ Id.toString otherUserId))
                        (DmRoute
                            { channelId = DmChannelId.fromUserIds localUser.session.userId otherUserId
                            , threadRoute = NoThreadWithFriends Nothing HideChannelSettings
                            , tab = Nothing
                            , channelsVisible = ChannelsHiddenOnMobile
                            , overlay = Nothing
                            }
                        )
                        []
                        (case User.getUser otherUserId localUser of
                            Just otherUser ->
                                GuildIcon.userView (NewMessageForUser count) otherUser.icon otherUser.color

                            Nothing ->
                                GuildIcon.userView (NewMessageForUser count) Nothing RichText.defaultColor
                        )

                Nothing ->
                    Ui.none
    in
    case route of
        DmRoute dmRoute ->
            if Just otherUserId == DmChannelId.otherUserId localUser.session.userId dmRoute.channelId then
                Ui.none

            else
                dmIcon

        _ ->
            dmIcon


discordDmGuildIcon :
    Route
    -> LocalUser
    -> Discord.Id Discord.PrivateChannelId
    -> DiscordFrontendDmChannel
    -> Element FrontendMsg_
discordDmGuildIcon route localUser channelId dmChannel =
    let
        dmIcon =
            case discordDmHasNotifications localUser channelId dmChannel of
                Just ( currentUserId, count ) ->
                    let
                        userId : Discord.Id Discord.UserId
                        userId =
                            NonemptyDict.remove currentUserId dmChannel.members
                                |> SeqDict.keys
                                |> List.head
                                |> Maybe.withDefault currentUserId

                        maybeIcon : Maybe FileHash
                        maybeIcon =
                            User.getDiscordUser userId localUser |> Maybe.andThen .icon
                    in
                    elLinkButton
                        (Dom.id ("guildsColumn_openDiscordDm_" ++ Discord.idToString channelId))
                        (DiscordDmRoute
                            { currentDiscordUserId = currentUserId
                            , channelId = channelId
                            , viewingMessage = Nothing
                            , showMembersTab = HideChannelSettings
                            , tab = Nothing
                            , channelsVisible = ChannelsHiddenOnMobile
                            , overlay = Nothing
                            }
                        )
                        []
                        (GuildIcon.discordUserView (NewMessageForUser count) maybeIcon userId)

                Nothing ->
                    Ui.none
    in
    case route of
        DiscordDmRoute dmRoute ->
            if dmRoute.channelId == channelId then
                Ui.none

            else
                dmIcon

        _ ->
            dmIcon


discordDmHasNotifications :
    LocalUser
    -> Discord.Id Discord.PrivateChannelId
    -> DiscordFrontendDmChannel
    -> Maybe ( Discord.Id Discord.UserId, OneOrGreater )
discordDmHasNotifications localUser channelId dmChannel =
    case discordDmCurrentUserId localUser dmChannel of
        Just currentUserId ->
            case discordDmNotification localUser currentUserId channelId dmChannel of
                NewMessageForUser count ->
                    Just ( currentUserId, count )

                NewMessage _ ->
                    Nothing

                NoNotification ->
                    Nothing

        Nothing ->
            Nothing


{-| Every unread message in a DM is for the user, so it shows as red. Partially muting the DM
turns that into a white dot instead, and fully muting it hides it.
-}
discordDmNotification :
    LocalUser
    -> Discord.Id Discord.UserId
    -> Discord.Id Discord.PrivateChannelId
    -> DiscordFrontendDmChannel
    -> ChannelNotificationType
discordDmNotification localUser currentUserId channelId dmChannel =
    dmNotification
        [ ( MuteSettings.isDiscordDmMuted localUser.user.muteSettings channelId
          , newMessageCount
                (SeqDict.get
                    (DiscordGuildOrDmId (DiscordGuildOrDmId_Dm { currentUserId = currentUserId, channelId = channelId }))
                    localUser.user.lastViewedMessage
                )
                dmChannel
          )
        ]


{-| Find the linked Discord user that is a member of this Discord DM channel (i.e. "us").
-}
discordDmCurrentUserId : LocalUser -> DiscordFrontendDmChannel -> Maybe (Discord.Id Discord.UserId)
discordDmCurrentUserId localUser dmChannel =
    List.Extra.findMap
        (\( userId, _ ) ->
            if NonemptyDict.member userId dmChannel.members then
                Just userId

            else
                Nothing
        )
        (SeqDict.toList (LinkedAndOtherDiscordUsers.linkedUsers localUser.discordUsers))


dmHasNotifications : FrontendCurrentUser -> Id UserId -> FrontendDmChannel -> Maybe OneOrGreater
dmHasNotifications currentUser otherUserId dmChannel =
    channelNewMessageCount (GuildOrDmId (GuildOrDmId_Dm { otherUserId = otherUserId })) currentUser dmChannel |> OneOrGreater.fromInt


{-| In the case of a channel, it's just the channel, not the threads it contains. A fully muted
channel or thread never shows a notification, not even for a direct mention. A partially
muted one only shows the red ones.
-}
channelOrThreadHasNotifications :
    IsMuted
    -> Maybe (NonemptyDict ( channelId, ThreadRoute ) OneOrGreater)
    -> Bool
    -> channelId
    -> ThreadRoute
    -> Maybe (Id messageId)
    -> { a | messages : MessageArray messageId userId channelId }
    -> ChannelNotificationType
channelOrThreadHasNotifications isMuted maybeDirectMentions notifyOnAllMessages channelId threadRoute maybeLastViewed channel =
    case isMuted of
        IsFullyMuted ->
            NoNotification

        IsPartiallyMuted ->
            channelOrThreadHasNotificationsHelper
                maybeDirectMentions
                notifyOnAllMessages
                channelId
                threadRoute
                maybeLastViewed
                channel
                |> hideNewMessage

        IsNotMuted ->
            channelOrThreadHasNotificationsHelper
                maybeDirectMentions
                notifyOnAllMessages
                channelId
                threadRoute
                maybeLastViewed
                channel


hideNewMessage : ChannelNotificationType -> ChannelNotificationType
hideNewMessage notification =
    case notification of
        NoNotification ->
            NoNotification

        NewMessage _ ->
            NoNotification

        NewMessageForUser _ ->
            notification


channelOrThreadHasNotificationsHelper :
    Maybe (NonemptyDict ( channelId, ThreadRoute ) OneOrGreater)
    -> Bool
    -> channelId
    -> ThreadRoute
    -> Maybe (Id messageId)
    -> { a | messages : MessageArray messageId userId channelId }
    -> ChannelNotificationType
channelOrThreadHasNotificationsHelper maybeDirectMentions notifyOnAllMessages channelId threadRoute maybeLastViewed channel =
    if notifyOnAllMessages then
        case newMessageCount maybeLastViewed channel |> OneOrGreater.fromInt of
            Just count ->
                NewMessageForUser count

            Nothing ->
                NoNotification

    else
        case Maybe.andThen (NonemptyDict.get ( channelId, threadRoute )) maybeDirectMentions of
            Just count ->
                NewMessageForUser count

            Nothing ->
                case newMessageCount maybeLastViewed channel |> OneOrGreater.fromInt of
                    Just count ->
                        NewMessage count

                    Nothing ->
                        NoNotification


newMessageCount : Maybe (Id messageId) -> { b | messages : MessageArray messageId userId channelId } -> Int
newMessageCount maybeLastViewed channel =
    case maybeLastViewed of
        Just lastViewed ->
            -- The last viewed message can end up past the newest message this tab has, and a negative
            -- count would cancel out other conversations' unread messages wherever counts are added up.
            MessageArray.length channel.messages - 1 - Id.toInt lastViewed |> max 0

        Nothing ->
            MessageArray.length channel.messages


channelNewMessageCount :
    AnyGuildOrDmId
    -> FrontendCurrentUser
    ->
        { b
            | messages : MessageArray ChannelMessageId userId channelId
            , threads : SeqDict (Id ChannelMessageId) { c | messages : MessageArray ThreadMessageId userId channelId }
        }
    -> Int
channelNewMessageCount guildOrDmId currentUser channel =
    SeqDict.foldl
        (\threadId thread count ->
            newMessageCount
                (SeqDict.get ( guildOrDmId, threadId ) currentUser.lastViewedThreadMessage)
                thread
                + count
        )
        (newMessageCount (SeqDict.get guildOrDmId currentUser.lastViewedMessage) channel)
        channel.threads


{-| The unread message count of every channel and thread in the guild, next to how muted it is.
-}
guildNewMessageCounts : FrontendCurrentUser -> Id GuildId -> FrontendGuild -> List ( IsMuted, Int )
guildNewMessageCounts currentUser guildId guild =
    SeqDict.foldl
        (\channelId channel counts ->
            let
                guildOrDmId : AnyGuildOrDmId
                guildOrDmId =
                    GuildOrDmId (GuildOrDmId_Guild { guildId = guildId, channelId = channelId })
            in
            SeqDict.foldl
                (\threadId thread counts2 ->
                    ( MuteSettings.isChannelMuted currentUser.muteSettings guildId channelId (ViewThread threadId)
                    , newMessageCount (SeqDict.get ( guildOrDmId, threadId ) currentUser.lastViewedThreadMessage) thread
                    )
                        :: counts2
                )
                (( MuteSettings.isChannelMuted currentUser.muteSettings guildId channelId NoThread
                 , newMessageCount (SeqDict.get guildOrDmId currentUser.lastViewedMessage) channel
                 )
                    :: counts
                )
                channel.threads
        )
        []
        guild.channels


{-| Muted channels and threads (partially or fully) are left out, so that a guild the user has
muted parts of doesn't light up its icon for messages they said they don't want to hear about.
-}
discordGuildNewMessageCount :
    Discord.Id Discord.UserId
    -> FrontendCurrentUser
    -> Discord.Id Discord.GuildId
    -> DiscordFrontendGuild
    -> Int
discordGuildNewMessageCount currentDiscordUserId currentUser guildId guild =
    SeqDict.foldl
        (\channelId channel count ->
            let
                guildOrDmId : AnyGuildOrDmId
                guildOrDmId =
                    DiscordGuildOrDmId (DiscordGuildOrDmId_Guild { currentUserId = currentDiscordUserId, guildId = guildId, channelId = channelId })
            in
            SeqDict.foldl
                (\threadId thread count2 ->
                    case MuteSettings.isDiscordChannelMuted currentUser.muteSettings guildId channelId (ViewThread threadId) of
                        IsNotMuted ->
                            count2
                                + newMessageCount
                                    (SeqDict.get ( guildOrDmId, threadId ) currentUser.lastViewedThreadMessage)
                                    thread

                        IsPartiallyMuted ->
                            count2

                        IsFullyMuted ->
                            count2
                )
                (case MuteSettings.isDiscordChannelMuted currentUser.muteSettings guildId channelId NoThread of
                    IsNotMuted ->
                        count + newMessageCount (SeqDict.get guildOrDmId currentUser.lastViewedMessage) channel

                    IsPartiallyMuted ->
                        count

                    IsFullyMuted ->
                        count
                )
                channel.threads
        )
        0
        guild.channels


guildHasNotifications : FrontendCurrentUser -> Id GuildId -> FrontendGuild -> ChannelNotificationType
guildHasNotifications currentUser guildId guild =
    if MuteSettings.hidesRedDot (MuteSettings.isGuildSpecificallyMute currentUser.muteSettings guildId) then
        NoNotification

    else
        let
            counts : List ( IsMuted, Int )
            counts =
                guildNewMessageCounts currentUser guildId guild
        in
        if SeqSet.member guildId currentUser.notifyOnAllMessages then
            case
                List.foldl
                    (\( isMuted, count ) total ->
                        if MuteSettings.hidesRedDot isMuted then
                            total

                        else
                            total + count
                    )
                    0
                    counts
                    |> OneOrGreater.fromInt
            of
                Just count ->
                    NewMessageForUser count

                Nothing ->
                    NoNotification

        else
            case unmutedDirectMentions currentUser guildId (SeqDict.get guildId currentUser.directMentions) of
                Just count ->
                    NewMessageForUser count

                Nothing ->
                    case
                        List.foldl
                            (\( isMuted, count ) total ->
                                if MuteSettings.hidesWhiteDot isMuted then
                                    total

                                else
                                    total + count
                            )
                            0
                            counts
                            |> OneOrGreater.fromInt
                    of
                        Just count ->
                            NewMessage count

                        Nothing ->
                            NoNotification


{-| How many unread messages are announced with a red circle in the guild column, i.e.
direct mentions, DMs and guilds the user asked to hear about every message in. Messages
that only get the plain white circle are left out, as are muted guilds, channels and
threads. This is what the app icon badge shows (see Ports.setAppBadge).
-}
unreadNotificationCount : LocalState -> Int
unreadNotificationCount local =
    let
        currentUser : FrontendCurrentUser
        currentUser =
            local.localUser.user

        dmCount : Int
        dmCount =
            SeqDict.foldl
                (\otherUserId dmChannel total ->
                    case dmHasNotifications currentUser otherUserId dmChannel of
                        Just count ->
                            total + OneOrGreater.toInt count

                        Nothing ->
                            total
                )
                0
                local.dmChannels

        discordDmCount : Int
        discordDmCount =
            SeqDict.foldl
                (\channelId dmChannel total ->
                    case discordDmHasNotifications local.localUser channelId dmChannel of
                        Just ( _, count ) ->
                            total + OneOrGreater.toInt count

                        Nothing ->
                            total
                )
                0
                local.discordDmChannels

        guildCount : Int
        guildCount =
            SeqDict.foldl
                (\guildId guild total ->
                    total + redNotificationCount (guildHasNotifications currentUser guildId guild)
                )
                0
                local.guilds

        discordGuildCount : Int
        discordGuildCount =
            SeqDict.foldl
                (\guildId guild total ->
                    case discordGuildCurrentUserId local.localUser guild of
                        Just currentDiscordUserId ->
                            total
                                + redNotificationCount
                                    (discordGuildHasNotifications currentDiscordUserId currentUser guildId guild)

                        Nothing ->
                            total
                )
                0
                local.discordGuilds

        slackDmCount : Int
        slackDmCount =
            SeqDict.foldl
                (\channelId dmChannel total ->
                    case slackDmHasNotifications local.localUser channelId dmChannel of
                        Just ( _, count ) ->
                            total + OneOrGreater.toInt count

                        Nothing ->
                            total
                )
                0
                local.slackDmChannels

        slackWorkspaceCount : Int
        slackWorkspaceCount =
            SeqDict.foldl
                (\teamId workspace total ->
                    case slackWorkspaceCurrentUserId local.localUser teamId of
                        Just currentSlackUserId ->
                            total + redNotificationCount (slackWorkspaceHasNotifications currentSlackUserId currentUser teamId workspace)

                        Nothing ->
                            total
                )
                0
                local.slackWorkspaces
    in
    dmCount + discordDmCount + guildCount + discordGuildCount + slackDmCount + slackWorkspaceCount


canChangeUnreadNotificationCount : LocalChange -> Bool
canChangeUnreadNotificationCount change =
    case change of
        Local_Invalid ->
            False

        Local_Admin _ ->
            True

        Local_SendMessage _ _ _ _ _ _ _ ->
            True

        Local_Discord_SendMessage _ _ _ _ _ _ ->
            True

        Local_Slack_SendMessage _ _ _ _ _ _ ->
            True

        Local_Slack_UnlinkUser _ ->
            True

        Local_Slack_ReloadUser _ ->
            True

        Local_NewChannel _ _ _ _ ->
            True

        Local_EditChannel _ _ _ _ ->
            False

        Local_DeleteChannel _ _ ->
            True

        Local_EditGuildName _ _ ->
            False

        Local_DeleteGuild _ ->
            True

        Local_LeaveGuild _ ->
            True

        Local_NewInviteLink _ _ _ ->
            False

        Local_DeleteInviteLink _ _ ->
            False

        Local_BanMember _ _ ->
            True

        Local_NewGuild _ _ _ ->
            True

        -- Typing is recorded on the channel rather than as a message. This is the change
        -- the badge was being recomputed for on nearly every keystroke.
        Local_MemberTyping _ _ ->
            False

        Local_AddReactionEmoji _ _ _ ->
            False

        Local_RemoveReactionEmoji _ _ _ ->
            False

        Local_SendEditMessage _ _ _ _ _ _ ->
            False

        Local_Discord_SendEditGuildMessage _ _ _ _ _ _ _ ->
            False

        Local_Discord_SendEditDmMessage _ _ _ _ _ ->
            False

        Local_Slack_SendEditMessage _ _ _ _ _ ->
            False

        Local_MemberEditTyping _ _ _ ->
            False

        Local_SetLastViewed _ _ ->
            True

        -- The message is replaced with a DeletedMessage rather than dropped, so the
        -- channel is still the same number of messages long.
        Local_DeleteMessage _ _ ->
            False

        Local_CurrentlyViewing _ _ ->
            True

        Local_SetName _ ->
            False

        -- Loading fills in messages that were already being counted but weren't held in
        -- memory. MessageArray.setMany ignores anything outside the range the array
        -- already spans, so the number of messages can't move.
        Local_LoadChannelMessages _ _ _ ->
            False

        Local_LoadThreadMessages _ _ _ _ ->
            False

        Local_Discord_LoadChannelMessages _ _ _ ->
            False

        Local_Slack_LoadChannelMessages _ _ _ ->
            False

        Local_Slack_LoadThreadMessages _ _ _ _ ->
            False

        Local_Discord_LoadThreadMessages _ _ _ _ ->
            False

        Local_SetGuildNotificationLevel _ _ ->
            True

        Local_SetDiscordGuildNotificationLevel _ _ _ ->
            True

        Local_SetNotificationMode _ ->
            False

        Local_ExpandUserOptionSection _ _ ->
            False

        Local_CollapseUserOptionSection _ ->
            False

        Local_SetSheepGameQuestions _ ->
            False

        Local_SetEmailNotifications _ ->
            False

        Local_SetEmbedVisibility _ ->
            False

        Local_SetDeletedMessageVisibility _ ->
            False

        Local_ScheduleAccountDeletion _ ->
            False

        Local_CancelAccountDeletion ->
            False

        Local_RegisterPushSubscription _ _ ->
            False

        Local_TextEditor _ ->
            False

        -- Which Discord users are linked decides which Discord guilds and DMs are ours to
        -- count in the first place.
        Local_UnlinkDiscordUser _ ->
            True

        Local_StartReloadingDiscordUser _ _ ->
            True

        Local_LinkDiscordAcknowledgementIsChecked _ ->
            False

        Local_LinkSlackAcknowledgementIsChecked _ ->
            False

        Local_SetDomainWhitelist _ _ ->
            False

        Local_SetEmojiSkinTone _ ->
            False

        Local_SetUserColor _ ->
            False

        Local_AddCustomEmojisAndStickersToUser _ _ ->
            False

        Local_VoiceChatChange _ ->
            True

        -- Starting a match posts a message.
        Local_Game _ _ ->
            True

        -- A drawing hangs off a message or a date divider without adding one.
        Local_Drawing _ _ _ ->
            False

        Local_SetMuteChannel _ _ _ ->
            True

        Local_SetMuteThread _ _ _ _ ->
            True

        Local_SetMuteDiscordChannel _ _ _ _ ->
            True

        Local_SetMuteDiscordThread _ _ _ _ _ ->
            True

        Local_SetMuteGuild _ _ ->
            True

        Local_SetMuteDiscordGuild _ _ _ ->
            True

        Local_SetSlackWorkspaceNotificationLevel _ _ _ ->
            True

        Local_SetMuteSlackWorkspace _ _ _ ->
            True

        Local_SetMuteSlackChannel _ _ _ _ ->
            True

        Local_SetMuteSlackThread _ _ _ _ _ ->
            True

        Local_SetMuteDiscordDm _ _ _ ->
            True

        Local_SetMuteSlackDm _ _ _ ->
            True

        Local_SetMuteSlackDmThread _ _ _ _ ->
            True

        Local_RequestE2ee _ ->
            False

        Local_DeclineE2eeRequestAsInitiator _ ->
            False

        Local_DeclineE2eeRequest _ ->
            False

        Local_SetPublicKey _ _ ->
            False

        Local_EncryptOldMessages _ _ ->
            False

        Local_DisableE2ee _ _ ->
            False

        Local_DecryptOldMessages _ _ _ ->
            False

        Local_SetE2eeRisksAccepted _ ->
            False

        Local_SetGuildOrder _ ->
            False

        Local_AcceptE2ee _ _ _ ->
            False

        Local_SendEncryptedMessage _ _ _ _ _ _ ->
            True

        Local_SendEncryptedEditMessage _ _ _ _ _ ->
            False


redNotificationCount : ChannelNotificationType -> Int
redNotificationCount notification =
    case notification of
        NoNotification ->
            0

        NewMessage _ ->
            0

        NewMessageForUser count ->
            OneOrGreater.toInt count


{-| Mentions in fully muted channels and threads don't count, the same way their messages don't.
-}
unmutedDirectMentions :
    FrontendCurrentUser
    -> Id GuildId
    -> Maybe (NonemptyDict ( Id ChannelId, ThreadRoute ) OneOrGreater)
    -> Maybe OneOrGreater
unmutedDirectMentions currentUser guildId maybeDirectMentions =
    case maybeDirectMentions of
        Just directMentions ->
            SeqDict.foldl
                (\( channelId, threadRoute ) count total ->
                    if MuteSettings.hidesRedDot (MuteSettings.isChannelMuted currentUser.muteSettings guildId channelId threadRoute) then
                        total

                    else
                        case total of
                            Just total2 ->
                                OneOrGreater.plus count total2 |> Just

                            Nothing ->
                                Just count
                )
                Nothing
                (NonemptyDict.toSeqDict directMentions)

        Nothing ->
            Nothing


{-| Mentions in fully muted Discord channels and threads don't count, the same way their messages
don't.

Neither do mentions in channels and threads the guild no longer has. A mention is only
cleared by opening where it was written, so one left behind in a deleted forum post, a
deleted channel, or a channel the user can no longer see would otherwise stay forever.

-}
unmutedDiscordDirectMentions :
    FrontendCurrentUser
    -> Discord.Id Discord.GuildId
    -> DiscordFrontendGuild
    -> Maybe (NonemptyDict ( Discord.Id Discord.ChannelId, ThreadRoute ) OneOrGreater)
    -> Maybe OneOrGreater
unmutedDiscordDirectMentions currentUser guildId guild maybeDirectMentions =
    case maybeDirectMentions of
        Just directMentions ->
            SeqDict.foldl
                (\( channelId, threadRoute ) count total ->
                    if MuteSettings.hidesRedDot (MuteSettings.isDiscordChannelMuted currentUser.muteSettings guildId channelId threadRoute) then
                        total

                    else if
                        case ( SeqDict.get channelId guild.channels, threadRoute ) of
                            ( Just _, NoThread ) ->
                                False

                            ( Just channel, ViewThread threadId ) ->
                                not (SeqDict.member threadId channel.threads)

                            ( Nothing, _ ) ->
                                True
                    then
                        total

                    else
                        case total of
                            Just total2 ->
                                OneOrGreater.plus count total2 |> Just

                            Nothing ->
                                Just count
                )
                Nothing
                (NonemptyDict.toSeqDict directMentions)

        Nothing ->
            Nothing


discordGuildHasNotifications :
    Discord.Id Discord.UserId
    -> FrontendCurrentUser
    -> Discord.Id Discord.GuildId
    -> DiscordFrontendGuild
    -> ChannelNotificationType
discordGuildHasNotifications currentDiscordUserId currentUser guildId guild =
    --if SeqSet.member guildId currentUser.notifyOnAllMessages then
    --    case guildNewMessageCount currentUser guildId guild |> OneOrGreater.fromInt of
    --        Just count ->
    --            NewMessageForUser count
    --
    --        Nothing ->
    --            NoNotification
    --
    --else
    if MuteSettings.hidesRedDot (MuteSettings.isDiscordGuildSpecificallyMute currentUser.muteSettings guildId) then
        NoNotification

    else
        case unmutedDiscordDirectMentions currentUser guildId guild (SeqDict.get guildId currentUser.discordDirectMentions) of
            Just count ->
                NewMessageForUser count

            Nothing ->
                case discordGuildNewMessageCount currentDiscordUserId currentUser guildId guild |> OneOrGreater.fromInt of
                    Just count ->
                        NewMessage count

                    Nothing ->
                        NoNotification


elLinkButton : HtmlId -> Route -> List (Ui.Attribute FrontendMsg_) -> Element FrontendMsg_ -> Element FrontendMsg_
elLinkButton htmlId route attributes content =
    MyUi.elButton htmlId (PressedLink route) attributes content


rowLinkButton : HtmlId -> Route -> List (Ui.Attribute FrontendMsg_) -> List (Element FrontendMsg_) -> Element FrontendMsg_
rowLinkButton htmlId route attributes content =
    MyUi.rowButton htmlId (PressedLink route) attributes content
