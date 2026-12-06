module ToBackendLog exposing (ToBackendLog(..), ToBackendLogData, toBackendLogToString)

import Effect.Time as Time
import Id exposing (Id, UserId)


type alias ToBackendLogData =
    { toBackendLog : ToBackendLog, userId : Maybe (Id UserId), startTime : Time.Posix, endTime : Time.Posix }


type ToBackendLog
    = ToBackendLog_CheckLoginRequest
    | ToBackendLog_LoginWithTokenRequest
    | ToBackendLog_LoginWithTwoFactorRequest
    | ToBackendLog_LoginWithRecoveryPasswordRequest
    | ToBackendLog_GetLoginTokenRequest
    | ToBackendLog_AdminToBackend
    | ToBackendLog_LogOutRequest
    | ToBackendLog_TwoFactorToBackend
    | ToBackendLog_JoinGuildByInviteRequest
    | ToBackendLog_FinishUserCreationRequest
    | ToBackendLog_AiChatToBackend
    | ToBackendLog_ReloadDataRequest
    | ToBackendLog_LinkDiscordRequest
    | ToBackendLog_LinkSlackRequest
    | ToBackendLog_ProfilePictureEditorToBackend
    | ToBackendLog_AdminDataRequest
    | ToBackendLog_GetPublicGoMatchRequest
    | ToBackendLog_ExportChannelRequest
    | ToBackendLog_ImportChannelRequest
    | ToBackendLog_MessagesToUpgradeRequest
    | ToBackendLog_UpgradedEncryptedMessagesRequest
    | ToBackendLog_SharePeerToPeerFileRequest
    | ToBackendLog_PeerToPeerDownloadRequest
    | ToBackendLog_Local_Invalid
    | ToBackendLog_Local_Admin
    | ToBackendLog_Local_SendMessage
    | ToBackendLog_Local_Discord_SendMessage
    | ToBackendLog_Local_Slack_SendMessage
    | ToBackendLog_Local_Slack_SendEditMessage
    | ToBackendLog_Local_Slack_UnlinkUser
    | ToBackendLog_Local_Slack_ReloadUser
    | ToBackendLog_Local_NewChannel
    | ToBackendLog_Local_EditChannel
    | ToBackendLog_Local_DeleteChannel
    | ToBackendLog_Local_EditGuildName
    | ToBackendLog_Local_DeleteGuild
    | ToBackendLog_Local_LeaveGuild
    | ToBackendLog_Local_NewInviteLink
    | ToBackendLog_Local_DeleteInviteLink
    | ToBackendLog_Local_BanMember
    | ToBackendLog_Local_NewGuild
    | ToBackendLog_Local_MemberTyping
    | ToBackendLog_Local_AddReactionEmoji
    | ToBackendLog_Local_RemoveReactionEmoji
    | ToBackendLog_Local_SendEditMessage
    | ToBackendLog_Local_Discord_SendEditGuildMessage
    | ToBackendLog_Local_Discord_SendEditDmMessage
    | ToBackendLog_Local_MemberEditTyping
    | ToBackendLog_Local_SetLastViewed
    | ToBackendLog_Local_DeleteMessage
    | ToBackendLog_Local_CurrentlyViewing
    | ToBackendLog_Local_SetName
    | ToBackendLog_Local_LoadChannelMessages
    | ToBackendLog_Local_LoadThreadMessages
    | ToBackendLog_Local_Discord_LoadChannelMessages
    | ToBackendLog_Local_Slack_LoadChannelMessages
    | ToBackendLog_Local_Slack_LoadThreadMessages
    | ToBackendLog_Local_Discord_LoadThreadMessages
    | ToBackendLog_Local_SetGuildNotificationLevel
    | ToBackendLog_Local_SetDiscordGuildNotificationLevel
    | ToBackendLog_Local_SetNotificationMode
    | ToBackendLog_Local_ExpandUserOptionSection
    | ToBackendLog_Local_SetSheepGameQuestions
    | ToBackendLog_Local_CollapseUserOptionSection
    | ToBackendLog_Local_SetEmailNotifications
    | ToBackendLog_Local_SetEmbedVisibility
    | ToBackendLog_Local_ScheduleAccountDeletion
    | ToBackendLog_Local_CancelAccountDeletion
    | ToBackendLog_Local_RegisterPushSubscription
    | ToBackendLog_Local_TextEditor
    | ToBackendLog_Local_UnlinkDiscordUser
    | ToBackendLog_Local_StartReloadingDiscordUser
    | ToBackendLog_Local_LinkDiscordAcknowledgementIsChecked
    | ToBackendLog_Local_LinkSlackAcknowledgementIsChecked
    | ToBackendLog_Local_SetDomainWhitelist
    | ToBackendLog_Local_SetEmojiSkinTone
    | ToBackendLog_Local_SetUserColor
    | ToBackendLog_Local_AddCustomEmojisAndStickersToUser
    | ToBackendLog_Local_VoiceChatChange
    | ToBackendLog_Local_Game
    | ToBackendLog_Local_Drawing
    | ToBackendLog_Local_SetMuteChannel
    | ToBackendLog_Local_SetMuteThread
    | ToBackendLog_Local_SetMuteDiscordChannel
    | ToBackendLog_Local_SetMuteDiscordThread
    | ToBackendLog_Local_SetMuteGuild
    | ToBackendLog_Local_SetMuteDiscordGuild
    | ToBackendLog_Local_SetSlackWorkspaceNotificationLevel
    | ToBackendLog_Local_SetMuteSlackWorkspace
    | ToBackendLog_Local_SetMuteSlackChannel
    | ToBackendLog_Local_SetMuteSlackThread
    | ToBackendLog_Local_SetMuteDiscordDm
    | ToBackendLog_Local_SetMuteSlackDm
    | ToBackendLog_Local_SetMuteSlackDmThread
    | ToBackendLog_Local_RequestE2ee
    | ToBackendLog_Local_CancelE2eeRequest
    | ToBackendLog_Local_DeclineE2eeRequest
    | ToBackendLog_Local_SetPublicKey
    | ToBackendLog_Local_EncryptOldMessages
    | ToBackendLog_Local_DisableE2ee
    | ToBackendLog_Local_DecryptOldMessages
    | ToBackendLog_Local_SetE2eeRisksAccepted
    | ToBackendLog_Local_SetE2eeMlKem
    | ToBackendLog_Local_AcceptE2ee
    | ToBackendLog_Local_SendEncryptedMessage
    | ToBackendLog_Local_SendEncryptedEditMessage


toBackendLogToString : ToBackendLog -> String
toBackendLogToString log =
    case log of
        ToBackendLog_CheckLoginRequest ->
            "CheckLoginRequest"

        ToBackendLog_LoginWithTokenRequest ->
            "LoginWithTokenRequest"

        ToBackendLog_LoginWithTwoFactorRequest ->
            "LoginWithTwoFactorRequest"

        ToBackendLog_LoginWithRecoveryPasswordRequest ->
            "LoginWithRecoveryPasswordRequest"

        ToBackendLog_GetLoginTokenRequest ->
            "GetLoginTokenRequest"

        ToBackendLog_AdminToBackend ->
            "AdminToBackend"

        ToBackendLog_LogOutRequest ->
            "LogOutRequest"

        ToBackendLog_TwoFactorToBackend ->
            "TwoFactorToBackend"

        ToBackendLog_JoinGuildByInviteRequest ->
            "JoinGuildByInviteRequest"

        ToBackendLog_FinishUserCreationRequest ->
            "FinishUserCreationRequest"

        ToBackendLog_AiChatToBackend ->
            "AiChatToBackend"

        ToBackendLog_ReloadDataRequest ->
            "ReloadDataRequest"

        ToBackendLog_LinkDiscordRequest ->
            "LinkDiscordRequest"

        ToBackendLog_LinkSlackRequest ->
            "LinkSlackRequest"

        ToBackendLog_ProfilePictureEditorToBackend ->
            "ProfilePictureEditorToBackend"

        ToBackendLog_AdminDataRequest ->
            "AdminDataRequest"

        ToBackendLog_GetPublicGoMatchRequest ->
            "GetPublicGoMatchRequest"

        ToBackendLog_ExportChannelRequest ->
            "ExportChannelRequest"

        ToBackendLog_ImportChannelRequest ->
            "ImportChannelRequest"

        ToBackendLog_MessagesToUpgradeRequest ->
            "MessagesToUpgradeRequest"

        ToBackendLog_UpgradedEncryptedMessagesRequest ->
            "UpgradedEncryptedMessagesRequest"

        ToBackendLog_SharePeerToPeerFileRequest ->
            "SharePeerToPeerFileRequest"

        ToBackendLog_PeerToPeerDownloadRequest ->
            "PeerToPeerDownloadRequest"

        ToBackendLog_Local_Invalid ->
            "Local_Invalid"

        ToBackendLog_Local_Admin ->
            "Local_Admin"

        ToBackendLog_Local_SendMessage ->
            "Local_SendMessage"

        ToBackendLog_Local_Discord_SendMessage ->
            "Local_Discord_SendMessage"

        ToBackendLog_Local_Slack_SendMessage ->
            "Local_Slack_SendMessage"

        ToBackendLog_Local_Slack_SendEditMessage ->
            "Local_Slack_SendEditMessage"

        ToBackendLog_Local_Slack_UnlinkUser ->
            "Local_Slack_UnlinkUser"

        ToBackendLog_Local_Slack_ReloadUser ->
            "Local_Slack_ReloadUser"

        ToBackendLog_Local_NewChannel ->
            "Local_NewChannel"

        ToBackendLog_Local_EditChannel ->
            "Local_EditChannel"

        ToBackendLog_Local_DeleteChannel ->
            "Local_DeleteChannel"

        ToBackendLog_Local_EditGuildName ->
            "Local_EditGuildName"

        ToBackendLog_Local_DeleteGuild ->
            "Local_DeleteGuild"

        ToBackendLog_Local_LeaveGuild ->
            "Local_LeaveGuild"

        ToBackendLog_Local_NewInviteLink ->
            "Local_NewInviteLink"

        ToBackendLog_Local_DeleteInviteLink ->
            "Local_DeleteInviteLink"

        ToBackendLog_Local_BanMember ->
            "Local_BanMember"

        ToBackendLog_Local_NewGuild ->
            "Local_NewGuild"

        ToBackendLog_Local_MemberTyping ->
            "Local_MemberTyping"

        ToBackendLog_Local_AddReactionEmoji ->
            "Local_AddReactionEmoji"

        ToBackendLog_Local_RemoveReactionEmoji ->
            "Local_RemoveReactionEmoji"

        ToBackendLog_Local_SendEditMessage ->
            "Local_SendEditMessage"

        ToBackendLog_Local_Discord_SendEditGuildMessage ->
            "Local_Discord_SendEditGuildMessage"

        ToBackendLog_Local_Discord_SendEditDmMessage ->
            "Local_Discord_SendEditDmMessage"

        ToBackendLog_Local_MemberEditTyping ->
            "Local_MemberEditTyping"

        ToBackendLog_Local_SetLastViewed ->
            "Local_SetLastViewed"

        ToBackendLog_Local_DeleteMessage ->
            "Local_DeleteMessage"

        ToBackendLog_Local_CurrentlyViewing ->
            "Local_CurrentlyViewing"

        ToBackendLog_Local_SetName ->
            "Local_SetName"

        ToBackendLog_Local_LoadChannelMessages ->
            "Local_LoadChannelMessages"

        ToBackendLog_Local_LoadThreadMessages ->
            "Local_LoadThreadMessages"

        ToBackendLog_Local_Discord_LoadChannelMessages ->
            "Local_Discord_LoadChannelMessages"

        ToBackendLog_Local_Slack_LoadChannelMessages ->
            "Local_Slack_LoadChannelMessages"

        ToBackendLog_Local_Slack_LoadThreadMessages ->
            "Local_Slack_LoadThreadMessages"

        ToBackendLog_Local_Discord_LoadThreadMessages ->
            "Local_Discord_LoadThreadMessages"

        ToBackendLog_Local_SetGuildNotificationLevel ->
            "Local_SetGuildNotificationLevel"

        ToBackendLog_Local_SetDiscordGuildNotificationLevel ->
            "Local_SetDiscordGuildNotificationLevel"

        ToBackendLog_Local_SetNotificationMode ->
            "Local_SetNotificationMode"

        ToBackendLog_Local_ExpandUserOptionSection ->
            "Local_ExpandUserOptionSection"

        ToBackendLog_Local_SetSheepGameQuestions ->
            "Local_SetSheepGameQuestions"

        ToBackendLog_Local_CollapseUserOptionSection ->
            "Local_CollapseUserOptionSection"

        ToBackendLog_Local_SetEmailNotifications ->
            "Local_SetEmailNotifications"

        ToBackendLog_Local_SetEmbedVisibility ->
            "Local_SetEmbedVisibility"

        ToBackendLog_Local_ScheduleAccountDeletion ->
            "Local_ScheduleAccountDeletion"

        ToBackendLog_Local_CancelAccountDeletion ->
            "Local_CancelAccountDeletion"

        ToBackendLog_Local_RegisterPushSubscription ->
            "Local_RegisterPushSubscription"

        ToBackendLog_Local_TextEditor ->
            "Local_TextEditor"

        ToBackendLog_Local_UnlinkDiscordUser ->
            "Local_UnlinkDiscordUser"

        ToBackendLog_Local_StartReloadingDiscordUser ->
            "Local_StartReloadingDiscordUser"

        ToBackendLog_Local_LinkDiscordAcknowledgementIsChecked ->
            "Local_LinkDiscordAcknowledgementIsChecked"

        ToBackendLog_Local_LinkSlackAcknowledgementIsChecked ->
            "Local_LinkSlackAcknowledgementIsChecked"

        ToBackendLog_Local_SetDomainWhitelist ->
            "Local_SetDomainWhitelist"

        ToBackendLog_Local_SetEmojiSkinTone ->
            "Local_SetEmojiSkinTone"

        ToBackendLog_Local_SetUserColor ->
            "Local_SetUserColor"

        ToBackendLog_Local_AddCustomEmojisAndStickersToUser ->
            "Local_AddCustomEmojisAndStickersToUser"

        ToBackendLog_Local_VoiceChatChange ->
            "Local_VoiceChatChange"

        ToBackendLog_Local_Game ->
            "Local_Game"

        ToBackendLog_Local_Drawing ->
            "Local_Drawing"

        ToBackendLog_Local_SetMuteChannel ->
            "Local_SetMuteChannel"

        ToBackendLog_Local_SetMuteThread ->
            "Local_SetMuteThread"

        ToBackendLog_Local_SetMuteDiscordChannel ->
            "Local_SetMuteDiscordChannel"

        ToBackendLog_Local_SetMuteDiscordThread ->
            "Local_SetMuteDiscordThread"

        ToBackendLog_Local_SetMuteGuild ->
            "Local_SetMuteGuild"

        ToBackendLog_Local_SetMuteDiscordGuild ->
            "Local_SetMuteDiscordGuild"

        ToBackendLog_Local_SetSlackWorkspaceNotificationLevel ->
            "Local_SetSlackWorkspaceNotificationLevel"

        ToBackendLog_Local_SetMuteSlackWorkspace ->
            "Local_SetMuteSlackWorkspace"

        ToBackendLog_Local_SetMuteSlackChannel ->
            "Local_SetMuteSlackChannel"

        ToBackendLog_Local_SetMuteSlackThread ->
            "Local_SetMuteSlackThread"

        ToBackendLog_Local_SetMuteDiscordDm ->
            "Local_SetMuteDiscordDm"

        ToBackendLog_Local_SetMuteSlackDm ->
            "Local_SetMuteSlackDm"

        ToBackendLog_Local_SetMuteSlackDmThread ->
            "Local_SetMuteSlackDmThread"

        ToBackendLog_Local_RequestE2ee ->
            "Local_RequestE2ee"

        ToBackendLog_Local_CancelE2eeRequest ->
            "Local_CancelE2eeRequest"

        ToBackendLog_Local_DeclineE2eeRequest ->
            "Local_DeclineE2eeRequest"

        ToBackendLog_Local_SetPublicKey ->
            "Local_SetPublicKey"

        ToBackendLog_Local_EncryptOldMessages ->
            "Local_EncryptOldMessages"

        ToBackendLog_Local_DisableE2ee ->
            "Local_DisableE2ee"

        ToBackendLog_Local_DecryptOldMessages ->
            "Local_DecryptOldMessages"

        ToBackendLog_Local_SetE2eeRisksAccepted ->
            "Local_SetE2eeRisksAccepted"

        ToBackendLog_Local_SetE2eeMlKem ->
            "Local_SetE2eeMlKem"

        ToBackendLog_Local_AcceptE2ee ->
            "Local_AcceptE2ee"

        ToBackendLog_Local_SendEncryptedMessage ->
            "Local_SendEncryptedMessage"

        ToBackendLog_Local_SendEncryptedEditMessage ->
            "Local_SendEncryptedEditMessage"
