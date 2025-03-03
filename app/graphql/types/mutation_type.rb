class Types::MutationType < Types::BaseObject
  field :add_zeta_accounts_to_astra, mutation: Mutations::AddZetaAccountsToAstra
  field :authorize_astra, mutation: Mutations::AuthorizeAstra
  field :abandon_pass_phone, mutation: Mutations::AbandonPassPhone
  field :attach_asset, mutation: Mutations::AttachAsset
  field :charge_subscription, mutation: Mutations::ChargeSubscription
  field :claim_invitation, mutation: Mutations::ClaimInvitation
  field :create_additional_owner_invite,
        mutation: Mutations::CreateAdditionalOwnerInvite
  field :create_analytics_event, mutation: Mutations::CreateAnalyticsEvent
  field :create_astra_card, mutation: Mutations::CreateAstraCard
  field :create_async_client_events,
        mutation: Mutations::CreateAsyncClientEvents
  field :create_bill, mutation: Mutations::CreateBill
  field :create_bill_counterparty, mutation: Mutations::CreateBillCounterparty
  field :create_bill_from_external_account,
        mutation: Mutations::CreateBillFromExternalAccount
  field :create_bill_payment, mutation: Mutations::CreateBillPayment
  field :create_survey_response, mutation: Mutations::CreateSurveyResponse
  field :create_category, mutation: Mutations::CreateCategory
  field :create_check_deposit, mutation: Mutations::CreateCheckDeposit
  field :create_comment, mutation: Mutations::CreateComment
  field :create_info_change_request,
        mutation: Mutations::CreateInfoChangeRequest
  field :create_manual_counterparty,
        mutation: Mutations::CreateManualCounterparty
  field :create_counterparties, mutation: Mutations::CreateCounterparties
  field :create_deferred_transfer, mutation: Mutations::CreateDeferredTransfer
  field :create_device_token, mutation: Mutations::CreateDeviceToken
  field :create_external_account, mutation: Mutations::CreateExternalAccount
  field :create_external_accounts, mutation: Mutations::CreateExternalAccounts
  field :create_goals, mutation: Mutations::CreateGoals
  field :create_invitation, mutation: Mutations::CreateInvitation
  field :create_link_log, mutation: Mutations::CreateLinkLog
  field :create_note, mutation: Mutations::CreateNote
  field :create_person_application_conversation,
        mutation: Mutations::CreatePersonApplicationConversation

  # START Automation
  field :create_paycheck, mutation: Mutations::CreatePaycheck # DEPRECATED
  field :create_automation, mutation: Mutations::CreateAutomation

  field :create_paycheck_rule, mutation: Mutations::CreatePaycheckRule # DEPRECATED
  field :create_automation_rule, mutation: Mutations::CreateAutomationRule

  field :create_paycheck_with_rule, mutation: Mutations::CreatePaycheckWithRule # DEPRECATED
  field :create_automation_with_rule,
        mutation: Mutations::CreateAutomationWithRule

  field :delete_automation, mutation: Mutations::DeleteAutomation
  field :delete_paycheck, mutation: Mutations::DeletePaycheck # DEPRECATED
  field :delete_automation_rule, mutation: Mutations::DeleteAutomationRule
  field :delete_paycheck_rule, mutation: Mutations::DeletePaycheckRule # DEPRECATED

  field :edit_paycheck, mutation: Mutations::EditPaycheck # DEPRECATED
  field :edit_automation, mutation: Mutations::EditAutomation

  field :edit_paycheck_rule, mutation: Mutations::EditPaycheckRule # DEPRECATED
  field :edit_automation_rule, mutation: Mutations::EditAutomationRule

  field :process_payday_instance, mutation: Mutations::ProcessPaydayInstance # DEPRECATED
  field :process_automation_instance,
        mutation: Mutations::ProcessAutomationInstance

  # END Automation

  # START Companions
  field :create_companion_identity, mutation: Mutations::CreateCompanionIdentity
  field :create_companion, mutation: Mutations::CreateCompanion
  field :delete_companion, mutation: Mutations::DeleteCompanion

  # END Companions

  field :create_physical_card, mutation: Mutations::CreatePhysicalCard
  field :create_prediction_feedback,
        mutation: Mutations::CreatePredictionFeedback
  field :create_recurring_transfer, mutation: Mutations::CreateRecurringTransfer
  field :create_rule, mutation: Mutations::CreateRule
  field :create_subscription, mutation: Mutations::CreateSubscription
  field :create_tax_filing, mutation: Mutations::CreateTaxFiling
  field :create_transaction_note, mutation: Mutations::CreateTransactionNote
  field :create_tx_report, mutation: Mutations::CreateTxReport
  field :create_transfer, mutation: Mutations::CreateTransfer
  field :create_virtual_card, mutation: Mutations::CreateVirtualCard
  field :create_user, mutation: Mutations::CreateUser
  field :decline_invitation, mutation: Mutations::DeclineInvitation
  field :delete_asset, mutation: Mutations::DeleteAsset
  field :delete_bill, mutation: Mutations::DeleteBill
  field :delete_bill_counterparty, mutation: Mutations::DeleteBillCounterparty
  field :delete_bill_payment, mutation: Mutations::DeleteBillPayment
  field :delete_category, mutation: Mutations::DeleteCategory
  field :delete_category_tracking, mutation: Mutations::DeleteCategoryTracking
  field :delete_comment, mutation: Mutations::DeleteComment
  field :delete_conversation, mutation: Mutations::DeleteConversation
  field :delete_counterparty, mutation: Mutations::DeleteCounterparty
  field :delete_external_account, mutation: Mutations::DeleteExternalAccount
  field :delete_goal, mutation: Mutations::DeleteGoal
  field :delete_invitation, mutation: Mutations::DeleteInvitation
  field :delete_paycheck_stream, mutation: Mutations::DeletePaycheckStream
  field :delete_recurring_transfer, mutation: Mutations::DeleteRecurringTransfer
  field :delete_rule, mutation: Mutations::DeleteRule
  field :dismiss_notification, mutation: Mutations::DismissNotification
  field :edit_account, mutation: Mutations::EditAccount
  field :edit_alert, mutation: Mutations::EditAlert
  field :edit_bill, mutation: Mutations::EditBill
  field :edit_bill_payment, mutation: Mutations::EditBillPayment
  field :edit_bill_counterparty, mutation: Mutations::EditBillCounterparty
  field :edit_bill_info, mutation: Mutations::EditBillInfo
  field :edit_card, mutation: Mutations::EditCard
  field :edit_card_positions, mutation: Mutations::EditCardPositions
  field :edit_category, mutation: Mutations::EditCategory
  field :edit_category_tracking, mutation: Mutations::EditCategoryTracking
  field :edit_counterparty, mutation: Mutations::EditCounterparty
  field :edit_goal, mutation: Mutations::EditGoal
  field :edit_household, mutation: Mutations::EditHousehold
  field :edit_info_change_request, mutation: Mutations::EditInfoChangeRequest
  field :edit_invitation, mutation: Mutations::EditInvitation
  field :edit_comment, mutation: Mutations::EditComment
  field :edit_partner, mutation: Mutations::EditPartner
  field :edit_password, mutation: Mutations::EditPassword

  field :edit_push_settings, mutation: Mutations::EditPushSettings
  field :edit_rule, mutation: Mutations::EditRule
  field :edit_rule_from_transaction,
        mutation: Mutations::EditRuleFromTransaction
  field :edit_subscription, mutation: Mutations::EditSubscription
  field :edit_team, mutation: Mutations::EditTeam
  field :edit_transaction, mutation: Mutations::EditTransaction
  field :edit_transfer, mutation: Mutations::EditTransfer
  field :edit_user, mutation: Mutations::EditUser
  field :edit_zeta_tag, mutation: Mutations::EditZetaTag
  field :expire_possible_tran, mutation: Mutations::ExpirePossibleTran
  field :generate_presigned_url, mutation: Mutations::GeneratePresignedUrl
  field :initiate_pass_phone, mutation: Mutations::InitiatePassPhone
  field :issue_card, mutation: Mutations::IssueCard
  field :join_waitlist, mutation: Mutations::JoinWaitlist
  field :login, mutation: Mutations::Login do
    extension GraphAttack::RateLimit, threshold: 5, interval: 30
  end
  field :mark_alerts_read, mutation: Mutations::MarkAlertsRead
  field :mark_async_client_events, mutation: Mutations::MarkAsyncClientEvents
  field :mark_conversation_read, mutation: Mutations::MarkConversationRead
  field :open_individual_account, mutation: Mutations::OpenIndividualAccount
  field :opt_in_to_data_share, mutation: Mutations::OptInToDataShare

  field :rate_comment, mutation: Mutations::RateComment
  field :record_apple_pay_token, mutation: Mutations::RecordApplePayToken
  field :record_google_pay_token, mutation: Mutations::RecordGooglePayToken
  field :retry_transfer, mutation: Mutations::RetryTransfer
  field :relink_counterparty, mutation: Mutations::RelinkCounterparty
  field :relink_plaid_item, mutation: Mutations::RelinkPlaidItem
  field :remove_asset, mutation: Mutations::RemoveAsset
  field :reset_forgot_password, mutation: Mutations::ResetForgotPassword
  field :reset_partner_pass_device, mutation: Mutations::ResetPartnerPassDevice
  field :send_invitation_code, mutation: Mutations::SendInvitationCode
  field :send_invitation_reminder, mutation: Mutations::SendInvitationReminder
  field :send_direct_deposit, mutation: Mutations::SendDirectDeposit
  field :send_love_note, mutation: Mutations::SendLoveNote
  field :send_manual_review_notifiers,
        mutation: Mutations::SendManualReviewNotifiers
  field :send_password_reset, mutation: Mutations::SendPasswordReset
  field :send_partner_bill_info_event,
        mutation: Mutations::SendPartnerBillInfoEvent
  field :send_sms, mutation: Mutations::SendSms
  field :send_tax_filing_email, mutation: Mutations::SendTaxFilingEmail
  field :send_two_factor_code, mutation: Mutations::SendTwoFactorCode
  field :skip_bill_payment, mutation: Mutations::SkipBillPayment
  field :skip_transfer, mutation: Mutations::SkipTransfer
  field :submit_account_application,
        mutation: Mutations::SubmitAccountApplication
  field :submit_additional_owner_application,
        mutation: Mutations::SubmitAdditionalOwnerApplication
  field :submit_person_application, mutation: Mutations::SubmitPersonApplication
  field :subscribe_to_list, mutation: Mutations::SubscribeToList
  field :sync_astra_counterparties, mutation: Mutations::SyncAstraCounterparties
  field :track_referral, mutation: Mutations::Referrals::TrackReferral
  field :trigger_april_exit, mutation: Mutations::TriggerAprilExit
  field :unarchive_goal, mutation: Mutations::UnarchiveGoal
  field :undelete_conversation, mutation: Mutations::UndeleteConversation
  field :undelete_rule, mutation: Mutations::UndeleteRule
  field :validate_limit, mutation: Mutations::ValidateLimit
  field :verify_user, mutation: Mutations::VerifyUser
  field :verify_password_reset, mutation: Mutations::VerifyPasswordReset
  field :verify_secure_reentry, mutation: Mutations::VerifySecureReentry
  field :verify_two_factor_code, mutation: Mutations::VerifyTwoFactorCode
  field :update_digital_wallet_token,
        mutation: Mutations::UpdateDigitalWalletToken

  # Admin

  field :admin_assign_concierge, mutation: Mutations::Admin::AssignConcierge
  field :admin_archive_rule, mutation: Mutations::Admin::ArchiveRule

  field :admin_cancel_subscription,
        mutation: Mutations::Admin::CancelSubscription
  field :admin_edit_subscription, mutation: Mutations::Admin::EditSubscription
  field :admin_create_beta_email, mutation: Mutations::Admin::CreateBetaEmail
  field :admin_create_chatbot_feedback,
        mutation: Mutations::Admin::CreateChatbotFeedback
  field :admin_create_comment, mutation: Mutations::Admin::CreateAdminComment
  field :admin_create_content_update,
        mutation: Mutations::Admin::CreateContentUpdate
  field :admin_create_conversation,
        mutation: Mutations::Admin::AdminCreateConversation
  field :admin_create_conversation_category,
        mutation: Mutations::Admin::CreateConversationCategory
  field :admin_create_cx_email, mutation: Mutations::Admin::CreateCxEmail
  field :admin_create_cx_complaint,
        mutation: Mutations::Admin::CreateCxComplaint
  field :admin_create_fake_team, mutation: Mutations::Admin::AdminCreateFakeTeam
  field :admin_create_limit_restriction,
        mutation: Mutations::Admin::CreateLimitRestriction
  field :admin_create_note, mutation: Mutations::Admin::CreateAdminNote
  field :admin_create_partner_offer,
        mutation: Mutations::Admin::CreatePartnerOffer
  field :admin_create_report, mutation: Mutations::Admin::AdminCreateReport
  field :admin_create_internal_adjustment,
        mutation: Mutations::Admin::CreateInternalAdjustment

  field :admin_delete_beta_email, mutation: Mutations::Admin::DeleteBetaEmail
  field :admin_delete_content_update,
        mutation: Mutations::Admin::DeleteContentUpdate
  field :admin_delete_conversation_category,
        mutation: Mutations::Admin::DeleteConversationCategory
  field :admin_delete_invitation,
        mutation: Mutations::Admin::AdminDeleteInvitation

  field :admin_delete_recurring_transfer,
        mutation: Mutations::Admin::AdminDeleteRecurringTransfer

  field :admin_edit_account, mutation: Mutations::Admin::AdminEditAccount
  field :admin_edit_account_lock_status,
        mutation: Mutations::Admin::EditAccountLockStatus
  field :admin_edit_bank_lock, mutation: Mutations::Admin::EditBankLock
  field :admin_edit_conversation_reminder,
        mutation: Mutations::Admin::EditConversationReminder
  field :admin_edit_counterparty,
        mutation: Mutations::Admin::AdminEditCounterparty
  field :admin_edit_card, mutation: Mutations::Admin::AdminEditCard
  field :admin_edit_cohort, mutation: Mutations::Admin::EditCohort
  field :admin_edit_comment, mutation: Mutations::Admin::AdminEditComment
  field :admin_edit_content_update,
        mutation: Mutations::Admin::EditContentUpdate
  field :admin_edit_conversation, mutation: Mutations::Admin::EditConversation
  field :admin_edit_cx_complaint, mutation: Mutations::Admin::EditCxComplaint
  field :admin_edit_cx_email, mutation: Mutations::Admin::EditCxEmail
  field :admin_edit_enabled_bank_features,
        mutation: Mutations::Admin::EditEnabledBankFeatures
  field :admin_edit_enabled_user_feature,
        mutation: Mutations::Admin::EditEnabledUserFeature
  field :admin_edit_enabled_team_feature,
        mutation: Mutations::Admin::EditEnabledTeamFeature
  field :admin_edit_info_change_request,
        mutation: Mutations::Admin::EditInfoChangeRequest
  field :admin_edit_limit_restriction,
        mutation: Mutations::Admin::AdminEditLimitRestriction
  field :admin_edit_partner_offer, mutation: Mutations::Admin::EditPartnerOffer
  field :admin_edit_paycheck_stream,
        mutation: Mutations::Admin::EditPaycheckStream
  field :admin_edit_transaction,
        mutation: Mutations::Admin::AdminEditTransaction
  field :admin_edit_transfer, mutation: Mutations::Admin::AdminEditTransfer
  field :admin_edit_user_card_maximum,
        mutation: Mutations::Admin::EditUserCardMaximum
  field :admin_edit_user_profile, mutation: Mutations::Admin::EditUserProfile
  field :admin_edit_team, mutation: Mutations::Admin::AdminEditTeam
  field :admin_edit_referral_log, mutation: Mutations::Admin::EditReferralLog
  field :admin_edit_referral_link, mutation: Mutations::Admin::EditReferralLink
  field :admin_reenrich_transactions,
        mutation: Mutations::Admin::ReenrichTransactions

  # Automation
  field :admin_expire_payday_instance,
        mutation: Mutations::Admin::ExpireAutomationInstance # deprecated
  field :admin_expire_automation_instance,
        mutation: Mutations::Admin::ExpireAutomationInstance

  field :admin_process_payday_instance,
        mutation: Mutations::Admin::ProcessAutomationInstance # deprecated
  field :admin_process_automation_instance,
        mutation: Mutations::Admin::ProcessAutomationInstance

  field :admin_expunge_user_data, mutation: Mutations::Admin::ExpungeUserData
  field :admin_open_individual_account,
        mutation: Mutations::Admin::OpenIndividualAccount

  field :admin_process_transfer, mutation: Mutations::Admin::ProcessTransfer
  field :admin_issue_new_card, mutation: Mutations::Admin::IssueNewCard
  field :admin_issue_check_to_account_owner,
        mutation: Mutations::Admin::IssueCheckToAccountOwner

  field :admin_login, mutation: Mutations::Admin::LoginAdmin

  field :admin_mark_account_pending_closure,
        mutation: Mutations::Admin::MarkAccountPendingClosure
  field :admin_mark_account_closed,
        mutation: Mutations::Admin::MarkAccountClosed
  field :admin_refund_internal_adjustment,
        mutation: Mutations::Admin::RefundInternalAdjustment
  field :admin_reverse_account_closure,
        mutation: Mutations::Admin::ReverseAccountClosure
  field :admin_review_person_application,
        mutation: Mutations::Admin::ReviewPersonApplication

  field :admin_release_ssn, mutation: Mutations::Admin::RevokeSsnIdempotency
  field :admin_create_revenue_data,
        mutation: Mutations::Admin::CreateRevenueData
  field :admin_promote_incoming_ach_datum,
        mutation: Mutations::Admin::PromoteIncomingAchDatum
  field :admin_send_notification, mutation: Mutations::Admin::SendNotification
  field :admin_resubmit_account_application,
        mutation: Mutations::Admin::ResubmitAccountApplication
  field :admin_update_user_ftes, mutation: Mutations::Admin::UpdateUserFtes
end
