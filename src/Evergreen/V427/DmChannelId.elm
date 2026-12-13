module Evergreen.V427.DmChannelId exposing (..)

import Evergreen.V427.Id


type DmChannelId
    = DmChannelId (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId) (Evergreen.V427.Id.Id Evergreen.V427.Id.UserId)


type GuildOrFullDmId
    = GuildOrFullDmId_Guild (Evergreen.V427.Id.Id Evergreen.V427.Id.GuildId) (Evergreen.V427.Id.Id Evergreen.V427.Id.ChannelId)
    | GuildOrFullDmId_Dm DmChannelId
