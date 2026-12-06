module ChannelHeader exposing
    ( channel
    , channelHeader
    , chattingWithYourself
    , discordChannel
    , discordThread
    , drawingCanUndoOrRedo
    , e2eeRequestDot
    , headerBackButton
    , showDmSettingsRedDot
    , slackChannel
    , startDrawingText
    , thread
    , zoomInText
    , zoomOutText
    )

import Call exposing (CallId(..))
import ChannelDescription
import ChannelName exposing (ChannelName)
import DmChannel
import DmChannelId
import Drawing exposing (Model(..))
import Effect.Browser.Dom as Dom exposing (HtmlId)
import Encryption
import Game
import Html.Attributes
import Icons
import Id exposing (AnyGuildOrDmId(..), ChannelMessageId, DiscordGuildOrDmId(..), GuildOrDmId(..), Id, SlackGuildOrDmId(..), ThreadRoute(..), ThreadRouteWithMessage(..), UserId, Viewing_DiscordDmId)
import LinkedAndOtherDiscordUsers
import LocalState exposing (LocalState)
import Message
import MessageArray exposing (MessageArray)
import MyUi
import NonemptyDict
import PersonName
import Route exposing (ChannelRoute(..), DiscordChannelRoute(..), Route(..), ShowChannelSettings(..))
import SeqDict exposing (SeqDict)
import Thread
import Types exposing (FrontendMsg_(..), LoadedFrontend, LoggedIn2)
import Ui exposing (Element)
import Ui.Anim
import Ui.Font
import Ui.Lazy
import User exposing (LocalUser)
import UserSession exposing (ChannelHeaderTab(..))


startDrawingText : String
startDrawingText =
    "Start drawing!"


zoomInText : String
zoomInText =
    "Zoom in"


zoomOutText : String
zoomOutText =
    "Zoom out"


showDmSettingsRedDot : Id UserId -> LocalState -> LoggedIn2 -> Bool
showDmSettingsRedDot otherUserId local loggedIn =
    case SeqDict.get otherUserId local.dmChannels of
        Just dmChannel ->
            case dmChannel.e2ee of
                DmChannel.E2eeRequestedBy ( requestedBy, _ ) ->
                    requestedBy /= local.localUser.session.userId

                DmChannel.E2eeDeclinedBy declinedBy ->
                    declinedBy /= local.localUser.session.userId

                DmChannel.E2eeDisabled _ ->
                    False

                DmChannel.E2eeEnabled data ->
                    not (Encryption.hasKey (DmChannel.currentKeyVersion data) otherUserId loggedIn.e2eeKeysOnThisDevice)

        Nothing ->
            False


channel : Bool -> String -> GuildOrDmId -> LocalState -> LoggedIn2 -> LoadedFrontend -> Element FrontendMsg_
channel isMobile name guildOrDmIdNoThread local loggedIn model =
    let
        currentChannelHeaderTab : Maybe ChannelHeaderTab
        currentChannelHeaderTab =
            Route.toChannelHeaderTab model.route
    in
    channelHeader
        isMobile
        (case guildOrDmIdNoThread of
            GuildOrDmId_Dm { otherUserId } ->
                if otherUserId == local.localUser.session.userId then
                    privateChatWithYourself
                        isMobile
                        model.route
                        (showDmSettingsRedDot otherUserId local loggedIn)
                        currentChannelHeaderTab
                        local

                else
                    privateChatWith
                        isMobile
                        model.route
                        (showDmSettingsRedDot otherUserId local loggedIn)
                        currentChannelHeaderTab
                        otherUserId
                        local
                        name

            GuildOrDmId_Guild { guildId, channelId } ->
                Ui.row
                    [ Ui.spacing 2, Ui.clipWithEllipsis, Ui.height Ui.fill ]
                    [ channelHeaderTabRow
                        isMobile
                        (Dom.id "guild_openChannelDescription")
                        ChannelHeaderTab_ChannelDescription
                        currentChannelHeaderTab
                        False
                        [ Ui.el [ MyUi.noShrinking, Ui.width Ui.shrink ] (Ui.html Icons.hashtag)
                        , Ui.text name
                        ]
                    , Ui.row
                        [ Ui.width Ui.shrink, Ui.alignRight, Ui.height Ui.fill ]
                        [ callTab
                            isMobile
                            (Route.toChannelHeaderTab model.route)
                            (GuildRoomId { guildId = guildId, channelId = channelId })
                            local.localUser
                            local.calls
                        , Ui.Lazy.lazy2 gameButton isMobile currentChannelHeaderTab
                        , drawingTab isMobile currentChannelHeaderTab False
                        , channelSettingsTab isMobile model.route |> Maybe.withDefault Ui.none
                        ]
                    ]
        )
        (tabBodyView isMobile local loggedIn model)


thread : Bool -> String -> String -> GuildOrDmId -> LocalState -> LoggedIn2 -> LoadedFrontend -> Element FrontendMsg_
thread isMobile name threadName guildOrDmIdNoThread local loggedIn model =
    channelHeader
        isMobile
        (case guildOrDmIdNoThread of
            GuildOrDmId_Dm { otherUserId } ->
                if otherUserId == local.localUser.session.userId then
                    privateChatWithYourselfInThread
                        isMobile
                        model.route
                        (showDmSettingsRedDot otherUserId local loggedIn)
                        (Route.toChannelHeaderTab model.route)
                        local
                        threadName

                else
                    privateChatWithInThread
                        isMobile
                        model.route
                        (showDmSettingsRedDot otherUserId local loggedIn)
                        (Route.toChannelHeaderTab model.route)
                        otherUserId
                        local
                        name
                        threadName

            GuildOrDmId_Guild _ ->
                Ui.row
                    [ Ui.Font.color MyUi.font1, Ui.spacing 2, Ui.clipWithEllipsis, Ui.height Ui.fill ]
                    [ Ui.el [ MyUi.noShrinking, Ui.width Ui.shrink ] (Ui.html Icons.hashtag)
                    , Ui.text (name ++ " / " ++ threadName)
                    , Ui.row
                        [ MyUi.noShrinking, Ui.width Ui.shrink, Ui.alignRight, Ui.height Ui.fill ]
                        [ drawingTab isMobile (Route.toChannelHeaderTab model.route) False
                        , channelSettingsTab isMobile model.route |> Maybe.withDefault Ui.none
                        ]
                    ]
        )
        (tabBodyView isMobile local loggedIn model)


discordChannel : Bool -> String -> DiscordGuildOrDmId -> LocalState -> LoggedIn2 -> LoadedFrontend -> Element FrontendMsg_
discordChannel isMobile name guildOrDmIdNoThread local loggedIn model =
    let
        currentChannelHeaderTab =
            Route.toChannelHeaderTab model.route
    in
    channelHeader
        isMobile
        (case guildOrDmIdNoThread of
            DiscordGuildOrDmId_Dm data ->
                Ui.row
                    [ Ui.height Ui.fill, Ui.clipWithEllipsis ]
                    [ if chattingWithYourself data local then
                        privateChatWithYourself isMobile model.route False currentChannelHeaderTab local

                      else
                        discordPrivateChatWith isMobile model.route currentChannelHeaderTab name
                    ]

            DiscordGuildOrDmId_Guild _ ->
                Ui.row
                    [ Ui.Font.color MyUi.font1, Ui.spacing 2, Ui.clipWithEllipsis, Ui.height Ui.fill ]
                    [ channelHeaderTabRow
                        isMobile
                        (Dom.id "guild_openChannelDescription")
                        ChannelHeaderTab_ChannelDescription
                        currentChannelHeaderTab
                        False
                        [ Ui.el [ MyUi.noShrinking, Ui.width Ui.shrink ] (Ui.html Icons.hashtag)
                        , Ui.text name
                        ]
                    , Ui.row
                        [ MyUi.noShrinking, Ui.width Ui.shrink, Ui.alignRight, Ui.height Ui.fill ]
                        [ drawingTab isMobile currentChannelHeaderTab False
                        , channelSettingsTab isMobile model.route |> Maybe.withDefault Ui.none
                        ]
                    ]
        )
        (tabBodyView isMobile local loggedIn model)


discordThread : Bool -> String -> DiscordGuildOrDmId -> LocalState -> LoggedIn2 -> LoadedFrontend -> Element FrontendMsg_
discordThread isMobile name guildOrDmIdNoThread local loggedIn model =
    channelHeader
        isMobile
        (case guildOrDmIdNoThread of
            DiscordGuildOrDmId_Dm data ->
                if chattingWithYourself data local then
                    privateChatWithYourself isMobile model.route False (Route.toChannelHeaderTab model.route) local

                else
                    discordPrivateChatWith isMobile model.route (Route.toChannelHeaderTab model.route) name

            DiscordGuildOrDmId_Guild _ ->
                Ui.row
                    [ Ui.Font.color MyUi.font1, Ui.spacing 2, Ui.clipWithEllipsis, Ui.contentCenterY, Ui.height Ui.fill ]
                    [ Ui.el [ MyUi.noShrinking, Ui.width Ui.shrink ] (Ui.html Icons.hashtag)
                    , Ui.text name
                    , Ui.row
                        [ MyUi.noShrinking, Ui.width Ui.shrink, Ui.alignRight, Ui.height Ui.fill ]
                        [ drawingTab isMobile (Route.toChannelHeaderTab model.route) False
                        , channelSettingsTab isMobile model.route |> Maybe.withDefault Ui.none
                        ]
                    ]
        )
        (tabBodyView isMobile local loggedIn model)


slackChannel : Bool -> String -> SlackGuildOrDmId -> Route -> Element FrontendMsg_
slackChannel isMobile name guildOrDmIdNoThread route =
    channelHeader
        isMobile
        (case guildOrDmIdNoThread of
            SlackGuildOrDmId_Dm _ ->
                Ui.row
                    [ Ui.Font.color MyUi.font1, Ui.spacing 5, Ui.clipWithEllipsis, Ui.contentCenterY, Ui.height Ui.fill ]
                    (if isMobile then
                        [ Ui.text name
                        , Ui.el
                            [ MyUi.noShrinking, Ui.width Ui.shrink, Ui.alignRight, Ui.height Ui.fill ]
                            (channelSettingsTab isMobile route |> Maybe.withDefault Ui.none)
                        ]

                     else
                        [ Ui.text "Chat with "
                        , Ui.text name
                        , Ui.el
                            [ MyUi.noShrinking, Ui.width Ui.shrink, Ui.alignRight, Ui.height Ui.fill ]
                            (channelSettingsTab isMobile route |> Maybe.withDefault Ui.none)
                        ]
                    )

            SlackGuildOrDmId_Workspace _ ->
                Ui.row
                    [ Ui.Font.color MyUi.font1, Ui.spacing 2, Ui.clipWithEllipsis, Ui.contentCenterY, Ui.height Ui.fill ]
                    [ Ui.el [ MyUi.noShrinking, Ui.width Ui.shrink ] (Ui.html Icons.hashtag)
                    , Ui.text name
                    , Ui.el
                        [ MyUi.noShrinking, Ui.width Ui.shrink, Ui.alignRight, Ui.height Ui.fill ]
                        (channelSettingsTab isMobile route |> Maybe.withDefault Ui.none)
                    ]
        )
        Nothing


chattingWithYourself : Viewing_DiscordDmId -> LocalState -> Bool
chattingWithYourself data local =
    case SeqDict.get data.channelId local.discordDmChannels of
        Just channel2 ->
            NonemptyDict.all
                (\userId _ -> LinkedAndOtherDiscordUsers.isLinkedUser userId local.localUser.discordUsers)
                channel2.members

        Nothing ->
            False


drawingTab : Bool -> Maybe ChannelHeaderTab -> Bool -> Element FrontendMsg_
drawingTab isMobile currentTab rightMostTab =
    channelHeaderIconTab
        isMobile
        (Dom.id "channelHeader_drawOnMessages")
        ChannelHeaderTab_Draw
        currentTab
        rightMostTab
        (Ui.el
            [ Ui.width (Ui.px 24)
            , MyUi.hoverText "Draw on top of messages"
            ]
            (Ui.html Icons.paintbrush)
        )


{-| `showMembers` is `Nothing` on the routes that have no member column to open,
so those never get a "Show members" button. When the column is already open the
button is left out too, since the column carries its own close button.
-}
channelHeader :
    Bool
    -> Element FrontendMsg_
    -> Maybe (Element FrontendMsg_)
    -> Element FrontendMsg_
channelHeader isMobile content tabContent =
    Ui.column
        [ Ui.borderWith { left = 0, right = 0, top = 0, bottom = 1 }
        , Ui.borderColor MyUi.border2
        , Ui.background MyUi.background3
        , case tabContent of
            Just tabContent2 ->
                -- Drawn over the conversation view rather than pushing it down.
                -- Ui.below is avoided here since Chrome and Firefox disagree on
                -- how to position its height:0 wrapper. The z-index keeps the tab
                -- body above positioned elements inside the conversation view.
                Ui.inFront
                    (Ui.el
                        [ Ui.move { x = 0, y = MyUi.channelHeaderHeight + 1, z = 0 }
                        , tabBodyZIndex
                        , Ui.borderWith { left = 0, right = 0, top = 0, bottom = 4 }
                        , Ui.borderColor MyUi.background1
                        ]
                        tabContent2
                    )

            Nothing ->
                Ui.noAttr
        ]
        [ Ui.row
            [ Ui.contentCenterY
            , Ui.height (Ui.px MyUi.channelHeaderHeight)
            , MyUi.noShrinking
            ]
            (if isMobile then
                [ headerBackButton (Dom.id "guild_headerBackButton") PressedChannelHeaderBackButton
                , Ui.el [ Ui.height Ui.fill, Ui.contentCenterY ] content
                ]

             else
                [ Ui.el
                    [ Ui.paddingWith { left = 16, right = 0, top = 0, bottom = 0 }
                    , Ui.contentCenterY
                    , Ui.height Ui.fill
                    ]
                    content
                ]
            )
        ]


tabBodyZIndex : Ui.Attribute msg
tabBodyZIndex =
    MyUi.htmlStyle "z-index" "20"


channelSettingsTab : Bool -> Route -> Maybe (Element FrontendMsg_)
channelSettingsTab isMobile route =
    case Route.toShowMembersTab route of
        ( HideChannelSettings, isThread ) ->
            MyUi.elButton
                (Dom.id "guild_showMembers")
                PressedShowMembers
                [ Ui.width (Ui.px (24 + 24))
                , Ui.height Ui.fill
                , Ui.paddingXY 12 0
                , Ui.contentCenterY
                , Ui.Font.color MyUi.font3
                , MyUi.hover isMobile [ Ui.Anim.fontColor MyUi.font1 ]
                , MyUi.hoverText
                    (if isThread then
                        "Thread settings"

                     else
                        "Channel settings"
                    )
                ]
                (Ui.html Icons.gear)
                |> Just

        ( ShowChannelSettings, _ ) ->
            Nothing


headerBackButton : HtmlId -> msg -> Element msg
headerBackButton htmlId onPress =
    MyUi.elButton
        htmlId
        onPress
        [ Ui.width Ui.shrink
        , Ui.height Ui.fill
        , Ui.Font.color MyUi.font3
        , Ui.contentCenterY
        , Ui.contentCenterX
        , Ui.paddingWith { left = 12, top = 8, bottom = 8, right = 8 }
        , MyUi.hoverText "Back"
        ]
        (Ui.html (Icons.arrowLeft 16))


channelHeaderTabRow :
    Bool
    -> HtmlId
    -> ChannelHeaderTab
    -> Maybe ChannelHeaderTab
    -> Bool
    -> List (Element FrontendMsg_)
    -> Element FrontendMsg_
channelHeaderTabRow isMobile htmlId tab currentTab rightMostTab content =
    MyUi.rowButton
        htmlId
        (PressedChannelHeaderTab tab)
        (Ui.spacing 2 :: MyUi.prewrap :: channelHeaderTabAttributes 4 8 isMobile tab currentTab rightMostTab)
        content


channelHeaderTabAttributes :
    Int
    -> Int
    -> Bool
    -> ChannelHeaderTab
    -> Maybe ChannelHeaderTab
    -> Bool
    -> List (Ui.Attribute msg)
channelHeaderTabAttributes paddingLeft paddingRight isMobile tab currentTab rightMostTab =
    let
        isSelected =
            case currentTab of
                Just currentTab2 ->
                    Route.sameChannelHeaderTab tab currentTab2

                Nothing ->
                    False

        borderHalfRadius =
            4
    in
    [ Ui.width Ui.shrink
    , Ui.height Ui.fill
    , Ui.paddingWith { left = paddingLeft, right = paddingRight, top = borderHalfRadius, bottom = borderHalfRadius }
    , -- The rounded top corners are part of the side edges, which are painted outside
      -- the tab, so the tab itself is a plain rectangle
      Ui.attrIf
        isSelected
        (Ui.behindContent
            (Ui.el
                [ Ui.height Ui.fill, Ui.paddingXY 4 0 ]
                (Ui.el [ Ui.background MyUi.tabBackground, Ui.height Ui.fill ] Ui.none)
            )
        )
    , Ui.attrIf isSelected (MyUi.tabSideEdge (borderHalfRadius * 2) MyUi.channelHeaderHeight True MyUi.tabBackground)
    , (if rightMostTab then
        Ui.inFront
            (Ui.el
                [ Ui.width (Ui.px 4)
                , Ui.background MyUi.background1
                , Ui.alignRight
                , Ui.height Ui.fill
                ]
                Ui.none
            )

       else
        MyUi.tabSideEdge (borderHalfRadius * 2) MyUi.channelHeaderHeight False MyUi.tabBackground
      )
        |> Ui.attrIf isSelected
    , Ui.contentCenterY
    , Ui.Font.color
        (if isSelected then
            MyUi.font1

         else
            MyUi.font3
        )
    , MyUi.hover isMobile [ Ui.Anim.fontColor MyUi.font1 ]
    ]


channelHeaderTab :
    Bool
    -> HtmlId
    -> ChannelHeaderTab
    -> Maybe ChannelHeaderTab
    -> Element FrontendMsg_
    -> Element FrontendMsg_
channelHeaderTab isMobile htmlId tab currentTab content =
    MyUi.elButton htmlId (PressedChannelHeaderTab tab) (channelHeaderTabAttributes 16 16 isMobile tab currentTab False) content


{-| A tab holding nothing but a 24px icon. The 12px of padding on either side make it
48px wide, the same as the plain icon buttons it sits next to in the header.
-}
channelHeaderIconTab :
    Bool
    -> HtmlId
    -> ChannelHeaderTab
    -> Maybe ChannelHeaderTab
    -> Bool
    -> Element FrontendMsg_
    -> Element FrontendMsg_
channelHeaderIconTab isMobile htmlId tab currentTab rightMostTab content =
    MyUi.elButton htmlId (PressedChannelHeaderTab tab) (channelHeaderTabAttributes 12 12 isMobile tab currentTab rightMostTab) content


privateChatWithYourself : Bool -> Route -> Bool -> Maybe ChannelHeaderTab -> LocalState -> Element FrontendMsg_
privateChatWithYourself isMobile route showSettingsRedDot currentTab local =
    Ui.row
        [ Ui.Font.color MyUi.font1, Ui.spacing 6, Ui.height Ui.fill ]
        [ channelHeaderTab
            isMobile
            (Dom.id "guild_openDescription")
            ChannelHeaderTab_ChannelDescription
            currentTab
            (Ui.text "Solo chat")
        , dmHeaderButtons isMobile route showSettingsRedDot currentTab local.localUser.session.userId local
        ]


privateChatWith :
    Bool
    -> Route
    -> Bool
    -> Maybe ChannelHeaderTab
    -> Id UserId
    -> LocalState
    -> String
    -> Element FrontendMsg_
privateChatWith isMobile route showSettingsRedDot currentTab otherUserId local name =
    Ui.row
        [ Ui.Font.color MyUi.font1, Ui.spacing 6, Ui.clipWithEllipsis, Ui.height Ui.fill ]
        [ channelHeaderTab
            isMobile
            (Dom.id "guild_openDescription")
            ChannelHeaderTab_ChannelDescription
            currentTab
            (if isMobile then
                Ui.el [ Ui.Font.color MyUi.font1 ] (Ui.text name)

             else
                Ui.row
                    [ Ui.spacing 5 ]
                    [ Ui.text "Chat with ", Ui.el [ Ui.Font.color MyUi.font1 ] (Ui.text name) ]
            )
        , dmHeaderButtons isMobile route showSettingsRedDot currentTab otherUserId local
        ]


{-| A thread is named after the message it started from, which can be arbitrarily long, so
the thread name is what gets cut short when the header runs out of room.
-}
privateChatWithYourselfInThread : Bool -> Route -> Bool -> Maybe ChannelHeaderTab -> LocalState -> String -> Element FrontendMsg_
privateChatWithYourselfInThread isMobile route showSettingsRedDot currentTab local threadName =
    Ui.row
        [ Ui.Font.color MyUi.font1, Ui.spacing 6, Ui.clipWithEllipsis, Ui.height Ui.fill ]
        [ channelHeaderTab
            isMobile
            (Dom.id "guild_openDescription")
            ChannelHeaderTab_ChannelDescription
            currentTab
            (Ui.text ("Solo chat / " ++ threadName))
        , dmHeaderButtons isMobile route showSettingsRedDot currentTab local.localUser.session.userId local
        ]


privateChatWithInThread :
    Bool
    -> Route
    -> Bool
    -> Maybe ChannelHeaderTab
    -> Id UserId
    -> LocalState
    -> String
    -> String
    -> Element FrontendMsg_
privateChatWithInThread isMobile route showSettingsRedDot currentTab otherUserId local name threadName =
    Ui.row
        [ Ui.Font.color MyUi.font1, Ui.spacing 6, Ui.clipWithEllipsis, Ui.height Ui.fill ]
        [ channelHeaderTab
            isMobile
            (Dom.id "guild_openDescription")
            ChannelHeaderTab_ChannelDescription
            currentTab
            (if isMobile then
                Ui.el [ Ui.Font.color MyUi.font1 ] (Ui.text (name ++ " / " ++ threadName))

             else
                Ui.row
                    [ Ui.spacing 5 ]
                    [ Ui.text "Chat with "
                    , Ui.el [ Ui.Font.color MyUi.font1 ] (Ui.text (name ++ " / " ++ threadName))
                    ]
            )
        , dmHeaderButtons isMobile route showSettingsRedDot currentTab otherUserId local
        ]


dmHeaderButtons : Bool -> Route -> Bool -> Maybe ChannelHeaderTab -> Id UserId -> LocalState -> Element FrontendMsg_
dmHeaderButtons isMobile route showSettingsRedDot currentTab otherUserId local =
    let
        dmChannelSettingsTab2 : Maybe (Element FrontendMsg_)
        dmChannelSettingsTab2 =
            dmChannelSettingsTab isMobile route showSettingsRedDot
    in
    Ui.row
        [ MyUi.noShrinking, Ui.width Ui.shrink, Ui.alignRight, Ui.height Ui.fill ]
        [ callTab isMobile currentTab (DmRoomId { otherUserId = otherUserId }) local.localUser local.calls
        , Ui.Lazy.lazy2 gameButton isMobile currentTab
        , drawingTab isMobile currentTab (dmChannelSettingsTab2 == Nothing)
        , dmChannelSettingsTab2 |> Maybe.withDefault Ui.none
        ]


dmChannelSettingsTab : Bool -> Route -> Bool -> Maybe (Element FrontendMsg_)
dmChannelSettingsTab isMobile route showSettingsRedDot =
    case Route.toShowMembersTab route of
        ( HideChannelSettings, isThread ) ->
            MyUi.elButton
                (Dom.id "guild_showMembers")
                PressedShowMembers
                [ Ui.width (Ui.px (24 + 24))
                , Ui.height Ui.fill
                , Ui.paddingXY 12 0
                , Ui.contentCenterY
                , Ui.Font.color MyUi.font3
                , MyUi.hover isMobile [ Ui.Anim.fontColor MyUi.font1 ]
                , MyUi.hoverText
                    (if isThread then
                        "Thread settings"

                     else
                        "Channel settings"
                    )
                ]
                (Ui.el
                    [ if showSettingsRedDot then
                        e2eeRequestDot

                      else
                        Ui.noAttr
                    ]
                    (Ui.html Icons.gear)
                )
                |> Just

        ( ShowChannelSettings, _ ) ->
            Nothing


e2eeRequestDot : Ui.Attribute msg
e2eeRequestDot =
    Ui.el
        [ Ui.rounded 99
        , Ui.background MyUi.alertColor
        , Ui.border 2
        , Ui.borderColor MyUi.background1
        , Ui.width (Ui.px 12)
        , Ui.height (Ui.px 12)
        , Ui.move { x = 6, y = -6, z = 0 }
        , Ui.alignRight
        , Ui.alignTop
        , Html.Attributes.attribute "aria-label" "Waiting for an answer about end-to-end encryption"
            |> Ui.htmlAttribute
        ]
        Ui.none
        |> Ui.inFront


gameButton : Bool -> Maybe ChannelHeaderTab -> Element FrontendMsg_
gameButton isMobile currentTab =
    channelHeaderIconTab
        isMobile
        (Dom.id "guild_openGamesTab")
        (ChannelHeaderTab_Games Nothing Nothing)
        currentTab
        False
        (Ui.el [ MyUi.hoverText "Games" ] (Ui.html Icons.go))


callTab : Bool -> Maybe ChannelHeaderTab -> CallId -> LocalUser -> Call.Local -> Element FrontendMsg_
callTab isMobile currentTab roomId localUser calls =
    let
        joined : Element msg
        joined =
            SeqDict.toList (Call.joinedUsers localUser.session.userId roomId calls)
                |> List.filterMap (\( userId, _ ) -> User.getUser userId localUser)
                |> User.multipleProfileImages
    in
    Ui.row
        [ Ui.width Ui.shrink, Ui.spacing 8, Ui.height Ui.fill, Ui.contentCenterY ]
        [ joined
        , channelHeaderIconTab
            isMobile
            (Dom.id "guild_voiceChat")
            ChannelHeaderTab_VoiceChat
            currentTab
            False
            (Ui.el [ MyUi.hoverText "Voice chat" ] (Ui.html Icons.phone))
        ]


discordPrivateChatWith : Bool -> Route -> Maybe ChannelHeaderTab -> String -> Element FrontendMsg_
discordPrivateChatWith isMobile route currentTab name =
    let
        channelSettingsTab2 : Maybe (Element FrontendMsg_)
        channelSettingsTab2 =
            channelSettingsTab isMobile route
    in
    Ui.row
        [ Ui.Font.color MyUi.font1, Ui.spacing 6, Ui.height Ui.fill ]
        [ channelHeaderTab
            isMobile
            (Dom.id "guild_openDescription")
            ChannelHeaderTab_ChannelDescription
            currentTab
            (if isMobile then
                Ui.el [ Ui.Font.color MyUi.font1 ] (Ui.text name)

             else
                Ui.row
                    [ Ui.spacing 5 ]
                    [ Ui.text "Chat with ", Ui.el [ Ui.Font.color MyUi.font1 ] (Ui.text name) ]
            )
        , Ui.row
            [ Ui.alignRight, Ui.height Ui.fill ]
            [ drawingTab isMobile currentTab (channelSettingsTab2 == Nothing)
            , Maybe.withDefault Ui.none channelSettingsTab2
            ]
        ]


tabBodyView : Bool -> LocalState -> LoggedIn2 -> LoadedFrontend -> Maybe (Element FrontendMsg_)
tabBodyView isMobile local loggedIn model =
    case model.route of
        GuildRoute guildId channelRoute _ _ ->
            case channelRoute of
                ChannelRoute channelId _ (Just tab) ->
                    case tab of
                        ChannelHeaderTab_ChannelDescription ->
                            case LocalState.getGuildAndChannel { guildId = guildId, channelId = channelId } local of
                                Just ( _, channel2 ) ->
                                    Just (channelDescriptionView (Just channel2.name) (ChannelDescription.toString channel2.description))

                                Nothing ->
                                    Nothing

                        ChannelHeaderTab_VoiceChat ->
                            Call.view
                                (Call.canShareScreen model.startupData.userAgent)
                                model.windowSize
                                (GuildRoomId { guildId = guildId, channelId = channelId })
                                local.calls
                                loggedIn.voiceChat
                                |> Ui.map VoiceChatMsg
                                |> Just

                        ChannelHeaderTab_Games maybeMatchId repliedTo ->
                            case LocalState.getGuildAndChannel { guildId = guildId, channelId = channelId } local of
                                Just ( _, channel2 ) ->
                                    gameTabBody
                                        (GuildOrDmId_Guild { guildId = guildId, channelId = channelId })
                                        maybeMatchId
                                        repliedTo
                                        local
                                        loggedIn
                                        channel2.games
                                        model

                                Nothing ->
                                    Nothing

                        ChannelHeaderTab_Draw ->
                            drawingTabView isMobile loggedIn.drawingMode local |> Just

                ChannelRoute _ _ _ ->
                    Nothing

                NewChannelRoute ->
                    Nothing

                GuildSettingsRoute ->
                    Nothing

                JoinRoute _ ->
                    Nothing

        DmRoute dmRoute ->
            case DmChannelId.otherUserId local.localUser.session.userId dmRoute.channelId of
                Just otherUserId ->
                    case dmRoute.tab of
                        Just (ChannelHeaderTab_Games maybeMatchId repliedTo) ->
                            gameTabBody
                                (GuildOrDmId_Dm { otherUserId = otherUserId })
                                maybeMatchId
                                repliedTo
                                local
                                loggedIn
                                (SeqDict.get otherUserId local.dmChannels |> Maybe.withDefault DmChannel.frontendInit |> .games)
                                model

                        Just ChannelHeaderTab_VoiceChat ->
                            Call.view
                                (Call.canShareScreen model.startupData.userAgent)
                                model.windowSize
                                (DmRoomId { otherUserId = otherUserId })
                                local.calls
                                loggedIn.voiceChat
                                |> Ui.map VoiceChatMsg
                                |> Just

                        Just ChannelHeaderTab_ChannelDescription ->
                            channelDescriptionView
                                Nothing
                                (if otherUserId == local.localUser.session.userId then
                                    "A channel where you can write things down you want to remember."

                                 else
                                    "A private channel for just you and "
                                        ++ User.toString otherUserId local.localUser.otherUsers
                                )
                                |> Just

                        Just ChannelHeaderTab_Draw ->
                            drawingTabView isMobile loggedIn.drawingMode local |> Just

                        Nothing ->
                            Nothing

                Nothing ->
                    Nothing

        HomePageRoute _ ->
            Nothing

        AdminRoute _ ->
            Nothing

        NewGuildRoute ->
            Nothing

        DiscordGuildRoute routeData ->
            case routeData.channelRoute of
                DiscordChannel_ChannelRoute channelId _ (Just tab) ->
                    case tab of
                        ChannelHeaderTab_ChannelDescription ->
                            case LocalState.getDiscordGuildAndChannel routeData.guildId channelId local of
                                Just ( _, channel2 ) ->
                                    Just (channelDescriptionView (Just channel2.name) (ChannelDescription.toString channel2.description))

                                Nothing ->
                                    Nothing

                        ChannelHeaderTab_VoiceChat ->
                            Nothing

                        ChannelHeaderTab_Games _ _ ->
                            Nothing

                        ChannelHeaderTab_Draw ->
                            drawingTabView isMobile loggedIn.drawingMode local |> Just

                DiscordChannel_ChannelRoute _ _ _ ->
                    Nothing

                DiscordChannel_NewChannelRoute ->
                    Nothing

                DiscordChannel_GuildSettingsRoute ->
                    Nothing

        DiscordDmRoute routeData ->
            case routeData.tab of
                Just ChannelHeaderTab_ChannelDescription ->
                    channelDescriptionView
                        Nothing
                        (if
                            chattingWithYourself
                                { currentUserId = routeData.currentDiscordUserId, channelId = routeData.channelId }
                                local
                         then
                            "A channel where you can write things down you want to remember."

                         else
                            case SeqDict.get routeData.channelId local.discordDmChannels of
                                Just channel2 ->
                                    case
                                        NonemptyDict.toSeqDict channel2.members
                                            |> SeqDict.remove routeData.currentDiscordUserId
                                            |> SeqDict.toList
                                    of
                                        [ ( single, _ ) ] ->
                                            "A Discord DM channel for you and "
                                                ++ (case User.getDiscordUser single local.localUser of
                                                        Just user ->
                                                            PersonName.toString user.name

                                                        Nothing ->
                                                            User.missingName
                                                   )

                                        many ->
                                            "A Discord group channel for "
                                                ++ String.join ", "
                                                    (List.map
                                                        (\( userId, _ ) ->
                                                            case User.getDiscordUser userId local.localUser of
                                                                Just user ->
                                                                    PersonName.toString user.name

                                                                Nothing ->
                                                                    User.missingName
                                                        )
                                                        many
                                                    )
                                                ++ " and you."

                                Nothing ->
                                    ""
                        )
                        |> Just

                Just ChannelHeaderTab_Draw ->
                    drawingTabView isMobile loggedIn.drawingMode local |> Just

                _ ->
                    Nothing

        AiChatRoute ->
            Nothing

        TextEditorRoute ->
            Nothing

        PrivacyRoute ->
            Nothing

        LinkDiscord _ ->
            Nothing

        PublicGoMatchRoute _ ->
            Nothing

        SlackWorkspaceRoute _ ->
            Nothing

        SlackDmRoute _ ->
            Nothing


gameTabBody :
    GuildOrDmId
    -> Maybe (Id ChannelMessageId)
    -> Maybe Message.RepliedToGame
    -> LocalState
    -> LoggedIn2
    -> SeqDict (Id ChannelMessageId) Game.MatchData
    -> LoadedFrontend
    -> Maybe (Element FrontendMsg_)
gameTabBody guildOrDmId maybeMatchId repliedTo local loggedIn matchData model =
    Game.view
        model.time
        model.windowSize
        (case Route.toShowMembersTab model.route of
            ( ShowChannelSettings, _ ) ->
                True

            ( HideChannelSettings, _ ) ->
                False
        )
        model.drag
        model.startupData
        model.lastCopied
        local.localUser
        loggedIn
        guildOrDmId
        maybeMatchId
        repliedTo
        matchData
        (SeqDict.get guildOrDmId loggedIn.games |> Maybe.withDefault Game.initModel)
        |> Ui.map GameMsg
        |> Just


drawingCanUndoOrRedo : AnyGuildOrDmId -> Drawing.AnchorType -> LocalState -> ( Bool, Bool )
drawingCanUndoOrRedo guildOrDmId anchor local =
    let
        noThreadHelper : userId -> Drawing.MessageAnchor -> Id messageId -> { a | messages : MessageArray messageId userId channelId } -> ( Bool, Bool )
        noThreadHelper userId anchor2 messageId channel2 =
            case MessageArray.get messageId channel2.messages of
                Just message ->
                    let
                        drawing : Drawing.Drawing userId
                        drawing =
                            Message.drawing anchor2 message
                    in
                    ( Drawing.canUndo userId drawing, Drawing.canRedo userId drawing )

                _ ->
                    ( False, False )

        helper userId channel2 =
            case anchor of
                Drawing.MessageAnchor threadRoute anchor2 ->
                    case threadRoute of
                        NoThreadWithMessage messageId ->
                            noThreadHelper userId anchor2 messageId channel2

                        ViewThreadWithMessage threadId messageId ->
                            SeqDict.get threadId channel2.threads
                                |> Maybe.withDefault Thread.frontendInit
                                |> noThreadHelper userId anchor2 messageId

                Drawing.DateDividerAnchor threadRoute date ->
                    case threadRoute of
                        NoThread ->
                            case SeqDict.get date channel2.dateDividerDrawings of
                                Just drawing ->
                                    ( Drawing.canUndo userId drawing, Drawing.canRedo userId drawing )

                                Nothing ->
                                    ( False, False )

                        ViewThread threadId ->
                            case
                                SeqDict.get threadId channel2.threads
                                    |> Maybe.withDefault Thread.frontendInit
                                    |> .dateDividerDrawings
                                    |> SeqDict.get date
                            of
                                Just drawing ->
                                    ( Drawing.canUndo userId drawing, Drawing.canRedo userId drawing )

                                Nothing ->
                                    ( False, False )
    in
    case guildOrDmId of
        GuildOrDmId (GuildOrDmId_Guild { guildId, channelId }) ->
            case LocalState.getGuildAndChannel { guildId = guildId, channelId = channelId } local of
                Just ( _, channel2 ) ->
                    helper local.localUser.session.userId channel2

                Nothing ->
                    ( False, False )

        GuildOrDmId (GuildOrDmId_Dm { otherUserId }) ->
            case SeqDict.get otherUserId local.dmChannels of
                Just channel2 ->
                    helper local.localUser.session.userId channel2

                Nothing ->
                    ( False, False )

        DiscordGuildOrDmId (DiscordGuildOrDmId_Guild { currentUserId, guildId, channelId }) ->
            case LocalState.getDiscordGuildAndChannel guildId channelId local of
                Just ( _, channel2 ) ->
                    helper currentUserId channel2

                Nothing ->
                    ( False, False )

        DiscordGuildOrDmId (DiscordGuildOrDmId_Dm data) ->
            case SeqDict.get data.channelId local.discordDmChannels of
                Just channel2 ->
                    case anchor of
                        Drawing.MessageAnchor (NoThreadWithMessage messageId) anchor2 ->
                            noThreadHelper data.currentUserId anchor2 messageId channel2

                        Drawing.DateDividerAnchor NoThread date ->
                            case SeqDict.get date channel2.dateDividerDrawings of
                                Just drawing ->
                                    ( Drawing.canUndo data.currentUserId drawing, Drawing.canRedo data.currentUserId drawing )

                                Nothing ->
                                    ( False, False )

                        _ ->
                            ( False, False )

                Nothing ->
                    ( False, False )

        SlackGuildOrDmId _ ->
            ( False, False )


{-| Shown in the channel header below the tab buttons while the drawing tab is selected.
-}
drawingTabView : Bool -> Model -> LocalState -> Element FrontendMsg_
drawingTabView isMobile model local =
    Ui.el
        [ Ui.paddingXY 16 0
        , Ui.background MyUi.tabBackground
        , Ui.contentCenterY
        , Ui.height (Ui.px 80)
        , Ui.borderWith { left = 0, right = 0, top = 0, bottom = 1 }
        , Ui.borderColor MyUi.border2
        ]
        (case model of
            NoSelectedAnchor ->
                Ui.text "Click on a profile image, timestamp, or attachment to anchor your drawing to it."

            SelectedAnchor selected ->
                let
                    ( canUndo, canRedo ) =
                        drawingCanUndoOrRedo selected.guildOrDmId selected.anchorType local
                in
                Ui.column
                    [ Ui.spacing 8 ]
                    [ Ui.text startDrawingText
                    , Ui.row
                        [ if isMobile then
                            Ui.spacing 8

                          else
                            Ui.spacing 16
                        ]
                        [ Drawing.button (Dom.id "drawing_done") Drawing.PressedDone "Done" True
                        , Drawing.button Drawing.undoButtonId Drawing.PressedUndo "Undo" canUndo
                        , Drawing.button Drawing.redoButtonId Drawing.PressedRedo "Redo" canRedo
                        , Drawing.button
                            Drawing.zoomButtonId
                            Drawing.PressedZoom
                            (if selected.zoom == 1 then
                                zoomInText

                             else
                                zoomOutText
                            )
                            True
                        ]
                    ]
        )
        |> Ui.map DrawingMsg


channelDescriptionView : Maybe ChannelName -> String -> Element FrontendMsg_
channelDescriptionView channelName description =
    Ui.column
        [ Ui.paddingXY 16 12
        , Ui.background MyUi.tabBackground
        , Ui.Font.color MyUi.font2
        , Ui.spacing 8
        , Ui.borderWith { left = 0, right = 0, top = 0, bottom = 1 }
        , Ui.borderColor MyUi.border2
        ]
        [ case channelName of
            Just channelName2 ->
                Ui.el
                    [ Ui.Font.bold, MyUi.htmlStyle "overflow-wrap" "break-word" ]
                    (Ui.text (ChannelName.toString channelName2))

            Nothing ->
                Ui.none
        , if String.isEmpty description then
            Ui.el [ Ui.Font.italic ] (Ui.text "No channel description")

          else
            Ui.text description
        ]
