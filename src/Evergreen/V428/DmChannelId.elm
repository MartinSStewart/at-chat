module Evergreen.V428.DmChannelId exposing (..)

import Evergreen.V428.Id


type DmChannelId
    = DmChannelId (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId) (Evergreen.V428.Id.Id Evergreen.V428.Id.UserId)


type GuildOrFullDmId
    = GuildOrFullDmId_Guild (Evergreen.V428.Id.Id Evergreen.V428.Id.GuildId) (Evergreen.V428.Id.Id Evergreen.V428.Id.ChannelId)
    | GuildOrFullDmId_Dm DmChannelId
