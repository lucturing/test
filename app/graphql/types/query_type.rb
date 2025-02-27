# frozen_string_literal: true

class Types::QueryType < Types::BaseObject
  field :account, resolver: Resolvers::Account
  field :accounts, resolver: Resolvers::Accounts
  field :account_application, resolver: Resolvers::AccountApplication
  field :affirm_status, resolver: Resolvers::AffirmStatus
  field :alerts, resolver: Resolvers::Alerts
  field :app_keys, resolver: Resolvers::AppKeys
  field :april_inapp_token, resolver: Resolvers::AprilInappToken
  field :april_sso_token, resolver: Resolvers::AprilSsoToken
  field :astra_authorization_url, resolver: Resolvers::AstraAuthorizationUrl
  field :astra_link_card_url, resolver: Resolvers::AstraLinkCardUrl
  field :async_client_events, resolver: Resolvers::AsyncClientEvents
  field :batch_is_eligible, resolver: Resolvers::BatchIsEligible
  field :bill, resolver: Resolvers::Bill
  field :bills, resolver: Resolvers::Bills
  field :bill_history, resolver: Resolvers::BillHistory
  field :bill_search, resolver: Resolvers::BillSearch
  field :bills_with_info, resolver: Resolvers::BillsWithInfo
  field :bill_counterparties, resolver: Resolvers::BillCounterparties
  field :bill_merchant_search, resolver: Resolvers::BillMerchantSearch
  field :bill_payment, resolver: Resolvers::BillPayment
  field :bill_payments, resolver: Resolvers::BillPayments
  field :bill_reserve_index, resolver: Resolvers::BillReserveIndex
  field :bills_by_due_date, resolver: Resolvers::BillsByDueDate
  field :bill_info, resolver: Resolvers::BillInfo
  field :bill_suggestions, resolver: Resolvers::BillSuggestions
  field :budget_tracking, resolver: Resolvers::BudgetTracking
  field :budget_trackings, resolver: Resolvers::BudgetTrackings
  field :card, resolver: Resolvers::Card
  field :catch_up_bill_payments, resolver: Resolvers::CatchUpBillPayments
  field :categories, resolver: Resolvers::Categories
  field :check_email_status, resolver: Resolvers::CheckEmailStatus
  field :check_fraud, resolver: Resolvers::CheckFraud
  field :check_deposit, resolver: Resolvers::CheckDeposit
  field :check_deposits, resolver: Resolvers::CheckDeposits
  field :content_blocks, resolver: Resolvers::ContentBlocks, null: true
  field :content_updates, resolver: Resolvers::ContentUpdates
  field :conversations, resolver: Resolvers::Conversations
  field :conversation, resolver: Resolvers::Conversation
  field :counterparties, resolver: Resolvers::Counterparties
  field :counterparty, resolver: Resolvers::Counterparty
  field :counterparty_public_token, resolver: Resolvers::CounterpartyPublicToken
  field :current_user, resolver: Resolvers::CurrentUser, null: true
  field :external_account, resolver: Resolvers::ExternalAccount, null: true
  field :fbo_migration, resolver: Resolvers::FboMigration, null: true
  field :fees, resolver: Resolvers::Fees, null: true
  field :funding_options, resolver: Resolvers::FundingOptions, null: true
  field :goal, resolver: Resolvers::Goal, null: true
  field :goals, resolver: Resolvers::Goals, null: true
  field :household, resolver: Resolvers::Household, null: true
  field :households, resolver: Resolvers::Households, null: true
  field :info_change_request, resolver: Resolvers::InfoChangeRequest, null: true
  field :link_token, resolver: Resolvers::LinkToken, null: true
  field :marqeta_token, resolver: Resolvers::MarqetaToken, null: true
  field :new_card_fee_code, resolver: Resolvers::NewCardFeeCode, null: true
  field :overview_coming_up, resolver: Resolvers::OverviewComingUp, null: true
  field :paginated_alerts, resolver: Resolvers::PaginatedAlerts, null: true
  field :paginated_bills, resolver: Resolvers::PaginatedBills
  field :paginated_bill_payments, resolver: Resolvers::PaginatedBillPayments
  field :paginated_goals, resolver: Resolvers::PaginatedGoals, null: true
  field :paginated_transfers, resolver: Resolvers::PaginatedTransfers
  field :partner_offers, resolver: Resolvers::PartnerOffers, null: true
  field :unread_alerts_count, resolver: Resolvers::UnreadAlertsCount, null: true

  # Automation
  field :automation, resolver: Resolvers::Automation, null: true
  field :paycheck, resolver: Resolvers::Automation, null: true # DEPRECATED

  field :automations, resolver: Resolvers::Automations, null: true
  field :paychecks, resolver: Resolvers::Automations, null: true # DEPRECATED

  field :automation_instance,
        resolver: Resolvers::AutomationInstance,
        null: true
  field :payday_instance, resolver: Resolvers::AutomationInstance, null: true # DEPRECATED

  field :automation_auto_suggestions,
        resolver: Resolvers::AutomationAutoSuggestions,
        null: true
  field :automation_disbursement_suggestions,
        resolver: Resolvers::AutomationDisbursementSuggestions,
        null: true
  field :paycheck_disbursement_suggestions,
        resolver: Resolvers::AutomationDisbursementSuggestions,
        null: true # DEPRECATED

  field :paycheck_frequency_mapping,
        resolver: Resolvers::DepositFrequencyMapping,
        null: true # DEPRECATED
  field :deposit_frequency_mapping,
        resolver: Resolvers::DepositFrequencyMapping,
        null: true

  # End Automation

  field :pay_someone, resolver: Resolvers::PaySomeone, null: true
  field :paginated_pay_someone,
        resolver: Resolvers::PaginatedPaySomeone,
        null: true
  field :paycheck_suggestions,
        resolver: Resolvers::RecurringDepositSuggestions,
        null: true
  field :payment_completion_estimate,
        resolver: Resolvers::PaymentCompletionEstimate,
        null: true
  field :recurring_deposit_suggestions,
        resolver: Resolvers::RecurringDepositSuggestions,
        null: true
  field :recurring_schedule, resolver: Resolvers::RecurringSchedule, null: true
  field :recommendations, resolver: Resolvers::Recommendations, null: true
  field :transaction, resolver: Resolvers::Transaction, null: true
  field :transactions, resolver: Resolvers::Transactions, null: true
  field :transfer, resolver: Resolvers::Transfer, null: true
  field :transfers, resolver: Resolvers::Transfers, null: true
  field :transfers_for_goal, resolver: Resolvers::TransfersForGoal, null: true
  field :transfers_index_view,
        resolver: Resolvers::TransfersIndexView,
        null: true
  field :pending_invitation, resolver: Resolvers::PendingInvitation
  field :product_triggers, resolver: Resolvers::ProductTriggers
  field :push_settings, resolver: Resolvers::PushSettings
  field :ping, resolver: Resolvers::Ping
  field :quotes, resolver: Resolvers::Quotes
  field :rules, resolver: Resolvers::Rules
  field :segmented_category_trackings,
        resolver: Resolvers::SegmentedCategoryTrackings
  field :spend_over_time, resolver: Resolvers::SpendOverTime
  field :statement, resolver: Resolvers::Statement
  field :statements, resolver: Resolvers::Statements
  field :teams, resolver: Resolvers::Teams
  field :team_feature_adoption_level,
        resolver: Resolvers::TeamFeatureAdoptionLevel
  field :user_referrals, resolver: Resolvers::UserReferrals
  field :verify_address, resolver: Resolvers::VerifyAddress
  field :zeta_payees, resolver: Resolvers::ZetaPayees
  field :zipcode_autocomplete, resolver: Resolvers::ZipcodeAutocomplete

  # Admin
  field :admin_accounts, resolver: Resolvers::Admin::Accounts
  field :admin_account, resolver: Resolvers::Admin::Account
  field :admin_account_tp_data, resolver: Resolvers::Admin::AccountTpData
  field :admin_account_balances, resolver: Resolvers::Admin::AccountBalances
  field :admin_analytics_events, resolver: Resolvers::Admin::AnalyticsEvents
  field :admin_beta_emails, resolver: Resolvers::Admin::BetaEmails
  field :admin_bills, resolver: Resolvers::Admin::Bills
  field :admin_bill, resolver: Resolvers::Admin::Bill
  field :admin_bill_payments, resolver: Resolvers::Admin::BillPayments
  field :admin_bill_schedule, resolver: Resolvers::Admin::BillSchedule
  field :admin_cards, resolver: Resolvers::Admin::Cards
  field :admin_card_events, resolver: Resolvers::Admin::CardEvents
  field :admin_card_issue_records, resolver: Resolvers::Admin::CardIssueRecords
  field :admin_category_trackings,
        resolver: Resolvers::Admin::AdminCategoryTrackings
  field :admin_check_deposit, resolver: Resolvers::Admin::CheckDeposit
  field :admin_check_deposits, resolver: Resolvers::Admin::CheckDeposits
  field :admin_cohorts, resolver: Resolvers::Admin::Cohorts
  field :admin_coming_up, resolver: Resolvers::Admin::ComingUpItems
  field :admin_content_updates, resolver: Resolvers::Admin::ContentUpdates
  field :admin_concierges, resolver: Resolvers::Admin::Concierges
  field :admin_current_admin, resolver: Resolvers::Admin::CurrentAdmin
  field :admin_conversation, resolver: Resolvers::Admin::Conversation
  field :admin_conversations, resolver: Resolvers::Admin::Conversations
  field :admin_conversation_filter_counts,
        resolver: Resolvers::Admin::ConversationFilterCounts
  field :admin_cx_complaint, resolver: Resolvers::Admin::CxComplaint
  field :admin_cx_complaints, resolver: Resolvers::Admin::CxComplaints
  field :admin_cx_complaint_filter_counts,
        resolver: Resolvers::Admin::CxComplaintFilterCounts
  field :admin_cx_email, resolver: Resolvers::Admin::CxEmail
  field :admin_cx_emails, resolver: Resolvers::Admin::CxEmails
  field :admin_disbursement_preview,
        resolver: Resolvers::Admin::DisbursementPreview
  field :admin_email_logs, resolver: Resolvers::Admin::AdminEmailLogs
  field :admin_fake_generator, resolver: Resolvers::Admin::FakeGenerator
  field :admin_features, resolver: Resolvers::Admin::Features
  field :admin_goals, resolver: Resolvers::Admin::Goals
  field :admin_goal, resolver: Resolvers::Admin::Goal
  field :admin_household, resolver: Resolvers::Admin::Household
  field :admin_households, resolver: Resolvers::Admin::Households
  field :admin_incoming_ach_data,
        resolver: Resolvers::Admin::IncomingAchData
  field :admin_info_change_request,
        resolver: Resolvers::Admin::InfoChangeRequest
  field :admin_info_change_requests,
        resolver: Resolvers::Admin::InfoChangeRequests
  field :admin_internal_adjustment,
        resolver: Resolvers::Admin::InternalAdjustment
  field :admin_internal_adjustments,
        resolver: Resolvers::Admin::InternalAdjustments
  field :admin_kpi_records, resolver: Resolvers::Admin::KpiRecords
  field :admin_link_logs, resolver: Resolvers::Admin::LinkLogs
  field :admin_limit_restrictions, resolver: Resolvers::Admin::LimitRestrictions
  field :admin_notes, resolver: Resolvers::Admin::AdminNotes

  # Automations
  field :admin_paychecks, resolver: Resolvers::Admin::Automations # deprecated
  field :admin_automations, resolver: Resolvers::Admin::Automations

  field :admin_paycheck, resolver: Resolvers::Admin::Automation # deprecated
  field :admin_automation, resolver: Resolvers::Admin::Automation
  field :admin_paycheck_streams, resolver: Resolvers::Admin::PaycheckStreams

  field :admin_payday_instances, resolver: Resolvers::Admin::AutomationInstances # deprecated
  field :admin_automation_instances,
        resolver: Resolvers::Admin::AutomationInstances

  field :admin_payments, resolver: Resolvers::Admin::Payments
  field :admin_person_tp_data, resolver: Resolvers::Admin::PersonTpData
  field :admin_push_rollups, resolver: Resolvers::Admin::AdminPushRollups
  field :admin_prediction_items,
        resolver: Resolvers::Admin::AdminPredictionItems
  field :admin_recent_activity, resolver: Resolvers::Admin::AdminRecentActivity
  field :admin_recurring_item_streams,
        resolver: Resolvers::Admin::RecurringItemStreams
  field :admin_rules, resolver: Resolvers::Admin::AdminRules
  field :admin_user, resolver: Resolvers::Admin::User
  field :admin_users, resolver: Resolvers::Admin::Users
  field :admin_teams, resolver: Resolvers::Admin::Teams
  field :admin_team, resolver: Resolvers::Admin::Team
  field :admin_transaction, resolver: Resolvers::Admin::Transaction
  field :admin_transactions, resolver: Resolvers::Admin::Transactions
  field :admin_transfers, resolver: Resolvers::Admin::Transfers
  field :admin_transfer, resolver: Resolvers::Admin::Transfer
  field :admin_previous_conversations,
        resolver: Resolvers::Admin::PreviousConversations
  field :admin_recurring_transfers,
        resolver: Resolvers::Admin::RecurringTransfers
  field :admin_recurring_transfer, resolver: Resolvers::Admin::RecurringTransfer
  field :admin_recurring_transfer_schedule,
        resolver: Resolvers::Admin::RecurringTransferSchedule
  field :admin_referral_links, resolver: Resolvers::Admin::ReferralLinks
  field :admin_revenue_data, resolver: Resolvers::Admin::RevenueData
  field :admin_subscription_plans, resolver: Resolvers::Admin::SubscriptionPlans
  field :admin_system_logs, resolver: Resolvers::Admin::SystemLogs
  field :admin_wires, resolver: Resolvers::Admin::Wires
end
