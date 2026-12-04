module MembersAndOwner exposing
    ( IsMember(..)
    , MembersAndOwner(..)
    , addMember
    , addOrUpdateMember
    , init
    , isMember
    , members
    , membersAndOwner
    , membersIncludingOwner
    , owner
    , removeMember
    , updateMember
    )

import SeqDict exposing (SeqDict)


{-| OpaqueVariants

`membersIncludingOwner` holds the owner too, so that the same dict is handed out every time and
can be passed to lazily rendered views.

-}
type MembersAndOwner userId a
    = MembersAndOwner { membersIncludingOwner : SeqDict userId a, ownerId : userId }


init : SeqDict userId a -> userId -> a -> MembersAndOwner userId a
init members2 ownerId ownerData =
    MembersAndOwner { membersIncludingOwner = SeqDict.insert ownerId ownerData members2, ownerId = ownerId }


w3_validate_MembersAndOwner : MembersAndOwner userId a -> Result String ()
w3_validate_MembersAndOwner (MembersAndOwner data) =
    if SeqDict.member data.ownerId data.membersIncludingOwner then
        Ok ()

    else
        Err "Invalid MembersAndOwners"


type IsMember
    = IsMember
    | IsOwner
    | IsNotMember


isMember : userId -> MembersAndOwner userId a -> IsMember
isMember userId (MembersAndOwner data) =
    if userId == data.ownerId then
        IsOwner

    else if SeqDict.member userId data.membersIncludingOwner then
        IsMember

    else
        IsNotMember


{-| The owner can't be removed.
-}
removeMember : userId -> MembersAndOwner userId a -> MembersAndOwner userId a
removeMember userId (MembersAndOwner data) =
    if userId == data.ownerId then
        MembersAndOwner data

    else
        MembersAndOwner { data | membersIncludingOwner = SeqDict.remove userId data.membersIncludingOwner }


updateMember : userId -> (a -> a) -> MembersAndOwner userId a -> MembersAndOwner userId a
updateMember userId updateFunc (MembersAndOwner data) =
    MembersAndOwner { data | membersIncludingOwner = SeqDict.updateIfExists userId updateFunc data.membersIncludingOwner }


owner : MembersAndOwner userId a -> userId
owner (MembersAndOwner data) =
    data.ownerId


membersAndOwner : MembersAndOwner userId a -> List userId
membersAndOwner (MembersAndOwner data) =
    data.ownerId :: List.filter (\userId -> userId /= data.ownerId) (SeqDict.keys data.membersIncludingOwner)


{-| Everyone except the owner.
-}
members : MembersAndOwner userId a -> SeqDict userId a
members (MembersAndOwner data) =
    SeqDict.remove data.ownerId data.membersIncludingOwner


membersIncludingOwner : MembersAndOwner userId a -> SeqDict userId a
membersIncludingOwner (MembersAndOwner data) =
    data.membersIncludingOwner


addOrUpdateMember : userId -> a -> MembersAndOwner userId a -> MembersAndOwner userId a
addOrUpdateMember userId user (MembersAndOwner data) =
    MembersAndOwner { data | membersIncludingOwner = SeqDict.insert userId user data.membersIncludingOwner }


addMember : userId -> a -> MembersAndOwner userId a -> Result () (MembersAndOwner userId a)
addMember userId user (MembersAndOwner data) =
    if SeqDict.member userId data.membersIncludingOwner then
        Err ()

    else
        MembersAndOwner { data | membersIncludingOwner = SeqDict.insert userId user data.membersIncludingOwner } |> Ok
