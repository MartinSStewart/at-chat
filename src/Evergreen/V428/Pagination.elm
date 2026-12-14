module Evergreen.V428.Pagination exposing (..)

import Array
import Evergreen.V428.Id
import SeqDict


type PageId
    = PageId Never


type ItemId
    = ItemId Never


type PageStatus a
    = PageLoading
    | PageLoaded (Array.Array a)


type alias Pagination a =
    { pages : SeqDict.SeqDict (Evergreen.V428.Id.Id PageId) (PageStatus a)
    , currentPage : Evergreen.V428.Id.Id PageId
    , previousPage : Evergreen.V428.Id.Id PageId
    , totalItems : Int
    }
